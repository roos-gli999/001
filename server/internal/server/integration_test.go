package server

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"testing"
	"time"

	"github.com/gorilla/websocket"
	"golang.org/x/crypto/bcrypt"

	"xixiangfeng.local/server/internal/auth"
	"xixiangfeng.local/server/internal/club"
	"xixiangfeng.local/server/internal/game"
	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/notice"
	"xixiangfeng.local/server/internal/record"
	"xixiangfeng.local/server/internal/store"
	"xixiangfeng.local/server/internal/user"
)

type testEnvironment struct {
	baseURL string
	data    *store.Store
	server  *httptest.Server
}

const testAdminToken = "test-admin-token"

func newTestEnvironment(t *testing.T) *testEnvironment {
	t.Helper()
	// 内网联调用的 local- 模拟微信登录默认关闭(线上也关)，测试里显式打开。
	t.Setenv("XXF_ALLOW_LOCAL_WECHAT", "1")
	data, err := store.Open(filepath.Join(t.TempDir(), "state.json"))
	if err != nil {
		t.Fatal(err)
	}
	tokens, err := auth.NewManager(bytes.Repeat([]byte{11}, 32), time.Hour, 30*24*time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	users, err := user.NewService(data, bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	application := New(
		tokens,
		users,
		notice.NewService(data),
		club.NewService(data),
		game.NewService("127.0.0.1", 8080),
		record.NewService(data),
		data,
		testAdminToken,
	)
	httpServer := httptest.NewServer(application.Handler())
	t.Cleanup(httpServer.Close)
	return &testEnvironment{baseURL: httpServer.URL, data: data, server: httpServer}
}

func TestHTTPAPIFlow(t *testing.T) {
	environment := newTestEnvironment(t)

	health := environment.request(t, http.MethodGet, "/healthz", "", nil, http.StatusOK)
	if health["status"] != "ok" {
		t.Fatalf("unexpected health response: %+v", health)
	}
	noticeResponse := environment.request(t, http.MethodGet, "/api/notice", "", nil, http.StatusOK)
	maintenance := noticeResponse["maintenance"].(map[string]any)
	forceUpdate := noticeResponse["forceUpdate"].(map[string]any)
	if maintenance["enabled"] != false || forceUpdate["enabled"] != false {
		t.Fatalf("unexpected notice response: %+v", noticeResponse)
	}

	password := "correct-horse-123"
	registration := environment.register(t, "alice", password)
	if registration.UserID <= 0 || registration.APIToken == "" || registration.RefreshToken == "" || registration.NickName != "alice" {
		t.Fatalf("unexpected registration response: %+v", registration)
	}
	if registration.AccessToken != registration.APIToken || registration.RefreshExpiresAt <= time.Now().Unix() {
		t.Fatalf("token compatibility fields are invalid: %+v", registration)
	}

	contents, err := os.ReadFile(environment.data.Path())
	if err != nil {
		t.Fatal(err)
	}
	if bytes.Contains(contents, []byte(password)) {
		t.Fatal("plaintext password was persisted")
	}
	environment.data.View(func(state *store.State) {
		account := state.Users[fmt.Sprint(registration.UserID)]
		if bcrypt.CompareHashAndPassword([]byte(account.PasswordHash), []byte(password)) != nil {
			t.Fatal("persisted password is not a valid secure hash")
		}
	})

	duplicate := environment.request(t, http.MethodPost, "/api/register", "application/json", strings.NewReader(`{"username":"alice","password":"another-password"}`), http.StatusConflict)
	if duplicate["code"] != float64(http.StatusConflict) {
		t.Fatalf("unexpected duplicate response: %+v", duplicate)
	}
	environment.request(t, http.MethodPost, "/api/login", "application/json", strings.NewReader(`{"username":"alice","password":"wrong-password"}`), http.StatusUnauthorized)

	form := url.Values{"playerName": {"alice"}, "password": {password}}
	loginBody := environment.request(t, http.MethodPost, "/api/login", "application/x-www-form-urlencoded", strings.NewReader(form.Encode()), http.StatusOK)
	var login tokenResponse
	decodeMap(t, loginBody, &login)
	if login.UserID != registration.UserID || login.APIToken == "" {
		t.Fatalf("unexpected form login response: %+v", login)
	}

	refreshForm := url.Values{"refresh_token": {registration.RefreshToken}}
	refreshedBody := environment.request(t, http.MethodPost, "/api/auth/refresh", "application/x-www-form-urlencoded", strings.NewReader(refreshForm.Encode()), http.StatusOK)
	var refreshed tokenResponse
	decodeMap(t, refreshedBody, &refreshed)
	if refreshed.UserID != registration.UserID || refreshed.APIToken == registration.APIToken || refreshed.RefreshToken == "" {
		t.Fatalf("unexpected refresh response: %+v", refreshed)
	}
	wrongType := url.Values{"refresh_token": {registration.APIToken}}
	environment.request(t, http.MethodPost, "/api/auth/refresh", "application/x-www-form-urlencoded", strings.NewReader(wrongType.Encode()), http.StatusUnauthorized)

	wechatForm := url.Values{"code": {"local-test-code"}, "nickName": {"本地微信玩家"}}
	wechatBody := environment.request(t, http.MethodPost, "/api/wechat/login", "application/x-www-form-urlencoded", strings.NewReader(wechatForm.Encode()), http.StatusOK)
	var wechat tokenResponse
	decodeMap(t, wechatBody, &wechat)
	wechatAgainBody := environment.request(t, http.MethodPost, "/api/wechat/login", "application/x-www-form-urlencoded", strings.NewReader(wechatForm.Encode()), http.StatusOK)
	var wechatAgain tokenResponse
	decodeMap(t, wechatAgainBody, &wechatAgain)
	if wechat.UserID == 0 || wechatAgain.UserID != wechat.UserID {
		t.Fatalf("local WeChat identity is not stable: %d != %d", wechat.UserID, wechatAgain.UserID)
	}

	environment.request(t, http.MethodGet, "/api/register", "", nil, http.StatusMethodNotAllowed)
}

func TestWebSocketLobbyAndClubFlow(t *testing.T) {
	environment := newTestEnvironment(t)
	alice := environment.register(t, "alice", "alice-password")
	connection := environment.dial(t, alice.APIToken, nil)
	defer connection.Close()

	heartbeat := roundTrip(t, connection, "1001", nil, "heartbeat-1")
	assertCommandSuccess(t, heartbeat, "1001", "heartbeat-1")

	games := roundTrip(t, connection, 1008, map[string]any{}, "games-1")
	assertCommandSuccess(t, games, "1008", "games-1")
	if len(games.Item) != 5 {
		t.Fatalf("expected five configured games: %+v", games.Item)
	}
	expectedZones := map[string]bool{"xiapai": true, "baozi": true, "mahjong": true, "shisanshui": true, "paodekuai": true}
	for _, configured := range games.Item {
		if !expectedZones[configured.Zone] || configured.IP != "127.0.0.1" || configured.Port != 8080 || configured.RoomIDPrefix == "" || configured.Visible {
			t.Fatalf("unexpected game configuration: %+v", configured)
		}
		delete(expectedZones, configured.Zone)
	}
	if len(expectedZones) != 0 {
		t.Fatalf("missing game zones: %+v", expectedZones)
	}

	mail := roundTrip(t, connection, "1025", map[string]any{}, "mail-1")
	assertCommandSuccess(t, mail, "1025", "mail-1")
	if mail.UnreceivedCount != 0 {
		t.Fatalf("unexpected mail count: %d", mail.UnreceivedCount)
	}

	created := roundTrip(t, connection, "1101", map[string]any{"clubName": "本地俱乐部"}, "create-1")
	assertCommandSuccess(t, created, "1101", "create-1")
	if created.ClubID <= 0 {
		t.Fatalf("club ID missing: %+v", created)
	}
	listed := roundTrip(t, connection, "1103", nil, "list-1")
	assertCommandSuccess(t, listed, "1103", "list-1")
	if len(listed.Items) != 1 || listed.Items[0].ID != int64(created.ClubID) || listed.Items[0].ClubName != "本地俱乐部" || listed.Items[0].OwnerName != "alice" || listed.Items[0].PlayerNum != 1 || listed.Items[0].RoomSize != 75 {
		t.Fatalf("unexpected club list: %+v", listed.Items)
	}
	info := roundTrip(t, connection, "1158", map[string]any{"clubId": created.ClubID}, "info-1")
	assertCommandSuccess(t, info, "1158", "info-1")
	if !info.DefaultGameCode || info.ClubPost != 2 || info.GameCode != "xiapai" {
		t.Fatalf("unexpected club info: %+v", info)
	}
	details := roundTrip(t, connection, "1105", map[string]any{"clubId": created.ClubID, "pageNo": 0}, "details-1")
	assertCommandSuccess(t, details, "1105", "details-1")
	if details.Size != 1 || details.ClubName != "本地俱乐部" || details.OwnerName != "alice" || details.ClubPost != 2 || len(details.Items) != 1 || details.Items[0].ID != alice.UserID {
		t.Fatalf("unexpected club details: %+v", details)
	}
	balance := roundTrip(t, connection, "1162", map[string]any{"clubId": created.ClubID}, "balance-1")
	assertCommandSuccess(t, balance, "1162", "balance-1")
	if balance.ToUserID != alice.UserID || balance.Gold != 0 || balance.Diamond != 0 {
		t.Fatalf("unexpected club balance: %+v", balance)
	}
	events := roundTrip(t, connection, "1500", map[string]any{"clubId": created.ClubID}, "events-1")
	assertCommandSuccess(t, events, "1500", "events-1")
	if events.Events == nil || len(events.Events) != 0 {
		t.Fatalf("unexpected club events: %+v", events.Events)
	}
	scoreChanges := roundTrip(t, connection, "1153", map[string]any{"clubId": created.ClubID}, "score-changes-1")
	assertCommandSuccess(t, scoreChanges, "1153", "score-changes-1")
	var scoreContents string
	if err := json.Unmarshal(scoreChanges.Results, &scoreContents); err != nil || scoreContents != "[]" {
		t.Fatalf("unexpected score changes: raw=%s decoded=%q err=%v", scoreChanges.Results, scoreContents, err)
	}
	permission := roundTrip(t, connection, "1178", map[string]any{"clubId": created.ClubID}, "permission-1")
	assertCommandSuccess(t, permission, "1178", "permission-1")
	if permission.CloseScoreInfo != 0 {
		t.Fatalf("unexpected club permission: %+v", permission)
	}
	rooms := roundTrip(t, connection, "1200", map[string]any{"clubId": created.ClubID}, "rooms-1")
	assertCommandSuccess(t, rooms, "1200", "rooms-1")
	var roomItems []struct {
		RoomID         string `json:"roomId"`
		GameCode       string `json:"gameCode"`
		CurrentPlayers int    `json:"currentPlayers"`
		MaxPlayer      int    `json:"maxPlayer"`
		RuleInfo       string `json:"ruleInfo"`
	}
	if err := json.Unmarshal([]byte(rooms.ClubRooms), &roomItems); err != nil || len(roomItems) != 75 {
		t.Fatalf("unexpected club rooms: %s, err=%v", rooms.ClubRooms, err)
	}
	roomIDs := make(map[string]bool, len(roomItems))
	perGame := make(map[string]int, 5)
	for _, room := range roomItems {
		var rule map[string]any
		if room.RoomID == "" || roomIDs[room.RoomID] || room.CurrentPlayers != 0 || json.Unmarshal([]byte(room.RuleInfo), &rule) != nil || len(rule) == 0 {
			t.Fatalf("unexpected club room: %+v", room)
		}
		switch room.GameCode {
		case "xiapai":
			if room.MaxPlayer != 4 || rule["baNum"] != float64(8) || rule["difen"] != float64(1) {
				t.Fatalf("unexpected xiapai room: %+v rule=%v", room, rule)
			}
		case "baozi":
			if room.MaxPlayer != 12 || rule["maxRound"] != float64(8) || rule["baseScore"] != float64(1) {
				t.Fatalf("unexpected baozi room: %+v rule=%v", room, rule)
			}
		case "paodekuai":
			if room.MaxPlayer != 3 || rule["baNum"] != float64(8) || rule["difen"] != float64(5) || rule["cardNum"] != float64(16) {
				t.Fatalf("unexpected paodekuai room: %+v rule=%v", room, rule)
			}
		case "mahjong":
			if room.MaxPlayer != 4 || rule["baNum"] != float64(8) || rule["zhangfen"] != float64(1) {
				t.Fatalf("unexpected mahjong room: %+v rule=%v", room, rule)
			}
		case "shisanshui":
			if room.MaxPlayer != 4 || rule["baNum"] != float64(8) || rule["baseScore"] != float64(1) {
				t.Fatalf("unexpected shisanshui room: %+v rule=%v", room, rule)
			}
		default:
			t.Fatalf("unexpected game code: %+v", room)
		}
		roomIDs[room.RoomID] = true
		perGame[room.GameCode]++
	}
	for _, game := range []string{"xiapai", "baozi", "paodekuai", "mahjong", "shisanshui"} {
		if perGame[game] != 15 {
			t.Fatalf("game %s expected 15 rooms, got %d (all=%v)", game, perGame[game], perGame)
		}
	}
	records := roundTrip(t, connection, "1301", map[string]any{"pageNo": 0, "gameCode": "xiapai"}, "records-1")
	assertCommandSuccess(t, records, "1301", "records-1")
	var recordItems []model.Record
	if err := json.Unmarshal(records.Results, &recordItems); err != nil || recordItems == nil || len(recordItems) != 0 || records.PageSize != 20 {
		t.Fatalf("unexpected record page: %+v, err=%v", records, err)
	}

	bob := environment.register(t, "bob", "bob-password")
	bobConnection := environment.dial(t, bob.APIToken, nil)
	defer bobConnection.Close()
	application := roundTrip(t, bobConnection, "1102", map[string]any{"clubId": created.ClubID}, "join-1")
	assertCommandSuccess(t, application, "1102", "join-1")
	duplicate := roundTrip(t, bobConnection, "1102", map[string]any{"clubId": created.ClubID}, "join-2")
	if duplicate.Code != http.StatusConflict {
		t.Fatalf("duplicate application was not rejected: %+v", duplicate)
	}
	bobClubs := roundTrip(t, bobConnection, "1103", nil, "list-bob")
	if bobClubs.Code != 0 || len(bobClubs.Items) != 0 {
		t.Fatalf("pending member appeared in approved club list: %+v", bobClubs)
	}
	unknown := roundTrip(t, bobConnection, "9999", nil, "unknown-1")
	if unknown.Code != http.StatusNotFound {
		t.Fatalf("unknown command response: %+v", unknown)
	}

	reopened, err := store.Open(environment.data.Path())
	if err != nil {
		t.Fatal(err)
	}
	reopened.View(func(state *store.State) {
		persisted := state.Clubs[fmt.Sprint(created.ClubID)]
		if persisted.Name != "本地俱乐部" || persisted.Members[fmt.Sprint(bob.UserID)].Status != 0 {
			t.Fatalf("club state was not persisted: %+v", persisted)
		}
	})
}

func TestWebSocketInBandAuthentication(t *testing.T) {
	environment := newTestEnvironment(t)
	account := environment.register(t, "charlie", "charlie-password")
	connection := environment.dial(t, "", nil)
	defer connection.Close()

	unauthenticated := roundTrip(t, connection, "1008", nil, "before-login")
	if unauthenticated.Code != http.StatusUnauthorized {
		t.Fatalf("protected command allowed without login: %+v", unauthenticated)
	}
	login := roundTrip(t, connection, 1, map[string]any{"token": account.APIToken, "phone": "charlie"}, "login-1")
	assertCommandSuccess(t, login, "1", "login-1")
	if !login.CommandNumeric {
		t.Fatal("numeric WebSocket command was returned as a JSON string")
	}
	if login.UID != account.UserID || login.LoginToken != account.APIToken || login.RoomID != "0" || login.TokenValidTime != 1 {
		t.Fatalf("unexpected WebSocket login response: %+v", login)
	}
	afterLogin := roundTrip(t, connection, "1008", nil, "after-login")
	assertCommandSuccess(t, afterLogin, "1008", "after-login")

	header := http.Header{"Authorization": {"Bearer " + account.APIToken}}
	headerConnection := environment.dial(t, "", header)
	defer headerConnection.Close()
	headerResult := roundTrip(t, headerConnection, "1008", nil, "header-auth")
	assertCommandSuccess(t, headerResult, "1008", "header-auth")
}

type testInt64 int64

func (v *testInt64) UnmarshalJSON(contents []byte) error {
	var number int64
	if err := json.Unmarshal(contents, &number); err == nil {
		*v = testInt64(number)
		return nil
	}
	var text string
	if err := json.Unmarshal(contents, &text); err != nil {
		return err
	}
	parsed, err := strconv.ParseInt(text, 10, 64)
	if err != nil {
		return err
	}
	*v = testInt64(parsed)
	return nil
}

type wsTestResponse struct {
	Command         string               `json:"cmd"`
	CommandNumeric  bool                 `json:"-"`
	Code            int                  `json:"code"`
	Error           string               `json:"error"`
	RequestID       string               `json:"requestId"`
	Item            []model.GameServer   `json:"item"`
	Items           []model.ClubListItem `json:"items"`
	ClubID          testInt64            `json:"clubId"`
	UnreceivedCount int                  `json:"unreceivedCount"`
	DefaultGameCode bool                 `json:"defaultGameCode"`
	ClubPost        int                  `json:"clubPost"`
	GameCode        string               `json:"gameCode"`
	Results         json.RawMessage      `json:"RESULT"`
	PageSize        int                  `json:"pageSize"`
	Size            int                  `json:"size"`
	ClubName        string               `json:"clubName"`
	OwnerName       string               `json:"ownerName"`
	Gold            int64                `json:"gold"`
	Diamond         int64                `json:"diamond"`
	ToUserID        int64                `json:"toUserId"`
	CloseScoreInfo  int                  `json:"closeScoreInfo"`
	ClubRooms       string               `json:"clubRooms"`
	Events          []map[string]string  `json:"enentSet"`
	RoomSoleID      string               `json:"roomSoleId"`
	Rate            float64              `json:"rate"`
	Enabled         bool                 `json:"enabled"`
	UID             int64                `json:"uid"`
	LoginToken      string               `json:"loginToken"`
	TokenValidTime  int                  `json:"tokenValidTime"`
	RoomID          string               `json:"roomId"`
}

func (e *testEnvironment) register(t *testing.T, username, password string) tokenResponse {
	t.Helper()
	body, err := json.Marshal(map[string]any{"username": username, "password": password})
	if err != nil {
		t.Fatal(err)
	}
	response := e.request(t, http.MethodPost, "/api/register", "application/json", bytes.NewReader(body), http.StatusCreated)
	var tokens tokenResponse
	decodeMap(t, response, &tokens)
	return tokens
}

func (e *testEnvironment) request(t *testing.T, method, path, contentType string, body io.Reader, expectedStatus int) map[string]any {
	t.Helper()
	request, err := http.NewRequest(method, e.baseURL+path, body)
	if err != nil {
		t.Fatal(err)
	}
	if contentType != "" {
		request.Header.Set("Content-Type", contentType)
	}
	response, err := e.server.Client().Do(request)
	if err != nil {
		t.Fatal(err)
	}
	defer response.Body.Close()
	contents, err := io.ReadAll(io.LimitReader(response.Body, 2<<20))
	if err != nil {
		t.Fatal(err)
	}
	if response.StatusCode != expectedStatus {
		t.Fatalf("%s %s returned %d, expected %d: %s", method, path, response.StatusCode, expectedStatus, contents)
	}
	var decoded map[string]any
	if err := json.Unmarshal(contents, &decoded); err != nil {
		t.Fatalf("invalid JSON response: %v: %s", err, contents)
	}
	return decoded
}

func (e *testEnvironment) dial(t *testing.T, token string, header http.Header) *websocket.Conn {
	t.Helper()
	endpoint := "ws" + strings.TrimPrefix(e.baseURL, "http") + "/ws"
	if token != "" {
		endpoint += "?access_token=" + url.QueryEscape(token)
	}
	connection, response, err := websocket.DefaultDialer.Dial(endpoint, header)
	if err != nil {
		if response != nil {
			response.Body.Close()
		}
		t.Fatalf("WebSocket dial: %v", err)
	}
	return connection
}

func roundTrip(t *testing.T, connection *websocket.Conn, command any, payload any, requestID string) wsTestResponse {
	t.Helper()
	request := map[string]any{"cmd": command, "requestId": requestID}
	if payload != nil {
		request["data"] = payload
	}
	if err := connection.WriteJSON(request); err != nil {
		t.Fatal(err)
	}
	if err := connection.SetReadDeadline(time.Now().Add(5 * time.Second)); err != nil {
		t.Fatal(err)
	}
	var envelope struct {
		Command   json.RawMessage `json:"cmd"`
		RequestID string          `json:"requestId"`
		Data      json.RawMessage `json:"data"`
	}
	if err := connection.ReadJSON(&envelope); err != nil {
		t.Fatal(err)
	}
	var response wsTestResponse
	if err := json.Unmarshal(envelope.Data, &response); err != nil {
		t.Fatal(err)
	}
	var decodedCommand any
	if err := json.Unmarshal(envelope.Command, &decodedCommand); err != nil {
		t.Fatal(err)
	}
	response.Command = fmt.Sprint(decodedCommand)
	response.CommandNumeric = len(envelope.Command) > 0 && envelope.Command[0] != '"'
	response.RequestID = envelope.RequestID
	return response
}

// TestRoomTicketFlow 校验 1126 能按俱乐部牌桌的 roomSoleId 下发 roomId 与玩法标识，未知牌桌返回 404。
func TestRoomTicketFlow(t *testing.T) {
	environment := newTestEnvironment(t)
	account := environment.register(t, "ticketplayer", "ticket-password")
	connection := environment.dial(t, account.APIToken, nil)
	defer connection.Close()

	created := roundTrip(t, connection, "1101", map[string]any{"clubName": "进桌俱乐部"}, "create-1")
	assertCommandSuccess(t, created, "1101", "create-1")
	clubID := int64(created.ClubID)

	listed := roundTrip(t, connection, "1200", map[string]any{"clubId": clubID}, "rooms-1")
	assertCommandSuccess(t, listed, "1200", "rooms-1")
	var rooms []struct {
		RoomID     string `json:"roomId"`
		RoomSoleID string `json:"roomSoleId"`
		GameCode   string `json:"gameCode"`
	}
	if err := json.Unmarshal([]byte(listed.ClubRooms), &rooms); err != nil {
		t.Fatalf("invalid club rooms payload: %v", err)
	}
	if len(rooms) == 0 {
		t.Fatal("club has no rooms")
	}

	ticket := roundTrip(t, connection, "1126", map[string]any{"clubId": clubID, "roomSoleId": rooms[0].RoomSoleID}, "ticket-1")
	assertCommandSuccess(t, ticket, "1126", "ticket-1")
	if ticket.RoomID != rooms[0].RoomID || ticket.GameCode != rooms[0].GameCode {
		t.Fatalf("unexpected room ticket: %+v, want room %s game %s", ticket, rooms[0].RoomID, rooms[0].GameCode)
	}

	missing := roundTrip(t, connection, "1126", map[string]any{"clubId": clubID, "roomSoleId": "no-such-room"}, "ticket-2")
	if missing.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for unknown room, got %+v", missing)
	}
}

func assertCommandSuccess(t *testing.T, response wsTestResponse, command, requestID string) {
	t.Helper()
	if response.Code != 0 || response.Command != command || response.RequestID != requestID || response.Error != "" {
		t.Fatalf("unexpected command response: %+v", response)
	}
}

func decodeMap(t *testing.T, input map[string]any, target any) {
	t.Helper()
	contents, err := json.Marshal(input)
	if err != nil {
		t.Fatal(err)
	}
	if err := json.Unmarshal(contents, target); err != nil {
		t.Fatal(err)
	}
}

// TestXiapaiWebSocketFlow 走真实 WebSocket：加入吓牌桌、按推送轮转叫牌/跟注，直到 1722 小结算。
func TestXiapaiWebSocketFlow(t *testing.T) {
	environment := newTestEnvironment(t)
	tokens := environment.register(t, "xpplayer", "password-123")
	connection := environment.dial(t, tokens.APIToken, nil)
	defer connection.Close()

	send := func(command int, payload map[string]any) {
		if err := connection.WriteJSON(map[string]any{"cmd": command, "data": payload}); err != nil {
			t.Fatal(err)
		}
	}
	send(1706, map[string]any{"roomId": "100101", "clubId": 100001})

	seen := make(map[int]bool)
	history := make([]string, 0, 64)
	acted := 0
	deadline := time.Now().Add(45 * time.Second)
	for time.Now().Before(deadline) {
		if err := connection.SetReadDeadline(time.Now().Add(10 * time.Second)); err != nil {
			t.Fatal(err)
		}
		var envelope struct {
			Command int            `json:"cmd"`
			Data    map[string]any `json:"data"`
		}
		if err := connection.ReadJSON(&envelope); err != nil {
			t.Fatalf("read push: %v, history=%v", err, history)
		}
		seen[envelope.Command] = true
		history = append(history, fmt.Sprintf("%d:%v", envelope.Command, envelope.Data["code"]))
		if code, ok := envelope.Data["code"].(float64); ok && code != 0 {
			t.Fatalf("command %d failed: %+v, history=%v", envelope.Command, envelope.Data, history)
		}
		switch envelope.Command {
		case 1706:
			if code, _ := envelope.Data["code"].(float64); code != 0 {
				t.Fatalf("join failed: %+v", envelope.Data)
			}
			if roomID, _ := envelope.Data["roomId"].(string); roomID != "100101" {
				t.Fatalf("join roomId = %v", envelope.Data["roomId"])
			}
		case 1717:
			if jsonInt64(envelope.Data["callUserId"]) == tokens.UserID {
				send(1715, map[string]any{"callCardScore": 1})
				acted++
			}
		case 1716:
			if jsonInt64(envelope.Data["doUserId"]) == tokens.UserID {
				send(1718, map[string]any{"betScore": jsonInt64(envelope.Data["callCardScore"])})
				acted++
			}
		case 1719:
			if jsonInt64(envelope.Data["doUserId"]) == tokens.UserID {
				send(1718, map[string]any{"betScore": jsonInt64(envelope.Data["betScore"])})
				acted++
			}
		case 1721:
			if jsonInt64(envelope.Data["doUserId"]) == tokens.UserID {
				send(1718, map[string]any{"betScore": jsonInt64(envelope.Data["callScore"])})
				acted++
			}
		case 1722:
			if code, _ := envelope.Data["code"].(float64); code != 0 {
				t.Fatalf("settlement failed: %+v", envelope.Data)
			}
			for _, command := range []int{1706, 1711, 1712, 1713, 1714, 1717, 1722} {
				if !seen[command] {
					t.Fatalf("missing push %d (seen=%v, acted=%d)", command, seen, acted)
				}
			}
			if acted == 0 {
				t.Fatal("player never got to act")
			}
			return
		}
	}
	t.Fatalf("round not settled, seen=%v", seen)
}

func jsonInt64(value any) int64 {
	switch typed := value.(type) {
	case float64:
		return int64(typed)
	case int64:
		return typed
	case int:
		return int64(typed)
	case json.Number:
		parsed, _ := typed.Int64()
		return parsed
	default:
		return 0
	}
}
