package server

import (
	_ "embed"
	"net/http"

	"xixiangfeng.local/server/internal/rules"
	"xixiangfeng.local/server/internal/store"
)

//go:embed admin.html
var adminPage []byte

// handleAdminPage 下发管理后台页面（单文件，内含读取/保存玩法参数的逻辑）。
func (s *Server) handleAdminPage(w http.ResponseWriter, _ *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	_, _ = w.Write(adminPage)
}

// handleAdminRules 读写玩法参数：GET 返回当前配置，PUT/POST 保存并即时生效。
func (s *Server) handleAdminRules(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	switch r.Method {
	case http.MethodGet:
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "rules": s.rooms.CurrentRules()})
	case http.MethodPut, http.MethodPost:
		var cfg rules.Config
		if err := decodeJSON(w, r, &cfg); err != nil {
			writeError(w, http.StatusBadRequest, "参数格式不正确")
			return
		}
		applied := s.rooms.ApplyRules(cfg)
		if s.data != nil {
			if err := s.data.Update(func(state *store.State) error {
				state.Rules = applied
				return nil
			}); err != nil {
				writeError(w, http.StatusInternalServerError, "保存配置失败")
				return
			}
		}
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "rules": applied})
	default:
		w.Header().Set("Allow", http.MethodGet+", "+http.MethodPut)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
	}
}

func (s *Server) adminAuthorized(r *http.Request) bool {
	if s.adminToken == "" {
		return false
	}
	token := r.Header.Get("X-Admin-Token")
	if token == "" {
		token = r.URL.Query().Get("token")
	}
	return token == s.adminToken
}
