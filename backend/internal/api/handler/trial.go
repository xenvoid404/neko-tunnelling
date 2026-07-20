package handler

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"time"

	"github.com/gofiber/fiber/v3"
	"github.com/google/uuid"
	"github.com/xenvoid404/autoscript-tunneling/pkg/errs"
)

type TrialRequest struct {
	Expired int `json:"expired" form:"expired" validate:"required,min=1`
}

func (h *Handlers) handleTrial(protocol string) HandlerFunc {
	return func(c fiber.Ctx) (any, error) {
		validProtocols := map[string]bool{"ssh": true, "vmess": true, "vless": true, "trojan": true}
		if !validProtocols[protocol] {
			return nil, errs.ValidationFailed(map[string]string{"protocol": {"Protocol tidak valid"}})
		}

		req, err := BindAndValidate[TrialRequest](c)
		if err != nil {
			return nil, err
		}

		randBytes := make([]byte, 4)
		_, _ := rand.Read(randBytes)
		username := "trial-" + hex.EncodeToString(randBytes)

		var password string
		if protocol == "ssh" {
			passBytes := make([]byte, 4)
			_, _ := rand.Read(passBytes)
			password = hex.EncodeToString(passBytes)
		} else {
			password = uuid.New().String()
		}

		expiredAt := time.Now().Add(time.Duration() * time.Minute)

		return nil, errs.NotImplemented(fmt.Sprintf("Trial %s belum diimplementasikan", protocol))
	}
}

func addSSHUser(username, password string, expiredAt time.Time) error {

}

// TrialSSH godoc
// @Summary   Trial Akun SSH
// @Tags      Trial Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     expired formData int true "Durasi Trial (Menit)"
// @Router    /api/vps/trial/ssh [post]
func (h *Handlers) TrialSSH() fiber.Handler {
	return h.Wrap(h.handleTrial("ssh"))
}

// TrialVmess godoc
// @Summary   Trial Akun Vmess
// @Tags      Trial Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     expired formData int true "Durasi Trial (Menit)"
// @Router    /api/vps/trial/vmess [post]
func (h *Handlers) TrialVmess() fiber.Handler {
	return h.Wrap(h.handleTrial("vmess"))
}

// TrialVless godoc
// @Summary   Trial Akun Vless
// @Tags      Trial Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     expired formData int true "Durasi Trial (Menit)"
// @Router    /api/vps/trial/vless [post]
func (h *Handlers) TrialVless() fiber.Handler {
	return h.Wrap(h.handleTrial("vless"))
}

// TrialTrojan godoc
// @Summary   Trial Akun Trojan
// @Tags      Trial Akun
// @Accept    x-www-form-urlencoded
// @Produce   json
// @Param     expired formData int true "Durasi Trial (Menit)"
// @Router    /api/vps/trial/trojan [post]
func (h *Handlers) TrialTrojan() fiber.Handler {
	return h.Wrap(h.handleTrial("trojan"))
}
