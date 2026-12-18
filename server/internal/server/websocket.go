package server

import (
	"encoding/json"
	"errors"
	"net"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/gorilla/websocket"

	"xixiangfeng.local/server/internal/auth"
	"xixiangfeng.local/server/internal/club"
	"xixiangfeng.local/server/internal/gaming"
	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/user"
)

var (
	errUnauthenticated = errors.New("authentication required")
	errInvalidRequest  = errors.New("invalid WebSocket request")
	errUnknownCommand  = errors.New("unsupported command")
)

type wsRequest struct {
	Command   json.RawMessage `json:"cmd"`
	RequestID string          `json:"requestId"`
	Data      json.RawMessage `json:"data"`
	Params    json.RawMessage `json:"params"`
}

type wsSession struct {
	authenticated bool
	token         string
	claims        auth.Claims
	user          model.PublicUser
}

type wsConnection struct {
	conn    *websocket.Conn
	writeMu sync.Mutex
}

func (s *Server) handleWebSocket(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		w.Header().Set("Allow", http.MethodGet)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	upgrader := websocket.Upgrader{
		ReadBufferSize:  4096,
		WriteBufferSize: 4096,
		CheckOrigin: func(r *http.Request) bool {
			origin := r.Header.Get("Origin")
			if origin == "" {
				return true
			}
			parsed, err := url.Parse(origin)
			return err == nil && strings.EqualFold(parsed.Host, r.Host)
		},
	}

	session := &wsSession{}
	initialToken := tokenFromRequest(r)
	if initialToken != "" {
		if err := s.authenticateSession(session, initialToken); err != nil {
			writeError(w, http.StatusUnauthorized, "invalid or expired access token")
			return
		}
	}
	connection, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		return
	}
	ws := &wsConnection{conn: connection}
	defer connection.Close()

	var boundUserID int64
	bind := func() {
		if !session.authenticated || session.user.ID == boundUserID {
			return
		}
		if boundUserID != 0 {
			s.hub.remove(boundUserID, ws)
			s.rooms.Disconnect(boundUserID)
		}
		boundUserID = session.user.ID
		s.hub.add(boundUserID, ws)
	}
	bind()
	defer func() {
		if boundUserID != 0 {
			s.hub.remove(boundUserID, ws)
			s.rooms.Disconnect(boundUserID)
		}
	}()

	connection.SetReadLimit(64 << 10)
	_ = connection.SetReadDeadline(time.Now().Add(90 * time.Second))
	connection.SetPongHandler(func(string) error {
		return connection.SetReadDeadline(time.Now().Add(90 * time.Second))
	})
	done := make(chan struct{})
	defer close(done)
	go ws.pingLoop(done)

	for {
		messageType, raw, err := connection.ReadMessage()
		if err != nil {
			return
		}
		_ = connection.SetReadDeadline(time.Now().Add(90 * time.Second))
		if messageType != websocket.TextMessage {
			if err := ws.writeResult("", "", nil, errInvalidRequest); err != nil {
				return
			}
			continue
		}
		request, command, payload, err := parseWSRequest(raw)
		if err != nil {
			if err := ws.writeResult("", request.RequestID, nil, errInvalidRequest); err != nil {
				return
			}
			continue
		}
		responseCommand := command
		var result any
		switch command {
		case "ping":
			responseCommand = "pong"
			result = map[string]any{"serverTime": time.Now().Unix()}
		case "1001":
			result = map[string]any{"serverTime": time.Now().Unix()}
		case "1":
			result, err = s.websocketLogin(session, payload, r)
		case "login", "auth":
			result, err = s.websocketLogin(session, payload, r)
		default:
			if !session.authenticated {
				err = errUnauthenticated
			} else {
				result, err = s.dispatchAuthenticated(session.user, command, payload, requestHost(r))
			}
		}
		bind()
		if err := ws.writeResult(responseCommand, request.RequestID, result, err); err != nil {
			return
		}
	}
}

