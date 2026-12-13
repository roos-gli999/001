package gaming

import (
	"encoding/json"
	"sort"
	"strconv"
	"strings"
	"time"
)

// 生死斗(跑得快)对局逻辑，牌型/比牌/机器人选牌/结算全部移植自 gamemgr_zppdk.js。
const (
	pdkPlayerNum     = 3
	pdkHandSize      = 16
	pdkActionTimeout = 15 * time.Second
	pdkBotDelay      = 900 * time.Millisecond
	pdkSettleDelay   = 4 * time.Second
)

// 6732 广播里的 actionType：0=不要、1=要不起，其余为出牌牌型，客户端只用来放音效/特效。
const (
	pdkActCannotPlay = 1
	pdkActSingle     = 11
	pdkActPair       = 21
	pdkActPairChain  = 22 // 连对
	pdkActTriple     = 30 // 三张
	pdkActTriplePair = 31 // 三带二
	pdkActTripleOne  = 32 // 三带一
	pdkActStraight   = 41 // 顺子
	pdkActPlane      = 51 // 飞机(三顺)
	pdkActFourThree  = 61 // 四带三
	pdkActFourTwo    = 62 // 四带二
	pdkActBomb       = 71 // 炸弹
)

// 倍数由管理后台（rules 配置）下发，默认每个炸弹 x2、春天(关门) x2。
var (
	pdkBombMult   = 2
	pdkSpringMult = 2
)

// pdkCardType 对应 identifyCards 的返回结构。
type pdkCardType struct {
	Type      string // single/pair/triple/triple_one/triple_pair/four_two/four_three/straight/pair_straight/triple_straight/bomb
	Key       int
	Len       int
	BombLevel int
}

// pdkConf 对应 JS 里的 roomInfo.conf 牌型开关，默认值与 gamemgr_zppdk.js 一致。
type pdkConf struct {
	Bomb       bool
	BombFour   bool
	StraightA2 bool
	ThreeOne   bool
	FourTwo    bool
	FourThree  bool
}

var pdkDefaultConf = pdkConf{Bomb: true, BombFour: true, StraightA2: true, ThreeOne: true}

type pdkSeat struct {
	Index     int
	UserID    int64
	Bot       bool
	Holds     []int
	PlayedAny bool
}

// pdkLastPlay 对应 JS 的 game.lastPlay。
type pdkLastPlay struct {
	Seat  int
	Info  pdkCardType
	Cards []int
}

// pdkGame 是跑得快单局状态；Timer/Seq/Over 供 service.go 的 abortGame/scheduleRound 复位使用。
type pdkGame struct {
	Room       *Room
	Seats      []*pdkSeat
	Turn       int
	LastPlay   *pdkLastPlay
	LastPlayer int
	PassCount  int
	FreePlay   bool
	BombCount  int
	FirstCard  int
	Winner     int64
	Over       bool
	Seq        int
	Timer      *time.Timer
}

func (g *pdkGame) stopGame() {
	if g == nil {
		return
	}
	if g.Timer != nil {
		g.Timer.Stop()
		g.Timer = nil
	}
	g.Seq++
	g.Over = true
}

func (g *pdkGame) seatByUserID(userID int64) *pdkSeat {
	for _, seat := range g.Seats {
		if seat.UserID == userID {
			return seat
		}
	}
	return nil
}

func (g *pdkGame) seatUserID(index int) int64 {
	if index < 0 || index >= len(g.Seats) {
		return 0
	}
	return g.Seats[index].UserID
}

// nextSeat 对应 nextSeat：从 from 之后找下一个手里还有牌的人。
func (g *pdkGame) nextSeat(from int) int {
	n := len(g.Seats)
	if n == 0 {
		return -1
	}
	for k := 1; k <= n; k++ {
		idx := (from + k) % n
		if len(g.Seats[idx].Holds) > 0 {
			return idx
		}
	}
	return -1
}

// isPaoDeKuaiCommand 是生死斗真正处理的命令号白名单。
func isPaoDeKuaiCommand(command string) bool {
	switch command {
	case "6714", "6721", "6731", "6781", "6795":
		return true
	}
	return false
}

func (s *Service) handlePaoDeKuai(userID int64, command string, payload json.RawMessage) (any, error) {
	switch command {
	case "6731": // 出牌 / 不出(tobeCardIds="0")
		return s.pdkPlay(userID, payload)
	case "6721": // 准备
		return s.pdkReady(userID)
	case "6714": // 退出房间
		return s.pdkLeave(userID)
	case "6781", "6795": // 断线重连 / 手牌纠错，都回同一份快照
		return s.pdkReconnect(userID)
	}
	return nil, nil
}

func (s *Service) pdkSeatOf(userID int64) (*Room, *pdkSeat) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil || r.pdk == nil {
		return nil, nil
	}
	return r, r.pdk.seatByUserID(userID)
}

