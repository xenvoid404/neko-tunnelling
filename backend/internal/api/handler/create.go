package handler

import (
	"fmt"

	"github.com/gofiber/fiber/v3"
	"github.com/xenvoid404/autoscript-tunneling/pkg/errs"
)

type CreateRequest struct {
	Username   string `json:"username" form:"username" validate:"required,min=3,max=10,alphanum"`
	Password   string `json:"password" form:"password" validate:"omitempty,min=3,max=10,alphanum"`
	LimitIP    int    `json:"limitIp" form:"limitIp" validate:"gte=0"`
	LimitQuota int    `json:"limitQuota" form:"limitQuota" validate:"gte=0"`
	Expired    int    `json:"expired" form:"expired" validate:"required,min=1"`
}

func (h *Handlers) handleCreate(protocol string) HandlerFunc {
	return func(c fiber.Ctx) (any, error) {
		req, err := BindAndValidate[CreateRequest](c)
		if err != nil {
			return nil, err
		}

		_ = req
		return nil, errs.NotImplemented(fmt.Sprintf("Create %s belum diimplementasikan", protocol))
	}
}

// CreateSSH godoc
// @Summary   Create Akun SSH
// @Tags      Create Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username formData string true "Username akun"
// @Param     password formData string false "Password akun"
// @Param     limitIp formData int false "Limit ip"
// @Param     limitQuota formData int false "Limit quota (bandwidth)"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/create/ssh [post]
func (h *Handlers) CreateSSH() fiber.Handler {
	return h.Wrap(h.handleCreate("ssh"))
}

// CreateVmess godoc
// @Summary   Create Akun Vmess
// @Tags      Create Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username formData string true "Username akun"
// @Param     password formData string false "Password akun (custom uuid)"
// @Param     limitIp formData int false "Limit ip"
// @Param     limitQuota formData int false "Limit quota (bandwidth)"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/create/vmess [post]
func (h *Handlers) CreateVmess() fiber.Handler {
	return h.Wrap(h.handleCreate("vmess"))
}

// CreateVless godoc
// @Summary   Create Akun Vless
// @Tags      Create Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username formData string true "Username akun"
// @Param     password formData string false "Password akun (custom uuid)"
// @Param     limitIp formData int false "Limit ip"
// @Param     limitQuota formData int false "Limit quota (bandwidth)"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/create/vless [post]
func (h *Handlers) CreateVless() fiber.Handler {
	return h.Wrap(h.handleCreate("vless"))
}

// CreateTrojan godoc
// @Summary   Create Akun Trojan
// @Tags      Create Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username formData string true "Username akun"
// @Param     password formData string false "Password akun (custom uuid)"
// @Param     limitIp formData int false "Limit ip"
// @Param     limitQuota formData int false "Limit quota (bandwidth)"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/create/trojan [post]
func (h *Handlers) CreateTrojan() fiber.Handler {
	return h.Wrap(h.handleCreate("trojan"))
}
