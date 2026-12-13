package gaming

import (
	"encoding/json"
	"time"
)

// 豹子(二张)对局逻辑。协议字段逐字对齐客户端
// client/Assets/StreamingAssets/lua/View/BaoZi/BaoZiGamePanel.lua 的 CallBack_1402~1421 与
// lua/Network/cmd/BaoZi/14xx.lua：
//   - 每人 2 张牌(poker1/poker2)，两张同点数=豹子，否则按 (点数+点数)%10 报"X点"；
//   - 一局流程 抢庄(1) → 选庄(2) → 买牌(3) → 发牌(4) → 搓牌/亮牌(5) → 结算(6) → 准备(7)。
const (
	bzStageWait   = 0 // 等待
	bzStageRob    = 1 // 抢庄
	bzStageChoose = 2 // 选庄
	bzStageBuy    = 3 // 买牌
	bzStageDeal   = 4 // 发牌
	bzStageRub    = 5 // 搓牌/亮牌
	bzStageSettle = 6 // 结算
	bzStageReady  = 7 // 准备
)

const (
	bzActionTimeout = 15 * time.Second        // 真人操作超时
	bzBotDelay      = 900 * time.Millisecond  // 机器人思考时间
	bzRoundDelay    = 4 * time.Second         // 局间间隔
	bzMaxBuy        = 2                       // 最多买 2 份牌(闲家下注 x3)
	bzChooseAnim    = 1500 * time.Millisecond // 选庄转盘动画时长
	bzChooseQuick   = 400 * time.Millisecond  // 沿用庄家时无需转盘
)

// 1410 请求/广播里的 banker：1=抢庄、2=不抢庄。
const (
	bzRobYes = 1
	bzRobNo  = 2
)

// 牌型倍率：默认豹子 3 倍、9 点 2 倍、其余 1 倍；实际值由管理后台（rules 配置）下发。
var (
	bzMultNormal   = 1
	bzMultNine     = 2
	bzMultLeopard  = 3
	bzBuyRate      = 1
	bzBankerCanBuy = false
)

// bzHand 是两张牌的点数结果。
type bzHand struct {
	Leopard bool // 豹子(两张同点)
	Rank    int  // 豹子点数，A 记 14
	Point   int  // 普通牌的点数 0-9
	Mult    int  // 结算倍率
	Key     int  // 比牌权值，大者胜
}

// bzSeat 是豹子单局的一个座位。
type bzSeat struct {
	Index    int
	UserID   int64
	Name     string
	Icon     string
	Sit      int // 客户端座位号(RoomPlayer.Sit，0 起)
	Bot      bool
	Holds    []int // 2 张牌
	Buy      int   // 买牌份数 0..2，实际下注倍数 = Buy+1
	BuyDone  bool
	Rob      int // 0=未表态 1=抢庄 2=不抢庄
	Robbed   bool
	Revealed bool
	Delta    int // 本局增减
}

// bzGame 是豹子单局状态；Timer/Seq/Over 供 service.go 的 abortGame/scheduleRound 复位使用。
type bzGame struct {
	Room      *Room
	Seats     []*bzSeat
	Deck      []int
	Stage     int
	Banker    int   // 庄家座位下标
	RobCands  []int // 抢庄候选人(1415 转盘用)
	BankerUID int64
	Totals    map[int64]int // 本桌累计输赢(1417 总结算用)
	Deadline  time.Time     // 当前阶段操作截止时间
	Over      bool
	Seq       int
	Timer     *time.Timer
}

