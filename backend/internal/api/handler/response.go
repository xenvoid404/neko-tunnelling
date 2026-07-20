package handler

import (
	"github.com/gofiber/fiber/v3"
	"github.com/xenvoid404/autoscript-tunneling/pkg/errs"
)

type envelope struct {
	Success bool                `json:"success"`
	Message string              `json:"message,omitempty"`
	Data    any                 `json:"data,omitempty"`
	Errors  map[string][]string `json:"errors,omitempty"`
}

func writeSuccess(c fiber.Ctx, message string, data any) error {
	return c.Status(fiber.StatusOK).JSON(envelope{
		Success: true,
		Message: message,
		Data:    data,
	})
}

func writeError(c fiber.Ctx, appErr *errs.AppError) error {
	return c.Status(appErr.Status).JSON(envelope{
		Success: false,
		Message: appErr.Message,
		Errors:  appErr.FieldErrors,
	})
}
