package server

// 四个新玩法（十三水/跑得快/豹子/麻将）的 WebSocket 端到端流程测试。
//
// 复用 integration_test.go 里的 newTestEnvironment / register / dial，以及
// TestXiapaiWebSocketFlow 确立的读写约定：
//   - 发命令：{"cmd": N, "data": {...}}
//   - 收推送/回执：{"cmd": N, "data": {...}}，data.code != 0 一律视为失败。
//
// 房号规则见 gaming/service.go 的 gameCodeOfRoom：100001 + gameIndex*15 + index，
// gameIndex 顺序为 xiapai/baozi/paodekuai/mahjong/shisanshui。

import (
	"encoding/json"
	"fmt"
	"os"
	"sort"
	"strings"
	"testing"
	"time"

	"github.com/gorilla/websocket"

	"xixiangfeng.local/server/internal/store"
)

// flowSession 记录一次牌局会话的命令历史，便于失败时定位卡在哪一步。
type flowSession struct {
	t       *testing.T
	conn    *websocket.Conn
	userID  int64
	seen    map[int]bool
	history []string
}

func newFlowSession(t *testing.T, connection *websocket.Conn, userID int64) *flowSession {
	t.Helper()
	return &flowSession{t: t, conn: connection, userID: userID, seen: make(map[int]bool)}
}

func (f *flowSession) send(command int, payload map[string]any) {
	f.t.Helper()
	request := map[string]any{"cmd": command}
	if payload != nil {
		request["data"] = payload
	}
	if err := f.conn.WriteJSON(request); err != nil {
		f.t.Fatalf("write command %d: %v, history=%v", command, err, f.history)
	}
	f.history = append(f.history, fmt.Sprintf(">%d", command))
}

// read 读一条服务端消息；data.code != 0 直接失败并打印命令序列。
func (f *flowSession) read(timeout time.Duration) (int, map[string]any) {
	f.t.Helper()
	if err := f.conn.SetReadDeadline(time.Now().Add(timeout)); err != nil {
		f.t.Fatalf("set read deadline: %v", err)
	}
	var envelope struct {
		Command int            `json:"cmd"`
		Data    map[string]any `json:"data"`
	}
	if err := f.conn.ReadJSON(&envelope); err != nil {
		f.t.Fatalf("read push: %v, history=%v", err, f.history)
	}
	if envelope.Data == nil {
		envelope.Data = map[string]any{}
	}
	f.seen[envelope.Command] = true
	f.history = append(f.history, fmt.Sprintf("%d:%v", envelope.Command, envelope.Data["code"]))
	if code, ok := envelope.Data["code"].(float64); ok && code != 0 {
		f.t.Fatalf("command %d returned code %v: %+v, history=%v", envelope.Command, code, envelope.Data, f.history)
	}
	return envelope.Command, envelope.Data
}

func (f *flowSession) requireSeen(commands ...int) {
	f.t.Helper()
	for _, command := range commands {
		if !f.seen[command] {
			f.t.Fatalf("missing push %d, history=%v", command, f.history)
		}
	}
}

func flowString(data map[string]any, key string) string {
	value, _ := data[key].(string)
	return value
}

func flowInt(data map[string]any, key string) int64 { return jsonInt64(data[key]) }

// flowCards 解析客户端逗号串牌列表（"0" 与空串表示没有牌）。
func flowCards(raw string) []int {
	cards := make([]int, 0, 16)
	current := 0
	hasDigit := false
	flush := func() {
		if hasDigit && current > 0 {
			cards = append(cards, current)
		}
		current, hasDigit = 0, false
	}
	for _, ch := range raw {
		if ch >= '0' && ch <= '9' {
			current = current*10 + int(ch-'0')
			hasDigit = true
			continue
		}
		flush()
	}
	flush()
	return cards
}

func flowRemoveCards(holds, cards []int) ([]int, bool) {
	rest := append([]int(nil), holds...)
	for _, card := range cards {
		index := -1
		for i, own := range rest {
			if own == card {
				index = i
				break
			}
		}
		if index < 0 {
			return rest, false
		}
		rest = append(rest[:index], rest[index+1:]...)
	}
	return rest, true
}