func (g *bzGame) stopGame() {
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

func (g *bzGame) seatByUserID(userID int64) *bzSeat {
	for _, seat := range g.Seats {
		if seat.UserID == userID {
			return seat
		}
	}
	return nil
}

func (g *bzGame) draw() int {
	if len(g.Deck) == 0 {
		return cardBack
	}
	card := g.Deck[len(g.Deck)-1]
	g.Deck = g.Deck[:len(g.Deck)-1]
	return card
}

// bzBuildDeck 建 52 张牌：花色 1-4 × 点数 1-13(1=A)，编码 花色*100+点数。
func bzBuildDeck() []int {
	deck := make([]int, 0, 52)
	for suit := 1; suit <= 4; suit++ {
		for rank := 1; rank <= 13; rank++ {
			deck = append(deck, suit*100+rank)
		}
	}
	return deck
}

// bzCardRankValue 把 A(1) 视作最大，其余按点数。
func bzCardRankValue(rank int) int {
	if rank == 1 {
		return 14
	}
	return rank
}

// bzEvalHand 复刻客户端 showCard 的算法：同点数=豹子，否则 (点数+点数)%10。
func bzEvalHand(cards []int) bzHand {
	if len(cards) < 2 {
		return bzHand{Mult: bzMultNormal}
	}
	first := cards[0] % 100
	second := cards[1] % 100
	if first == second {
		rank := bzCardRankValue(first)
		return bzHand{Leopard: true, Rank: rank, Mult: bzMultLeopard, Key: 10000 + rank*100}
	}
	point := (first + second) % 10
	mult := bzMultNormal
	if point == 9 {
		mult = bzMultNine
	}
	high, low := bzCardRankValue(first), bzCardRankValue(second)
	if low > high {
		high, low = low, high
	}
	return bzHand{Point: point, Mult: mult, Key: point*1000 + high*10 + low}
}

// isBaoZiCommand 是豹子真正处理(或必须放行)的命令号白名单。
// 1405 进房由 service.go 统一处理，这里只需放行路由。
func isBaoZiCommand(command string) bool {
	switch command {
	case "1405", "1408", "1410", "1414", "1416", "1418":
		return true
	}
	return false
}

func (s *Service) handleBaoZi(userID int64, command string, payload json.RawMessage) (any, error) {
	switch command {
	case "1408": // 退出房间
		return s.bzLeave(userID)
	case "1410": // 抢庄/不抢庄
		return s.bzRobRequest(userID, payload)
	case "1414": // 重连/开面板
		return s.bzReconnect(userID), nil
	case "1416": // 亮牌
		return s.bzRevealRequest(userID)
	case "1418": // 买牌
		return s.bzBuyRequest(userID, payload)
	}
	return nil, nil
}

// bzRemainMs 返回当前阶段剩余毫秒，供 1402/1414 的 countdown 使用。
func bzRemainMs(g *bzGame) int {
	if g == nil || g.Deadline.IsZero() {
		return 0
	}
	remain := time.Until(g.Deadline).Milliseconds()
	if remain < 0 {
		return 0
	}
	return int(remain)
}

// bzArm 安排 delay 后执行 step；同一局同时只有一个计时器，重复安排会作废旧回调。
func (s *Service) bzArm(r *Room, g *bzGame, delay time.Duration, step func(*Room, *bzGame)) {
	if g.Timer != nil {
		g.Timer.Stop()
		g.Timer = nil
	}
	g.Seq++
	seq := g.Seq
	if delay < 0 {
		delay = 0
	}
	g.Timer = time.AfterFunc(delay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if g.Seq != seq || g.Over || r.bz != g {
			return
		}
		step(r, g)
	})
}

// startBaoZiRound 开一局：补机器人、洗牌、发两张暗牌，然后进抢庄(首局)或沿用庄家。
func (s *Service) startBaoZiRound(r *Room) {
	if r.Phase == "playing" {
		return
	}
	r.fillBots(s.rng)
	if len(r.Players) < 2 {
		return
	}
	r.BaNo++
	if r.BaNo > r.Rule.baNum || r.BaNo <= 0 {
		r.BaNo = 1
	}

	prevBanker := int64(0)
	totals := make(map[int64]int, len(r.Players))
	if prev := r.bz; prev != nil {
		prevBanker = prev.BankerUID
		for userID, value := range prev.Totals {
			totals[userID] = value
		}
	}

	g := &bzGame{Room: r, Deck: bzBuildDeck(), Banker: -1, Totals: totals}
	shuffleDeck(g.Deck, s.rng)
	for _, player := range r.Players {
		g.Seats = append(g.Seats, &bzSeat{
			Index:  len(g.Seats),
			UserID: player.UserID,
			Name:   player.Name,
			Icon:   player.Head,
			Sit:    player.Sit,
			Bot:    player.Bot,
		})
	}
	if len(g.Seats) < 2 {
		return
	}
	// 每人两张暗牌，先发好，抢庄/买牌期间只发牌背，搓牌阶段才下发真实牌面。
	for round := 0; round < 2; round++ {
		for _, seat := range g.Seats {
			seat.Holds = append(seat.Holds, g.draw())
		}
	}
	r.bz = g
	r.Phase = "playing"

	// 首局抢庄；后续局沿用上一局的庄家(客户端 currRound>1 也不再转盘)。
	if r.BaNo > 1 && prevBanker != 0 {
		if seat := g.seatByUserID(prevBanker); seat != nil {
			g.Banker = seat.Index
			g.BankerUID = prevBanker
			g.RobCands = []int{seat.Index}
			s.bzBeginChoose(r, g)
			s.bzPushSnapshot(r, g)
			return
		}
	}
	s.bzBeginRob(r, g)
	s.bzPushSnapshot(r, g)
}

