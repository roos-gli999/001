package server

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"os"
	"strings"

	"xixiangfeng.local/server/internal/auth"
	"xixiangfeng.local/server/internal/club"
	"xixiangfeng.local/server/internal/game"
	"xixiangfeng.local/server/internal/gaming"
	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/notice"
	"xixiangfeng.local/server/internal/record"
	"xixiangfeng.local/server/internal/rules"
	"xixiangfeng.local/server/internal/store"
	"xixiangfeng.local/server/internal/user"
	"xixiangfeng.local/server/internal/wechat"
)

type Server struct {
	auth       *auth.Manager
	users      *user.Service
	notices    *notice.Service
	clubs      *club.Service
	games      *game.Service
	records    *record.Service
	data       *store.Store
	adminToken string
	hub        *wsHub
	rooms      *gaming.Service
}

func New(
	tokens *auth.Manager,
	users *user.Service,
	notices *notice.Service,
	clubs *club.Service,
	games *game.Service,
	records *record.Service,
	data *store.Store,
	adminToken string,
) *Server {
	hub := newWSHub()
	rooms := gaming.NewService(hub)
	cfg := rules.Defaults()
	if data != nil {
		data.View(func(state *store.State) { cfg = state.Rules })
	}
	rooms.ApplyRules(cfg)
	// 俱乐部牌桌管理：牌局层按房号取牌桌参数，结算时把抽水记回俱乐部。
	rooms.SetTableSpecResolver(func(clubID int64, roomID string) (gaming.TableSpec, bool) {
		if clubs == nil {
			return gaming.TableSpec{}, false
		}
		table, ok := clubs.TableOfRoom(clubID, roomID)
		if !ok {
			return gaming.TableSpec{}, false
		}
		return gaming.TableSpec{
			GameCode:  table.GameCode,
			MaxPlayer: table.MaxPlayer,
			Rule:      table.Rule,
			Rate:      table.Rate,
		}, true
	})
	rooms.SetRakeSink(func(clubID int64, amount int) {
		if clubs != nil {
			clubs.AddRake(clubID, amount)
			// 同时记一条抽水流水，1159 抽水记录直接从流水里取。
			clubs.ReportRake(clubID, 0, "", int64(amount))
		}
	})
	// 战绩落库：每局结束时把各座位输赢写进俱乐部战绩与个人战绩（1123/1124/1154/1301）。
	rooms.SetRecordSink(func(clubID int64, rec model.Record) {
		if clubs != nil {
			clubs.RecordRound(clubID, rec)
		}
	})
	s := &Server{
		auth:       tokens,
		users:      users,
		notices:    notices,
		clubs:      clubs,
		games:      games,
		records:    records,
		data:       data,
		adminToken: adminToken,
		hub:        hub,
		rooms:      rooms,
	}
	s.ensureAdminAccount()
	return s
}

func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/api/register", allowMethod(http.MethodPost, s.handleRegister))
	mux.HandleFunc("/api/login", allowMethod(http.MethodPost, s.handleLogin))
	mux.HandleFunc("/api/wechat/login", allowMethod(http.MethodPost, s.handleWeChatLogin))
	mux.HandleFunc("/api/wechat/config", allowMethod(http.MethodGet, s.handleWeChatConfig))
	mux.HandleFunc("/api/auth/refresh", allowMethod(http.MethodPost, s.handleRefresh))
	mux.HandleFunc("/api/notice", allowMethod(http.MethodGet, s.handleNotice))
	mux.HandleFunc("/healthz", allowMethod(http.MethodGet, s.handleHealth))
	mux.HandleFunc("/admin", s.handleAdminPage)
	mux.HandleFunc("/api/admin/login", allowMethod(http.MethodPost, s.handleAdminLogin))
	mux.HandleFunc("/api/admin/logout", allowMethod(http.MethodPost, s.handleAdminLogout))
	mux.HandleFunc("/api/admin/session", allowMethod(http.MethodGet, s.handleAdminSession))
	mux.HandleFunc("/api/admin/password", allowMethod(http.MethodPost, s.handleAdminPassword))
	mux.HandleFunc("/api/admin/rules", s.handleAdminRules)
	mux.HandleFunc("/api/admin/wechat", s.handleAdminWeChat)
	mux.HandleFunc("/api/admin/clubs", s.handleAdminClubs)
	mux.HandleFunc("/api/admin/clubs/detail", s.handleAdminClubDetail)
	mux.HandleFunc("/api/admin/clubs/member", s.handleAdminClubMember)
	mux.HandleFunc("/api/admin/clubs/table", s.handleAdminClubTable)
	mux.HandleFunc("/api/admin/clubs/purge", s.handleAdminClubPurge)
	mux.HandleFunc("/api/admin/users", s.handleAdminUsers)
	mux.HandleFunc("/api/admin/records", s.handleAdminRecords)
	mux.HandleFunc("/api/admin/notice", s.handleAdminNotice)
	mux.HandleFunc("/ws", s.handleWebSocket)
	return mux
}