// flowSumField 累加一组对象里某个数值字段的总和。
func flowSumField(items []any, field string) (int64, int) {
	total := int64(0)
	count := 0
	for _, raw := range items {
		item, ok := raw.(map[string]any)
		if !ok {
			continue
		}
		total += jsonInt64(item[field])
		count++
	}
	return total, count
}

// TestShiSanShuiWebSocketFlow：进房 → 3712 手牌 → 3733 推荐摆法 → 3719 提交摆牌 → 3722 比牌结算 + 3729 总分。
func TestShiSanShuiWebSocketFlow(t *testing.T) {
	started := time.Now()
	environment := newTestEnvironment(t)
	tokens := environment.register(t, "sssplayer", "password-123")
	connection := environment.dial(t, tokens.APIToken, nil)
	defer connection.Close()

	session := newFlowSession(t, connection, tokens.UserID)
	session.send(3706, map[string]any{"roomId": "100161", "clubId": 100001})

	recommended, submitted := false, false
	settled, scored := false, false
	deadline := time.Now().Add(60 * time.Second)
	for time.Now().Before(deadline) {
		command, data := session.read(15 * time.Second)
		switch command {
		case 3706:
			if roomID := flowString(data, "roomId"); roomID != "100161" {
				t.Fatalf("join roomId = %q, want 100161, history=%v", roomID, session.history)
			}
		case 3712:
			var info struct {
				HandCardsInfo string `json:"handCardsInfo"`
				CommonType    []int  `json:"commonType"`
				SpeType       int    `json:"speType"`
			}
			if err := json.Unmarshal([]byte(flowString(data, "RESULT")), &info); err != nil {
				t.Fatalf("decode 3712 RESULT: %v, history=%v", err, session.history)
			}
			hand := flowCards(info.HandCardsInfo)
			if len(hand) != 13 {
				t.Fatalf("3712 hand size = %d, want 13 (raw=%q)", len(hand), info.HandCardsInfo)
			}
			if !recommended {
				session.send(3733, map[string]any{})
				recommended = true
			}
		case 3733:
			list, _ := data["arrangeList"].([]any)
			if len(list) == 0 {
				t.Fatalf("3733 returned no plan: %+v, history=%v", data, session.history)
			}
			plan, _ := list[0].(map[string]any)
			head := flowCards(flowString(plan, "cardIdStr1"))
			mid := flowCards(flowString(plan, "cardIdStr2"))
			tail := flowCards(flowString(plan, "cardIdStr3"))
			if len(head) != 3 || len(mid) != 5 || len(tail) != 5 {
				t.Fatalf("bad plan sizes %d/%d/%d: %+v, history=%v", len(head), len(mid), len(tail), plan, session.history)
			}
			// 推荐牌型面板要用 cardType1/2/3 显示三道牌型名，缺了会显示成三个问号。
			for _, key := range []string{"cardType1", "cardType2", "cardType3"} {
				if flowInt(plan, key) <= 0 {
					t.Fatalf("3733 plan 缺少 %s: %+v, history=%v", key, plan, session.history)
				}
			}
			if !submitted {
				session.send(3719, map[string]any{
					"cardIdStr1":  head,
					"cardIdStr2":  mid,
					"cardIdStr3":  tail,
					"speCardType": 0,
				})
				submitted = true
			}
		case 3722:
			var results []struct {
				UserID     int64 `json:"userId"`
				TotalScore int64 `json:"totalScore"`
			}
			if err := json.Unmarshal([]byte(flowString(data, "RESULT")), &results); err != nil {
				t.Fatalf("decode 3722 RESULT: %v, history=%v", err, session.history)
			}
			if len(results) != 4 {
				t.Fatalf("3722 settled %d seats, want 4, history=%v", len(results), session.history)
			}
			total := int64(0)
			for _, result := range results {
				total += result.TotalScore
			}
			if total != 0 {
				t.Fatalf("3722 scores are not zero-sum: total=%d results=%+v", total, results)
			}
			settled = true
		case 3729:
			items, _ := data["scoreInfo"].([]any)
			if len(items) != 4 {
				t.Fatalf("3729 scoreInfo has %d entries, want 4: %+v, history=%v", len(items), data, session.history)
			}
			sum, _ := flowSumField(items, "score")
			if sum != 0 {
				t.Fatalf("3729 total score is not zero-sum: %d (%+v)", sum, items)
			}
			scored = true
		}
		if settled && scored {
			break
		}
	}
	if !settled || !scored {
		t.Fatalf("十三水未结算: settled=%v scored=%v seen=%v history=%v", settled, scored, session.seen, session.history)
	}
	session.requireSeen(3706, 3712, 3733, 3719, 3722, 3729)
	if !submitted {
		t.Fatalf("never submitted an arrangement, history=%v", session.history)
	}
	t.Logf("十三水单局流程通过，用时 %s", time.Since(started).Round(time.Millisecond))
}