// bzPushAll 给除机器人外的所有座位推一条消息。
func (s *Service) bzPushAll(g *bzGame, command string, payload map[string]any) {
	for _, seat := range g.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, command, payload)
	}
}

// bzPushStage 广播 1402 回合状态(抢庄/选庄/买牌/结算/准备)。
func (s *Service) bzPushStage(r *Room, g *bzGame) {
	payload := map[string]any{
		"currRound":  r.BaNo,
		"roundStage": g.Stage,
		"countdown":  bzRemainMs(g),
	}
	s.bzPushAll(g, "1402", payload)
}

// bzBeginRob 进入抢庄阶段：1421 亮出抢庄按钮，1402 同步回合状态。
func (s *Service) bzBeginRob(r *Room, g *bzGame) {
	g.Stage = bzStageRob
	g.Deadline = time.Now().Add(bzActionTimeout)
	for _, seat := range g.Seats {
		seat.Rob = 0
		seat.Robbed = false
	}
	s.bzPushStage(r, g)
	s.bzPushAll(g, "1421", map[string]any{"code": 0})
	s.bzArm(r, g, bzBotDelay, s.bzRobStep)
}

// bzRobStep 驱动抢庄：机器人逐个表态，真人等到 15 秒超时按不抢庄处理。
func (s *Service) bzRobStep(r *Room, g *bzGame) {
	if g.Over || g.Stage != bzStageRob {
		return
	}
	for _, seat := range g.Seats {
		if !seat.Bot || seat.Robbed {
			continue
		}
		s.bzApplyRob(r, g, seat, s.bzBotRobChoice(seat))
		if bzAllRobbed(g) {
			s.bzResolveBanker(r, g)
			return
		}
		s.bzArm(r, g, bzBotDelay, s.bzRobStep)
		return
	}
	if remain := time.Until(g.Deadline); remain > 0 {
		s.bzArm(r, g, remain, s.bzRobStep)
		return
	}
	for _, seat := range g.Seats {
		if !seat.Robbed {
			s.bzApplyRob(r, g, seat, bzRobNo)
		}
	}
	s.bzResolveBanker(r, g)
}

func bzAllRobbed(g *bzGame) bool {
	for _, seat := range g.Seats {
		if !seat.Robbed {
			return false
		}
	}
	return true
}

// bzBotRobChoice 机器人抢庄策略：豹子/高点必抢，其余按概率。
func (s *Service) bzBotRobChoice(seat *bzSeat) int {
	hand := bzEvalHand(seat.Holds)
	if hand.Leopard || hand.Point >= 7 {
		return bzRobYes
	}
	if s.rng.Intn(100) < 30 {
		return bzRobYes
	}
	return bzRobNo
}

// bzApplyRob 记录一家表态并广播 1410。
func (s *Service) bzApplyRob(r *Room, g *bzGame, seat *bzSeat, rob int) map[string]any {
	seat.Robbed = true
	seat.Rob = rob
	payload := map[string]any{"code": 0, "userId": seat.UserID, "banker": rob}
	s.bzPushAll(g, "1410", payload)
	return payload
}

