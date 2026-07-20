package handler

import (
	"fmt"

	"github.com/gofiber/fiber/v3"
	"github.com/xenvoid404/autoscript-tunneling/pkg/errs"
)

func (h *Handlers) handleDelete(protocol string) HandlerFunc {
	return func(c fiber.Ctx) (any, error) {
		return nil, errs.NotImplemented(fmt.Sprintf("Delete %s belum diimplementasikan", protocol))
	}
}

// DeleteSSH godoc
// @Summary   Delete Akun SSH
// @Tags      Delete Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Router    /api/vps/delete/ssh/{username} [delete]
func (h *Handlers) DeleteSSH() fiber.Handler {
	return h.Wrap(h.handleDelete("ssh"))
}

// DeleteVmess godoc
// @Summary   Delete Akun Vmess
// @Tags      Delete Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Router    /api/vps/delete/vmess/{username} [delete]
func (h *Handlers) DeleteVmess() fiber.Handler {
	return h.Wrap(h.handleDelete("vmess"))
}

// DeleteVless godoc
// @Summary   Delete Akun Vless
// @Tags      Delete Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     expired formData int true "Masa aktif (hari)"
// @Router    /api/vps/delete/vless/{username} [delete]
func (h *Handlers) DeleteVless() fiber.Handler {
	return h.Wrap(h.handleDelete("vless"))
}

// DeleteTrojan godoc
// @Summary   Delete Akun Trojan
// @Tags      Delete Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     username path string true "Username akun"
// @Router    /api/vps/delete/trojan/{username} [delete]
func (h *Handlers) DeleteTrojan() fiber.Handler {
	return h.Wrap(h.handleDelete("trojan"))
}
