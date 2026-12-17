package server

import (
	"encoding/json"
	"net/http"
	"testing"

	"github.com/gorilla/websocket"
)

type clubRoomJSON struct {
	RoomID     string  `json:"roomId"`
	RoomSoleID string  `json:"roomSoleId"`
	GameCode   string  `json:"gameCode"`
	MaxPlayer  int     `json:"maxPlayer"`
	RuleInfo   string  `json:"ruleInfo"`
	Rate       float64 `json:"rate"`
}

func readClubRooms(t *testing.T, connection *websocket.Conn, clubID int64, tag string) []clubRoomJSON {
	t.Helper()
	response := roundTrip(t, connection, "1200", map[string]any{"clubId": clubID}, tag)
	assertCommandSuccess(t, response, "1200", tag)
	var rooms []clubRoomJSON
	if err := json.Unmarshal([]byte(response.ClubRooms), &rooms); err != nil {
		t.Fatalf("invalid club rooms %s: %v", response.ClubRooms, err)
	}
	return rooms
}

func findRoom(rooms []clubRoomJSON, soleID string) (clubRoomJSON, bool) {
	for _, room := range rooms {
		if room.RoomSoleID == soleID {
			return room, true
		}
	}
	return clubRoomJSON{}, false
}

// TestClubTableManagement 覆盖俱乐部创建人的牌桌管理：改参数/抽水、加桌、删桌、切玩法，以及非群主越权。
func TestClubTableManagement(t *testing.T) {
	environment := newTestEnvironment(t)
	owner := environment.register(t, "table-owner", "owner-password")
	outsider := environment.register(t, "table-outsider", "outsider-password")

	ownerConn := environment.dial(t, owner.APIToken, nil)
	defer ownerConn.Close()
	created := roundTrip(t, ownerConn, "1101", map[string]any{"clubName": "牌桌俱乐部"}, "create-1")
	assertCommandSuccess(t, created, "1101", "create-1")
	clubID := int64(created.ClubID)

	rooms := readClubRooms(t, ownerConn, clubID, "rooms-1")
	if len(rooms) != 0 {
		t.Fatalf("expected no default tables, got %d", len(rooms))
	}

	// 0) 群主新增一张吓牌桌，作为后续改参数/切玩法的对象（牌桌已改为一律手动新增）
	first := roundTrip(t, ownerConn, "1192", map[string]any{"clubId": clubID, "gameCode": "xiapai"}, "add-first")
	assertCommandSuccess(t, first, "1192", "add-first")
	target := clubRoomJSON{RoomID: first.RoomID, RoomSoleID: first.RoomSoleID, GameCode: first.GameCode}
	if target.RoomSoleID == "" {
		t.Fatalf("no xiapai table after add: %+v", first)
	}

	// 1) 群主改牌桌参数与抽水比例
	saved := roundTrip(t, ownerConn, "1155", map[string]any{
		"clubId": clubID, "roomSoleId": target.RoomSoleID, "gameCode": "xiapai",
		"difen": 9, "baNum": 6, "rate": 0.1,
	}, "save-1")
	assertCommandSuccess(t, saved, "1155", "save-1")
	if saved.RoomSoleID != target.RoomSoleID || saved.Rate != 0.1 {
		t.Fatalf("unexpected save response: %+v", saved)
	}

	rooms = readClubRooms(t, ownerConn, clubID, "rooms-2")
	updated, ok := findRoom(rooms, target.RoomSoleID)
	if !ok {
		t.Fatalf("configured table disappeared: %s", target.RoomSoleID)
	}
	var rule map[string]any
	if err := json.Unmarshal([]byte(updated.RuleInfo), &rule); err != nil {
		t.Fatalf("invalid ruleInfo %s: %v", updated.RuleInfo, err)
	}
	if rule["difen"] != float64(9) || rule["baNum"] != float64(6) || rule["rate"] != 0.1 || updated.Rate != 0.1 {
		t.Fatalf("rule override not applied: %+v rule=%v", updated, rule)
	}

	// 2) 非群主越权被拒绝
	outsiderConn := environment.dial(t, outsider.APIToken, nil)
	defer outsiderConn.Close()
	denied := roundTrip(t, outsiderConn, "1155", map[string]any{
		"clubId": clubID, "roomSoleId": target.RoomSoleID, "gameCode": "xiapai", "difen": 3,
	}, "save-denied")
	if denied.Code != http.StatusBadRequest && denied.Code != http.StatusUnauthorized && denied.Code != http.StatusForbidden {
		t.Fatalf("outsider was allowed to manage club table: %+v", denied)
	}

	// 3) 群主添加牌桌
	added := roundTrip(t, ownerConn, "1192", map[string]any{"clubId": clubID, "gameCode": "mahjong"}, "add-1")
	assertCommandSuccess(t, added, "1192", "add-1")
	if added.RoomSoleID == "" || added.RoomID == "" || added.GameCode != "mahjong" {
		t.Fatalf("unexpected add response: %+v", added)
	}
	rooms = readClubRooms(t, ownerConn, clubID, "rooms-3")
	if len(rooms) != 2 {
		t.Fatalf("expected 2 tables after add, got %d", len(rooms))
	}
	if _, ok := findRoom(rooms, added.RoomSoleID); !ok {
		t.Fatalf("added table missing from list: %s", added.RoomSoleID)
	}

	// 4) 新桌可以正常申请进桌令牌
	ticket := roundTrip(t, ownerConn, "1126", map[string]any{"clubId": clubID, "roomSoleId": added.RoomSoleID}, "ticket-1")
	assertCommandSuccess(t, ticket, "1126", "ticket-1")
	if ticket.RoomID != added.RoomID || ticket.GameCode != "mahjong" {
		t.Fatalf("unexpected ticket for added table: %+v", ticket)
	}

	// 5) 群主删除牌桌
	deleted := roundTrip(t, ownerConn, "1193", map[string]any{"clubId": clubID, "roomSoleId": added.RoomSoleID}, "delete-1")
	assertCommandSuccess(t, deleted, "1193", "delete-1")
	rooms = readClubRooms(t, ownerConn, clubID, "rooms-4")
	if len(rooms) != 1 {
		t.Fatalf("expected 1 table after delete, got %d", len(rooms))
	}
	if _, ok := findRoom(rooms, added.RoomSoleID); ok {
		t.Fatalf("deleted table still listed: %s", added.RoomSoleID)
	}

	// 6) 群主切换牌桌玩法
	switched := roundTrip(t, ownerConn, "1152", map[string]any{
		"clubId": clubID, "roomSoleId": target.RoomSoleID, "gameCode": "paodekuai",
	}, "switch-1")
	assertCommandSuccess(t, switched, "1152", "switch-1")
	rooms = readClubRooms(t, ownerConn, clubID, "rooms-5")
	switchedRoom, ok := findRoom(rooms, target.RoomSoleID)
	if !ok || switchedRoom.GameCode != "paodekuai" || switchedRoom.MaxPlayer != 3 {
		t.Fatalf("table game switch not applied: %+v", switchedRoom)
	}
	if switchedRoom.RoomID != target.RoomID {
		t.Fatalf("room id changed after game switch: %s -> %s", target.RoomID, switchedRoom.RoomID)
	}
}