// bzResolveBanker 定庄：抢庄者中随机，无人抢庄则全场随机。
func (s *Service) bzResolveBanker(r *Room, g *bzGame) {
	cands := make([]int, 0, len(g.Seats))
	for _, seat := range g.Seats {
		if seat.Rob == bzRobYes {
			cands = append(cands, seat.Index)
		}
	}
	if len(cands) == 0 {
		for _, seat := range g.Seats {
			cands = append(cands, seat.Index)
		}
	}
	g.RobCands = cands
	g.Banker = cands[s.rng.Intn(len(cands))]
	g.BankerUID = g.Seats[g.Banker].UserID
	r.button = (g.Banker + 1) % len(g.Seats)
	s.bzBeginChoose(r, g)
}

// bzBeginChoose 进入选庄阶段：1415 下发庄家座位与转盘候选。
func (s *Service) bzBeginChoose(r *Room, g *bzGame) {
	g.Stage = bzStageChoose
	g.Deadline = time.Time{}
	if g.Banker < 0 || g.Banker >= len(g.Seats) {
		g.Banker = 0
		g.BankerUID = g.Seats[0].UserID
	}
	s.bzPushStage(r, g)
	seats := make([]int, 0, len(g.RobCands))
	for _, idx := range g.RobCands {
		if idx >= 0 && idx < len(g.Seats) {
			seats = append(seats, g.Seats[idx].Sit)
		}
	}
	bankerSit := g.Seats[g.Banker].Sit
	if len(seats) == 0 {
		seats = append(seats, bankerSit)
	}
	s.bzPushAll(g, "1415", map[string]any{"seat": bankerSit, "sex": 0, "seats": seats})
	delay := bzChooseQuick
	if len(seats) > 1 {
		delay = bzChooseAnim
	}
	s.bzArm(r, g, delay, func(r *Room, g *bzGame) { s.bzBeginBuy(r, g) })
}

// bzBeginBuy 进入买牌阶段：1419 下发可买份数(庄家不买)。
func (s *Service) bzBeginBuy(r *Room, g *bzGame) {
	if g.Over {
		return
	}
	g.Stage = bzStageBuy
	g.Deadline = time.Now().Add(bzActionTimeout)
	for _, seat := range g.Seats {
		seat.Buy = 0
		// 庄家不买牌：直接算已决定，否则 bzBuyStep 要干等 15 秒超时才开牌。
		seat.BuyDone = seat.Index == g.Banker && !bzBankerCanBuy
	}
	s.bzPushStage(r, g)
	for _, seat := range g.Seats {
		if seat.Bot {
			continue
		}
		num := bzMaxBuy
		if seat.Index == g.Banker {
			num = 0
		}
		s.push(seat.UserID, "1419", map[string]any{"num": num})
	}
	s.bzArm(r, g, bzBotDelay, s.bzBuyStep)
}

// bzBuyStep 驱动买牌：机器人逐个决定，真人超时按不买牌处理。
func (s *Service) bzBuyStep(r *Room, g *bzGame) {
	if g.Over || g.Stage != bzStageBuy {
		return
	}
	for _, seat := range g.Seats {
		if !seat.Bot || seat.BuyDone {
			continue
		}
		num := 0
		if seat.Index != g.Banker {
			num = s.bzBotBuyChoice(seat)
		}
		s.bzApplyBuy(r, g, seat, num)
		if bzAllBought(g) {
			s.bzBeginDeal(r, g)
			return
		}
		s.bzArm(r, g, bzBotDelay, s.bzBuyStep)
		return
	}
	if remain := time.Until(g.Deadline); remain > 0 {
		s.bzArm(r, g, remain, s.bzBuyStep)
		return
	}
	for _, seat := range g.Seats {
		if !seat.BuyDone {
			s.bzApplyBuy(r, g, seat, 0)
		}
	}
	s.bzBeginDeal(r, g)
}

func bzAllBought(g *bzGame) bool {
	for _, seat := range g.Seats {
		if !seat.BuyDone {
			return false
		}
	}
	return true
}