// TestPaoDeKuaiWebSocketFlow：进房 → 6752 手牌 → 按 6732 提示出牌/不要 → 6761 小结算。
func TestPaoDeKuaiWebSocketFlow(t *testing.T) {
	started := time.Now()
	environment := newTestEnvironment(t)
	tokens := environment.register(t, "pdkplayer", "password-123")
	connection := environment.dial(t, tokens.APIToken, nil)
	defer connection.Close()

	session := newFlowSession(t, connection, tokens.UserID)
	session.send(6712, map[string]any{"roomId": "100131", "clubId": 100001})

	var holds []int
	freePlay := true
	lastAction := 0           // 上一手出牌的 actionType（0/1 表示没有可跟的牌）
	lastSingle := 0           // 上一手是单牌时的点数
	lastBomb := flowPdkBomb{} // 上一手是炸弹时的等级与点数
	lastIsBomb := false
	played := 0
	stalls := 0 // 无法主动跟上、只能等服务端 15s 托管的次数
	actionSeq := 0
	settled := false
	deadline := time.Now().Add(90 * time.Second)
	for time.Now().Before(deadline) && !settled {
		// 服务端真人操作超时是 15s，读超时留足余量避免自己先超时。
		command, data := session.read(30 * time.Second)
		switch command {
		case 6712:
			if roomID := flowString(data, "roomId"); roomID != "100131" {
				t.Fatalf("join roomId = %q, want 100131, history=%v", roomID, session.history)
			}
		case 6752:
			holds = flowCards(flowString(data, "handCards"))
			if len(holds) != 16 {
				t.Fatalf("6752 hand size = %d, want 16 (raw=%q)", len(holds), flowString(data, "handCards"))
			}
		case 6751:
			// 首局不推 6732，先手只能从 6751 的 RESULT.userId 得知自己先出牌。
			result, _ := data["RESULT"].(map[string]any)
			if result == nil || jsonInt64(result["userId"]) != tokens.UserID || len(holds) == 0 {
				continue
			}
			freePlay, lastAction, lastSingle, lastIsBomb = true, 0, 0, false
			actionSeq++
			session.send(6731, map[string]any{
				"tobeCardIds":    fmt.Sprintf("%d", flowWeakestCard(holds)),
				"clientActionId": fmt.Sprintf("pdk-first-%d", actionSeq),
			})
		case 6732:
			actionType := int(flowInt(data, "actionType"))
			fromUserID := flowInt(data, "fromUserId")
			cards := flowCards(flowString(data, "tobeCardIds"))
			if fromUserID == tokens.UserID && actionType != 0 && actionType != 1 {
				rest, ok := flowRemoveCards(holds, cards)
				if !ok {
					t.Fatalf("我的出牌 %v 不在手牌 %v 里, history=%v", cards, holds, session.history)
				}
				holds = rest
				played++
			}
			switch {
			case actionType == 1 && flowInt(data, "isFreeOut") == 1:
				// 一圈都不要，上一手作废，轮到上一手出牌者自由出牌。
				freePlay, lastAction, lastSingle, lastIsBomb = true, 0, 0, false
			case actionType != 0 && actionType != 1:
				freePlay, lastSingle, lastIsBomb = false, 0, false
				lastAction = actionType
				if actionType == 11 && len(cards) == 1 {
					lastSingle = flowPdkRank(cards[0])
				}
				if actionType == 71 {
					if bomb, ok := flowPdkBombOf(cards); ok {
						lastBomb, lastIsBomb = bomb, true
					}
				}
			}
			if flowInt(data, "nextUserId") != tokens.UserID || len(holds) == 0 {
				continue
			}
			if freePlay {
				actionSeq++
				session.send(6731, map[string]any{
					"tobeCardIds":    fmt.Sprintf("%d", flowWeakestCard(holds)),
					"clientActionId": fmt.Sprintf("pdk-free-%d", actionSeq),
				})
				continue
			}
			if flowInt(data, "nextCanFollow") == 0 {
				actionSeq++
				session.send(6731, map[string]any{
					"tobeCardIds":    "0",
					"clientActionId": fmt.Sprintf("pdk-pass-%d", actionSeq),
				})
				continue
			}
			// 电脑只用「单牌」和「炸弹」两种牌型跟牌（见 findPdkAutoPlay/findPdkBeat），
			// 这里按同样的两种牌型构造跟牌；构造不出来就让服务端 15s 托管兜底。
			playedCards := []int(nil)
			switch {
			case lastAction == 11 && lastSingle > 0:
				if card, ok := flowBeatSingle(holds, lastSingle); ok {
					playedCards = []int{card}
				}
			case lastIsBomb:
				for _, candidate := range flowPdkBombCandidates(holds) {
					bomb, ok := flowPdkBombOf(candidate)
					if ok && flowPdkBombBeats(bomb, lastBomb) {
						playedCards = candidate
						break
					}
				}
			}
			if len(playedCards) == 0 {
				stalls++
				continue
			}
			actionSeq++
			session.send(6731, map[string]any{
				"tobeCardIds":    flowJoinCards(playedCards),
				"clientActionId": fmt.Sprintf("pdk-beat-%d", actionSeq),
			})
		case 6761:
			items, _ := data["userScoreInfo"].([]any)
			if len(items) != 3 {
				t.Fatalf("6761 userScoreInfo has %d entries, want 3: %+v, history=%v", len(items), data, session.history)
			}
			sum, _ := flowSumField(items, "score")
			if sum != 0 {
				t.Fatalf("6761 scores are not zero-sum: %d (%+v)", sum, items)
			}
			settled = true
		}
	}
	if !settled {
		t.Fatalf("跑得快未结算: played=%d holds=%v seen=%v history=%v", played, holds, session.seen, session.history)
	}
	session.requireSeen(6712, 6752, 6732, 6761)
	if played == 0 {
		t.Fatalf("玩家整局没有出过牌, history=%v", session.history)
	}
	t.Logf("跑得快单局流程通过，出牌 %d 次，托管兜底 %d 次，用时 %s", played, stalls, time.Since(started).Round(time.Millisecond))
}