func (s *Service) pdkReady(userID int64) (any, error) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil {
		return nil, badRequest("不在牌桌中")
	}
	readyInfo := make([]map[string]any, 0, len(r.Players))
	for _, p := range r.Players {
		readyInfo = append(readyInfo, map[string]any{"userId": p.UserID, "status": 1})
	}
	for _, p := range r.Players {
		if p.Bot {
			continue
		}
		s.push(p.UserID, "6722", map[string]any{"readyInfo": readyInfo})
	}
	if r.Phase != "playing" {
		s.scheduleRound(r, 300*time.Millisecond)
	}
	return map[string]any{"code": 0}, nil
}

func (s *Service) pdkLeave(userID int64) (any, error) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil {
		return map[string]any{"code": 0}, nil
	}
	if r.Phase == "playing" {
		// 客户端 6714 回调里 code~=0 显示"牌局进行中，不允许退出"。
		return map[string]any{"code": 1}, nil
	}
	if _, err := s.leave(userID); err != nil {
		return nil, err
	}
	for _, p := range r.Players {
		s.push(p.UserID, "6715", map[string]any{"userId": userID})
	}
	return map[string]any{"code": 0}, nil
}

// pdkPlay 处理 6731：tobeCardIds 为空或 "0" 表示不出，否则为逗号分隔的牌面编码。
// 客户端同时下发 clientActionId(Common/ActionId.lua 生成的幂等串)，重发由轮次校验兜住。
func (s *Service) pdkPlay(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		TobeCardIds string `json:"tobeCardIds"`
	}
	if err := json.Unmarshal(payload, &input); err != nil {
		return nil, badRequest("出牌参数无效")
	}
	cards, err := parsePdkCards(input.TobeCardIds)
	if err != nil {
		return nil, err
	}
	r, seat := s.pdkSeatOf(userID)
	if seat == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.pdk
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	if game.Turn != seat.Index {
		return nil, badRequest("还没轮到你操作")
	}
	if len(cards) == 0 {
		if game.FreePlay || game.LastPlay == nil {
			return nil, badRequest("自由出牌不能不出")
		}
		// 漳浦跑得快没有"过"：手里有能压的牌时必须出牌。
		if s.pdkCanFollow(game, seat) {
			return nil, badRequest("有能压的牌必须出牌")
		}
		s.pdkDoPass(r, game, seat)
		return map[string]any{"code": 0}, nil
	}
	if _, ok := pdkRemoveCards(seat.Holds, cards); !ok {
		return nil, badRequest("牌不在手中")
	}
	info := identifyPdkCards(cards, len(cards) == len(seat.Holds), pdkDefaultConf)
	if info == nil {
		return nil, badRequest("非法牌型")
	}
	if !game.FreePlay && game.LastPlay != nil && !canBeatPdk(*info, game.LastPlay.Info) {
		return nil, badRequest("压不过上家")
	}
	s.pdkDoPlay(r, game, seat, cards, *info)
	return map[string]any{"code": 0}, nil
}

// pdkDoPlay 对应 sendChupai：扣手牌、记最后一手、广播 6732、推进轮次或结算。
func (s *Service) pdkDoPlay(r *Room, game *pdkGame, seat *pdkSeat, cards []int, info pdkCardType) {
	if game.Over {
		return
	}
	s.pdkStopTimer(game)
	seat.Holds, _ = pdkRemoveCards(seat.Holds, cards)
	seat.PlayedAny = true
	game.LastPlay = &pdkLastPlay{Seat: seat.Index, Info: info, Cards: pdkSortedCards(cards)}
	game.LastPlayer = seat.Index
	game.PassCount = 0
	game.FreePlay = false
	if info.Type == "bomb" {
		game.BombCount++
	}
	if len(seat.Holds) == 0 {
		s.pdkBroadcastPlay(r, game, seat.UserID, pdkActionType(info), formatCards(game.LastPlay.Cards), 0, false, false)
		s.pdkSettle(r, game, seat)
		return
	}
	next := game.nextSeat(seat.Index)
	if next < 0 {
		s.pdkBroadcastPlay(r, game, seat.UserID, pdkActionType(info), formatCards(game.LastPlay.Cards), 0, false, false)
		s.pdkSettle(r, game, seat)
		return
	}
	game.Turn = next
	s.pdkBroadcastPlay(r, game, seat.UserID, pdkActionType(info), formatCards(game.LastPlay.Cards),
		game.seatUserID(next), s.pdkCanFollow(game, game.Seats[next]), false)
	s.pdkArmTurn(r, game)
}

// pdkDoPass 对应 exports.guo：累计过牌，一圈都不要则由上一手出牌者重新自由出牌。
func (s *Service) pdkDoPass(r *Room, game *pdkGame, seat *pdkSeat) {
	if game.Over {
		return
	}
	s.pdkStopTimer(game)
	game.PassCount++
	if game.PassCount >= len(game.Seats)-1 || game.LastPlayer == game.nextSeat(seat.Index) {
		game.FreePlay = true
		game.LastPlay = nil
		game.Turn = game.LastPlayer
		if game.Turn < 0 {
			return
		}
		s.pdkBroadcastPlay(r, game, seat.UserID, pdkActCannotPlay, "0", game.seatUserID(game.Turn), true, true)
		s.pdkArmTurn(r, game)
		return
	}
	next := game.nextSeat(seat.Index)
	if next < 0 {
		s.pdkSettle(r, game, seat)
		return
	}
	game.Turn = next
	s.pdkBroadcastPlay(r, game, seat.UserID, pdkActCannotPlay, "0", game.seatUserID(next),
		s.pdkCanFollow(game, game.Seats[next]), false)
	s.pdkArmTurn(r, game)
}