// bzBotBuyChoice 机器人买牌策略：豹子/9 点买满，中高点买一份。
func (s *Service) bzBotBuyChoice(seat *bzSeat) int {
	hand := bzEvalHand(seat.Holds)
	if hand.Leopard || hand.Point >= 9 {
		return bzMaxBuy
	}
	if hand.Point >= 6 || s.rng.Intn(100) < 20 {
		return 1
	}
	return 0
}

// bzApplyBuy 记录一家买牌结果并返回 1418 响应体(同时推给其他玩家)。
func (s *Service) bzApplyBuy(r *Room, g *bzGame, seat *bzSeat, num int) map[string]any {
	if num < 0 {
		num = 0
	}
	if num > bzMaxBuy {
		num = bzMaxBuy
	}
	seat.Buy = num
	seat.BuyDone = true
	payload := s.bzBuyPayload(r, g, seat.UserID)
	for _, other := range g.Seats {
		if other.Bot || other.UserID == seat.UserID {
			continue
		}
		s.push(other.UserID, "1418", payload)
	}
	return payload
}

// bzBuyPayload 组装 1418 的 info 列表(客户端据此重排座位与 x2/x3 标记)。
func (s *Service) bzBuyPayload(r *Room, g *bzGame, buyer int64) map[string]any {
	infos := make([]map[string]any, 0, len(g.Seats))
	for _, seat := range g.Seats {
		banker := 0
		if seat.Index == g.Banker {
			banker = 1
		}
		infos = append(infos, map[string]any{
			"seat":     seat.Sit,
			"userId":   seat.UserID,
			"index":    seat.Buy,
			"score":    r.scoreOf(seat.UserID),
			"icon":     seat.Icon,
			"nickName": seat.Name,
			"status":   0,
			"banker":   banker,
			"sex":      0,
		})
	}
	return map[string]any{"code": 0, "userId": buyer, "playerNum": len(g.Seats), "info": infos}
}

// bzBeginDeal 进入发牌阶段：1411 指定有效座位(客户端据此落牌)。
// 注意客户端注释明确"服务端 setStage(4) 不广播 1402"，所以这里只推 1411。
func (s *Service) bzBeginDeal(r *Room, g *bzGame) {
	if g.Over {
		return
	}
	g.Stage = bzStageDeal
	g.Deadline = time.Time{}
	seats := make([]int, 0, len(g.Seats))
	for _, seat := range g.Seats {
		seats = append(seats, seat.Sit)
	}
	s.bzPushAll(g, "1411", map[string]any{"code": 0, "seats": seats, "notScore": []int{}})
	s.bzArm(r, g, bzBotDelay, func(r *Room, g *bzGame) { s.bzBeginRub(r, g) })
}

// bzBeginRub 进入搓牌阶段：1412 只把牌私发给牌主，亮牌后所有人可见。
func (s *Service) bzBeginRub(r *Room, g *bzGame) {
	if g.Over {
		return
	}
	g.Stage = bzStageRub
	g.Deadline = time.Now().Add(bzActionTimeout)
	for _, seat := range g.Seats {
		seat.Revealed = false
	}
	s.bzPushStage(r, g)
	for _, seat := range g.Seats {
		if seat.Bot || len(seat.Holds) < 2 {
			continue
		}
		s.push(seat.UserID, "1412", map[string]any{
			"seat":   seat.Sit,
			"pokers": []int{seat.Holds[0], seat.Holds[1]},
		})
	}
	s.bzArm(r, g, bzBotDelay, s.bzRubStep)
}

// bzRubStep 驱动亮牌：机器人逐个自动亮牌，真人超时自动亮牌。
func (s *Service) bzRubStep(r *Room, g *bzGame) {
	if g.Over || g.Stage != bzStageRub {
		return
	}
	for _, seat := range g.Seats {
		if !seat.Bot || seat.Revealed || len(seat.Holds) < 2 {
			continue
		}
		s.bzReveal(r, g, seat)
		if bzAllRevealed(g) {
			s.bzSettle(r, g)
			return
		}
		s.bzArm(r, g, bzBotDelay, s.bzRubStep)
		return
	}
	if remain := time.Until(g.Deadline); remain > 0 {
		s.bzArm(r, g, remain, s.bzRubStep)
		return
	}
	for _, seat := range g.Seats {
		if !seat.Revealed && len(seat.Holds) >= 2 {
			s.bzReveal(r, g, seat)
		}
	}
	s.bzSettle(r, g)
}