type registerInput struct {
	Username   string `json:"username"`
	PlayerName string `json:"playerName"`
	Account    string `json:"account"`
	Password   string `json:"password"`
	Nickname   string `json:"nickname"`
	NickName   string `json:"nickName"`
	Head       string `json:"head"`
	Avatar     string `json:"avatar"`
	Sex        int    `json:"sex"`
}

type loginInput struct {
	Username   string `json:"username"`
	PlayerName string `json:"playerName"`
	Account    string `json:"account"`
	Password   string `json:"password"`
}

type wechatInput struct {
	Code     string `json:"code"`
	Nickname string `json:"nickname"`
	NickName string `json:"nickName"`
	Head     string `json:"head"`
	Avatar   string `json:"avatar"`
	Sex      int    `json:"sex"`
	OS       string `json:"os"`
	Platform string `json:"platform"`
}

type refreshInput struct {
	RefreshToken      string `json:"refresh_token"`
	RefreshTokenCamel string `json:"refreshToken"`
}

type tokenResponse struct {
	Code                  int              `json:"code"`
	APIToken              string           `json:"api_token"`
	AccessToken           string           `json:"access_token"`
	AccessTokenCamel      string           `json:"accessToken"`
	ExpiresIn             int64            `json:"expires_in"`
	TokenExpiresIn        int64            `json:"tokenExpiresIn"`
	RefreshToken          string           `json:"refresh_token"`
	RefreshTokenCamel     string           `json:"refreshToken"`
	RefreshTokenExpiresIn int64            `json:"refreshTokenExpiresIn"`
	RefreshExpiresAt      int64            `json:"refreshExpiresAt"`
	UserID                int64            `json:"userId"`
	NickName              string           `json:"nickName"`
	Head                  string           `json:"head"`
	Sex                   int              `json:"sex"`
	User                  model.PublicUser `json:"user"`
}

func (s *Server) handleRegister(w http.ResponseWriter, r *http.Request) {
	var input registerInput
	if isJSON(r) {
		if err := decodeJSON(w, r, &input); err != nil {
			writeError(w, http.StatusBadRequest, "invalid JSON request")
			return
		}
	} else {
		if err := parseForm(r); err != nil {
			writeError(w, http.StatusBadRequest, "invalid form request")
			return
		}
		input = registerInput{
			Username:   r.FormValue("username"),
			PlayerName: r.FormValue("playerName"),
			Account:    r.FormValue("account"),
			Password:   r.FormValue("password"),
			Nickname:   r.FormValue("nickname"),
			NickName:   r.FormValue("nickName"),
			Head:       r.FormValue("head"),
			Avatar:     r.FormValue("avatar"),
			Sex:        formInt(r, "sex"),
		}
	}
	username := firstNonEmpty(input.Username, input.PlayerName, input.Account)
	nickname := firstNonEmpty(input.NickName, input.Nickname)
	head := firstNonEmpty(input.Head, input.Avatar)
	account, err := s.users.Register(username, input.Password, nickname, head, input.Sex)
	if err != nil {
		writeUserError(w, err)
		return
	}
	s.writeTokens(w, r, http.StatusCreated, account)
}