func (s *Server) dispatchAuthenticated(account model.PublicUser, command string, payload json.RawMessage, host string) (any, error) {
	userID := account.ID
	switch command {
	case "1008":
		list := s.games.List()
		if host != "" {
			for i := range list {
				list[i].IP = host
			}
		}
		return map[string]any{"item": list}, nil
	case "1025":
		return map[string]any{"unreceivedCount": s.notices.UnreceivedCount(userID)}, nil
	case "1101":
		var input struct {
			ClubName string `json:"clubName"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		clubID, err := s.clubs.Create(userID, input.ClubName)
		if err != nil {
			return nil, err
		}
		return map[string]any{"clubId": clubID}, nil
	case "1102":
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		if err := s.clubs.Apply(userID, input.ClubID); err != nil {
			return nil, err
		}
		return map[string]any{}, nil
	case "1103":
		return map[string]any{"items": s.clubs.List(userID)}, nil
	case "1105":
		var input struct {
			ClubID int64 `json:"clubId"`
			PageNo int   `json:"pageNo"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.clubs.Details(userID, input.ClubID, input.PageNo)
	case "1152":
		// 群主切换牌桌玩法类别（吓牌/豹子/跑得快/麻将/十三水）。
		var input struct {
			ClubID     int64  `json:"clubId"`
			GameCode   string `json:"gameCode"`
			RoomSoleID string `json:"roomSoleId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.clubs.SwitchTableGame(userID, input.ClubID, input.RoomSoleID, input.GameCode)
	case "1155", "11550", "11551", "11552", "11553", "1155shunzi", "1155CZ":
		// 各玩法的"牌桌参数"保存（底分/局数/人数/扣水等），字段随玩法不同，按通用 map 整包解析。
		var raw map[string]any
		if err := json.Unmarshal(payload, &raw); err != nil {
			return nil, errInvalidRequest
		}
		input := club.TableInput{Rule: raw}
		if value, ok := raw["clubId"].(float64); ok {
			input.ClubID = int64(value)
		}
		// 抽水比例：不同玩法面板用的字段名不同（rate / commissionRate / waterRate），取值从 0~0.5。
		for _, key := range []string{"rate", "commissionRate", "waterRate"} {
			if value, ok := raw[key].(float64); ok {
				input.Rate = value
				break
			}
		}
		input.RoomSoleID, _ = raw["roomSoleId"].(string)
		input.GameCode, _ = raw["gameCode"].(string)
		return s.clubs.SaveTable(userID, input)
	case "1190":
		// 进入大厅时客户端会查"重连房间信息"(ip/zone/port/roomId/gameId)。
		// 本服务端的牌局由俱乐部房间票据驱动，没有跨节点重连场景，返回空信息即可；
		// 缺这个分支客户端每次进大厅都会弹 "unsupported command"。
		return map[string]any{}, nil
	case "1192":
		// 群主添加牌桌。带 roomSoleId 时表示恢复该桌，否则在该玩法下追加新桌。
		var input struct {
			ClubID     int64  `json:"clubId"`
			GameCode   string `json:"gameCode"`
			RoomSoleID string `json:"roomSoleId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		if input.RoomSoleID != "" {
			return s.clubs.SaveTable(userID, club.TableInput{
				ClubID: input.ClubID, RoomSoleID: input.RoomSoleID, GameCode: input.GameCode,
			})
		}
		return s.clubs.AddTable(userID, input.ClubID, input.GameCode)
	case "1193":
		// 群主删除牌桌。
		var input struct {
			ClubID     int64  `json:"clubId"`
			RoomSoleID string `json:"roomSoleId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		if err := s.clubs.DeleteTable(userID, input.ClubID, input.RoomSoleID); err != nil {
			return nil, err
		}
		return map[string]any{"code": 0}, nil
	case "1162":
		var input struct {
			ClubID   int64 `json:"clubId"`
			ToUserID int64 `json:"toUserId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.clubs.Balance(userID, input.ClubID, input.ToUserID)
	case "1178":
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.clubs.Permission(userID, input.ClubID)
	case "1200":
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		rooms, err := s.clubs.Rooms(userID, input.ClubID)
		if err != nil {
			return nil, err
		}
		return map[string]any{"clubRooms": rooms}, nil
	case "1126":
		// 客户端进桌前先申请房间号与令牌，拿 roomId/gameCode 后才会发对应的进房命令
		var input struct {
			ClubID     int64  `json:"clubId"`
			RoomSoleID string `json:"roomSoleId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.roomTicket(userID, input.ClubID, input.RoomSoleID)
	case "1500":
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		events, err := s.clubs.Events(userID, input.ClubID)
		if err != nil {
			return nil, err
		}
		return map[string]any{"enentSet": events}, nil
	case "1158":
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.clubs.Info(userID, input.ClubID)
	case "1301":
		var input struct {
			PageNo   int    `json:"pageNo"`
			PageSize int    `json:"pageSize"`
			GameCode string `json:"gameCode"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, errInvalidRequest
		}
		return s.records.List(userID, input.PageNo, input.PageSize, input.GameCode), nil
	default:
		// 俱乐部管理面板的协议（1104/1106/1108/1110~1181）都在 club_commands.go 里分发。
		if result, handled, clubErr := s.dispatchClub(account, command, payload); handled {
			return result, clubErr
		}
		if gaming.Handles(command) {
			return s.rooms.Handle(account, command, payload)
		}
		return nil, errUnknownCommand
	}
}

func (s *Server) websocketLogin(session *wsSession, payload json.RawMessage, r *http.Request) (any, error) {
	var input struct {
		Token       string `json:"token"`
		APIToken    string `json:"api_token"`
		AccessToken string `json:"access_token"`
		LoginToken  string `json:"loginToken"`
	}
	if err := json.Unmarshal(payload, &input); err != nil {
		return nil, errInvalidRequest
	}
	token := firstNonEmpty(input.Token, input.APIToken, input.AccessToken, input.LoginToken)
	if token == "" && session.authenticated {
		token = session.token
	}
	if token == "" {
		return nil, errUnauthenticated
	}
	if err := s.authenticateSession(session, token); err != nil {
		return nil, err
	}
	clientIP, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		clientIP = r.RemoteAddr
	}
	validFor := session.claims.ExpiresAt - time.Now().Unix()
	if validFor < 0 {
		validFor = 0
	}
	return map[string]any{
		"uid":            session.user.ID,
		"userId":         session.user.ID,
		"nickName":       session.user.NickName,
		"head":           session.user.Head,
		"sex":            session.user.Sex,
		"clientIP":       clientIP,
		"diamond":        session.user.Diamond,
		"roomCard":       session.user.RoomCard,
		"gold":           session.user.Gold,
		"inviteCode":     session.user.InviteCode,
		"roomId":         "0",
		"groupId":        "",
		"gameId":         0,
		"ip":             "",
		"port":           0,
		"zone":           "",
		"clubId":         "0",
		"loginToken":     session.token,
		"tokenValidTime": (validFor + 86399) / 86400,
	}, nil
}

func (s *Server) authenticateSession(session *wsSession, token string) error {
	claims, err := s.auth.Parse(token, auth.AccessToken)
	if err != nil {
		return err
	}
	account, err := s.users.Get(claims.UserID)
	if err != nil {
		return err
	}
	session.authenticated = true
	session.token = token
	session.claims = claims
	session.user = account
	return nil
}

func parseWSRequest(raw json.RawMessage) (wsRequest, string, json.RawMessage, error) {
	var request wsRequest
	if err := json.Unmarshal(raw, &request); err != nil || len(request.Command) == 0 {
		return request, "", nil, errInvalidRequest
	}
	var command string
	if err := json.Unmarshal(request.Command, &command); err != nil {
		var numeric int64
		if err := json.Unmarshal(request.Command, &numeric); err != nil || numeric < 0 {
			return request, "", nil, errInvalidRequest
		}
		command = strconv.FormatInt(numeric, 10)
	}
	if command == "" || len(command) > 32 {
		return request, "", nil, errInvalidRequest
	}
	payload := json.RawMessage(raw)
	if len(request.Data) > 0 && string(request.Data) != "null" {
		payload = request.Data
	} else if len(request.Params) > 0 && string(request.Params) != "null" {
		payload = request.Params
	}
	return request, command, payload, nil
}

func tokenFromRequest(r *http.Request) string {
	authorization := strings.TrimSpace(r.Header.Get("Authorization"))
	if len(authorization) >= 7 && strings.EqualFold(authorization[:7], "Bearer ") {
		return strings.TrimSpace(authorization[7:])
	}
	return firstNonEmpty(r.URL.Query().Get("access_token"), r.URL.Query().Get("token"))
}

// requestHost 返回客户端本次连接使用的地址（不含端口），用于把对局服务器地址回写成客户端可达的地址：
// 编辑器连 127.0.0.1 就拿回 127.0.0.1，安卓模拟器通过 10.0.2.2 访问就拿回 10.0.2.2。
func requestHost(r *http.Request) string {
	if r == nil {
		return ""
	}
	host := strings.TrimSpace(r.Host)
	if host == "" {
		return ""
	}
	if parsed, _, err := net.SplitHostPort(host); err == nil {
		return parsed
	}
	return strings.Trim(host, "[]")
}

// roomTicket 按俱乐部牌桌的 roomSoleId 下发进桌用的 roomId 与玩法标识，
// 客户端拿到后才会发送 1706/1405/6712/1212/3706 等对应的进房命令。
func (s *Server) roomTicket(userID, clubID int64, soleID string) (any, error) {
	soleID = strings.TrimSpace(soleID)
	if soleID == "" {
		return nil, errInvalidRequest
	}
	contents, err := s.clubs.Rooms(userID, clubID)
	if err != nil {
		return nil, err
	}
	var rooms []struct {
		RoomID     string `json:"roomId"`
		RoomSoleID string `json:"roomSoleId"`
		GameCode   string `json:"gameCode"`
	}
	if err := json.Unmarshal([]byte(contents), &rooms); err != nil {
		return nil, errUnknownCommand
	}
	for _, room := range rooms {
		if room.RoomSoleID == soleID {
			return map[string]any{"roomId": room.RoomID, "roomToken": "", "gameCode": room.GameCode}, nil
		}
	}
	return nil, &gaming.Error{Code: 404, Msg: "房间不存在"}
}

func (c *wsConnection) writeResult(command, requestID string, payload any, resultErr error) error {
	data := map[string]any{"code": 0}
	if resultErr != nil {
		code, message := commandError(resultErr)
		data["code"] = code
		data["error"] = message
	} else if payload != nil {
		encoded, err := json.Marshal(payload)
		if err != nil {
			return err
		}
		var fields map[string]any
		if err := json.Unmarshal(encoded, &fields); err != nil {
			return err
		}
		for key, value := range fields {
			data[key] = value
		}
	}
	var responseCommand any = command
	if numeric, err := strconv.ParseInt(command, 10, 64); err == nil {
		responseCommand = numeric
	}
	response := map[string]any{"cmd": responseCommand, "data": data}
	if requestID != "" {
		response["requestId"] = requestID
	}
	return c.write(response)
}

// writePush 下发服务端主动推送（牌局 17xx 协议）。
func (c *wsConnection) writePush(command string, payload map[string]any) error {
	data := make(map[string]any, len(payload)+1)
	for key, value := range payload {
		data[key] = value
	}
	if _, ok := data["code"]; !ok {
		data["code"] = 0
	}
	var responseCommand any = command
	if numeric, err := strconv.ParseInt(command, 10, 64); err == nil {
		responseCommand = numeric
	}
	return c.write(map[string]any{"cmd": responseCommand, "data": data})
}

func (c *wsConnection) write(response map[string]any) error {
	c.writeMu.Lock()
	defer c.writeMu.Unlock()
	_ = c.conn.SetWriteDeadline(time.Now().Add(10 * time.Second))
	return c.conn.WriteJSON(response)
}

func commandError(err error) (int, string) {
	var gameErr *gaming.Error
	if errors.As(err, &gameErr) {
		return gameErr.Code, gameErr.Msg
	}
	switch {
	case errors.Is(err, errUnauthenticated), errors.Is(err, auth.ErrInvalidToken), errors.Is(err, auth.ErrExpiredToken), errors.Is(err, auth.ErrTokenType), errors.Is(err, user.ErrInvalidCredentials), errors.Is(err, user.ErrUserNotFound):
		return 401, "authentication failed"
	case errors.Is(err, errInvalidRequest), errors.Is(err, user.ErrInvalidInput), errors.Is(err, club.ErrInvalidInput):
		return 400, err.Error()
	case errors.Is(err, club.ErrClubNotFound):
		return 404, err.Error()
	case errors.Is(err, club.ErrNotMember):
		return 403, err.Error()
	case errors.Is(err, club.ErrNotClubManager):
		return 403, "只有俱乐部创建人可以管理牌桌"
	case errors.Is(err, club.ErrTableNotFound):
		return 404, "牌桌不存在"
	case errors.Is(err, club.ErrTableSlotsFull), errors.Is(err, club.ErrBadGameCode):
		return 400, err.Error()
	case errors.Is(err, club.ErrAlreadyMember), errors.Is(err, club.ErrApplicationPending), errors.Is(err, user.ErrUsernameExists):
		return 409, err.Error()
	case errors.Is(err, club.ErrNoPermission):
		return 403, "没有权限"
	case errors.Is(err, club.ErrTargetNotFound):
		return 404, "目标玩家不在俱乐部"
	case errors.Is(err, club.ErrNotEnoughGold):
		return 400, "分数不足"
	case errors.Is(err, club.ErrSelfScore):
		return 400, err.Error()
	case errors.Is(err, errUnknownCommand):
		return 404, err.Error()
	default:
		return 500, "internal server error"
	}
}

func (c *wsConnection) pingLoop(done <-chan struct{}) {
	ticker := time.NewTicker(25 * time.Second)
	defer ticker.Stop()
	for {
		select {
		case <-ticker.C:
			c.writeMu.Lock()
			_ = c.conn.SetWriteDeadline(time.Now().Add(10 * time.Second))
			err := c.conn.WriteMessage(websocket.PingMessage, nil)
			c.writeMu.Unlock()
			if err != nil {
				return
			}
		case <-done:
			return
		}
	}
}