func bzAllRevealed(g *bzGame) bool {
	for _, seat := range g.Seats {
		if !seat.Revealed {
			return false
		}
	}
	return true
}

// bzReveal 亮出某家的牌并广播 1416。
func (s *Service) bzReveal(r *Room, g *bzGame, seat *bzSeat) map[string]any {
	seat.Revealed = true
	payload := map[string]any{
		"code":   0,
		"userId": seat.UserID,
		"seat":   seat.Sit,
		"pokers": []int{seat.Holds[0], seat.Holds[1]},
	}
	s.bzPushAll(g, "1416", payload)
	return payload
}

// bzSettle 比牌结算：庄家与每个闲家单独比，赢家按自己牌型倍率收分。
func (s *Service) bzSettle(r *Room, g *bzGame) {
	if g.Over {
		return
	}
	if g.Timer != nil {
		g.Timer.Stop()
		g.Timer = nil
	}
	g.Seq++
	g.Over = true
	g.Stage = bzStageSettle
	g.Deadline = time.Time{}
	r.Phase = "waiting"

	if g.Banker < 0 || g.Banker >= len(g.Seats) {
		g.Banker = 0
	}
	if g.Totals == nil {
		g.Totals = make(map[int64]int, len(g.Seats))
	}
	banker := g.Seats[g.Banker]
	bankerHand := bzEvalHand(banker.Holds)
	deltas := make(map[*bzSeat]int, len(g.Seats))
	for _, seat := range g.Seats {
		if seat.Index == g.Banker {
			continue
		}
		hand := bzEvalHand(seat.Holds)
		bankerWin := bankerHand.Key >= hand.Key // 同点庄家赢
		mult := hand.Mult
		if bankerWin {
			mult = bankerHand.Mult
		}
		amount := r.Rule.difen * (1 + seat.Buy*bzBuyRate) * mult
		if bankerWin {
			deltas[seat] -= amount
			deltas[banker] += amount
		} else {
			deltas[seat] += amount
			deltas[banker] -= amount
		}
	}
	for _, seat := range g.Seats {
		seat.Delta = s.takeRake(r, seat.UserID, deltas[seat])
		if player := r.playerByUserID(seat.UserID); player != nil {
			player.Score += seat.Delta
		}
		g.Totals[seat.UserID] += seat.Delta
	}

	infos := make([]map[string]any, 0, len(g.Seats))
	for _, seat := range g.Seats {
		infos = append(infos, map[string]any{
			"userId":   seat.UserID,
			"winScore": seat.Delta,
			"score":    r.scoreOf(seat.UserID),
			"seat":     seat.Sit,
			"sex":      0,
			"pokers":   seat.Holds,
		})
	}
	s.bzPushAll(g, "1413", map[string]any{"info": infos, "seat": banker.Sit})
	s.bzPushStage(r, g)
	g.Stage = bzStageReady
	g.Deadline = time.Now().Add(bzRoundDelay)
	s.bzPushStage(r, g)
	g.Deadline = time.Time{}

	if r.BaNo >= r.Rule.baNum {
		s.bzFinish(r, g)
		return
	}
	s.scheduleRound(r, bzRoundDelay)
}

// bzFinish 整桌总结算：下发 1417 并停桌。
func (s *Service) bzFinish(r *Room, g *bzGame) {
	best := int64(0)
	bestWin := -(1 << 30)
	for _, player := range r.Players {
		if win := g.Totals[player.UserID]; win > bestWin {
			bestWin = win
			best = player.UserID
		}
	}
	infos := make([]map[string]any, 0, len(r.Players))
	for _, player := range r.Players {
		isWinner := 0
		if player.UserID == best {
			isWinner = 1
		}
		infos = append(infos, map[string]any{
			"userId":      player.UserID,
			"winScore":    g.Totals[player.UserID],
			"nickName":    player.Name,
			"icon":        player.Head,
			"isBinWinner": isWinner,
		})
	}
	if bestWin < 0 {
		bestWin = 0
	}
	for _, player := range r.Players {
		if player.Bot {
			continue
		}
		s.push(player.UserID, "1417", map[string]any{"code": 0, "info": infos, "winScore": bestWin})
	}
	r.BaNo = 0
	r.bz = nil
	if r.timer != nil {
		r.timer.Stop()
		r.timer = nil
	}
}