func (s *Server) handleLogin(w http.ResponseWriter, r *http.Request) {
	var input loginInput
	if isJSON(r) {
		if err := decodeJSON(w, r, &input); err != nil {
			writeError(w, http.StatusBadRequest, "invalid JSON request")
			return
		}
	} else {
		if err := parseForm(r); err != nil {
			writeError(w, http.StatusBadRequest, "invalid form request")
			return
		}
		input.Username = r.FormValue("username")
		input.PlayerName = r.FormValue("playerName")
		input.Account = r.FormValue("account")
		input.Password = r.FormValue("password")
	}
	username := firstNonEmpty(input.Username, input.PlayerName, input.Account)
	account, err := s.users.Login(username, input.Password)
	if err != nil {
		writeUserError(w, err)
		return
	}
	s.writeTokens(w, r, http.StatusOK, account)
}

func (s *Server) handleWeChatLogin(w http.ResponseWriter, r *http.Request) {
	var input wechatInput
	if isJSON(r) {
		if err := decodeJSON(w, r, &input); err != nil {
			writeError(w, http.StatusBadRequest, "invalid JSON request")
			return
		}
	} else {
		if err := parseForm(r); err != nil {
			writeError(w, http.StatusBadRequest, "invalid form request")
			return
		}
		input.Code = r.FormValue("code")
		input.Nickname = r.FormValue("nickname")
		input.NickName = r.FormValue("nickName")
		input.Head = r.FormValue("head")
		input.Avatar = r.FormValue("avatar")
		input.Sex = formInt(r, "sex")
		input.OS = r.FormValue("os")
		input.Platform = r.FormValue("platform")
	}

	cfg := s.wechatConfig()
	app := cfg.AppFor(firstNonEmpty(input.Platform, input.OS))
	// "local-" 开头的 code 是内网联调用的模拟微信登录，会落到所有人共用的测试账号上。
	// 线上必须拒绝：否则任何人 POST 一个 local-demo 就能登进测试号；玩家客户端一旦回退到
	// "本地模拟登录"也会进错账号(自己俱乐部的牌桌全看不到)。只有显式设置环境变量才放行。
	if strings.HasPrefix(input.Code, "local-") && os.Getenv("XXF_ALLOW_LOCAL_WECHAT") != "1" {
		writeError(w, http.StatusForbidden, "wechat login not configured")
		return
	}
	if cfg.Enabled && wechat.Configured(app) && !strings.HasPrefix(input.Code, "local-") {
		profile, err := wechat.Exchange(app, input.Code)
		if err != nil {
			writeError(w, http.StatusUnauthorized, err.Error())
			return
		}
		account, err := s.users.WeChatLoginByOpenID(profile.OpenID, profile.Nickname, profile.Head, profile.Sex)
		if err != nil {
			writeUserError(w, err)
			return
		}
		s.writeTokens(w, r, http.StatusOK, account)
		return
	}

	// 未启用微信登录或参数未配置时，保留本地模拟登录，方便内网/模拟器联调。
	account, err := s.users.WeChatLogin(input.Code, firstNonEmpty(input.NickName, input.Nickname), firstNonEmpty(input.Head, input.Avatar), input.Sex)
	if err != nil {
		writeUserError(w, err)
		return
	}
	s.writeTokens(w, r, http.StatusOK, account)
}

// handleWeChatConfig 把客户端需要的微信参数（不含 secret）下发，用来决定是否显示微信登录。
func (s *Server) handleWeChatConfig(w http.ResponseWriter, r *http.Request) {
	cfg := s.wechatConfig()
	writeJSON(w, http.StatusOK, map[string]any{
		"code":    0,
		"enabled": cfg.Enabled,
		"apps": map[string]any{
			"android": map[string]any{"appId": cfg.Android.AppID, "universalLink": cfg.Android.UniversalLink, "configured": wechat.Configured(cfg.Android)},
			"ios":     map[string]any{"appId": cfg.IOS.AppID, "universalLink": cfg.IOS.UniversalLink, "configured": wechat.Configured(cfg.IOS)},
			"web":     map[string]any{"appId": cfg.Web.AppID, "universalLink": cfg.Web.UniversalLink, "configured": wechat.Configured(cfg.Web)},
		},
	})
}

func (s *Server) wechatConfig() model.WeChatConfig {
	var cfg model.WeChatConfig
	if s.data != nil {
		s.data.View(func(state *store.State) { cfg = state.WeChat })
	}
	return cfg
}

