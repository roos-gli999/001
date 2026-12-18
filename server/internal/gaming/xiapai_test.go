package gaming

import (
	"sync"
	"testing"
	"time"

	"xixiangfeng.local/server/internal/model"
)

type pushRecord struct {
	UserID  int64
	Command string
	Data    map[string]any
}

type recordingPusher struct {
	mu      sync.Mutex
	records []pushRecord
}

func (p *recordingPusher) Push(userID int64, command string, data map[string]any) {
	p.mu.Lock()
	defer p.mu.Unlock()
	copied := make(map[string]any, len(data))
	for key, value := range data {
		copied[key] = value
	}
	p.records = append(p.records, pushRecord{UserID: userID, Command: command, Data: copied})
}

func (p *recordingPusher) find(userID int64, command string) (map[string]any, bool) {
	p.mu.Lock()
	defer p.mu.Unlock()
	for _, record := range p.records {
		if record.UserID == userID && record.Command == command {
			return record.Data, true
		}
	}
	return nil, false
}

func (p *recordingPusher) count(command string) int {
	p.mu.Lock()
	defer p.mu.Unlock()
	total := 0
	for _, record := range p.records {
		if record.Command == command {
			total++
		}
	}
	return total
}

func TestJoinStartsXiapaiRound(t *testing.T) {
	pusher := &recordingPusher{}
	service := NewService(pusher)
	user := model.PublicUser{ID: 1001, NickName: "测试玩家"}

	result, err := service.Handle(user, "1706", []byte(`{"roomId":"100101","clubId":100001}`))
	if err != nil {
		t.Fatalf("join failed: %v", err)
	}
	// 正式上线不补机器人：第二个真人进桌才会开局。
	second := model.PublicUser{ID: 1002, NickName: "二号玩家"}
	if _, err := service.Handle(second, "1706", []byte(`{"roomId":"100101","clubId":100001}`)); err != nil {
		t.Fatalf("second join failed: %v", err)
	}
	payload, ok := result.(map[string]any)
	if !ok {
		t.Fatalf("join result type %T", result)
	}
	if payload["roomId"] != "100101" {
		t.Fatalf("roomId = %v, want 100101", payload["roomId"])
	}
	// 未开局回 0：客户端把 1~3 当“牌局进行中”，回 1 会导致等待阶段退不出房间。
	if payload["roomStatus"] != 0 {
		t.Fatalf("roomStatus = %v, want 0 (等待开局)", payload["roomStatus"])
	}

	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		service.mu.Lock()
		room := service.rooms["100101"]
		playing := room != nil && room.Phase == "playing"
		service.mu.Unlock()
		if playing {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}

	service.mu.Lock()
	room := service.rooms["100101"]
	if room == nil || room.game == nil {
		service.mu.Unlock()
		t.Fatal("round did not start")
	}
	game := room.game
	// 正式上线规则：不补机器人，1 个真人只会停在等待阶段，所以这里按牌桌人数坐满真人。
	if len(game.Seats) != 2 {
		service.mu.Unlock()
		t.Fatalf("seats = %d, want 2 (2 真人，不补机器人)", len(game.Seats))
	}
	for _, seat := range game.Seats {
		if len(seat.Holds) != 3 {
			service.mu.Unlock()
			t.Fatalf("seat %d holds %d cards, want 3", seat.Index, len(seat.Holds))
		}
	}
	service.mu.Unlock()

	for _, command := range []string{"1711", "1712", "1713", "1714", "1717"} {
		if _, ok := pusher.find(user.ID, command); !ok {
			t.Fatalf("missing push %s", command)
		}
	}
	if start, _ := pusher.find(user.ID, "1712"); start != nil {
		cards, _ := start["handCardsInfo"].(string)
		if len(cards) == 0 {
			t.Fatal("1712 handCardsInfo empty")
		}
	}
}