// bzPushSnapshot 给每个真人推 1414(客户端据此开面板/重建牌桌)。
func (s *Service) bzPushSnapshot(r *Room, g *bzGame) {
	for _, seat := range g.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "1414", s.bzSnapshot(r, g, seat))
	}
}

// bzSnapshot 组装 1414 快照，字段逐字对齐 lua/Network/cmd/BaoZi/1414.lua。
func (s *Service) bzSnapshot(r *Room, g *bzGame, viewer *bzSeat) map[string]any {
	stage := bzStageWait
	if g != nil {
		stage = g.Stage
	}
	mySit := 0
	if viewer != nil {
		mySit = viewer.Sit
	}
	bankerSit := -1
	infos := make([]map[string]any, 0, len(r.Players))
	if g == nil {
		for _, player := range r.Players {
			infos = append(infos, map[string]any{
				"userId":       player.UserID,
				"nickName":     player.Name,
				"icon":         player.Head,
				"score":        player.Score,
				"seat":         player.Sit,
				"sex":          0,
				"index":        0,
				"banker":       0,
				"robBanker":    0,
				"havePoker":    false,
				"showPoker":    false,
				"rubCard":      false,
				"poker1":       0,
				"poker2":       0,
				"calculate":    false,
				"onlineStatus": 0,
			})
		}
	} else {
		if g.Banker >= 0 && g.Banker < len(g.Seats) {
			bankerSit = g.Seats[g.Banker].Sit
		}
		for _, seat := range g.Seats {
			own := viewer != nil && seat.UserID == viewer.UserID
			banker := 0
			if seat.Index == g.Banker {
				banker = 1
			}
			robBanker := 0
			if seat.Robbed {
				robBanker = seat.Rob
			}
			havePoker := stage >= bzStageDeal && len(seat.Holds) >= 2
			poker1, poker2 := 0, 0
			if havePoker && (seat.Revealed || own) {
				poker1, poker2 = seat.Holds[0], seat.Holds[1]
			}
			item := map[string]any{
				"userId":       seat.UserID,
				"nickName":     seat.Name,
				"icon":         seat.Icon,
				"score":        r.scoreOf(seat.UserID),
				"seat":         seat.Sit,
				"sex":          0,
				"index":        seat.Buy,
				"banker":       banker,
				"robBanker":    robBanker,
				"havePoker":    havePoker,
				"showPoker":    seat.Revealed,
				"rubCard":      own && stage == bzStageRub && !seat.Revealed && havePoker,
				"poker1":       poker1,
				"poker2":       poker2,
				"calculate":    stage >= bzStageSettle,
				"onlineStatus": 0,
			}
			if stage >= bzStageSettle {
				item["winScore"] = seat.Delta
			}
			infos = append(infos, item)
		}
	}

	payload := map[string]any{
		"code":          0,
		"playerNum":     len(r.Players),
		"bankerMode":    2, // 2=随机庄(抢庄)
		"roomId":        r.ID,
		"baseScore":     r.Rule.difen,
		"minPlayerNum":  r.Rule.startNum,
		"maxPlayerNum":  r.Rule.maxPlayer,
		"maxRound":      r.Rule.baNum,
		"robBanker":     1,
		"roomCardType":  1,
		"water":         0,
		"minScore":      r.Rule.difen,
		"clubId":        r.ClubID,
		"roomClubId":    r.ClubID,
		"gameClubId":    r.ClubID,
		"roomStatus":    r.roomStatus(),
		"currRound":     r.BaNo,
		"roundStage":    stage,
		"countdown":     bzRemainMs(g),
		"seat":          mySit,
		"bankerScore":   0,
		"voice":         false,
		"emoji":         false,
		"chat":          false,
		"displayRoomId": r.ID,
		"serverTime":    time.Now().UnixNano() / int64(time.Millisecond),
		"token":         "",
		"playerInfo":    infos,
	}
	if bankerSit >= 0 && stage >= bzStageSettle {
		payload["settleSeat"] = bankerSit
	}
	return payload
}

