package main

import (
	"context"
	"database/sql"
	"log/slog"
	"os"
	"os/signal"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/gofiber/contrib/v3/swaggo"
	"github.com/gofiber/fiber/v3"
	"github.com/xenvoid404/autoscript-tunneling/docs"
	"github.com/xenvoid404/autoscript-tunneling/internal/api/handler"
	"github.com/xenvoid404/autoscript-tunneling/internal/mux"
	"github.com/xenvoid404/autoscript-tunneling/pkg/bash"
	"github.com/xenvoid404/autoscript-tunneling/pkg/config"
	"github.com/xenvoid404/autoscript-tunneling/pkg/db"
)

var log = logger.Named("main")

const (
	dbPath             = "/etc/nekotun/sqlite.db"
	dbInitTimeout      = 10 * time.Second
	domainFilePath     = "/root/.mydomain"
	ipFilePath         = "/root/.myip"
	defaultSwaggerHost = "localhost:3000"
	apiShutdownTimeout = 5 * time.Second
)

// @Version     1.0
// @BasePath    /
// @Title       Neko Tunneling API
// @Description Selamat datang di dokumentasi Neko Tunneling API
func main() {
	cfg := config.GetConfig()

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	database, err := initDatabase(ctx)
	if err != nil {
		slog.Error("Gagal inisialisasi database, aplikasi berhenti", slog.Any("error", err))
		os.Exit(1)
	}
	defer closeDatabase(database)

	docs.SwaggerInfo.Host = resolveSwaggerHost()

	var wg sync.WaitGroup
	wg.Add(2)
	go runMuxService(ctx, &wg, stop, cfg)
	go runAPIService(ctx, &wg, stop, cfg)

	wg.Wait()
	slog.Info("Aplikasi Neko Tunneling berhenti secara total.")
}

type dbCloser interface {
	Close() error
}

func initDatabase(ctx context.Context) (dbCloser, error) {
	dbCtx, cancel := context.WithTimeout(ctx, dbInitTimeout)
	defer cancel()
	return db.InitDB(dbCtx, dbPath)
}

func closeDatabase(database dbCloser) {
	slog.Info("Menutup koneksi database...")
	if err := database.Close(); err != nil {
		slog.Error("Gagal menutup database", slog.Any("error", err))
	}
}

func resolveSwaggerHost() string {
	if domain, err := bash.ReadFile(domainFilePath); err == nil && domain != "" {
		slog.Info("Swagger host dikonfigurasi menggunakan domain", slog.String("domain", domain))
		return domain
	}
	if ip, err := bash.ReadFile(ipFilePath); err == nil && ip != "" {
		slog.Info("Swagger host dikonfigurasi menggunakan IP", slog.String("ip", ip))
		return ip
	}
	slog.Warn("File domain/IP tidak ditemukan, menggunakan fallback localhost",
		slog.String("fallback", defaultSwaggerHost))
	return defaultSwaggerHost
}

func runMuxService(ctx context.Context, wg *sync.WaitGroup, stop context.CancelFunc, cfg *config.Config) {
	defer wg.Done()

	log.Info("Memulai service Mux...")

	muxServer, err := mux.NewServer(cfg)
	if err != nil {
		log.Error("Gagal menginisialisasi Mux", slog.Any("error", err))
		stop()
		return
	}

	go func() {
		if err := muxServer.Start(ctx); err != nil {
			log.Error("Mux berhenti karena kesalahan fatal", slog.Any("error", err))
			stop()
		}
	}()

	<-ctx.Done()
	log.Info("Menerima sinyal shutdown, mematikan Mux...")
}

func runAPIService(ctx context.Context, wg *sync.WaitGroup, stop context.CancelFunc, cfg *config.Config) {
	defer wg.Done()

	log.Info("Memulai service Fiber API...")

	app := fiber.New(fiber.Config{AppName: "Neko Tunneling API"})
	registerRoutes(app, database)

	go func() {
		if err := app.Listen(cfg.API.ListenAddr); err != nil {
			log.Error("Fiber API berhenti karena error", slog.Any("error", err))
			stop()
		}
	}()

	<-ctx.Done()
	log.Info("Menerima sinyal shutdown, mematikan Fiber API...")
	if err := app.ShutdownWithTimeout(apiShutdownTimeout); err != nil {
		log.Error("Gagal mematikan Fiber API dengan bersih", slog.Any("error", err))
	}
}

func registerRoutes(app *fiber.App, database *sql.DB) {
	app.Get("/vps/docs/*", swaggo.HandlerDefault)

	h := handler.New(database)

	api := app.Group("/api/vps")
	api.Post("/trial/ssh", h.TrialSSH())
	api.Post("/trial/vmess", h.TrialVmess())
	api.Post("/trial/vless", h.TrialVless())
	api.Post("/trial/trojan", h.TrialTrojan())
	api.Post("/create/ssh", h.CreateSSH())
	api.Post("/create/vmess", h.CreateVmess())
	api.Post("/create/vless", h.CreateVless())
	api.Post("/create/trojan", h.CreateTrojan())
	api.Patch("/renew/ssh/:username", h.RenewSSH())
	api.Patch("/renew/vmess/:username", h.RenewVmess())
	api.Patch("/renew/vless/:username", h.RenewVless())
	api.Patch("/renew/trojan/:username", h.RenewTrojan())
	api.Delete("/delete/ssh/:username", h.DeleteSSH())
	api.Delete("/delete/vmess/:username", h.DeleteVmess())
	api.Delete("/delete/vless/:username", h.DeleteVless())
	api.Delete("/delete/trojan/:username", h.DeleteTrojan())
}
