package handler

import (
	"fmt"

	"github.com/gofiber/fiber/v3"
	"github.com/xenvoid404/autoscript-tunneling/pkg/errs"
)

type RenewRequest struct {
	Expired int `json:"expired" form:"expired" validate:"required,min=1`
}

func (h *Handlers) handleRenew(protocol string) HandlerFunc {
	return func(c fiber.Ctx) (any, error) {
		req, err := BindAndValidate[RenewRequest](c)
		if err != nil {
			return nil, err
		}

		_ = req
		return nil, errs.NotImplemented(fmt.Sprintf("Renew %s belum diimplementasikan", protocol))
	}
}

// RenewSSH godoc
// @Summary   Renew Akun SSH
// @Tags      Renew Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/renew/ssh/{username} [patch]
func (h *Handlers) RenewSSH() fiber.Handler {
	return h.Wrap(h.handleRenew("ssh"))
}

// RenewVmess godoc
// @Summary   Renew Akun Vmess
// @Tags      Renew Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/renew/vmess/{username} [patch]
func (h *Handlers) RenewVmess() fiber.Handler {
	return h.Wrap(h.handleRenew("vmess"))
}

// RenewVless godoc
// @Summary   Renew Akun Vless
// @Tags      Renew Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/renew/vless/{username} [patch]
func (h *Handlers) RenewVless() fiber.Handler {
	return h.Wrap(h.handleRenew("vless"))
}

// RenewTrojan godoc
// @Summary   Renew Akun Trojan
// @Tags      Renew Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/renew/trojan/{username} [patch]
func (h *Handlers) RenewTrojan() fiber.Handler {
	return h.Wrap(h.handleRenew("trojan"))
}