// bzReconnect 处理客户端 1414 请求：不在牌桌内回 105(客户端退回大厅)。
func (s *Service) bzReconnect(userID int64) map[string]any {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil {
		return map[string]any{"code": 105}
	}
	viewer := &bzSeat{UserID: player.UserID, Sit: player.Sit, Name: player.Name, Icon: player.Head, Bot: player.Bot}
	if r.bz != nil {
		if seat := r.bz.seatByUserID(userID); seat != nil {
			viewer = seat
		}
	}
	return s.bzSnapshot(r, r.bz, viewer)
}

// bzLeave 退出牌桌；对局中有人走人则本局作废重开，避免残缺座位。
func (s *Service) bzLeave(userID int64) (any, error) {
	r, _ := s.roomOfUser(userID)
	if r != nil && r.bz != nil {
		s.abortGame(r)
		s.scheduleRound(r, time.Second)
	}
	if _, err := s.leave(userID); err != nil {
		return nil, err
	}
	return map[string]any{"code": 0, "userId": userID, "flag": true}, nil
}

// bzRobRequest 处理 1410 抢庄/不抢庄。
func (s *Service) bzRobRequest(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		Banker int `json:"banker"`
	}
	_ = json.Unmarshal(payload, &input)
	r, _ := s.roomOfUser(userID)
	if r == nil {
		return nil, badRequest("不在牌桌中")
	}
	g := r.bz
	if g == nil || g.Over {
		return nil, badRequest("本局已结束")
	}
	if g.Stage != bzStageRob {
		return nil, badRequest("当前不是抢庄阶段")
	}
	seat := g.seatByUserID(userID)
	if seat == nil {
		return nil, badRequest("你不在本局中")
	}
	if seat.Robbed {
		return nil, badRequest("已经表过态")
	}
	rob := bzRobNo
	if input.Banker == bzRobYes {
		rob = bzRobYes
	}
	result := s.bzApplyRob(r, g, seat, rob)
	if bzAllRobbed(g) {
		s.bzResolveBanker(r, g)
	}
	return result, nil
}

// bzBuyRequest 处理 1418 买牌。
func (s *Service) bzBuyRequest(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		Num int `json:"num"`
	}
	_ = json.Unmarshal(payload, &input)
	r, _ := s.roomOfUser(userID)
	if r == nil {
		return nil, badRequest("不在牌桌中")
	}
	g := r.bz
	if g == nil || g.Over {
		return nil, badRequest("本局已结束")
	}
	if g.Stage != bzStageBuy {
		return nil, badRequest("当前不是买牌阶段")
	}
	seat := g.seatByUserID(userID)
	if seat == nil {
		return nil, badRequest("你不在本局中")
	}
	if seat.Index == g.Banker && !bzBankerCanBuy {
		return nil, badRequest("庄家不能买牌")
	}
	if seat.BuyDone {
		return nil, badRequest("已经买过牌")
	}
	result := s.bzApplyBuy(r, g, seat, input.Num)
	if bzAllBought(g) {
		s.bzBeginDeal(r, g)
	}
	return result, nil
}

// bzRevealRequest 处理 1416 亮牌。
func (s *Service) bzRevealRequest(userID int64) (any, error) {
	r, _ := s.roomOfUser(userID)
	if r == nil {
		return nil, badRequest("不在牌桌中")
	}
	g := r.bz
	if g == nil || g.Over {
		return nil, badRequest("本局已结束")
	}
	if g.Stage != bzStageRub {
		return nil, badRequest("当前不是亮牌阶段")
	}
	seat := g.seatByUserID(userID)
	if seat == nil || len(seat.Holds) < 2 {
		return nil, badRequest("你不在本局中")
	}
	if seat.Revealed {
		return map[string]any{"code": 0}, nil
	}
	result := s.bzReveal(r, g, seat)
	if bzAllRevealed(g) {
		s.bzSettle(r, g)
	}
	return result, nil
}
