package mux

import (
	"bufio"
	"context"
	"crypto/tls"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/http"
	"sync"
	"time"

	"github.com/xenvoid404/neko-tunneling/lib/logger"
)

var log = logger.Named("mux")

type Server struct {
	router    *Router
	tlsConfig *tls.Config
}

func NewServer() (*Server, error) {
	cert, err := tls.LoadX509KeyPair("/etc/nekotun/certs/fullchain.cer", "/etc/nekotun/certs/private.key")
	if err != nil {
		return nil, fmt.Errorf("gagal memuat cert: %w", err)
	}

	return &Server{
		router: NewRouter(),
		tlsConfig: &tls.Config{
			Certificates: []tls.Certificate{cert},
			NextProtos:   []string{"h2", "http/1.1"},
		},
	}, nil
}

type listenerSpec struct {
	addr  string
	isTLS bool
}

func (s *Server) Start(ctx context.Context) error {
	specs := []listenerSpec{
		{addr: ":80", isTLS: false},
		{addr: ":8080", isTLS: false},
		{addr: ":443", isTLS: true},
		{addr: ":8443", isTLS: true},
	}

	var wg sync.WaitGroup
	errCh := make(chan error, len(specs))

	for _, spec := range specs {
		wg.Add(1)
		go func(spec listenerSpec) {
			defer wg.Done()
			if err := s.startListener(ctx, spec.addr, spec.isTLS); err != nil {
				errCh <- err
			}
		}(spec)
	}

	go func() {
		wg.Wait()
		close(errCh)
	}()

	for err := range errCh {
		if err != nil {
			return err
		}
	}

	return nil
}

func (s *Server) startListener(ctx context.Context, addr string, isTLS bool) error {
	ln, err := net.Listen("tcp", addr)
	if err != nil {
		return fmt.Errorf("gagal mendengarkan di %s: %w", addr, err)
	}
	defer ln.Close()

	go func() {
		<-ctx.Done()
		log.Info("Menutup listener", slog.String("addr", addr))
		ln.Close()
	}()

	log.Info("Mendengarkan koneksi", slog.String("addr", addr), slog.Bool("tls", isTLS))

	for {
		conn, err := ln.Accept()
		if err != nil {
			if errors.Is(err, net.ErrClosed) {
				return nil
			}
			log.Warn("Gagal menerima koneksi", slog.String("addr", addr), slog.Any("error", err))
			continue
		}
		go s.handleConnection(conn, isTLS)
	}
}

func (s *Server) handleConnection(conn net.Conn, isTLS bool) {
	buffered := newBufferedConn(conn)
	firstBytes, err := buffered.reader.Peek(len("SSH-"))
	if err != nil {
		log.Error("Gagal membaca byte awal koneksi",
			slog.String("remote_addr", conn.RemoteAddr().String()),
			slog.Any("error", err))
		conn.Close()
		return
	}

	if string(firstBytes) == "SSH-" {
		s.routeRawTCP(buffered)
		return
	}

	if isTLS {
		s.serveHTTPS(buffered)
		return
	}

	s.serveHTTP(buffered)
}

func (s *Server) routeRawTCP(clientConn net.Conn) {
	backendConn, err := net.DialTimeout("tcp", "127.0.0.1:90", 3*time.Second)
	if err != nil {
		log.Error("Gagal terhubung ke backend Dropbear",
			slog.String("target", "127.0.0.1:90"),
			slog.Any("error", err))
		clientConn.Close()
		return
	}
	defer backendConn.Close()
	defer clientConn.Close()

	log.Info("Meneruskan koneksi SSH ke backend Dropbear",
		slog.String("remote_addr", clientConn.RemoteAddr().String()),
		slog.String("target", "127.0.0.1:90"))

	var wg sync.WaitGroup
	wg.Add(2)

	go func() {
		defer wg.Done()
		io.Copy(backendConn, clientConn)
		closeWrite(backendConn)
	}()
	go func() {
		defer wg.Done()
		io.Copy(clientConn, backendConn)
		closeWrite(clientConn)
	}()

	wg.Wait()
}

func (s *Server) serveHTTPS(conn net.Conn) {
	tlsConn := tls.Server(conn, s.tlsConfig)
	if err := tlsConn.Handshake(); err != nil {
		log.Error("Handshake TLS gagal",
			slog.String("remote_addr", conn.RemoteAddr().String()),
			slog.Any("error", err))
		conn.Close()
		return
	}

	bufferedTLS := newBufferedConn(tlsConn)
	firstBytes, err := bufferedTLS.reader.Peek(len("SSH-"))

	if err == nil && string(firstBytes) == "SSH-" {
		s.routeRawTCP(bufferedTLS)
		return
	}

	httpServer := &http.Server{
		Handler:     http.HandlerFunc(s.router.handleHTTP),
		ReadTimeout: 5 * time.Second,
	}
	if err := httpServer.Serve(newSingleConnListener(bufferedTLS)); err != nil {
		log.Debug("Sesi HTTPS berakhir", slog.Any("error", err))
	}
}

func (s *Server) serveHTTP(conn net.Conn) {
	httpServer := &http.Server{
		Handler:      http.HandlerFunc(s.router.handleHTTP),
		ReadTimeout:  5 * time.Second,
		TLSNextProto: make(map[string]func(*http.Server, *tls.Conn, http.Handler)),
	}
	if err := httpServer.Serve(newSingleConnListener(conn)); err != nil {
		log.Debug("Sesi HTTP berakhir", slog.Any("error", err))
	}
}

func closeWrite(conn net.Conn) {
	if cw, ok := conn.(interface{ CloseWrite() error }); ok {
		cw.CloseWrite()
	}
}

type bufferedConn struct {
	net.Conn
	reader *bufio.Reader
}

func newBufferedConn(conn net.Conn) *bufferedConn {
	return &bufferedConn{Conn: conn, reader: bufio.NewReader(conn)}
}

func (b *bufferedConn) Read(p []byte) (int, error) {
	return b.reader.Read(p)
}

type singleConnListener struct {
	conn   net.Conn
	served chan struct{}
	done   chan struct{}
	once   sync.Once
}

func newSingleConnListener(conn net.Conn) *singleConnListener {
	l := &singleConnListener{served: make(chan struct{}, 1), done: make(chan struct{})}
	l.conn = &notifyCloseConn{Conn: conn, onClose: l.close}
	l.served <- struct{}{}
	return l
}

func (l *singleConnListener) Accept() (net.Conn, error) {
	select {
	case <-l.served:
		return l.conn, nil
	case <-l.done:
		return nil, net.ErrClosed
	}
}

func (l *singleConnListener) Close() error {
	l.close()
	return nil
}

func (l *singleConnListener) close() {
	l.once.Do(func() { close(l.done) })
}

func (l *singleConnListener) Addr() net.Addr {
	return l.conn.LocalAddr()
}

type notifyCloseConn struct {
	net.Conn
	once    sync.Once
	onClose func()
}

func (c *notifyCloseConn) Close() error {
	c.once.Do(c.onClose)
	return c.Conn.Close()
}