// pdkBroadcastPlay 推送 6732 出牌广播(只推真人座位)。
func (s *Service) pdkBroadcastPlay(r *Room, game *pdkGame, fromUserID int64, actionType int,
	tobeCardIds string, nextUserID int64, nextCanFollow bool, isFreeOut bool) {
	data := map[string]any{
		"fromUserId":    fromUserID,
		"actionType":    actionType,
		"tobeCardIds":   tobeCardIds,
		"nextUserId":    nextUserID,
		"nextCanFollow": pdkBoolInt(nextCanFollow),
		"isFreeOut":     pdkBoolInt(isFreeOut),
		"currentBaNo":   r.BaNo,
	}
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "6732", data)
	}
}

// pdkCanFollow 判断该座位当前是否至少有一手能压过最后一手(自由出牌时永远为真)。
func (s *Service) pdkCanFollow(game *pdkGame, seat *pdkSeat) bool {
	if seat == nil {
		return false
	}
	if game.FreePlay || game.LastPlay == nil {
		return len(seat.Holds) > 0
	}
	return findPdkBeat(seat.Holds, game.LastPlay.Info) != nil
}

// pdkArmTurn 负责操作倒计时：机器人/压不过的人 900ms 自动行动，真人 15s 超时托管。
func (s *Service) pdkArmTurn(r *Room, game *pdkGame) {
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	if game.Over || game.Turn < 0 || game.Turn >= len(game.Seats) {
		return
	}
	game.Seq++
	seq := game.Seq
	seat := game.Seats[game.Turn]
	delay := pdkActionTimeout
	if seat.Bot || !s.pdkCanFollow(game, seat) {
		delay = pdkBotDelay
	}
	game.Timer = time.AfterFunc(delay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if game.Seq != seq || game.Over || game.Turn != seat.Index || r.pdk != game {
			return
		}
		s.pdkAutoAct(r, game, seat)
	})
}

func (s *Service) pdkStopTimer(game *pdkGame) {
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
}

// pdkAutoAct 对应 autoAction/findAutoPlay：能压则压最小的，压不过自动"要不起"。
func (s *Service) pdkAutoAct(r *Room, game *pdkGame, seat *pdkSeat) {
	var last *pdkCardType
	if !game.FreePlay && game.LastPlay != nil {
		info := game.LastPlay.Info
		last = &info
	}
	cards := findPdkAutoPlay(seat.Holds, game.FreePlay || game.LastPlay == nil, last)
	if len(cards) == 0 {
		s.pdkDoPass(r, game, seat)
		return
	}
	info := identifyPdkCards(cards, len(cards) == len(seat.Holds), pdkDefaultConf)
	if info == nil {
		s.pdkDoPass(r, game, seat)
		return
	}
	s.pdkDoPlay(r, game, seat, cards, *info)
}

// pdkSettle 对应 doGameOver：按剩余牌数、炸弹倍数、春天(全关)算分并下发 6761/6762。
func (s *Service) pdkSettle(r *Room, game *pdkGame, winner *pdkSeat) {
	if game.Over {
		return
	}
	s.pdkStopTimer(game)
	game.Over = true
	game.Winner = winner.UserID
	r.Phase = "waiting"

	multiplier := 1
	for i := 0; i < game.BombCount; i++ {
		multiplier *= pdkBombMult
	}
	deltas := make(map[int64]int, len(game.Seats))
	gain := 0
	spring := true
	guanmen := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		if seat == winner {
			continue
		}
		loss := len(seat.Holds) * r.Rule.difen * multiplier
		if !seat.PlayedAny {
			loss *= pdkSpringMult
			guanmen = append(guanmen, map[string]any{"userId": seat.UserID, "cardNum": len(seat.Holds)})
		} else {
			spring = false
		}
		deltas[seat.UserID] = -loss
		gain += loss
	}
	deltas[winner.UserID] = gain

	scoreInfo := make([]map[string]any, 0, len(game.Seats))
	handInfo := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		deltas[seat.UserID] = s.takeRake(r, seat.UserID, deltas[seat.UserID])
		if player := r.playerByUserID(seat.UserID); player != nil {
			player.Score += deltas[seat.UserID]
		}
		scoreInfo = append(scoreInfo, map[string]any{
			"userId":     seat.UserID,
			"score":      deltas[seat.UserID],
			"totalScore": r.scoreOf(seat.UserID),
			"remain":     len(seat.Holds),
		})
		handInfo = append(handInfo, map[string]any{
			"userId":    seat.UserID,
			"handCards": formatCards(pdkSortedCards(seat.Holds)),
		})
	}
	chuntian := 0
	if spring && len(guanmen) > 0 {
		chuntian = 1
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "6761", map[string]any{
			"userScoreInfo":  scoreInfo,
			"chuntianStatus": chuntian,
			"guanmenList":    guanmen,
			"currentBaNo":    r.BaNo,
		})
		s.push(seat.UserID, "6762", map[string]any{"handCards_info": handInfo})
	}

	if r.BaNo >= r.Rule.baNum {
		s.finishPaoDeKuai(r)
		return
	}
	s.scheduleRound(r, pdkSettleDelay)
}

