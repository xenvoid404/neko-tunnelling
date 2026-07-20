package mux

import (
	"context"
	"crypto/tls"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"strings"
	"sync"
	"time"

	"github.com/xenvoid404/autoscript-tunneling/pkg/config"
	"golang.org/x/net/http2"
)

type route struct {
	prefix        string
	proxy         *httputil.ReverseProxy
	useProxyProto bool
}

type Router struct {
	cfg         *config.Config
	logger      *slog.Logger
	routes      []route
	apiRoute    route
	apiPrefixes []string
}

func NewRouter(cfg *config.Config, logger *slog.Logger) *Router {
	r := &Router{
		cfg:         cfg,
		logger:      logger,
		apiPrefixes: cfg.Mux.APIPathPrefixes,
	}

	for _, br := range cfg.Mux.Routes {
		r.routes = append(r.routes, route{
			prefix:        br.PathPrefix,
			proxy:         r.newReverseProxy(br.Target, br.IsGRPC),
			useProxyProto: br.UseProxyProto,
		})
	}

	r.apiRoute = route{
		proxy:         r.newReverseProxy(cfg.API.ListenAddr, false),
		useProxyProto: false,
	}

	return r
}

func (r *Router) handleHttp(w http.ResponseWriter, req *http.Request) {
	target, ok := r.resolve(req.URL.Path)
	if !ok {
		r.handleSSHWebsocket(w, req)
		return
	}

	ctx := context.WithValue(req.Context(), "clientAddr", req.RemoteAddr)
	req = req.WithContext(ctx)

	applyForwardingHeaders(req, target.useProxyProto)
	target.proxy.ServeHTTP(w, req)
}

func (r *Router) handleSSHWebsocket(w http.ResponseWriter, req *http.Request) {
	if strings.ToLower(req.Header.Get("Upgrade")) == "websocket" {
		w.Header().Set("Upgrade", "websocket")
		w.Header().Set("Connection", "Upgrade")
		w.WriteHeader(http.StatusSwitchingProtocols)
	} else {
		w.WriteHeader(http.StatusOK)
	}

	hijacker, ok := w.(http.Hijacker)
	if !ok {
		http.Error(w, "Webserver tidak mendukung hijacking", http.StatusInternalServerError)
		return
	}

	clientConn, _, err := hijacker.Hijack()
	if err != nil {
		r.logger.Error("Gagal hijack koneksi", slog.Any("error", err))
		return
	}
	defer clientConn.Close()

	backendConn, err := net.DialTimeout("tcp", r.cfg.Mux.DropbearTarget, r.cfg.Mux.DialTimeout)
	if err != nil {
		r.logger.Error("Gagal terhubung ke Dropbear dari WS", slog.Any("error", err))
		return
	}
	defer backendConn.Close()

	var wg sync.WaitGroup
	wg.Add(2)

	go func() {
		defer wg.Done()
		io.Copy(backendConn, clientConn)
	}()
	go func() {
		defer wg.Done()
		io.Copy(clientConn, backendConn)
	}()

	wg.Wait()
}

func (r *Router) resolve(path string) (route, bool) {
	for _, rt := range r.routes {
		if strings.HasPrefix(path, rt.prefix) {
			return rt, true
		}
	}
	for _, prefix := range r.apiPrefixes {
		if strings.HasPrefix(path, prefix) {
			return r.apiRoute, true
		}
	}
	return route{}, false
}

func applyForwardingHeaders(req *http.Request, useProxyProto bool) {
	if req.TLS != nil {
		req.Header.Set("X-Forwarded-Proto", "https")
	} else {
		req.Header.Set("X-Forwarded-Proto", "http")
	}

	if !useProxyProto {
		if ip, _, err := net.SplitHostPort(req.RemoteAddr); err != nil {
			req.Header.Set("X-Real-IP", ip)
		}
	}
}

func (r *Router) newReverseProxy(target string, isGRPC bool) *httputil.ReverseProxy {
	proxy := httputil.NewSingleHostReverseProxy(&url.URL{Scheme: "http", Host: target})
	proxy.FlushInterval = -1
	proxy.Transport = &backendTransport{
		target:      target,
		isGRPC:      isGRPC,
		dialTimeout: r.cfg.Mux.DialTimeout,
	}
	proxy.ErrorHandler = func(w http.ResponseWriter, req *http.Request, err error) {
		r.logger.Error("Gagal meneruskan request ke backend",
			slog.String("target", target),
			slog.String("path", req.URL.Path),
			slog.Any("error", err))
		w.WriteHeader(http.StatusBadGateway)
	}
	return proxy
}

type backendTransport struct {
	target        string
	isGRPC        bool
	useProxyProto bool
	dialTimeout   time.Duration
}

func (t *backendTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	if t.isGRPC {
		h2Transport := &http2.Transport{
			AllowHTTP: true,
			DialTLSContext: func(ctx context.Context, network, addr string, _ *tls.Config) (net.Conn, error) {
				return t.dialBackend(ctx, network, addr)
			},
		}
		return h2Transport.RoundTrip(req)
	}

	transport := &http.Transport{DialContext: t.dialBackend}
	return transport.RoundTrip(req)
}

func (t *backendTransport) dialBackend(ctx context.Context, network, addr string) (net.Conn, error) {
	dialer := &net.Dialer{Timeout: t.dialTimeout}
	conn, err := dialer.DialContext(ctx, network, addr)
	if err != nil {
		return nil, fmt.Errorf("gagal terhubung ke backend %s: %w", addr, err)
	}

	if t.useProxyProto {
		if remoteAddr, ok := ctx.Value("clientAddr").(string); ok {
			if err := writeProxyProtocolV1(conn, remoteAddr); err != nil {
				conn.Close()
				return nil, fmt.Errorf("gagal menulis header PROXY protocol: %w", err)
			}
		}
	}
	return conn, nil
}

func writeProxyProtocolV1(conn net.Conn, remoteAddr string) error {
	host, port, err := net.SplitHostPort(remoteAddr)
	if err != nil {
		return fmt.Errorf("alamat remote tidak valid: %w", err)
	}

	localHost, localPort, err := net.SplitHostPort(conn.LocalAddr().String())
	if err != nil {
		return fmt.Errorf("alamat lokal tidak valid: %w", err)
	}

	family := "TCP4"
	if ip := net.ParseIP(host); ip != nil && ip.To4() == nil {
		family = "TCP6"
	}

	header := fmt.Sprintf("PROXY %s %s %s %s %s\r\n", family, host, localHost, port, localPort)
	_, err = conn.Write([]byte(header))
	return err
}