// flowPdkRank 与 gaming.pdkRank 保持一致：A=14，其余按点数（2 由本玩法当作最小单牌）。
func flowPdkRank(card int) int {
	point := card % 100
	switch point {
	case 1:
		return 14
	case 2:
		return 15
	}
	return point
}

// flowWeakestCard 自由出牌时挑点数最小的单牌。
func flowWeakestCard(holds []int) int {
	best, bestRank := 0, 0
	for _, card := range holds {
		rank := flowPdkRank(card)
		if best == 0 || rank < bestRank || (rank == bestRank && card < best) {
			best, bestRank = card, rank
		}
	}
	return best
}

// flowBeatSingle 找一张点数大于 lastRank 的单牌里最小的那张。
func flowBeatSingle(holds []int, lastRank int) (int, bool) {
	best, bestRank := 0, 0
	for _, card := range holds {
		rank := flowPdkRank(card)
		if rank <= lastRank {
			continue
		}
		if best == 0 || rank < bestRank || (rank == bestRank && card < best) {
			best, bestRank = card, rank
		}
	}
	return best, best != 0
}

// flowPdkBomb 是一手炸弹的等级与点数（等级含义同 gaming.identifyPdkCards 的 BombLevel）。
type flowPdkBomb struct {
	level int
	key   int
}

// flowPdkBombOf 按 gaming.identifyPdkCards 的炸弹规则识别 4/5 张牌。
func flowPdkBombOf(cards []int) (flowPdkBomb, bool) {
	counts := make(map[int]int, len(cards))
	for _, card := range cards {
		counts[flowPdkRank(card)]++
	}
	fourKey := 0
	for rank, count := range counts {
		if count == 4 {
			fourKey = rank
		}
	}
	switch len(cards) {
	case 4:
		if counts[14] >= 3 {
			return flowPdkBomb{level: 2, key: 14}, true
		}
		if fourKey > 0 {
			return flowPdkBomb{level: 1, key: fourKey}, true
		}
	case 5:
		if fourKey > 0 {
			return flowPdkBomb{level: 0, key: fourKey}, true
		}
	}
	return flowPdkBomb{}, false
}