// finishPaoDeKuai 下发 6764 总结算，本桌停止排下一局。
func (s *Service) finishPaoDeKuai(r *Room) {
	items := make([]map[string]any, 0, len(r.Players))
	for _, player := range r.Players {
		items = append(items, map[string]any{
			"userId":        player.UserID,
			"txt_nickName":  player.Name,
			"icon":          player.Head,
			"winScore":      player.Score,
			"winTimes":      0,
			"beiquantong":   0,
			"beibantong":    0,
			"tongbieren":    0,
			"yitongtianxia": 0,
		})
	}
	for _, player := range r.Players {
		if player.Bot {
			continue
		}
		s.push(player.UserID, "6764", map[string]any{"totalCalculate": items})
	}
	r.BaNo = 0
	r.Phase = "waiting"
	if r.timer != nil {
		r.timer.Stop()
		r.timer = nil
	}
}

// startPaoDeKuaiRound 对应 exports.start/startDeal：补机器人、洗牌、每人 16 张、推送开局与手牌。
func (s *Service) startPaoDeKuaiRound(r *Room) {
	if r.Phase == "playing" {
		return
	}
	r.fillBots(s.rng)
	// 跑得快固定 3 人；service.go 里 paodekuai 的 startNum 只有 2，这里再补齐一个机器人。
	for len(r.Players) < pdkPlayerNum {
		r.Players = append(r.Players, r.pdkAddBot())
	}
	if len(r.Players) > pdkPlayerNum {
		r.Players = r.Players[:pdkPlayerNum]
	}
	if len(r.Players) == 0 {
		return
	}

	r.BaNo++
	if r.BaNo <= 0 {
		r.BaNo = 1
	}
	lastWinner := int64(0)
	if r.pdk != nil {
		lastWinner = r.pdk.Winner
		r.pdk.stopGame()
	}

	game := &pdkGame{Room: r, LastPlayer: -1, FreePlay: true}
	for i, player := range r.Players {
		game.Seats = append(game.Seats, &pdkSeat{
			Index:  i,
			UserID: player.UserID,
			Bot:    player.Bot,
			Holds:  make([]int, 0, pdkHandSize),
		})
	}

	deck := buildPdkDeck()
	shuffleDeck(deck, s.rng)
	for round := 0; round < pdkHandSize; round++ {
		for _, seat := range game.Seats {
			card := deck[len(deck)-1]
			deck = deck[:len(deck)-1]
			seat.Holds = append(seat.Holds, card)
		}
	}

	// 首局由持最小黑桃者先出(黑3→…→黑K→黑2)，之后由上一局赢家先出。
	if r.BaNo == 1 {
		game.Turn, game.FirstCard = pdkSpadeHolder(game.Seats)
	} else if seat := game.seatByUserID(lastWinner); seat != nil {
		game.Turn = seat.Index
	}

	r.pdk = game
	r.Phase = "playing"

	fapaiInfo := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		fapaiInfo = append(fapaiInfo, map[string]any{
			"userId":       seat.UserID,
			"handCardsNum": len(seat.Holds),
		})
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "6723", map[string]any{"currentBaNo": r.BaNo})
		s.push(seat.UserID, "6753", map[string]any{
			"fapaiInfo":   fapaiInfo,
			"currentBaNo": r.BaNo,
		})
		s.push(seat.UserID, "6752", map[string]any{
			"handCards":   formatCards(pdkSortedCards(seat.Holds)),
			"currentBaNo": r.BaNo,
		})
		// 客户端 6751.lua 会对 RESULT 再做一次 json.decode，所以这里必须发 JSON 字符串而不是表，
		// 否则进房即报 "bad argument #1 to 'decode' (string expected, got table)"，牌桌直接卡死。
		s.push(seat.UserID, "6751", map[string]any{
			"RESULT": mustJSONString(map[string]any{
				"userId":         game.seatUserID(game.Turn),
				"firstOutCardId": game.FirstCard,
			}),
			"currentBaNo": r.BaNo,
		})
	}
	s.pdkArmTurn(r, game)
}

func (r *Room) pdkAddBot() *RoomPlayer {
	used := make(map[int64]bool, len(r.Players))
	for _, p := range r.Players {
		used[p.UserID] = true
	}
	id := int64(-1)
	for used[id] {
		id--
	}
	return &RoomPlayer{
		UserID: id,
		Name:   botNames[len(r.Players)%len(botNames)],
		Bot:    true,
		Sit:    r.nextSit(),
	}
}

