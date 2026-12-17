package server

import (
	_ "embed"
	"net/http"
	"strings"

	"xixiangfeng.local/server/internal/model"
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

// handleAdminWeChat 读写微信登录配置：GET 返回当前配置，PUT/POST 保存并即时生效。
func (s *Server) handleAdminWeChat(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	switch r.Method {
	case http.MethodGet:
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "wechat": s.wechatConfig()})
	case http.MethodPut, http.MethodPost:
		var cfg model.WeChatConfig
		if err := decodeJSON(w, r, &cfg); err != nil {
			writeError(w, http.StatusBadRequest, "参数格式不正确")
			return
		}
		cfg.Android = trimApp(cfg.Android)
		cfg.IOS = trimApp(cfg.IOS)
		cfg.Web = trimApp(cfg.Web)
		if s.data != nil {
			if err := s.data.Update(func(state *store.State) error {
				state.WeChat = cfg
				return nil
			}); err != nil {
				writeError(w, http.StatusInternalServerError, "保存配置失败")
				return
			}
		}
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "wechat": cfg})
	default:
		w.Header().Set("Allow", http.MethodGet+", "+http.MethodPut)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
	}
}

func trimApp(app model.WeChatApp) model.WeChatApp {
	app.AppID = strings.TrimSpace(app.AppID)
	app.Secret = strings.TrimSpace(app.Secret)
	app.UniversalLink = strings.TrimSpace(app.UniversalLink)
	return app
}

func (s *Server) adminAuthorized(r *http.Request) bool {
	// 已登录的会话优先；同时保留 X-Admin-Token，便于脚本/运维直接调用。
	if _, ok := s.adminSessionUser(r); ok {
		return true
	}
	if s.adminToken == "" {
		return false
	}
	token := r.Header.Get("X-Admin-Token")
	if token == "" {
		token = r.URL.Query().Get("token")
	}
	return token == s.adminToken
}