// flowPdkBombBeats 与 gaming.canBeatPdk 的炸弹比较一致：先比等级再比点数。
func flowPdkBombBeats(next, previous flowPdkBomb) bool {
	if next.level != previous.level {
		return next.level > previous.level
	}
	return next.key > previous.key
}

// flowPdkBombCandidates 列出手里能打出的炸弹（四张同点，或三张 A 带一张散牌）。
func flowPdkBombCandidates(holds []int) [][]int {
	byRank := make(map[int][]int, len(holds))
	ranks := make([]int, 0, len(holds))
	for _, card := range holds {
		rank := flowPdkRank(card)
		if _, ok := byRank[rank]; !ok {
			ranks = append(ranks, rank)
		}
		byRank[rank] = append(byRank[rank], card)
	}
	sort.Ints(ranks)
	candidates := make([][]int, 0, 2)
	for _, rank := range ranks {
		group := byRank[rank]
		if rank == 14 && len(group) >= 3 {
			for _, other := range ranks {
				if other == 14 || len(byRank[other]) == 0 {
					continue
				}
				candidates = append(candidates, []int{group[0], group[1], group[2], byRank[other][0]})
				break
			}
		}
		if len(group) >= 4 {
			candidates = append(candidates, append([]int(nil), group[:4]...))
		}
	}
	return candidates
}

// flowJoinCards 把牌数组编码回客户端逗号串。
func flowJoinCards(cards []int) string {
	parts := make([]string, len(cards))
	for i, card := range cards {
		parts[i] = fmt.Sprintf("%d", card)
	}
	return strings.Join(parts, ",")
}

// TestBaoZiWebSocketFlow：进房 1405 → 1414 快照 → 1410 不抢庄 → 1418 买 0 份 → 1416 亮牌 → 1413 单局结算。
func TestBaoZiWebSocketFlow(t *testing.T) {
	started := time.Now()
	environment := newTestEnvironment(t)
	tokens := environment.register(t, "bzplayer", "password-123")
	connection := environment.dial(t, tokens.APIToken, nil)
	defer connection.Close()

	session := newFlowSession(t, connection, tokens.UserID)
	session.send(1405, map[string]any{"roomId": "100116", "clubId": 100001})

	mySit := int64(-1)
	bankerSit := int64(-1)
	robbed, bought, revealed := false, false, false
	settled := false
	deadline := time.Now().Add(60 * time.Second)
	for time.Now().Before(deadline) && !settled {
		command, data := session.read(20 * time.Second)
		switch command {
		case 1405:
			if roomID := flowString(data, "roomId"); roomID != "100116" {
				t.Fatalf("join roomId = %q, want 100116, history=%v", roomID, session.history)
			}
		case 1414:
			if seat, ok := data["seat"]; ok {
				mySit = jsonInt64(seat)
			}
		case 1415:
			bankerSit = flowInt(data, "seat")
		case 1419:
			// 只有非庄家的真人会收到 num>0 的买牌提示。
			if !bought && flowInt(data, "num") > 0 {
				session.send(1418, map[string]any{"num": 0})
				bought = true
			}
		case 1421:
			if !robbed {
				session.send(1410, map[string]any{"banker": 2})
				robbed = true
			}
		case 1402:
			switch int(flowInt(data, "roundStage")) {
			case 1: // 抢庄
				if !robbed {
					session.send(1410, map[string]any{"banker": 2})
					robbed = true
				}
			case 5: // 搓牌/亮牌
				if !revealed {
					session.send(1416, map[string]any{})
					revealed = true
				}
			}
		case 1412:
			// 自己的两张暗牌到手，立即亮牌，避免等 15s 超时。
			if !revealed {
				session.send(1416, map[string]any{})
				revealed = true
			}
		case 1413:
			items, _ := data["info"].([]any)
			if len(items) != 6 {
				t.Fatalf("1413 info has %d entries, want 6: %+v, history=%v", len(items), data, session.history)
			}
			sum, _ := flowSumField(items, "winScore")
			if sum != 0 {
				t.Fatalf("1413 winScore is not zero-sum: %d (%+v)", sum, items)
			}
			settled = true
		}
	}
	if !settled {
		t.Fatalf("豹子未结算: robbed=%v bought=%v revealed=%v mySit=%d bankerSit=%d seen=%v history=%v",
			robbed, bought, revealed, mySit, bankerSit, session.seen, session.history)
	}
	session.requireSeen(1405, 1402, 1414, 1413)
	if !robbed || !revealed {
		t.Fatalf("抢庄/亮牌阶段没有推进: robbed=%v revealed=%v history=%v", robbed, revealed, session.history)
	}
	if bankerSit == mySit && bought {
		t.Fatalf("庄家不应买牌: mySit=%d bankerSit=%d", mySit, bankerSit)
	}
	t.Logf("豹子单局流程通过，庄家座位 %d / 自己座位 %d，用时 %s", bankerSit, mySit, time.Since(started).Round(time.Millisecond))
}