func TestXiapaiRoundSettlesAndBalances(t *testing.T) {
	pusher := &recordingPusher{}
	service := NewService(pusher)
	user := model.PublicUser{ID: 2002, NickName: "测试玩家"}

	if _, err := service.Handle(user, "1706", []byte(`{"roomId":"100102","clubId":100001}`)); err != nil {
		t.Fatalf("join failed: %v", err)
	}
	// 正式上线不补机器人：再进一个真人凑够 2 人开局。
	secondUser := model.PublicUser{ID: 2003, NickName: "二号玩家"}
	if _, err := service.Handle(secondUser, "1706", []byte(`{"roomId":"100102","clubId":100001}`)); err != nil {
		t.Fatalf("second join failed: %v", err)
	}

	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		service.mu.Lock()
		room := service.rooms["100102"]
		playing := room != nil && room.Phase == "playing"
		service.mu.Unlock()
		if playing {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}

	service.mu.Lock()
	room := service.rooms["100102"]
	if room == nil || room.game == nil {
		service.mu.Unlock()
		t.Fatal("round did not start")
	}
	game := room.game
	service.mu.Unlock()

	for step := 0; step < 300; step++ {
		service.mu.Lock()
		if game.Over {
			service.mu.Unlock()
			break
		}
		if game.Turn < 0 || game.Turn >= len(game.Seats) {
			service.mu.Unlock()
			break
		}
		seat := game.Seats[game.Turn]
		switch {
		case seat.Bot:
			service.autoAct(room, game, seat)
		case game.AwaitingBet:
			service.performCall(room, game, seat, 1)
		case game.CurrentBet > 0:
			service.performFollow(room, game, seat)
		default:
			service.performCall(room, game, seat, 1)
		}
		service.mu.Unlock()
		time.Sleep(2 * time.Millisecond)
	}

	service.mu.Lock()
	over := game.Over
	total := 0
	for _, player := range room.Players {
		total += player.Score
	}
	holds := make([]int, 0, len(game.Seats))
	for _, seat := range game.Seats {
		holds = append(holds, len(seat.Holds))
	}
	service.mu.Unlock()

	if !over {
		t.Fatal("round did not settle")
	}
	if total != 0 {
		t.Fatalf("score sum = %d, want 0 (零和)", total)
	}
	if _, ok := pusher.find(user.ID, "1722"); !ok {
		t.Fatal("missing 1722 settlement push")
	}
	if _, ok := pusher.find(user.ID, "1729"); !ok {
		t.Fatal("missing 1729 score push")
	}
	for index, count := range holds {
		if count < 2 || count > 5 {
			t.Fatalf("seat %d holds %d cards, want 2..5", index, count)
		}
	}
}

func TestCallRejectsOutOfTurn(t *testing.T) {
	pusher := &recordingPusher{}
	service := NewService(pusher)
	user := model.PublicUser{ID: 3003, NickName: "测试玩家"}

	if _, err := service.Handle(user, "1706", []byte(`{"roomId":"100103"}`)); err != nil {
		t.Fatalf("join failed: %v", err)
	}
	// 正式上线不补机器人：再进一个真人凑够 2 人开局。
	secondUser := model.PublicUser{ID: 3004, NickName: "二号玩家"}
	if _, err := service.Handle(secondUser, "1706", []byte(`{"roomId":"100103"}`)); err != nil {
		t.Fatalf("second join failed: %v", err)
	}
	deadline := time.Now().Add(3 * time.Second)
	for time.Now().Before(deadline) {
		service.mu.Lock()
		room := service.rooms["100103"]
		playing := room != nil && room.Phase == "playing"
		service.mu.Unlock()
		if playing {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}

	service.mu.Lock()
	room := service.rooms["100103"]
	game := room.game
	mine := game.seatByUserID(user.ID)
	otherTurn := game.Turn != mine.Index
	service.mu.Unlock()

	if !otherTurn {
		t.Skip("本轮恰好由真人先叫牌，跳过越权校验")
	}
	if _, err := service.Handle(user, "1715", []byte(`{"callCardScore":1}`)); err == nil {
		t.Fatal("out-of-turn call should fail")
	}
}