// pdkReconnect 组装 6781/6795 快照：info_room + 手牌 + 最后一手出牌 + 轮次信息。
func (s *Service) pdkReconnect(userID int64) (any, error) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil {
		return nil, badRequest("不在牌桌中")
	}
	payload := map[string]any{
		"info_room":     r.pdkRoomInfo(),
		"roomStatus":    r.roomStatus(),
		"currentBaNo":   r.BaNo,
		"playStatus":    0,
		"nextUserId":    0,
		"nextCanFollow": 0,
		"info_card":     []map[string]any{},
		"lastOutCards":  []map[string]any{},
		"currentTime":   time.Now().UnixNano() / int64(time.Millisecond),
		"lastStepTime":  time.Now().UnixNano() / int64(time.Millisecond),
	}
	game := r.pdk
	if game == nil || game.Over {
		return payload, nil
	}
	cardInfo := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		own := ""
		if seat.UserID == userID {
			own = formatCards(pdkSortedCards(seat.Holds))
		}
		cardInfo = append(cardInfo, map[string]any{
			"userId":       seat.UserID,
			"handCardSize": len(seat.Holds),
			"handCards":    own,
		})
	}
	lastOut := make([]map[string]any, 0, 1)
	if game.LastPlay != nil {
		lastOut = append(lastOut, map[string]any{
			"fromUserId":  game.seatUserID(game.LastPlay.Seat),
			"userId":      game.seatUserID(game.LastPlay.Seat),
			"actionType":  pdkActionType(game.LastPlay.Info),
			"tobeCardIds": formatCards(game.LastPlay.Cards),
		})
	}
	canFollow := false
	if game.Turn >= 0 && game.Turn < len(game.Seats) {
		canFollow = s.pdkCanFollow(game, game.Seats[game.Turn])
	}
	payload["info_card"] = cardInfo
	payload["lastOutCards"] = lastOut
	payload["playStatus"] = 1
	payload["nextUserId"] = game.seatUserID(game.Turn)
	payload["nextCanFollow"] = pdkBoolInt(canFollow)
	return payload, nil
}

// pdkRoomInfo 与 service.go 的 joinPayload 同构，但补齐客户端依赖的 cardNum/playerNum/sex。
func (r *Room) pdkRoomInfo() map[string]any {
	return map[string]any{
		"roomId":        r.ID,
		"roomToken":     "",
		"roomType":      1,
		"roomStatus":    r.roomStatus(),
		"owner":         r.OwnerID,
		"currentBaNo":   r.BaNo,
		"ruleInfo":      r.pdkRuleInfoJSON(),
		"playerInfo":    r.pdkPlayerInfo(),
		"displayRoomId": r.ID,
		"clubId":        r.ClubID,
		"roomClubId":    r.ClubID,
		"serverTime":    time.Now().Unix(),
	}
}

func (r *Room) pdkRuleInfoJSON() string {
	info := map[string]any{
		"difen":      r.Rule.difen,
		"baNum":      r.Rule.baNum,
		"cardNum":    pdkHandSize,
		"playerNum":  pdkPlayerNum,
		"startNum":   r.Rule.startNum,
		"maxUserNum": r.Rule.maxPlayer,
		"minBetNum":  r.Rule.minBet,
		"maxBetNum":  r.Rule.maxBet,
		// 硬管：有能压的牌必须出，客户端据此隐藏"不出"按钮。
		"playTypes":         []string{"YINGCALL"},
		"canVoice":          0,
		"bigWinnerMinScore": 0,
		"isShowCardNum":     1,
		"payType":           0,
		"roomSoleId":        r.ID,
		"roomType":          1,
	}
	encoded, _ := json.Marshal(info)
	return string(encoded)
}

func (r *Room) pdkPlayerInfo() []map[string]any {
	items := make([]map[string]any, 0, len(r.Players))
	for _, p := range r.Players {
		status := 1
		if r.Phase == "playing" {
			status = 2
		}
		items = append(items, map[string]any{
			"userId":       p.UserID,
			"nickName":     p.Name,
			"icon":         p.Head,
			"sitDownIndex": p.Sit,
			"score":        p.Score,
			"status":       status,
			"onlineStatus": 0,
			"sex":          0,
		})
	}
	return items
}

// buildPdkDeck 对应 buildDeck：48 张 = 3~K 各 4 张 + A 三张(去黑桃) + 2 一张(黑桃)。
func buildPdkDeck() []int {
	deck := make([]int, 0, 48)
	for point := 3; point <= 13; point++ {
		for suit := 1; suit <= 4; suit++ {
			deck = append(deck, suit*100+point)
		}
	}
	for suit := 2; suit <= 4; suit++ {
		deck = append(deck, suit*100+1)
	}
	deck = append(deck, 100+2)
	return deck
}

