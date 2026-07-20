package db

import (
	"context"
	"database/sql"
	"fmt"
	"log/slog"

	_ "github.com/mattn/go-sqlite3"
)

func InitDB(ctx context.Context, dbPath string) (*sql.DB, error) {
	dsn := fmt.Sprintf("file:%s?_fk=1&_journal_mode=WAL&_synchronous=NORMAL&_temp_store=MEMORY", dbPath)
	conn, err := sql.Open("sqlite3", dsn)
	if err != nil {
		return nil, fmt.Errorf("gagal membuka database: %w", err)
	}

	conn.SetMaxOpenConns(1)
	conn.SetMaxIdleConns(1)

	if err := conn.PingContext(ctx); err != nil {
		return nil, fmt.Errorf("database tidak merespon: %w", err)
	}

	if err := createTables(ctx, conn); err != nil {
		return nil, err
	}

	slog.Info("Inisialisasi database SQLite berhasil", slog.String("path", dbPath))
	return conn, nil
}

func createTables(ctx context.Context, conn *sql.DB) error {
	query := `
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    protocol TEXT NOT NULL,
    username TEXT NOT NULL,
    password TEXT NOT NULL,
    limit_ip INTEGER DEFAULT 0 NOT NULL,
    used_ip INTEGER DEFAULT 0 NOT NULL,
    limit_quota INTEGER DEFAULT 0 NOT NULL,
    used_quota INTEGER DEFAULT 0 NOT NULL,
    status TEXT DEFAULT 'active' NOT NULL,
    expired_at DATETIME NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(protocol, username)
  );
  CREATE TRIGGER IF NOT EXISTS update_users_updated_at
  AFTER UPDATE ON users FOR EACH ROW
  BEGIN
    UPDATE users SET updated_at = CURRENT_TIMESTAMP WHERE id = OLD.id;
  END;
  `

	if _, err := conn.ExecContext(ctx, query); err != nil {
		return fmt.Errorf("gagal memuat tabel users: %w", err)
	}

	slog.Debug("Migrasi tabel SQLite berhasil")
	return nil
}
