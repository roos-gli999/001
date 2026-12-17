package server

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/hex"
	"log"
	"net/http"
	"net/url"
	"os"
	"strconv"
	"strings"
	"time"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/store"
)

const (
	adminCookieName  = "xxf_admin"
	adminSessionTTL  = 12 * time.Hour
	adminMinPassword = 6
)

func envDefault(key, fallback string) string {
	if value := strings.TrimSpace(os.Getenv(key)); value != "" {
		return value
	}
	return fallback
}

func newSalt() string {
	buf := make([]byte, 16)
	if _, err := rand.Read(buf); err != nil {
		return strconv.FormatInt(time.Now().UnixNano(), 16)
	}
	return hex.EncodeToString(buf)
}

func hashPassword(salt, password string) string {
	sum := sha256.Sum256([]byte(salt + "\x00" + password))
	return hex.EncodeToString(sum[:])
}

func signSession(secret, payload string) string {
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(payload))
	return hex.EncodeToString(mac.Sum(nil))
}

// ensureAdminAccount 在首次启动时写入默认管理员账号（账号密码可用 XXF_ADMIN_USER / XXF_ADMIN_PASSWORD 覆盖）。
func (s *Server) ensureAdminAccount() {
	if s.data == nil {
		return
	}
	var exists bool
	s.data.View(func(state *store.State) {
		exists = state.Admin.Username != "" && state.Admin.Hash != ""
	})
	if exists {
		return
	}
	username := envDefault("XXF_ADMIN_USER", "admin")
	password := envDefault("XXF_ADMIN_PASSWORD", "xxf123456")
	account := model.AdminAccount{Username: username, Salt: newSalt()}
	account.Hash = hashPassword(account.Salt, password)
	if err := s.data.Update(func(state *store.State) error {
		state.Admin = account
		return nil
	}); err != nil {
		log.Printf("写入默认管理员账号失败: %v", err)
		return
	}
	log.Printf("管理后台已创建默认账号 %s / %s，请登录后立即修改密码", username, password)
}

func (s *Server) adminAccount() model.AdminAccount {
	var account model.AdminAccount
	if s.data != nil {
		s.data.View(func(state *store.State) { account = state.Admin })
	}
	return account
}

// issueAdminSession 下发签名会话 Cookie：用户名|过期时间|HMAC 签名。
func (s *Server) issueAdminSession(w http.ResponseWriter, account model.AdminAccount) {
	expire := time.Now().Add(adminSessionTTL).Unix()
	payload := account.Username + "|" + strconv.FormatInt(expire, 10)
	value := url.QueryEscape(payload + "|" + signSession(account.Salt, payload))
	http.SetCookie(w, &http.Cookie{
		Name:     adminCookieName,
		Value:    value,
		Path:     "/",
		HttpOnly: true,
		SameSite: http.SameSiteLaxMode,
		MaxAge:   int(adminSessionTTL.Seconds()),
	})
}

func (s *Server) clearAdminSession(w http.ResponseWriter) {
	http.SetCookie(w, &http.Cookie{
		Name:     adminCookieName,
		Value:    "",
		Path:     "/",
		HttpOnly: true,
		SameSite: http.SameSiteLaxMode,
		MaxAge:   -1,
	})
}

// adminSessionUser 校验会话 Cookie，返回登录用户名。
func (s *Server) adminSessionUser(r *http.Request) (string, bool) {
	cookie, err := r.Cookie(adminCookieName)
	if err != nil || s.data == nil {
		return "", false
	}
	raw, err := url.QueryUnescape(cookie.Value)
	if err != nil {
		return "", false
	}
	parts := strings.Split(raw, "|")
	if len(parts) != 3 {
		return "", false
	}
	account := s.adminAccount()
	if account.Salt == "" {
		return "", false
	}
	payload := parts[0] + "|" + parts[1]
	if subtle.ConstantTimeCompare([]byte(signSession(account.Salt, payload)), []byte(parts[2])) != 1 {
		return "", false
	}
	expire, err := strconv.ParseInt(parts[1], 10, 64)
	if err != nil || time.Now().Unix() > expire {
		return "", false
	}
	if parts[0] != account.Username {
		return "", false
	}
	return parts[0], true
}

func (s *Server) handleAdminLogin(w http.ResponseWriter, r *http.Request) {
	var body struct {
		Username string `json:"username"`
		Password string `json:"password"`
	}
	if err := decodeJSON(w, r, &body); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	account := s.adminAccount()
	if account.Hash == "" {
		writeError(w, http.StatusUnauthorized, "账号或密码错误")
		return
	}
	got := hashPassword(account.Salt, body.Password)
	nameOK := subtle.ConstantTimeCompare([]byte(strings.TrimSpace(body.Username)), []byte(account.Username)) == 1
	passOK := subtle.ConstantTimeCompare([]byte(got), []byte(account.Hash)) == 1
	if !nameOK || !passOK {
		writeError(w, http.StatusUnauthorized, "账号或密码错误")
		return
	}
	s.issueAdminSession(w, account)
	writeJSON(w, http.StatusOK, map[string]any{"code": 0, "username": account.Username})
}

func (s *Server) handleAdminLogout(w http.ResponseWriter, _ *http.Request) {
	s.clearAdminSession(w)
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}

func (s *Server) handleAdminSession(w http.ResponseWriter, r *http.Request) {
	username, ok := s.adminSessionUser(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "未登录")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0, "username": username})
}

func (s *Server) handleAdminPassword(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "未登录")
		return
	}
	if s.data == nil {
		writeError(w, http.StatusInternalServerError, "存储不可用")
		return
	}
	var body struct {
		OldPassword string `json:"oldPassword"`
		NewPassword string `json:"newPassword"`
	}
	if err := decodeJSON(w, r, &body); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	account := s.adminAccount()
	if subtle.ConstantTimeCompare([]byte(hashPassword(account.Salt, body.OldPassword)), []byte(account.Hash)) != 1 {
		writeError(w, http.StatusUnauthorized, "原密码不正确")
		return
	}
	if len([]rune(body.NewPassword)) < adminMinPassword {
		writeError(w, http.StatusBadRequest, "新密码至少 6 位")
		return
	}
	next := model.AdminAccount{Username: account.Username, Salt: newSalt()}
	next.Hash = hashPassword(next.Salt, body.NewPassword)
	if err := s.data.Update(func(state *store.State) error {
		state.Admin = next
		return nil
	}); err != nil {
		writeError(w, http.StatusInternalServerError, "保存密码失败")
		return
	}
	s.issueAdminSession(w, next)
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}
