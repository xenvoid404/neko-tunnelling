package main

import (
	"context"
	"log/slog"
	"os"
	"os/signal"
	"sync"
	"syscall"
	"time"

	"github.com/xenvoid404/neko-tunneling/database"
	"github.com/xenvoid404/neko-tunneling/docs"
	"github.com/xenvoid404/neko-tunneling/lib/logger"
	"github.com/xenvoid404/neko-tunneling/lib/sysutil"
	"github.com/xenvoid404/neko-tunneling/mux"
)

var log = logger.Named("main")

// @title       Neko Tunneling API
// @version     1.0
// @description Selamat datang di dokumentasi Neko Tunneling API
// @BasePath    /
func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	dbCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	if err := database.Connect(dbCtx); err != nil {
		log.Error("Gagal inisialisasi database, aplikasi berhenti", slog.Any("error", err))
		os.Exit(1)
	}
	defer func() {
		log.Info("Menutup koneksi database...")
		if err := database.DB.Close(); err != nil {
			log.Error("Gagal menutup database", slog.Any("error", err))
		}
	}()

	docs.SwaggerInfo.Host = resolveSwaggerHost()

	var wg sync.WaitGroup
	wg.Add(1)
	go runMuxService(ctx, &wg, stop)

	wg.Wait()
	log.Info("Aplikasi Neko Tunneling berhenti secara total")
}

func resolveSwaggerHost() string {
	if domain := sysutil.ReadFile("/root/.mydomain"); domain != "" {
		log.Info("Swagger host dikonfigurasi menggunakan domain", slog.String("domain", domain))
		return domain
	}
	if ip := sysutil.ReadFile("/root/.myip"); ip != "" {
		log.Info("Swagger host dikonfigurasi menggunakan IP", slog.String("ip", ip))
		return ip
	}

	const fallback = "127.0.0.1:3000"
	log.Warn("File domain/IP tidak ditemukan, menggunakan fallback", slog.String("fallback", fallback))
	return fallback
}

func runMuxService(ctx context.Context, wg *sync.WaitGroup, stop context.CancelFunc) {
	defer wg.Done()
	log.Info("Memulai service Mux...")

	muxServer, err := mux.NewServer()
	if err != nil {
		log.Error("Gagal menginisiasi service Mux", slog.Any("error", err))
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