// pdkRank 换成 JS 的 rank：3..13 原值、A=14、2=15（黑桃 2 是全场最大单牌）。
func pdkRank(card int) int {
	point := card % 100
	switch point {
	case 1:
		return 14
	case 2:
		return 15
	}
	return point
}

// pdkVirtRank 是环状顺子/连对用的虚拟位次：A(14)→1、2(15)→2。
func pdkVirtRank(rank int) int {
	switch rank {
	case 14:
		return 1
	case 15:
		return 2
	}
	return rank
}

func pdkBoolInt(value bool) int {
	if value {
		return 1
	}
	return 0
}

func pdkContains(values []int, target int) bool {
	for _, value := range values {
		if value == target {
			return true
		}
	}
	return false
}

func pdkSortedCards(cards []int) []int {
	out := append([]int(nil), cards...)
	sort.Ints(out)
	return out
}

// pdkRemoveCards 从手牌里扣掉 cards，牌不在手里返回 false。
func pdkRemoveCards(holds, cards []int) ([]int, bool) {
	rest := append([]int(nil), holds...)
	for _, card := range cards {
		idx := -1
		for i, own := range rest {
			if own == card {
				idx = i
				break
			}
		}
		if idx < 0 {
			return nil, false
		}
		rest = append(rest[:idx], rest[idx+1:]...)
	}
	return rest, true
}

func parsePdkCards(raw string) ([]int, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" || raw == "0" {
		return nil, nil
	}
	parts := strings.Split(raw, ",")
	cards := make([]int, 0, len(parts))
	for _, part := range parts {
		part = strings.TrimSpace(part)
		if part == "" || part == "0" {
			continue
		}
		card, err := strconv.Atoi(part)
		if err != nil || card <= 0 {
			return nil, badRequest("出牌参数无效")
		}
		cards = append(cards, card)
	}
	return cards, nil
}

// pdkSpadeHolder 找持最小黑桃的人(黑3→…→黑K→黑2)，返回座位与标记牌。
func pdkSpadeHolder(seats []*pdkSeat) (int, int) {
	candidates := make([]int, 0, 12)
	for point := 3; point <= 13; point++ {
		candidates = append(candidates, 100+point)
	}
	candidates = append(candidates, 100+2)
	for _, card := range candidates {
		for _, seat := range seats {
			for _, hold := range seat.Holds {
				if hold == card {
					return seat.Index, card
				}
			}
		}
	}
	return 0, 0
}

func pdkActionType(info pdkCardType) int {
	switch info.Type {
	case "single":
		return pdkActSingle
	case "pair":
		return pdkActPair
	case "pair_straight":
		return pdkActPairChain
	case "triple":
		return pdkActTriple
	case "triple_pair":
		return pdkActTriplePair
	case "triple_one":
		return pdkActTripleOne
	case "straight":
		return pdkActStraight
	case "triple_straight":
		return pdkActPlane
	case "four_two":
		return pdkActFourTwo
	case "four_three":
		return pdkActFourThree
	case "bomb":
		return pdkActBomb
	}
	return pdkActCannotPlay
}

// identifyPdkCards 对应 identifyCards：牌型识别顺序与大小规则照抄 gamemgr_zppdk.js。
func identifyPdkCards(cards []int, isLastHand bool, conf pdkConf) *pdkCardType {
	n := len(cards)
	if n == 0 {
		return nil
	}
	ranks := make([]int, n)
	for i, card := range cards {
		ranks[i] = pdkRank(card)
	}
	sort.Ints(ranks)
	count := make(map[int]int, n)
	for _, rank := range ranks {
		count[rank]++
	}
	keys := make([]int, 0, len(count))
	for rank := range count {
		keys = append(keys, rank)
	}
	sort.Ints(keys)
	maxCount, maxKey, fourKey := 0, -1, -1
	for _, rank := range keys {
		if count[rank] > maxCount {
			maxCount, maxKey = count[rank], rank
		}
		if count[rank] == 4 {
			fourKey = rank
		}
	}

	if conf.Bomb {
		if n == 4 && count[14] >= 3 {
			return &pdkCardType{Type: "bomb", Key: 14, Len: 4, BombLevel: 2}
		}
		if n == 4 && fourKey > 0 && conf.BombFour {
			return &pdkCardType{Type: "bomb", Key: fourKey, Len: 4, BombLevel: 1}
		}
		if n == 5 && fourKey > 0 {
			return &pdkCardType{Type: "bomb", Key: fourKey, Len: 5, BombLevel: 0}
		}
	}
	if n == 1 {
		return &pdkCardType{Type: "single", Key: ranks[0], Len: 1}
	}
	if n == 2 && len(keys) == 1 {
		return &pdkCardType{Type: "pair", Key: keys[0], Len: 2}
	}
	if n == 3 && len(keys) == 1 {
		return &pdkCardType{Type: "triple", Key: keys[0], Len: 3}
	}
	if n == 4 && maxCount == 3 {
		if conf.ThreeOne || isLastHand {
			return &pdkCardType{Type: "triple_one", Key: maxKey, Len: 4}
		}
		return nil
	}
	if n == 5 && maxCount == 3 && len(keys) == 2 && count[maxKey] == 3 {
		return &pdkCardType{Type: "triple_pair", Key: maxKey, Len: 5}
	}
	if n == 6 && fourKey > 0 {
		if conf.FourTwo {
			return &pdkCardType{Type: "four_two", Key: fourKey, Len: 6}
		}
		return nil
	}
	if n == 7 && fourKey > 0 {
		if conf.FourThree {
			return &pdkCardType{Type: "four_three", Key: fourKey, Len: 7}
		}
		return nil
	}
	if n >= 5 && len(keys) == n {
		if key := pdkStraightKey(keys, conf.StraightA2); key > 0 {
			return &pdkCardType{Type: "straight", Key: key, Len: n}
		}
		return nil
	}
	if n >= 4 && n%2 == 0 && len(keys)*2 == n {
		if key := pdkPairStraightKey(keys, conf.StraightA2); key > 0 {
			return &pdkCardType{Type: "pair_straight", Key: key, Len: n}
		}
		return nil
	}
	if n >= 6 && n%3 == 0 && len(keys)*3 == n {
		if key := pdkPairStraightKey(keys, conf.StraightA2); key > 0 {
			return &pdkCardType{Type: "triple_straight", Key: key, Len: n}
		}
		return nil
	}
	return nil
}