func (s *Server) handleRefresh(w http.ResponseWriter, r *http.Request) {
	var input refreshInput
	if isJSON(r) {
		if err := decodeJSON(w, r, &input); err != nil {
			writeError(w, http.StatusBadRequest, "invalid JSON request")
			return
		}
	} else {
		if err := parseForm(r); err != nil {
			writeError(w, http.StatusBadRequest, "invalid form request")
			return
		}
		input.RefreshToken = r.FormValue("refresh_token")
		input.RefreshTokenCamel = r.FormValue("refreshToken")
	}
	claims, err := s.auth.Parse(firstNonEmpty(input.RefreshToken, input.RefreshTokenCamel), auth.RefreshToken)
	if err != nil {
		writeError(w, http.StatusUnauthorized, "invalid or expired refresh token")
		return
	}
	account, err := s.users.Get(claims.UserID)
	if err != nil {
		writeError(w, http.StatusUnauthorized, "token user is unavailable")
		return
	}
	s.writeTokens(w, r, http.StatusOK, account)
}

func (s *Server) writeTokens(w http.ResponseWriter, _ *http.Request, status int, account model.PublicUser) {
	pair, err := s.auth.IssuePair(account.ID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "could not issue tokens")
		return
	}
	writeJSON(w, status, tokenResponse{
		Code:                  0,
		APIToken:              pair.Access.Value,
		AccessToken:           pair.Access.Value,
		AccessTokenCamel:      pair.Access.Value,
		ExpiresIn:             pair.AccessExpiresIn,
		TokenExpiresIn:        pair.AccessExpiresIn,
		RefreshToken:          pair.Refresh.Value,
		RefreshTokenCamel:     pair.Refresh.Value,
		RefreshTokenExpiresIn: pair.RefreshExpiresIn,
		RefreshExpiresAt:      pair.Refresh.ExpiresAt.Unix(),
		UserID:                account.ID,
		NickName:              account.NickName,
		Head:                  account.Head,
		Sex:                   account.Sex,
		User:                  account,
	})
}

func (s *Server) handleNotice(w http.ResponseWriter, _ *http.Request) {
	current := s.notices.Current()
	writeJSON(w, http.StatusOK, map[string]any{
		"code":        0,
		"maintenance": current.Maintenance,
		"forceUpdate": current.ForceUpdate,
	})
}

func (s *Server) handleHealth(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{"status": "ok"})
}

func writeUserError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, user.ErrInvalidInput):
		writeError(w, http.StatusBadRequest, err.Error())
	case errors.Is(err, user.ErrUsernameExists):
		writeError(w, http.StatusConflict, err.Error())
	case errors.Is(err, user.ErrInvalidCredentials):
		writeError(w, http.StatusUnauthorized, err.Error())
	case errors.Is(err, user.ErrUserNotFound):
		writeError(w, http.StatusNotFound, err.Error())
	default:
		writeError(w, http.StatusInternalServerError, "internal server error")
	}
}

func allowMethod(method string, next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Method != method {
			w.Header().Set("Allow", method)
			writeError(w, http.StatusMethodNotAllowed, "method not allowed")
			return
		}
		next(w, r)
	}
}

func isJSON(r *http.Request) bool {
	return strings.HasPrefix(strings.ToLower(r.Header.Get("Content-Type")), "application/json")
}

func decodeJSON(w http.ResponseWriter, r *http.Request, target any) error {
	r.Body = http.MaxBytesReader(w, r.Body, 1<<20)
	decoder := json.NewDecoder(r.Body)
	if err := decoder.Decode(target); err != nil {
		return err
	}
	var trailing any
	if err := decoder.Decode(&trailing); err != io.EOF {
		return errors.New("request must contain one JSON value")
	}
	return nil
}

func writeError(w http.ResponseWriter, status int, message string) {
	writeJSON(w, status, map[string]any{"code": status, "error": message, "msg": message})
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(value)
}

func firstNonEmpty(values ...string) string {
	for _, value := range values {
		if value != "" {
			return value
		}
	}
	return ""
}

func parseForm(r *http.Request) error {
	if strings.HasPrefix(strings.ToLower(r.Header.Get("Content-Type")), "multipart/form-data") {
		return r.ParseMultipartForm(1 << 20)
	}
	return r.ParseForm()
}

func formInt(r *http.Request, name string) int {
	value := r.FormValue(name)
	if value == "1" {
		return 1
	}
	return 0
}