// TestMahjongWebSocketFlow：进房 1212 → 1252 手牌 + 1253 发牌信息 + 1258 动作 → 1231 出牌。
func TestMahjongWebSocketFlow(t *testing.T) {
	started := time.Now()
	environment := newTestEnvironment(t)
	tokens := environment.register(t, "mjplayer", "password-123")
	connection := environment.dial(t, tokens.APIToken, nil)
	defer connection.Close()

	session := newFlowSession(t, connection, tokens.UserID)
	session.send(1212, map[string]any{"roomId": "100146", "clubId": 100001})

	var holds []int
	handSizes := map[int64]bool{}
	gotHand, gotFapai, gotActions := false, false, false
	discards, actionSeq := 0, 0
	deadline := time.Now().Add(60 * time.Second)
	for time.Now().Before(deadline) && discards < 2 {
		command, data := session.read(20 * time.Second)
		switch command {
		case 1212:
			if roomID := flowString(data, "roomId"); roomID != "100146" {
				t.Fatalf("join roomId = %q, want 100146, history=%v", roomID, session.history)
			}
		case 1252:
			holds = flowCards(flowString(data, "handCards"))
			if len(holds) != 16 && len(holds) != 17 {
				t.Fatalf("1252 hand size = %d, want 16 or 17 (raw=%q)", len(holds), flowString(data, "handCards"))
			}
			gotHand = true
		case 1253:
			info, _ := data["fapaiInfo"].([]any)
			if len(info) != 4 {
				t.Fatalf("1253 fapaiInfo has %d entries, want 4: %+v, history=%v", len(info), data, session.history)
			}
			for _, raw := range info {
				item, _ := raw.(map[string]any)
				handSizes[flowInt(item, "handCardsNum")] = true
			}
			gotFapai = true
		case 1258:
			gotActions = true
			var actions []map[string]any
			if err := json.Unmarshal([]byte(flowString(data, "actions")), &actions); err != nil || len(actions) == 0 {
				t.Fatalf("decode 1258 actions: %v, raw=%q history=%v", err, flowString(data, "actions"), session.history)
			}
			discardAction := flowMahjongAction(actions, 2)
			if discardAction == nil {
				// 响应窗口（吃/碰/杠/胡）：直接「过」，actionId=1 是客户端固定的过牌号。
				actionSeq++
				session.send(1231, map[string]any{
					"actionId":    1,
					"tobeCardIds": "",
					"requestId":   fmt.Sprintf("mj-pass-%d", actionSeq),
				})
				continue
			}
			if len(holds) == 0 {
				t.Fatalf("轮到自己出牌但手牌为空, history=%v", session.history)
			}
			actionSeq++
			session.send(1231, map[string]any{
				"actionId":    int(flowInt(discardAction, "actionId")),
				"tobeCardIds": fmt.Sprintf("%d", holds[0]),
				"requestId":   fmt.Sprintf("mj-discard-%d", actionSeq),
			})
		case 1232:
			if flowInt(data, "playerUserId") != tokens.UserID {
				continue
			}
			actionType := int(flowInt(data, "actionType"))
			cards := flowCards(flowString(data, "tobeCardIds"))
			switch actionType {
			case 1: // 自己摸牌
				holds = append(holds, cards...)
			case 2: // 自己出牌
				rest, ok := flowRemoveCards(holds, []int{int(flowInt(data, "cardId"))})
				if !ok {
					t.Fatalf("自己打出的牌 %v 不在手牌 %v 里, history=%v", data["cardId"], holds, session.history)
				}
				holds = rest
				discards++
			case 3, 4, 51, 52, 53: // 吃/碰/杠（本测试只过牌，正常不会走到）
				if rest, ok := flowRemoveCards(holds, cards); ok {
					holds = rest
				}
			}
		}
	}
	if !gotHand || !gotFapai || !gotActions {
		t.Fatalf("麻将开局推送不全: 1252=%v 1253=%v 1258=%v history=%v", gotHand, gotFapai, gotActions, session.history)
	}
	if !handSizes[16] || !handSizes[17] {
		t.Fatalf("1253 手牌张数异常（庄家 17、闲家 16）: %v", handSizes)
	}
	if discards == 0 {
		t.Fatalf("没有成功出过一次 1231 出牌, history=%v", session.history)
	}
	session.requireSeen(1212, 1252, 1253, 1258)
	t.Logf("麻将开局与出牌流程通过，出牌 %d 次，用时 %s", discards, time.Since(started).Round(time.Millisecond))
}