// pdkStraightKey 对应 straightKey：自然连续(2 不参与)优先，allowA2 时支持 A 作 1 的环状顺子。
func pdkStraightKey(keys []int, allowA2 bool) int {
	if len(keys) < 5 {
		return -1
	}
	last := keys[len(keys)-1]
	if last != 15 {
		seq := true
		for i := 1; i < len(keys); i++ {
			if keys[i] != keys[i-1]+1 {
				seq = false
				break
			}
		}
		if seq {
			return last
		}
	}
	return pdkCircleKey(keys, allowA2)
}

// pdkPairStraightKey 对应 pairStraightKey：连对(≥2 组)/三顺(≥2 组)共用。
func pdkPairStraightKey(keys []int, allowA2 bool) int {
	if len(keys) < 2 {
		return -1
	}
	last := keys[len(keys)-1]
	if last != 15 {
		seq := true
		for i := 1; i < len(keys); i++ {
			if keys[i] != keys[i-1]+1 {
				seq = false
				break
			}
		}
		if seq {
			return last
		}
	}
	return pdkCircleKey(keys, allowA2)
}

func pdkCircleKey(keys []int, allowA2 bool) int {
	if !allowA2 || (!pdkContains(keys, 14) && !pdkContains(keys, 15)) {
		return -1
	}
	virt := make([]int, len(keys))
	for i, rank := range keys {
		virt[i] = pdkVirtRank(rank)
	}
	sort.Ints(virt)
	for i := 1; i < len(virt); i++ {
		if virt[i] != virt[i-1]+1 {
			return -1
		}
	}
	return virt[len(virt)-1]
}

// canBeatPdk 对应 canBeat：炸弹压非炸弹、炸弹比等级与点数，同牌型同长度比 key。
func canBeatPdk(next, prev pdkCardType) bool {
	nextBomb, prevBomb := next.Type == "bomb", prev.Type == "bomb"
	if nextBomb && !prevBomb {
		return true
	}
	if !nextBomb && prevBomb {
		return false
	}
	if nextBomb && prevBomb {
		if next.BombLevel != prev.BombLevel {
			return next.BombLevel > prev.BombLevel
		}
		return next.Key > prev.Key
	}
	if next.Type != prev.Type || next.Len != prev.Len {
		return false
	}
	return next.Key > prev.Key
}

// findPdkAutoPlay 对应 findAutoPlay：自由出牌出最小的单张，否则找最小可压组合。
func findPdkAutoPlay(holds []int, freePlay bool, last *pdkCardType) []int {
	sorted := pdkSortedCards(holds)
	if len(sorted) == 0 {
		return nil
	}
	if freePlay || last == nil {
		return []int{sorted[0]}
	}
	return findPdkBeat(sorted, *last)
}

