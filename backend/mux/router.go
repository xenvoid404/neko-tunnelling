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

	"golang.org/x/net/http2"
)

type route struct {
	prefix string
	proxy  *httputil.ReverseProxy
}

type Router struct {
	routes []route
}

func NewRouter() *Router {
	r := &Router{}

	r.routes = append(r.routes, route{
		prefix: "/vmess-ws",
		proxy:  r.newReverseProxy("127.0.0.1:1054", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/vless-ws",
		proxy:  r.newReverseProxy("127.0.0.1:1057", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/trojan-ws",
		proxy:  r.newReverseProxy("127.0.0.1:1060", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/vmess-up",
		proxy:  r.newReverseProxy("127.0.0.1:1056", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/vless-up",
		proxy:  r.newReverseProxy("127.0.0.1:1059", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/trojan-up",
		proxy:  r.newReverseProxy("127.0.0.1:1062", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/vmess-grpc",
		proxy:  r.newReverseProxy("127.0.0.1:1055", true),
	})

	r.routes = append(r.routes, route{
		prefix: "/vless-grpc",
		proxy:  r.newReverseProxy("127.0.0.1:1058", true),
	})

	r.routes = append(r.routes, route{
		prefix: "/trojan-grpc",
		proxy:  r.newReverseProxy("127.0.0.1:1061", true),
	})

	r.routes = append(r.routes, route{
		prefix: "/vps/docs",
		proxy:  r.newReverseProxy("127.0.0.1:3000", false),
	})

	r.routes = append(r.routes, route{
		prefix: "/api/vps",
		proxy:  r.newReverseProxy("127.0.0.1:3000", false),
	})

	return r
}

func (r *Router) handleHTTP(w http.ResponseWriter, req *http.Request) {
	target, ok := r.resolve(req.URL.Path)
	if !ok {
		r.handleWS(w, req)
		return
	}

	applyForwardingHeaders(req)
	target.proxy.ServeHTTP(w, req)
}

func (r *Router) resolve(path string) (route, bool) {
	for _, rt := range r.routes {
		if strings.HasPrefix(path, rt.prefix) {
			return rt, true
		}
	}

	return route{}, false
}

func (r *Router) handleWS(w http.ResponseWriter, req *http.Request) {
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
		log.Error("Gagal hijack koneksi", slog.Any("error", err))
		return
	}
	defer clientConn.Close()

	backendConn, err := net.DialTimeout("tcp", "127.0.0.1:90", 3*time.Second)
	if err != nil {
		log.Error("Gagal terhubung ke Dropbear", slog.Any("error", err))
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

func (r *Router) newReverseProxy(target string, isGRPC bool) *httputil.ReverseProxy {
	proxy := httputil.NewSingleHostReverseProxy(&url.URL{Scheme: "http", Host: target})
	proxy.FlushInterval = -1
	proxy.Transport = &backendTransport{isGRPC: isGRPC}
	proxy.ErrorHandler = func(w http.ResponseWriter, req *http.Request, err error) {
		log.Error("Gagal meneruskan request ke backend",
			slog.String("target", target),
			slog.String("path", req.URL.Path),
			slog.Any("error", err))
		w.WriteHeader(http.StatusBadGateway)
	}
	return proxy
}

func applyForwardingHeaders(req *http.Request) {
	if req.TLS != nil {
		req.Header.Set("X-Forwarded-Proto", "https")
	} else {
		req.Header.Set("X-Forwarded-Proto", "http")
	}

	if ip, _, err := net.SplitHostPort(req.RemoteAddr); err == nil {
		req.Header.Set("X-Real-IP", ip)
	}
}

type backendTransport struct {
	isGRPC bool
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

	transport := &http.Transport{
		DialContext: t.dialBackend,
	}
	return transport.RoundTrip(req)
}

func (t *backendTransport) dialBackend(ctx context.Context, network, addr string) (net.Conn, error) {
	dialer := &net.Dialer{
		Timeout: 3 * time.Second,
	}
	conn, err := dialer.DialContext(ctx, network, addr)
	if err != nil {
		return nil, fmt.Errorf("gagal terhubung ke backend %s: %w", addr, err)
	}

	return conn, nil
}
