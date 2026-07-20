package config

import "time"

type BackendRoute struct {
	PathPrefix    string
	Target        string
	UseProxyProto bool
	IsGRPC        bool
}

type MuxConfig struct {
	HTTPAddrs       []string
	HTTPSAddrs      []string
	CertFile        string
	KeyFile         string
	ReadTimeout     time.Duration
	DialTimeout     time.Duration
	DropbearTarget  string
	APIPathPrefixes []string
	Routes          []BackendRoute
}

type APIConfig struct {
	ListenAddr string
}

type Config struct {
	Mux MuxConfig
	API APIConfig
}

func GetConfig() *Config {
	return &Config{
		Mux: MuxConfig{
			HTTPAddrs:       []string{":80", ":8080"},
			HTTPSAddrs:      []string{":443", ":8443"},
			CertFile:        "/etc/nekotun/certs/fullchain.cer",
			KeyFile:         "/etc/nekotun/certs/private.key",
			ReadTimeout:     5 * time.Second,
			DialTimeout:     3 * time.Second,
			DropbearTarget:  "127.0.0.1:90",
			APIPathPrefixes: []string{"/api", "/vps/docs"},
			Routes: []BackendRoute{
				{PathPrefix: "/vmess-ws", Target: "127.0.0.1:1054", UseProxyProto: true},
				{PathPrefix: "/vmess-grpc", Target: "127.0.0.1:1055", UseProxyProto: true, IsGRPC: true},
				{PathPrefix: "/vmess-up", Target: "127.0.0.1:1056", UseProxyProto: true},
				{PathPrefix: "/vless-ws", Target: "127.0.0.1:1057", UseProxyProto: true},
				{PathPrefix: "/vless-grpc", Target: "127.0.0.1:1058", UseProxyProto: true, IsGRPC: true},
				{PathPrefix: "/vless-up", Target: "127.0.0.1:1059", UseProxyProto: true},
				{PathPrefix: "/trojan-ws", Target: "127.0.0.1:1060", UseProxyProto: true},
				{PathPrefix: "/trojan-grpc", Target: "127.0.0.1:1061", UseProxyProto: true, IsGRPC: true},
				{PathPrefix: "/trojan-up", Target: "127.0.0.1:1062", UseProxyProto: true},
			},
		},
		API: APIConfig{
			ListenAddr: "127.0.0.1:3000",
		},
	}
}
