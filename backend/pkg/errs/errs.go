package errs

import (
	"errors"
	"net/http"
)

type AppError struct {
	Status      int
	Message     string
	Err         error
	FieldErrors map[string][]string
}

func (e *AppError) Error() string {
	if e.Err != nil {
		return e.Message + ": " + e.Err.Error()
	}
	return e.Message
}

func (e *AppError) Unwrap() error {
	return e.Err
}

func BadRequest(message string, err error) *AppError {
	return &AppError{Status: http.StatusBadRequest, Message: message, Err: err}
}

func NotImplemented(message string) *AppError {
	return &AppError{Status: http.StatusNotImplemented, Message: message}
}

func Internal(err error) *AppError {
	return &AppError{Status: http.StatusInternalServerError, Message: "Kesalahan server internal", Err: err}
}

func ValidationFailed(fieldErrors map[string][]string) *AppError {
	return &AppError{Status: http.StatusUnprocessableEntity, Message: "Input tidak valid", FieldErrors: fieldErrors}
}

func As(err error) *AppError {
	var appErr *AppError
	if errors.As(err, &appErr) {
		return appErr
	}
	return Internal(err)
}