// TestMahjongClubRakePersistenceFlow 走真实俱乐部配置和 WebSocket 对局，核对赢家毛分、扣水净分及落盘抽水。
func TestMahjongClubRakePersistenceFlow(t *testing.T) {
	environment := newTestEnvironment(t)
	owner := environment.register(t, "mj-rake-owner", "password-123")
	connection := environment.dial(t, owner.APIToken, nil)
	defer connection.Close()

	created := roundTrip(t, connection, "1101", map[string]any{"clubName": "麻将抽水验收"}, "rake-create")
	assertCommandSuccess(t, created, "1101", "rake-create")
	clubID := int64(created.ClubID)
	// 牌桌改为群主手动新增，先建一张麻将桌再做抽水验收
	added := roundTrip(t, connection, "1192", map[string]any{"clubId": clubID, "gameCode": "mahjong"}, "rake-add")
	assertCommandSuccess(t, added, "1192", "rake-add")
	rooms := readClubRooms(t, connection, clubID, "rake-rooms")
	var table clubRoomJSON
	for _, room := range rooms {
		if room.GameCode == "mahjong" {
			table = room
			break
		}
	}
	if table.RoomID == "" {
		t.Fatalf("club %d has no mahjong table", clubID)
	}
	saved := roundTrip(t, connection, "11553", map[string]any{
		"clubId": clubID, "roomSoleId": table.RoomSoleID, "gameCode": "mahjong",
		"id": 0, "playType": "sansan", "mapaiNum": 0, "difen": 2, "zhangfen": 10,
		"baNum": 1, "chahua": 1, "tanpai": false, "sxe": true, "rate": 0.1,
		"limitEnter": 0, "autoReady": 0, "canVoice": 0, "limitFapai": 0,
		"commissionsMode": 1, "commissions": "[]", "isDissolve": 0,
	}, "rake-save")
	assertCommandSuccess(t, saved, "11553", "rake-save")
	if saved.Rate != 0.1 {
		t.Fatalf("saved rate = %v, want 0.1", saved.Rate)
	}

	session := newFlowSession(t, connection, owner.UserID)
	session.send(1212, map[string]any{"roomId": table.RoomID, "clubId": clubID})
	var holds []int
	var expectedTotal int64
	settled := false
	deadline := time.Now().Add(300 * time.Second)
	for time.Now().Before(deadline) && !settled {
		command, data := session.read(30 * time.Second)
		switch command {
		case 1252:
			holds = flowCards(flowString(data, "handCards"))
		case 1258:
			var actions []map[string]any
			if err := json.Unmarshal([]byte(flowString(data, "actions")), &actions); err != nil || len(actions) == 0 {
				t.Fatalf("decode 1258 actions: %v, raw=%q history=%v", err, flowString(data, "actions"), session.history)
			}
			chosen := flowMahjongAction(actions, 6)
			if chosen == nil {
				chosen = flowMahjongAction(actions, 2)
			}
			if chosen == nil {
				session.send(1231, map[string]any{"actionId": 1, "tobeCardIds": "", "requestId": "rake-pass"})
				continue
			}
			picks := ""
			if int(flowInt(chosen, "actionType")) == 2 {
				if len(holds) == 0 {
					t.Fatalf("轮到自己出牌但手牌为空, history=%v", session.history)
				}
				picks = fmt.Sprintf("%d", holds[0])
			}
			session.send(1231, map[string]any{
				"actionId": int(flowInt(chosen, "actionId")), "tobeCardIds": picks, "requestId": "rake-action",
			})
		case 1232:
			if flowInt(data, "playerUserId") != owner.UserID {
				continue
			}
			switch int(flowInt(data, "actionType")) {
			case 1:
				holds = append(holds, flowCards(flowString(data, "tobeCardIds"))...)
			case 2:
				rest, ok := flowRemoveCards(holds, []int{int(flowInt(data, "cardId"))})
				if !ok {
					t.Fatalf("自己打出的牌 %v 不在手牌 %v 里", data["cardId"], holds)
				}
				holds = rest
			}
		case 1261:
			huang, _ := data["huangzhuang"].(bool)
			var showdown []struct {
				UserID int64 `json:"userId"`
				Score  int64 `json:"score"`
			}
			if err := json.Unmarshal([]byte(flowString(data, "showdown")), &showdown); err != nil {
				t.Fatalf("decode showdown: %v", err)
			}
			if len(showdown) != 4 {
				t.Fatalf("showdown seats = %d, want 4: %+v", len(showdown), showdown)
			}
			var netSum, negativeSum, positiveNet int64
			positiveCount := 0
			for _, seat := range showdown {
				netSum += seat.Score
				if seat.Score < 0 {
					negativeSum += seat.Score
				} else if seat.Score > 0 {
					positiveCount++
					positiveNet += seat.Score
				}
			}
			var gross, roundRake int64
			if positiveCount == 0 {
				if netSum != 0 {
					t.Fatalf("无净赢家但结算金额不平: netSum=%d showdown=%+v", netSum, showdown)
				}
			} else {
				// 独立杠钱可能让多个座位同时为正分。总毛赢仍等于所有负分绝对值，
				// 总扣水等于毛赢与净赢之差，四家净分之和必须恰好是负的总扣水。
				gross = -negativeSum
				roundRake = gross - positiveNet
				if gross <= 0 || roundRake < 0 {
					t.Fatalf("invalid gross/rake: gross=%d rake=%d showdown=%+v", gross, roundRake, showdown)
				}
				if netSum != -roundRake {
					t.Fatalf("结算金额不平: gross=%d net=%d rake=%d netSum=%d showdown=%+v", gross, positiveNet, roundRake, netSum, showdown)
				}
			}
			expectedTotal += roundRake
			environment.data.View(func(state *store.State) {
				if actual := state.Clubs[fmt.Sprint(clubID)].RakeTotal; actual != expectedTotal {
					t.Fatalf("memory RakeTotal = %d, want %d", actual, expectedTotal)
				}
			})
			contents, err := os.ReadFile(environment.data.Path())
			if err != nil {
				t.Fatal(err)
			}
			var disk struct {
				Clubs map[string]struct {
					RakeTotal int64 `json:"rakeTotal"`
				} `json:"clubs"`
			}
			if err := json.Unmarshal(contents, &disk); err != nil {
				t.Fatal(err)
			}
			if actual := disk.Clubs[fmt.Sprint(clubID)].RakeTotal; actual != expectedTotal {
				t.Fatalf("disk RakeTotal = %d, want %d", actual, expectedTotal)
			}
			t.Logf("真实俱乐部麻将结算：荒庄=%v，净赢家数=%d，毛赢总额=%d，本局扣水=%d，赢家净分合计=%d，四家净分合计=%d，累计落盘RakeTotal=%d", huang, positiveCount, gross, roundRake, positiveNet, netSum, expectedTotal)
			if huang {
				// 一局配置的牌桌荒庄后重新准备，直到跑到有赢家的完整结算，避免随机荒庄造成验收漏项。
				session.send(1221, map[string]any{})
				continue
			}
			settled = true
		}
	}
	if !settled {
		t.Fatalf("麻将完整对局未结算: seen=%v history=%v", session.seen, session.history)
	}
	session.requireSeen(1212, 1251, 1252, 1253, 1258, 1261)
}

// flowMahjongAction 在 1258 的 actions 里找指定 actionType 的动作。
func flowMahjongAction(actions []map[string]any, actionType int) map[string]any {
	for _, action := range actions {
		if int(jsonInt64(action["actionType"])) == actionType {
			return action
		}
	}
	return nil
}
