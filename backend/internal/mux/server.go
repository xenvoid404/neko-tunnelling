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

	"github.com/xenvoid404/autoscript-tunneling/pkg/config"
)

type Server struct {
	cfg       *config.Config
	logger    *slog.Logger
	tlsConfig *tls.Config
	router    *Router
}

func NewServer(cfg *config.Config, logger *slog.Logger) (*Server, error) {
	cert, err := tls.LoadX509KeyPair(cfg.Mux.CertFile, cfg.Mux.KeyFile)
	if err != nil {
		return nil, fmt.Errorf("Gagal memuat sertifikat TLS: %w", err)
	}

	return &Server{
		cfg:    cfg,
		logger: logger,
		router: NewRouter(cfg, logger),
		tlsConfig: &tls.Config{
			Certificates: []tls.Certificate{cert},
			NextProtos:   []string{"h2", "http/1.1"},
		},
	}, nil
}

func (s *Server) Start(ctx context.Context) error {
	specs := make([]listenerSpec, 0, len(s.cfg.Mux.HTTPAddrs)+len(s.cfg.Mux.HTTPSAddrs))
	for _, addr := range s.cfg.Mux.HTTPAddrs {
		specs = append(specs, listenerSpec{addr: addr, isTLS: false})
	}
	for _, addr := range s.cfg.Mux.HTTPSAddrs {
		specs = append(specs, listenerSpec{addr: addr, isTLS: true})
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

type listenerSpec struct {
	addr  string
	isTLS bool
}

func (s *Server) startListener(ctx context.Context, addr string, isTLS bool) error {
	ln, err := net.Listen("tcp", addr)
	if err != nil {
		return fmt.Errorf("Gagal mendengarkan di %s: %w", addr, err)
	}
	defer ln.Close()

	go func() {
		<-ctx.Done()
		s.logger.Info("Menutup listener", slog.String("addr", addr))
		ln.Close()
	}()

	s.logger.Info("Mendengarkan koneksi", slog.String("addr", addr), slog.Bool("tls", isTLS))

	for {
		conn, err := ln.Accept()
		if err != nil {
			if errors.Is(err, net.ErrClosed) {
				return nil
			}
			s.logger.Warn("Gagal menerima koneksi", slog.String("addr", addr), slog.Any("error", err))
			continue
		}
		go s.handleConnection(conn, isTLS)
	}
}

func (s *Server) handleConnection(conn net.Conn, isTLS bool) {
	buffered := newBufferedConn(conn)
	firstBytes, err := buffered.reader.Peek(len("SSH-"))
	if err != nil {
		s.logger.Debug("Gagal membaca byte awal koneksi",
			slog.String("remote_addr", conn.RemoteAddr().String()),
			slog.Any("error", err))
		conn.Close()
		return
	}

	if string(firstBytes) == "SSH-" {
		s.routeRawTCP(buffered, s.cfg.Mux.DropbearTarget)
		return
	}

	if isTLS {
		s.serveTLS(buffered)
		return
	}

	s.serveHTTP(buffered)
}

func (s *Server) serveTLS(conn net.Conn) {
	tlsConn := tls.Server(conn, s.tlsConfig)
	if err := tlsConn.Handshake(); err != nil {
		s.logger.Debug("Handshake TLS gagal",
			slog.String("remote_addr", conn.RemoteAddr().String()),
			slog.Any("error", err))
		conn.Close()
		return
	}

	bufferedTLS := newBufferedConn(tlsConn)
	firstBytes, err := bufferedTLS.reader.Peek(len("SSH-"))

	if err == nil && string(firstBytes) == "SSH-" {
		s.routeRawTCP(bufferedTLS, s.cfg.Mux.DropbearTarget)
		return
	}

	httpServer := &http.Server{
		Handler:     http.HandlerFunc(s.router.handleHttp),
		ReadTimeout: s.cfg.Mux.ReadTimeout,
	}
	if err := httpServer.Serve(newSingleConnListener(bufferedTLS)); err != nil {
		s.logger.Debug("Sesi HTTPS berakhir", slog.Any("error", err))
	}
}

func (s *Server) serveHTTP(conn net.Conn) {
	httpServer := &http.Server{
		Handler:      http.HandlerFunc(s.router.handleHttp),
		ReadTimeout:  s.cfg.Mux.ReadTimeout,
		TLSNextProto: make(map[string]func(*http.Server, *tls.Conn, http.Handler)),
	}
	if err := httpServer.Serve(newSingleConnListener(conn)); err != nil {
		s.logger.Debug("Sesi HTTP berakhir", slog.Any("error", err))
	}
}

func (s *Server) routeRawTCP(clientConn net.Conn, targetAddr string) {
	backendConn, err := net.DialTimeout("tcp", targetAddr, s.cfg.Mux.DialTimeout)
	if err != nil {
		s.logger.Error("Gagal terhubung ke backend SSH",
			slog.String("target", targetAddr),
			slog.Any("error", err))
		clientConn.Close()
		return
	}
	defer backendConn.Close()
	defer clientConn.Close()

	s.logger.Debug("Meneruskan koneksi SSH ke backend", slog.String("remote_addr", clientConn.RemoteAddr().String()), slog.String("target", targetAddr))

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
	l := &singleConnListener{
		served: make(chan struct{}, 1),
		done:   make(chan struct{}),
	}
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