// findPdkBeat 对应 findBeat：从手牌里找最小能压过 lastPlay 的组合，找不到返回 nil。
func findPdkBeat(holds []int, last pdkCardType) []int {
	sorted := pdkSortedCards(holds)
	byRank := make(map[int][]int, len(sorted))
	ranks := make([]int, 0, len(sorted))
	for _, card := range sorted {
		rank := pdkRank(card)
		if _, ok := byRank[rank]; !ok {
			ranks = append(ranks, rank)
		}
		byRank[rank] = append(byRank[rank], card)
	}
	sort.Ints(ranks)
	if len(ranks) == 0 {
		return nil
	}

	tryCand := func(cand []int) []int {
		if len(cand) == 0 {
			return nil
		}
		info := identifyPdkCards(cand, len(cand) == len(holds), pdkDefaultConf)
		if info != nil && canBeatPdk(*info, last) {
			return cand
		}
		return nil
	}
	// 带牌用最小的散牌(排除主牌 rank)
	sideCards := func(exceptRank, need int) []int {
		out := make([]int, 0, need)
		for _, rank := range ranks {
			if rank == exceptRank {
				continue
			}
			for _, card := range byRank[rank] {
				if len(out) >= need {
					break
				}
				out = append(out, card)
			}
			if len(out) >= need {
				break
			}
		}
		if len(out) < need {
			return nil
		}
		return out
	}

	cands := make([][]int, 0, 16)
	switch last.Type {
	case "single":
		for _, rank := range ranks {
			cands = append(cands, []int{byRank[rank][0]})
		}
	case "pair":
		for _, rank := range ranks {
			if len(byRank[rank]) >= 2 {
				cands = append(cands, append([]int(nil), byRank[rank][:2]...))
			}
		}
	case "triple":
		for _, rank := range ranks {
			if len(byRank[rank]) >= 3 {
				cands = append(cands, append([]int(nil), byRank[rank][:3]...))
			}
		}
	case "triple_one", "triple_pair":
		side := 1
		if last.Type == "triple_pair" {
			side = 2
		}
		for _, rank := range ranks {
			if len(byRank[rank]) < 3 {
				continue
			}
			extra := sideCards(rank, side)
			if extra == nil {
				continue
			}
			cand := append([]int(nil), byRank[rank][:3]...)
			cands = append(cands, append(cand, extra...))
		}
	case "four_two", "four_three":
		side := 2
		if last.Type == "four_three" {
			side = 3
		}
		for _, rank := range ranks {
			if len(byRank[rank]) < 4 {
				continue
			}
			extra := sideCards(rank, side)
			if extra == nil {
				continue
			}
			cand := append([]int(nil), byRank[rank][:4]...)
			cands = append(cands, append(cand, extra...))
		}
	case "straight":
		n := last.Len
		for a := 0; a+n <= len(ranks); a++ {
			cand := make([]int, 0, n)
			for _, rank := range ranks[a : a+n] {
				cand = append(cand, byRank[rank][0])
			}
			cands = append(cands, cand)
		}
		// 环状候选：手牌含 A 时把 A 当 1 再切窗口
		if pdkDefaultConf.StraightA2 && pdkContains(ranks, 14) {
			virt := make([]int, len(ranks))
			for i, rank := range ranks {
				virt[i] = pdkVirtRank(rank)
			}
			sort.Ints(virt)
			for a := 0; a+n <= len(virt); a++ {
				seg := virt[a : a+n]
				if seg[0] != 1 {
					continue
				}
				cand := make([]int, 0, n)
				ok := true
				for _, v := range seg {
					real := v
					if v <= 2 {
						real = v + 13
					}
					if len(byRank[real]) == 0 {
						ok = false
						break
					}
					cand = append(cand, byRank[real][0])
				}
				if ok {
					cands = append(cands, cand)
				}
			}
		}
	case "pair_straight":
		cands = pdkChainCands(byRank, ranks, last.Len/2, 2)
	case "triple_straight":
		cands = pdkChainCands(byRank, ranks, last.Len/3, 3)
	}
	// 炸弹候选(炸弹可压任意非炸弹)
	for _, rank := range ranks {
		if len(byRank[rank]) >= 3 {
			cands = append(cands, append([]int(nil), byRank[rank][:3]...))
		}
		if len(byRank[rank]) >= 4 {
			cands = append(cands, append([]int(nil), byRank[rank][:4]...))
		}
	}
	for _, cand := range cands {
		if ok := tryCand(cand); ok != nil {
			return ok
		}
	}
	return nil
}

// pdkChainCands 生成连对/三顺候选：连续 need 组、每组 group 张，含 A 作 1 的环状窗口。
func pdkChainCands(byRank map[int][]int, ranks []int, need, group int) [][]int {
	cands := make([][]int, 0, 8)
	pool := make([]int, 0, len(ranks))
	for _, rank := range ranks {
		if len(byRank[rank]) >= group {
			pool = append(pool, rank)
		}
	}
	build := func(target []int) []int {
		cand := make([]int, 0, len(target)*group)
		for _, rank := range target {
			cand = append(cand, byRank[rank][:group]...)
		}
		return cand
	}
	for a := 0; a+need <= len(pool); a++ {
		cands = append(cands, build(pool[a:a+need]))
	}
	if !pdkDefaultConf.StraightA2 || !pdkContains(pool, 14) {
		return cands
	}
	virt := make([]int, len(pool))
	for i, rank := range pool {
		virt[i] = pdkVirtRank(rank)
	}
	sort.Ints(virt)
	for a := 0; a+need <= len(virt); a++ {
		seg := virt[a : a+need]
		if seg[0] != 1 {
			continue
		}
		target := make([]int, 0, need)
		ok := true
		for _, v := range seg {
			real := v
			if v <= 2 {
				real = v + 13
			}
			if len(byRank[real]) < group {
				ok = false
				break
			}
			target = append(target, real)
		}
		if ok {
			cands = append(cands, build(target))
		}
	}
	return cands
}
