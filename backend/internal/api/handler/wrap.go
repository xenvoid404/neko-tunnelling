package handler

import (
	"database/sql"
	"log/slog"

	"github.com/gofiber/fiber/v3"
	"github.com/xenvoid404/autoscript-tunneling/pkg/errs"
)

type Handlers struct {
	logger *slog.Logger
	db     *sql.DB
}

func New(logger *slog.Logger, db *sql.DB) *Handlers {
	return &Handlers{logger: logger, db: db}
}

type HandlerFunc func(c fiber.Ctx) (any, error)

func (h *Handlers) Wrap(fn HandlerFunc) fiber.Handler {
	return func(c fiber.Ctx) error {
		data, err := fn(c)
		if err != nil {
			appErr := errs.As(err)
			if appErr.Status == 500 {
				h.logger.Error("Request gagal diproses",
					slog.String("method", c.Method()),
					slog.String("path", c.Path()),
					slog.Any("error", appErr.Unwrap()))
			}
			return writeError(c, appErr)
		}
		return writeSuccess(c, "ok", data)
	}
}
