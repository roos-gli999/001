package gaming

// 钧利麻将（协议号 12xx）单局对局实现 —— 已切换为漳浦无金16张玩法。
//
// 玩法来源：D:\baobao_game\server\game_server\gamemgr_wujin.js（漳浦无金16张，四人）。
//   万筒条108张 + 字牌28张 + 花牌8张 = 144张；手牌16张(庄家17)，胡牌=5组面子+1将；
//   无财神、无七对；花牌不参与手牌组合，每朵计台；分数=底分×台数，杠钱独立结算。
//   流局留牌16张；庄家胡/点炮涉及庄家时按 zhuang_multiplier 加倍。
//
// 花牌协议值（客户端 ConversionValue 61..77奇数 → 图集51..58 春夏秋冬梅兰竹菊）：
//   61春 63夏 65秋 67冬 71梅 73兰 75竹 77菊；>=61 即花。
//
// 牌面编码结论（读客户端 lua 确认，未自行发明）：
//   - View/JunLiMahjong/JunLiMahjongUtils.lua 的 ConversionValue 是协议值 → 图集 titleID 的唯一映射：
//     t=协议值%100（协议值<100 时 t=协议值）；
//     t 11..19 原样；t 21..29 映射到 titleID t+10；t 31..39 映射到 titleID t-10；
//     t 41→41 43→42 45→43 47→44 51→45 53→46 55→47 61→51 …77→58。
//   - Util/MahjongUtils.lua 图集定义：11..19=万，21..29=筒，31..39=条，41东 42南 43西 44北 45中 46发 47白，
//     51..58=花（春夏秋冬梅兰竹菊）。
//   结论：协议里 11..19=一万..九万；21..29 客户端显示为「条」；31..39 客户端显示为「筒」；
//   字牌在协议里是 41..55 的奇数序列：41东 43南 45西 47北 51中 53发 55白（花牌 61..77 奇数，本玩法不用）。
//   所以本文件所有下发的牌值都直接用上面这套协议值，客户端无需二次换算即可显示出正确牌面。
//
// 算法移植自 D:\baobao_game\server\game_server\gamemgr_bmj.js：
//   deal / mopai / fanCaishen / checkCanHu / canFormMelds / _splitDfs / findAllHuSplits /
//   calcTaiFromSplit / calculateTai / checkTingPai。
//   JS 内部用 0..33 的连续牌序（0-8筒 9-17条 18-26万 27-33字），本文件在胡牌/番数计算时
//   把协议值换成 mjAlgo* 连续序号后完全照抄那套 DFS，避免改动 JS 的顺子/财神判定。
//
// 客户端行为约定（读 JunLiMahjongGamePanel.lua 的 Callback_XXXX 得到）：
//   - 1231 请求字段 actionId/tobeCardIds/requestId；「过」按钮固定发 actionId=1（OnClickGuo）。
//   - 1232 广播字段 cardNo/fromUserId/actionId/actionType/playerUserId/tobeCardIds/tobeCards/cardId/
//     autoRun/isZimo/gangKaiHua/huaShangKaiHua/haiDiLaoYue；actionType 1摸 2打 3吃 4碰 51补杠 52明杠 53暗杠 6胡 8过 9补花。
//   - 1258 的 actions 是 JSON 字符串，客户端逐条读 actionId/actionType/cardId/cardNo/fromUserId/
//     tobeCardIds/tobeCards/playerUserId/priority/canPass/autoRun/optionsTobeCardIds/prohibitedCards，
//     并且只要发现某条 playerUserId 不是自己就整段 return，所以 1258 只能下发给动作归属者本人。
//   - 1252 handCards 是逗号串（整手牌，客户端先清空再重建）；1253 fapaiInfo 是 [userId,handCardsNum] 数组；
//     1257 读 chupaiUserId/cardPoolSize；1261/1264 的 huDetail/showdown/totalCalculate/playerInfo/rule 都是 JSON 字符串。

import (
	"encoding/json"
	"sort"
	"strconv"
	"strings"
	"time"
)

const (
	mjPlayerNum    = 4
	mjHandSize     = 16 // 漳浦16张：手牌16，庄家17
	mjBaseCount    = 17 // 胡牌时 手牌+副露 的张数基准（5组面子+1将，无杠）
	mjLiujuLeft    = 16 // 流局留牌数：剩余<=16张不再普通摸牌，直接荒庄
	mjBotDelay     = 900 * time.Millisecond
	mjActionTime   = 15 * time.Second
	mjSettleDelay  = 4 * time.Second
	mjPassActionID = 1 // 客户端「过」固定发 actionId=1（JunLiMahjongGamePanel.OnClickGuo）
	mjFirstAction  = 100
)

// 封顶台数与各番项台数由管理后台（rules 配置）下发，默认值与 gamemgr_wujin.js 的 taiRule 一致。
var (
	mjMaxTai   = 10
	mjFanTable = map[string]int{
		"hua_tai": 1, "peng_peng": 2, "ping_hu": 1, "bai_liu": 6,
		"qing_yise_youzi_youhua": 6, "qing_yise_youzi_wuhua": 12,
		"qing_yise_youhua_wuzi": 13, "qing_yise_wuzi_wuhua": 24,
		"men_qing": 1, "da_san_yuan": 8, "da_si_xi": 16,
		"honor_zhong": 2, "honor_fa": 2, "honor_bai": 2,
		"honor_dong": 1, "honor_nan": 1, "honor_xi": 1, "honor_bei": 1,
		"gang_kai": 2, "hai_di": 2, "qiang_gang": 2, "zi_mo": 1,
		"lian_zhuang": 1, "tian_hu": 8, "di_hu": 8,
		"zhuang_multiplier": 2, "ming_gang_score": 1, "an_gang_score": 2,
	}
)

// 动作类型，取值与客户端 Callback_1232 / Callback_1258 的判断完全一致。
const (
	mjActDraw     = 1
	mjActDiscard  = 2
	mjActChi      = 3
	mjActPeng     = 4
	mjActBuGang   = 51
	mjActMingGang = 52
	mjActAnGang   = 53
	mjActHu       = 6
	mjActPass     = 8
)

// 牌面（协议值，见文件头注释）。
const (
	mjCardDong  = 41
	mjCardNan   = 43
	mjCardXi    = 45
	mjCardBei   = 47
	mjCardZhong = 51
	mjCardFa    = 53
	mjCardBai   = 55
)

// 花牌协议值：春夏秋冬梅兰竹菊各 1 张，共 8 张。不参与手牌组合，只计台。
var mjFlowers = []int{61, 63, 65, 67, 71, 73, 75, 77}

// mjIsFlower 判断花牌（协议值 >=61，字牌最大 55）。
func mjIsFlower(card int) bool { return card >= 61 }

// mjSuit 返回花色：0=万 1=条 2=筒 3=字。
func mjSuit(card int) int {
	switch {
	case card >= 11 && card <= 19:
		return 0
	case card >= 21 && card <= 29:
		return 1
	case card >= 31 && card <= 39:
		return 2
	}
	return 3
}

// mjIsZi 判断字牌（东南西北中发白）。
func mjIsZi(card int) bool { return card >= mjCardDong && card <= mjCardBai }

// mjKind 返回花色内的点数：数牌 1..9；字牌 1..7（东南西北中发白）。
func mjKind(card int) int {
	if mjIsZi(card) {
		return (card-mjCardDong)/2 + 1
	}
	return card % 10
}

// mjCardOf 由花色与点数（1..9）拼出协议牌值。
func mjCardOf(suit, kind int) int { return suit*10 + 10 + kind }

// mjAlgo 把协议值换成 JS 那套 0..33 的连续序号：万0..8 条9..17 筒18..26
// 字：东27 南28 西29 北30 中31 发32 白33。
func mjAlgo(card int) int {
	if mjIsZi(card) {
		switch card {
		case mjCardDong:
			return 27
		case mjCardNan:
			return 28
		case mjCardXi:
			return 29
		case mjCardBei:
			return 30
		case mjCardZhong:
			return 31
		case mjCardFa:
			return 32
		}
		return 33
	}
	suit := mjSuit(card)
	return suit*9 + mjKind(card) - 1
}

// mjCardFromAlgo 是 mjAlgo 的反向换算。
func mjCardFromAlgo(idx int) int {
	if idx < 0 {
		return 0
	}
	if idx >= 27 {
		switch idx {
		case 27:
			return mjCardDong
		case 28:
			return mjCardNan
		case 29:
			return mjCardXi
		case 30:
			return mjCardBei
		case 31:
			return mjCardZhong
		case 32:
			return mjCardFa
		}
		return mjCardBai
	}
	return mjCardOf(idx/9, idx%9+1)
}

// mjNextCaishen 对应 JS fanCaishen 的「翻到的牌 +1」：数牌同花色 1..9 循环，字牌按
// 东南西北 4 循环、中发白 3 循环；翻到字牌时财神就是它自己。
func mjNextCaishen(card int) int {
	if mjIsZi(card) {
		return card
	}
	suit := mjSuit(card)
	kind := mjKind(card)%9 + 1
	return mjCardOf(suit, kind)
}

// mjBuildDeck 对应 JS shuffle：136 张（万/条/筒各 36，字牌 7 种各 4）。
// mjBuildDeck 对应 gamemgr_wujin.js shuffle：144 张（万/条/筒各 36，字牌 7 种各 4，花牌 8 张各 1）。
func mjBuildDeck() []int {
	deck := make([]int, 0, 144)
	for suit := 0; suit < 3; suit++ {
		for kind := 1; kind <= 9; kind++ {
			card := mjCardOf(suit, kind)
			for i := 0; i < 4; i++ {
				deck = append(deck, card)
			}
		}
	}
	for _, card := range []int{mjCardDong, mjCardNan, mjCardXi, mjCardBei, mjCardZhong, mjCardFa, mjCardBai} {
		for i := 0; i < 4; i++ {
			deck = append(deck, card)
		}
	}
	deck = append(deck, mjFlowers...)
	return deck
}

// mjAllKinds 是全部 34 种牌面（用于听牌遍历）。
func mjAllKinds() []int {
	kinds := make([]int, 0, 34)
	for suit := 0; suit < 3; suit++ {
		for kind := 1; kind <= 9; kind++ {
			kinds = append(kinds, mjCardOf(suit, kind))
		}
	}
	return append(kinds, mjCardDong, mjCardNan, mjCardXi, mjCardBei, mjCardZhong, mjCardFa, mjCardBai)
}

// mjGang 是一组杠（暗杠 an / 明杠 ming / 补杠 wan）。
type mjGang struct {
	Pai  int
	Type string
	From int64
}

// mjAction 是一条可选动作，对应客户端 1258 的一条 action。
// Options 里放的是「手牌真实牌值」的组合（吃/杠用），Pick 是玩家最终选中的那一组。
type mjAction struct {
	ActionID   int
	ActionType int
	CardID     int
	FromUser   int64
	CanPass    bool
	Options    [][]int
	Pick       []int
}

// mjSeat 是一个座位的对局状态。
type mjSeat struct {
	Index          int
	UserID         int64
	Bot            bool
	Holds          []int
	Hua            []int // 已亮出的花牌（漳浦：不参与手牌组合，每朵计台）
	Pengs          []int
	PengCards      [][]int
	Gangs          []mjGang
	Chis           [][]int
	Folds          []int
	TingMap        map[int]bool
	Hued           bool
	HuTai          int
	HuLogs         []string
	HuScore        int
	HuPai          int
	HuZimo         bool
	FangPao        bool
	CaishenInMelds int
	LastGangHua    bool
	LastHaiDi      bool
	LastDraw       int
	HasDrawn       bool // 开局发牌不算摸牌；天地胡只认尚未进行中盘摸牌的起手
	PassedHu       int
	Trust          bool
	Ting           bool
	GangScore      int // 杠钱独立结算的累计（明/暗/补杠即时收付）
}

// mjGame 是单局状态；Timer/Seq/Over 供 service.go 的 abortGame / scheduleRound 复位使用。
type mjGame struct {
	Room          *Room
	Seats         []*mjSeat
	Wall          []int
	DrawIdx       int
	TailIdx       int
	Turn          int
	Dealer        int
	Caishen       int
	FanPai        int
	ChuPai        int
	ChuPaiSeat    int
	QiangGangSeat int    // 等待抢杠响应时为补杠者座位；普通出牌/非抢杠为 -1
	Phase         string // discard=等待该家出牌 respond=等待吃碰杠胡响应 over=已结束
	Waiting       []int
	Responded     map[int]bool
	Choices       map[int]*mjAction
	SeatActs      map[int][]*mjAction
	ActionSeat    map[int]int
	NextActID     int
	WinnerSeat    int
	Lianzhuang    int
	DiscardCnt    int
	Over          bool
	Seq           int
	Timer         *time.Timer
	Dealing       bool // 开局发牌+补花阶段：补花只记录不广播，发完统一走 1260
}

func (g *mjGame) stopGame() {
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

func (g *mjGame) seatByUserID(userID int64) *mjSeat {
	for _, seat := range g.Seats {
		if seat.UserID == userID {
			return seat
		}
	}
	return nil
}

func (g *mjGame) seatUserID(index int) int64 {
	if index < 0 || index >= len(g.Seats) {
		return 0
	}
	return g.Seats[index].UserID
}

func (g *mjGame) nextSeat(from int) int {
	n := len(g.Seats)
	if n == 0 {
		return -1
	}
	return ((from % n) + 1) % n
}

// mjNextActionID 生成一个动作号；1 被客户端「过」占用，所以从 100 起。
func (g *mjGame) mjNextActionID() int {
	g.NextActID++
	if g.NextActID < mjFirstAction {
		g.NextActID = mjFirstAction
	}
	return g.NextActID
}

// isMahjongCommand 是钧利麻将真正处理的命令号白名单。
func isMahjongCommand(command string) bool {
	switch command {
	case "1221", // 玩家准备
		"1231", // 出牌 / 吃碰杠胡 / 过
		"1265", // 听牌（报听/探牌）
		"1205": // 取消托管
		return true
	}
	return false
}

func (s *Service) handleMahjong(userID int64, command string, payload json.RawMessage) (any, error) {
	switch command {
	case "1221":
		return s.mjReady(userID)
	case "1231":
		return s.mjRequest(userID, payload)
	case "1265":
		return s.mjTing(userID)
	case "1205":
		return s.mjCancelTrust(userID)
	}
	return nil, nil
}

// mjReady 处理 1221：广播 1222 readyInfo（客户端读 readyInfo[userId,status,onlineStatus]）。
func (s *Service) mjReady(userID int64) (any, error) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil {
		return nil, badRequest("不在牌桌中")
	}
	readyInfo := make([]map[string]any, 0, len(r.Players))
	for _, p := range r.Players {
		readyInfo = append(readyInfo, map[string]any{
			"userId":       p.UserID,
			"status":       1,
			"onlineStatus": 0,
		})
	}
	for _, p := range r.Players {
		if p.Bot {
			continue
		}
		s.push(p.UserID, "1222", map[string]any{"readyInfo": readyInfo})
	}
	if r.Phase != "playing" {
		s.scheduleRound(r, 300*time.Millisecond)
	}
	return map[string]any{"code": 0}, nil
}

// mjCancelTrust 处理 1205：取消托管，广播 1206。
func (s *Service) mjCancelTrust(userID int64) (any, error) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil {
		return nil, badRequest("不在牌桌中")
	}
	if r.mj != nil {
		if seat := r.mj.seatByUserID(userID); seat != nil {
			seat.Trust = false
		}
	}
	for _, p := range r.Players {
		if p.Bot {
			continue
		}
		s.push(p.UserID, "1206", map[string]any{"userId": userID})
	}
	return map[string]any{"code": 0}, nil
}

// mjSorted 返回升序副本，用于下发手牌串。
func mjSorted(cards []int) []int {
	out := append([]int{}, cards...)
	sort.Ints(out)
	return out
}

func mjContainsCard(cards []int, card int) bool {
	for _, c := range cards {
		if c == card {
			return true
		}
	}
	return false
}

// mjRemoveOne 从手牌里移除一张指定牌，返回是否移除成功。
func mjRemoveOne(holds []int, card int) ([]int, bool) {
	for i, c := range holds {
		if c == card {
			return append(holds[:i:i], holds[i+1:]...), true
		}
	}
	return holds, false
}

// mjParsePicks 解析 1231 的 tobeCardIds（逗号串）。
func mjParsePicks(raw string) ([]int, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return nil, nil
	}
	parts := strings.Split(raw, ",")
	out := make([]int, 0, len(parts))
	for _, part := range parts {
		part = strings.TrimSpace(part)
		if part == "" {
			continue
		}
		value, err := strconv.Atoi(part)
		if err != nil {
			return nil, err
		}
		out = append(out, value)
	}
	return out, nil
}

// mjSameSet 比较两组牌是否完全相同（忽略顺序）。
func mjSameSet(a, b []int) bool {
	if len(a) != len(b) {
		return false
	}
	left := append([]int{}, a...)
	right := append([]int{}, b...)
	sort.Ints(left)
	sort.Ints(right)
	for i := range left {
		if left[i] != right[i] {
			return false
		}
	}
	return true
}

// mjAddBot 给牌桌补一个机器人座位。
func (r *Room) mjAddBot() *RoomPlayer {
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

// mjWallLeft 返回牌墙剩余可摸张数。
func mjWallLeft(game *mjGame) int {
	left := game.TailIdx - game.DrawIdx
	if left < 0 {
		return 0
	}
	return left
}

// mjMopai 对应 JS mopai：从牌墙头摸牌；fromTail 为 true 时从牌尾摸（杠后补牌）。
func (s *Service) mjMopai(game *mjGame, seatIndex int, fromTail bool) int {
	if seatIndex < 0 || seatIndex >= len(game.Seats) {
		return -1
	}
	seat := game.Seats[seatIndex]
	var card int
	if fromTail {
		if game.TailIdx <= game.DrawIdx {
			return -1
		}
		game.TailIdx--
		card = game.Wall[game.TailIdx]
	} else {
		if game.DrawIdx >= game.TailIdx {
			return -1
		}
		card = game.Wall[game.DrawIdx]
		game.DrawIdx++
	}
	// 漳浦补花：摸到花亮在自己面前（计台，不进手牌），从牌墙尾部再补，补到仍是花继续补。
	if mjIsFlower(card) {
		seat.Hua = append(seat.Hua, card)
		if !game.Dealing {
			s.mjBroadcastBuHua(game, seat, card)
		}
		return s.mjMopai(game, seatIndex, true)
	}
	seat.Holds = append(seat.Holds, card)
	seat.LastDraw = card
	if !game.Dealing {
		seat.HasDrawn = true
	}
	return card
}

// mjBroadcastBuHua 中盘补花广播（1232 actionType=9），客户端 BuHuaLoop 亮花到花牌区。
// 开局补花不走这里（Dealing=true 时只记录，发完牌由 1260 统一下发）。
func (s *Service) mjBroadcastBuHua(game *mjGame, seat *mjSeat, card int) {
	drawn := formatCards([]int{card})
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "1232", map[string]any{
			"actionType":   9,
			"actionId":     0,
			"cardNo":       card,
			"cardId":       card,
			"playerUserId": seat.UserID,
			"fromUserId":   seat.UserID,
			"tobeCardIds":  drawn,
			"tobeCards":    drawn,
			"autoRun":      false,
		})
	}
}

// mjFanCaishen 对应 JS fanCaishen：翻一张牌定财神，翻到的牌放回牌尾（不可再摸到）。
func (s *Service) mjFanCaishen(game *mjGame) {
	if game.DrawIdx >= game.TailIdx {
		game.Caishen = -1
		return
	}
	card := game.Wall[game.DrawIdx]
	game.DrawIdx++
	game.FanPai = card
	game.Caishen = mjNextCaishen(card)
	game.Wall = append(game.Wall, card)
}

// startMahjongRound 对应 exports.start/deal：补机器人、洗牌、发牌、翻财神，并推送开局与手牌。
func (s *Service) startMahjongRound(r *Room) {
	if r.Phase == "playing" {
		return
	}
	r.fillBots(s.rng)
	for len(r.Players) < mjPlayerNum {
		r.Players = append(r.Players, r.mjAddBot())
	}
	if len(r.Players) > mjPlayerNum {
		r.Players = r.Players[:mjPlayerNum]
	}
	if len(r.Players) == 0 {
		return
	}

	r.BaNo++
	if r.BaNo <= 0 {
		r.BaNo = 1
	}

	dealer := r.button % mjPlayerNum
	lianzhuang := 0
	if prev := r.mj; prev != nil {
		prev.stopGame()
		if prev.WinnerSeat >= 0 && prev.WinnerSeat < len(prev.Seats) {
			winnerID := prev.Seats[prev.WinnerSeat].UserID
			for i, player := range r.Players {
				if player.UserID == winnerID {
					dealer = i
					break
				}
			}
			if dealer == prev.Dealer {
				lianzhuang = prev.Lianzhuang + 1
			}
		} else if dealer == prev.Dealer {
			// 荒庄留庄并累计连庄，与 gamemgr_wujin.js 的 lastHuIsBanker 规则一致。
			lianzhuang = prev.Lianzhuang + 1
		}
	}

	game := &mjGame{
		Room:          r,
		Dealer:        dealer,
		Turn:          dealer,
		ChuPai:        -1,
		ChuPaiSeat:    -1,
		QiangGangSeat: -1,
		WinnerSeat:    -1,
		Caishen:       -1,
		FanPai:        -1,
		Lianzhuang:    lianzhuang,
		Phase:         "discard",
		Responded:     make(map[int]bool, mjPlayerNum),
		Choices:       make(map[int]*mjAction, mjPlayerNum),
		SeatActs:      make(map[int][]*mjAction, mjPlayerNum),
		ActionSeat:    make(map[int]int, mjPlayerNum),
	}
	for i, player := range r.Players {
		game.Seats = append(game.Seats, &mjSeat{
			Index:   i,
			UserID:  player.UserID,
			Bot:     player.Bot,
			TingMap: make(map[int]bool),
		})
	}
	r.button = dealer
	game.Wall = mjBuildDeck()
	shuffleDeck(game.Wall, s.rng)
	game.DrawIdx = 0
	game.TailIdx = len(game.Wall)

	// 照抄 gamemgr_wujin.js deal：轮流每人 16 张，庄家多摸一张（共 17），发牌过程自动补花。
	game.Dealing = true
	seatIndex := dealer
	for i := 0; i < mjHandSize*mjPlayerNum; i++ {
		s.mjMopai(game, seatIndex, false)
		seatIndex = game.nextSeat(seatIndex)
	}
	s.mjMopai(game, dealer, false) // 庄家第 17 张
	game.Turn = dealer
	game.Dealing = false
	// 漳浦无金：不翻财神，Caishen 恒为 -1（胡牌/台数算法在 cs=0 下即标准无财神判定）。
	game.Caishen = -1
	game.FanPai = -1
	for _, seat := range game.Seats {
		seat.TingMap = mjCheckTingPai(seat, game.Caishen)
	}

	r.mj = game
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
		s.push(seat.UserID, "1251", map[string]any{
			"currBankerUid":   game.seatUserID(dealer),
			"currentBaNo":     r.BaNo,
			"lianzhuangTimes": game.Lianzhuang,
		})
		s.push(seat.UserID, "1252", map[string]any{"handCards": formatCards(mjSorted(seat.Holds))})
		// 开局补花(1260)：把所有座位已亮出的花牌推给每个人，客户端只存 huaList，
		// 等 1253 发牌动画结束后统一 ShowHuaPaiList，避免花牌先于发牌蹦出来。
		for _, target := range game.Seats {
			if len(target.Hua) == 0 {
				continue
			}
			s.push(seat.UserID, "1260", map[string]any{
				"userId": target.UserID,
				"buhua":  formatCards(target.Hua),
			})
		}
		s.push(seat.UserID, "1253", map[string]any{"code": 0, "fapaiInfo": fapaiInfo})
		s.push(seat.UserID, "1223", map[string]any{"code": 0})
	}
	s.mjPushTurn(r, game)
}

// mjPushTurn 推送转盘(1257) 并给当前出牌者下发 1258 动作。
func (s *Service) mjPushTurn(r *Room, game *mjGame) {
	if game.Over || len(game.Seats) == 0 {
		return
	}
	seat := game.Seats[game.Turn]
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "1257", map[string]any{
			"chupaiUserId": seat.UserID,
			"cardPoolSize": mjWallLeft(game),
		})
	}
	s.mjOfferTurnOptions(r, game, seat)
}

// mjOfferTurnOptions 给一个已经摸牌、可以出牌的座位下发 1258（出牌 + 自摸胡 + 暗杠/补杠）。
func (s *Service) mjOfferTurnOptions(r *Room, game *mjGame, seat *mjSeat) {
	s.mjOfferTurnOptionsMode(r, game, seat, true)
}

// mjOfferTurnOptionsMode 区分摸牌后与吃/碰后的出牌窗口：吃/碰后只能出牌，不能无摸牌直接胡或再杠。
func (s *Service) mjOfferTurnOptionsMode(r *Room, game *mjGame, seat *mjSeat, afterDraw bool) {
	game.Phase = "discard"
	game.Turn = seat.Index
	actions := make([]*mjAction, 0, 4)
	actions = append(actions, &mjAction{ActionType: mjActDiscard})
	if afterDraw && mjCheckCanHu(seat, game.Caishen) {
		actions = append(actions, &mjAction{ActionType: mjActHu, CardID: seat.LastDraw})
	}
	if afterDraw {
		if gangOptions := mjAnGangOptions(seat, game.Caishen); len(gangOptions) > 0 {
			actions = append(actions, &mjAction{ActionType: mjActAnGang, Options: gangOptions})
		}
		if gangOptions := mjBuGangOptions(seat, game.Caishen); len(gangOptions) > 0 {
			actions = append(actions, &mjAction{ActionType: mjActBuGang, Options: gangOptions})
		}
	}
	game.SeatActs[seat.Index] = actions
	for _, act := range actions {
		act.ActionID = game.mjNextActionID()
		game.ActionSeat[act.ActionID] = seat.Index
	}
	if !seat.Bot {
		s.push(seat.UserID, "1258", map[string]any{"actions": mjActionsJSON(seat, actions)})
	}
	delay := mjActionTime
	if seat.Bot || seat.Trust {
		delay = mjBotDelay
	}
	s.mjArmTimer(r, game, delay)
}

// mjArmTimer 统一的操作倒计时：机器人/托管 900ms，真人 15s。
func (s *Service) mjArmTimer(r *Room, game *mjGame, delay time.Duration) {
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	if game.Over {
		return
	}
	game.Seq++
	seq := game.Seq
	game.Timer = time.AfterFunc(delay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if game.Over || game.Seq != seq || r.mj != game {
			return
		}
		s.mjAutoAct(r, game)
	})
}

// mjActionsJSON 组装 1258 的 actions 字符串（字段名逐字对齐客户端 Callback_1258）。
func mjActionsJSON(seat *mjSeat, actions []*mjAction) string {
	items := make([]map[string]any, 0, len(actions))
	for _, act := range actions {
		options := make([]string, 0, len(act.Options))
		for _, combo := range act.Options {
			options = append(options, formatCards(combo))
		}
		tobe := ""
		if len(act.Options) > 0 {
			tobe = formatCards(act.Options[0])
		}
		item := map[string]any{
			"actionId":           act.ActionID,
			"actionType":         act.ActionType,
			"cardId":             act.CardID,
			"cardNo":             act.CardID,
			"fromUserId":         act.FromUser,
			"tobeCardIds":        tobe,
			"tobeCards":          tobe,
			"playerUserId":       seat.UserID,
			"priority":           mjActionPriority(act.ActionType),
			"canPass":            act.CanPass,
			"autoRun":            false,
			"optionsTobeCardIds": options,
			"prohibitedCards":    []int{},
		}
		items = append(items, item)
	}
	encoded, _ := json.Marshal(items)
	return string(encoded)
}

// mjActionPriority 用于多座位响应时定优先级：胡 > 杠 > 碰 > 吃。
func mjActionPriority(actionType int) int {
	switch actionType {
	case mjActHu:
		return 4
	case mjActMingGang, mjActAnGang, mjActBuGang:
		return 3
	case mjActPeng:
		return 2
	case mjActChi:
		return 1
	}
	return 0
}

// mjClearActions 清空全部待选动作。
func (s *Service) mjClearActions(game *mjGame) {
	game.SeatActs = make(map[int][]*mjAction, mjPlayerNum)
	game.ActionSeat = make(map[int]int, mjPlayerNum)
	game.Choices = make(map[int]*mjAction, mjPlayerNum)
	game.Responded = make(map[int]bool, mjPlayerNum)
	game.Waiting = nil
}

// mjPushFapai 广播 1253 手牌张数，保持各家手牌数与服务端一致。
func (s *Service) mjPushFapai(r *Room, game *mjGame) {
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
		s.push(seat.UserID, "1253", map[string]any{"code": 0, "fapaiInfo": fapaiInfo})
	}
}

// mjBroadcast 向所有真人座位广播 1232。
func (s *Service) mjBroadcast(r *Room, game *mjGame, data map[string]any) {
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "1232", data)
	}
}

// mjAdvanceTo 推进到某个座位摸牌（转盘 → 摸牌 → 出牌选项）。
func (s *Service) mjAdvanceTo(r *Room, game *mjGame, seatIndex int) {
	if game.Over {
		return
	}
	if seatIndex < 0 || seatIndex >= len(game.Seats) {
		return
	}
	if mjWallLeft(game) <= mjLiujuLeft {
		s.mjSettle(r, game, -1, 0, false, -1)
		return
	}
	seat := game.Seats[seatIndex]
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "1257", map[string]any{
			"chupaiUserId": seat.UserID,
			"cardPoolSize": mjWallLeft(game),
		})
	}
	card := s.mjMopai(game, seatIndex, false)
	if card < 0 {
		s.mjSettle(r, game, -1, 0, false, -1)
		return
	}
	seat.LastGangHua = false
	seat.LastHaiDi = mjWallLeft(game) <= mjLiujuLeft
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		drawn := ""
		if other.Index == seatIndex {
			drawn = formatCards([]int{card})
		}
		s.push(other.UserID, "1232", map[string]any{
			"actionType":   mjActDraw,
			"actionId":     0,
			"cardNo":       card,
			"cardId":       card,
			"playerUserId": seat.UserID,
			"fromUserId":   seat.UserID,
			"tobeCardIds":  drawn,
			"tobeCards":    drawn,
			"autoRun":      false,
		})
	}
	seat.TingMap = mjCheckTingPai(seat, game.Caishen)
	s.mjPushFapai(r, game)
	s.mjOfferTurnOptions(r, game, seat)
}

// mjDoDiscard 执行出牌：移出手牌、记入弃牌堆、广播 1232，然后计算他家反应。
func (s *Service) mjDoDiscard(r *Room, game *mjGame, seat *mjSeat, card int) {
	if game.Over {
		return
	}
	holds, ok := mjRemoveOne(seat.Holds, card)
	if !ok {
		return
	}
	seat.Holds = holds
	seat.Folds = append(seat.Folds, card)
	seat.LastGangHua = false
	seat.LastHaiDi = false
	game.ChuPai = card
	game.ChuPaiSeat = seat.Index
	game.QiangGangSeat = -1
	game.DiscardCnt++
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
	s.mjClearActions(game)
	s.mjBroadcast(r, game, map[string]any{
		"actionType":   mjActDiscard,
		"actionId":     0,
		"cardNo":       card,
		"cardId":       card,
		"playerUserId": seat.UserID,
		"fromUserId":   seat.UserID,
		"tobeCardIds":  formatCards([]int{card}),
		"tobeCards":    formatCards([]int{card}),
		"autoRun":      seat.Bot || seat.Trust,
	})
	s.mjPushFapai(r, game)
	s.mjOfferReactions(r, game, seat, card)
}

// mjOfferReactions 计算其他座位的吃/碰/杠/胡反应并下发 1258。
func (s *Service) mjOfferReactions(r *Room, game *mjGame, from *mjSeat, card int) {
	game.Waiting = nil
	hasAny := false
	for i := 0; i < len(game.Seats); i++ {
		if i == from.Index {
			continue
		}
		seat := game.Seats[i]
		actions := make([]*mjAction, 0, 4)
		if card != game.Caishen && mjCanHuWith(seat, card, game.Caishen) {
			actions = append(actions, &mjAction{ActionType: mjActHu, CardID: card, FromUser: from.UserID, CanPass: true})
		}
		if card != game.Caishen {
			if tiles := mjSameTiles(seat.Holds, card, 3); len(tiles) == 3 {
				actions = append(actions, &mjAction{
					ActionType: mjActMingGang,
					CardID:     card,
					FromUser:   from.UserID,
					CanPass:    true,
					Options:    [][]int{tiles},
				})
			}
			if tiles := mjSameTiles(seat.Holds, card, 2); len(tiles) == 2 {
				actions = append(actions, &mjAction{
					ActionType: mjActPeng,
					CardID:     card,
					FromUser:   from.UserID,
					CanPass:    true,
					Options:    [][]int{tiles},
				})
			}
		}
		if i == game.nextSeat(from.Index) {
			if combos := mjChiCombos(seat, card, game.Caishen); len(combos) > 0 {
				actions = append(actions, &mjAction{
					ActionType: mjActChi,
					CardID:     card,
					FromUser:   from.UserID,
					CanPass:    true,
					Options:    combos,
				})
			}
		}
		if len(actions) == 0 {
			continue
		}
		hasAny = true
		game.Waiting = append(game.Waiting, i)
		game.SeatActs[i] = actions
		for _, act := range actions {
			act.ActionID = game.mjNextActionID()
			game.ActionSeat[act.ActionID] = i
		}
		if !seat.Bot {
			s.push(seat.UserID, "1258", map[string]any{"actions": mjActionsJSON(seat, actions)})
		}
	}
	if !hasAny {
		s.mjAdvanceTo(r, game, game.nextSeat(from.Index))
		return
	}
	game.Phase = "respond"
	s.mjArmRespond(r, game)
}

// mjArmRespond 给响应窗口计时：有机器人先 900ms 让机器人决定，剩下真人 15s 超时自动过。
func (s *Service) mjArmRespond(r *Room, game *mjGame) {
	delay := mjActionTime
	for _, idx := range game.Waiting {
		if game.Responded[idx] {
			continue
		}
		seat := game.Seats[idx]
		if seat.Bot || seat.Trust {
			delay = mjBotDelay
			break
		}
	}
	s.mjArmTimer(r, game, delay)
}

// mjAllResponded 判断响应窗口是否已全部表态。
func (s *Service) mjAllResponded(game *mjGame) bool {
	for _, idx := range game.Waiting {
		if !game.Responded[idx] {
			return false
		}
	}
	return true
}

// mjBotRespond 机器人选择响应动作：胡 > 杠 > 碰 > 吃 > 过。
func (s *Service) mjBotRespond(game *mjGame, seat *mjSeat) {
	best := (*mjAction)(nil)
	for _, act := range game.SeatActs[seat.Index] {
		if best == nil || mjActionPriority(act.ActionType) > mjActionPriority(best.ActionType) {
			best = act
		}
	}
	game.Responded[seat.Index] = true
	if best == nil {
		return
	}
	chosen := *best
	if len(best.Options) > 0 {
		chosen.Pick = best.Options[0]
	}
	game.Choices[seat.Index] = &chosen
}

// mjResolveResponses 汇总响应并按优先级执行。
func (s *Service) mjResolveResponses(r *Room, game *mjGame) {
	if game.Over {
		return
	}
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
	from := game.ChuPaiSeat
	card := game.ChuPai
	qiangSeat := game.QiangGangSeat
	bestSeat := -1
	bestPri := 0
	var bestAct *mjAction
	distance := func(idx int) int {
		if idx < 0 {
			return mjPlayerNum
		}
		n := len(game.Seats)
		return (idx - from + n) % n
	}
	waiting := append([]int{}, game.Waiting...)
	for _, idx := range waiting {
		act := game.Choices[idx]
		if act == nil {
			continue
		}
		pri := mjActionPriority(act.ActionType)
		if pri == 0 {
			continue
		}
		if pri > bestPri || (pri == bestPri && distance(idx) < distance(bestSeat)) {
			bestPri = pri
			bestSeat = idx
			bestAct = act
		}
	}
	game.Waiting = nil
	game.Phase = "discard"
	s.mjClearActions(game)
	if bestAct == nil || bestSeat < 0 {
		if qiangSeat >= 0 && qiangSeat < len(game.Seats) {
			// 补杠未被抢：全部过牌后落杠，再从牌墙尾部补牌。
			s.mjCommitBuGang(r, game, game.Seats[qiangSeat], []int{card})
			return
		}
		// 全部不要：该牌留在出牌者的弃牌堆，轮到下家摸牌。
		s.mjAdvanceTo(r, game, game.nextSeat(from))
		return
	}
	seat := game.Seats[bestSeat]
	switch bestAct.ActionType {
	case mjActHu:
		s.mjDoHu(r, game, seat, card, false, from)
	case mjActMingGang:
		s.mjDoMingGang(r, game, seat, card, from, bestAct.Pick)
	case mjActPeng:
		s.mjDoPeng(r, game, seat, card, from, bestAct.Pick)
	case mjActChi:
		s.mjDoChi(r, game, seat, card, from, bestAct.Pick)
	default:
		s.mjAdvanceTo(r, game, game.nextSeat(from))
	}
}

// mjTakeDiscard 把别人打出的牌从出牌者弃牌堆里取出（吃/碰/杠成功时）。
func mjTakeDiscard(game *mjGame, card int) {
	if game.ChuPaiSeat < 0 || game.ChuPaiSeat >= len(game.Seats) {
		return
	}
	source := game.Seats[game.ChuPaiSeat]
	for i := len(source.Folds) - 1; i >= 0; i-- {
		if source.Folds[i] == card {
			source.Folds = append(source.Folds[:i], source.Folds[i+1:]...)
			return
		}
	}
}

// mjDoChi 执行吃牌。
func (s *Service) mjDoChi(r *Room, game *mjGame, seat *mjSeat, card int, from int, pick []int) {
	if len(pick) != 2 {
		s.mjAdvanceTo(r, game, game.nextSeat(from))
		return
	}
	for _, c := range pick {
		holds, ok := mjRemoveOne(seat.Holds, c)
		if !ok {
			s.mjAdvanceTo(r, game, game.nextSeat(from))
			return
		}
		seat.Holds = holds
	}
	mjTakeDiscard(game, card)
	group := append(append([]int{}, pick...), card)
	seat.Chis = append(seat.Chis, group)
	seat.TingMap = mjCheckTingPai(seat, game.Caishen)
	s.mjBroadcast(r, game, map[string]any{
		"actionType":   mjActChi,
		"actionId":     0,
		"cardNo":       card,
		"cardId":       card,
		"playerUserId": seat.UserID,
		"fromUserId":   game.seatUserID(from),
		"tobeCardIds":  formatCards(pick),
		"tobeCards":    formatCards(pick),
		"autoRun":      seat.Bot || seat.Trust,
	})
	s.mjPushFapai(r, game)
	s.mjOfferTurnOptionsMode(r, game, seat, false)
}

// mjDoPeng 执行碰牌。
func (s *Service) mjDoPeng(r *Room, game *mjGame, seat *mjSeat, card int, from int, pick []int) {
	if len(pick) == 0 {
		pick = mjSameTiles(seat.Holds, card, 2)
	}
	if len(pick) != 2 {
		s.mjAdvanceTo(r, game, game.nextSeat(from))
		return
	}
	for _, c := range pick {
		holds, ok := mjRemoveOne(seat.Holds, c)
		if !ok {
			s.mjAdvanceTo(r, game, game.nextSeat(from))
			return
		}
		seat.Holds = holds
	}
	mjTakeDiscard(game, card)
	seat.Pengs = append(seat.Pengs, card)
	seat.PengCards = append(seat.PengCards, []int{card, card, card})
	if card == game.Caishen {
		seat.CaishenInMelds += 3
	}
	seat.TingMap = mjCheckTingPai(seat, game.Caishen)
	s.mjBroadcast(r, game, map[string]any{
		"actionType":   mjActPeng,
		"actionId":     0,
		"cardNo":       card,
		"cardId":       card,
		"playerUserId": seat.UserID,
		"fromUserId":   game.seatUserID(from),
		"tobeCardIds":  formatCards(pick),
		"tobeCards":    formatCards(pick),
		"autoRun":      seat.Bot || seat.Trust,
	})
	s.mjPushFapai(r, game)
	s.mjOfferTurnOptionsMode(r, game, seat, false)
}

// mjDoMingGang 执行明杠（杠别人打出的牌）。
func (s *Service) mjDoMingGang(r *Room, game *mjGame, seat *mjSeat, card int, from int, pick []int) {
	if len(pick) == 0 {
		pick = mjSameTiles(seat.Holds, card, 3)
	}
	if len(pick) != 3 {
		s.mjAdvanceTo(r, game, game.nextSeat(from))
		return
	}
	for _, c := range pick {
		holds, ok := mjRemoveOne(seat.Holds, c)
		if !ok {
			s.mjAdvanceTo(r, game, game.nextSeat(from))
			return
		}
		seat.Holds = holds
	}
	mjTakeDiscard(game, card)
	seat.Gangs = append(seat.Gangs, mjGang{Pai: card, Type: "ming", From: game.seatUserID(from)})
	s.mjBroadcast(r, game, map[string]any{
		"actionType":   mjActMingGang,
		"actionId":     0,
		"cardNo":       card,
		"cardId":       card,
		"playerUserId": seat.UserID,
		"fromUserId":   game.seatUserID(from),
		"tobeCardIds":  formatCards(pick),
		"tobeCards":    formatCards(pick),
		"autoRun":      seat.Bot || seat.Trust,
	})
	s.mjPushFapai(r, game)
	s.mjDrawReplacement(r, game, seat)
}

// mjDoAnGang 执行暗杠。
func (s *Service) mjDoAnGang(r *Room, game *mjGame, seat *mjSeat, pick []int) {
	if len(pick) != 4 {
		return
	}
	for _, c := range pick {
		holds, ok := mjRemoveOne(seat.Holds, c)
		if !ok {
			return
		}
		seat.Holds = holds
	}
	pai := pick[0]
	seat.Gangs = append(seat.Gangs, mjGang{Pai: pai, Type: "an"})
	if pai == game.Caishen {
		seat.CaishenInMelds += 4
	}
	s.mjBroadcast(r, game, map[string]any{
		"actionType":   mjActAnGang,
		"actionId":     0,
		"cardNo":       pai,
		"cardId":       pai,
		"playerUserId": seat.UserID,
		"fromUserId":   seat.UserID,
		"tobeCardIds":  formatCards(pick),
		"tobeCards":    formatCards(pick),
		"autoRun":      seat.Bot || seat.Trust,
	})
	s.mjPushFapai(r, game)
	s.mjDrawReplacement(r, game, seat)
}

// mjDoBuGang 发起补杠。先让其余玩家抢杠胡；全部过牌后才真正落杠并补牌。
func (s *Service) mjDoBuGang(r *Room, game *mjGame, seat *mjSeat, pick []int) {
	if len(pick) != 1 {
		return
	}
	pai := pick[0]
	if !mjContainsCard(seat.Pengs, pai) || !mjContainsCard(seat.Holds, pai) {
		return
	}

	s.mjClearActions(game)
	game.ChuPai = pai
	game.ChuPaiSeat = seat.Index
	game.QiangGangSeat = seat.Index
	for _, other := range game.Seats {
		if other.Index == seat.Index || !mjCanHuWith(other, pai, game.Caishen) {
			continue
		}
		act := &mjAction{ActionType: mjActHu, CardID: pai, FromUser: seat.UserID, CanPass: true}
		act.ActionID = game.mjNextActionID()
		game.SeatActs[other.Index] = []*mjAction{act}
		game.ActionSeat[act.ActionID] = other.Index
		game.Waiting = append(game.Waiting, other.Index)
		if !other.Bot {
			s.push(other.UserID, "1258", map[string]any{"actions": mjActionsJSON(other, []*mjAction{act})})
		}
	}
	if len(game.Waiting) == 0 {
		s.mjCommitBuGang(r, game, seat, pick)
		return
	}
	game.Phase = "respond"
	s.mjArmRespond(r, game)
}

// mjCommitBuGang 在无人抢杠后执行补杠（碰过的牌再摸到一张）。
func (s *Service) mjCommitBuGang(r *Room, game *mjGame, seat *mjSeat, pick []int) {
	if len(pick) != 1 {
		return
	}
	pai := pick[0]
	index := -1
	for i, p := range seat.Pengs {
		if p == pai {
			index = i
			break
		}
	}
	if index < 0 {
		return
	}
	holds, ok := mjRemoveOne(seat.Holds, pai)
	if !ok {
		return
	}
	seat.Holds = holds
	seat.Pengs = append(seat.Pengs[:index], seat.Pengs[index+1:]...)
	if index < len(seat.PengCards) {
		seat.PengCards = append(seat.PengCards[:index], seat.PengCards[index+1:]...)
	}
	seat.Gangs = append(seat.Gangs, mjGang{Pai: pai, Type: "wan"})
	game.QiangGangSeat = -1
	game.ChuPai = -1
	game.ChuPaiSeat = -1
	s.mjBroadcast(r, game, map[string]any{
		"actionType":   mjActBuGang,
		"actionId":     0,
		"cardNo":       pai,
		"cardId":       pai,
		"playerUserId": seat.UserID,
		"fromUserId":   seat.UserID,
		"tobeCardIds":  formatCards(pick),
		"tobeCards":    formatCards(pick),
		"autoRun":      seat.Bot || seat.Trust,
	})
	s.mjPushFapai(r, game)
	s.mjDrawReplacement(r, game, seat)
}

// mjDrawReplacement 杠后从牌尾补一张：自己收 1254 补牌，其他人收 1255 通知。
func (s *Service) mjDrawReplacement(r *Room, game *mjGame, seat *mjSeat) {
	if game.Over {
		return
	}
	if mjWallLeft(game) <= 0 {
		s.mjSettle(r, game, -1, 0, false, -1)
		return
	}
	card := s.mjMopai(game, seat.Index, true)
	if card < 0 {
		s.mjSettle(r, game, -1, 0, false, -1)
		return
	}
	seat.LastGangHua = true
	seat.LastHaiDi = false
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		if other.Index == seat.Index {
			s.push(other.UserID, "1254", map[string]any{"code": 0, "bupai": formatCards([]int{card})})
		} else {
			s.push(other.UserID, "1255", map[string]any{"code": 0, "userId": seat.UserID, "bupaiNum": 1})
		}
	}
	seat.TingMap = mjCheckTingPai(seat, game.Caishen)
	s.mjPushFapai(r, game)
	s.mjOfferTurnOptions(r, game, seat)
}

// mjDoHu 执行胡牌：算台、算分、推送 1232，随后结算。
func (s *Service) mjDoHu(r *Room, game *mjGame, seat *mjSeat, card int, zimo bool, fromSeat int) {
	if game.Over {
		return
	}
	if !zimo {
		seat.Holds = append(seat.Holds, card)
	}
	qiang := !zimo && fromSeat >= 0 && game.QiangGangSeat == fromSeat
	tianHu := zimo && seat.Index == game.Dealer && game.DiscardCnt == 0 && !seat.HasDrawn && mjTaiRule("tian_hu") > 0
	diHu := !zimo && !qiang && fromSeat == game.Dealer && game.DiscardCnt == 1 && !seat.HasDrawn && mjTaiRule("di_hu") > 0
	extra := mjHuExtra{
		Zimo:      zimo,
		GangKai:   zimo && seat.LastGangHua,
		HaiDi:     zimo && seat.LastHaiDi,
		QiangGang: qiang,
		TianHu:    tianHu,
		DiHu:      diHu,
		huPai:     card,
	}
	tai, logs := mjCalcTai(seat, game.Caishen, extra, game.Dealer, game.Lianzhuang)
	base := r.Rule.difen
	if base <= 0 {
		base = 1
	}
	// 漳浦：胡分基数 = 底分 × 台数（乘法，非钧利的翻倍）；庄家倍数在 mjSettle 按付款方另算。
	score := base * tai
	seat.Hued = true
	seat.HuTai = tai
	seat.HuLogs = logs
	seat.HuScore = score
	seat.HuPai = card
	seat.HuZimo = zimo
	game.WinnerSeat = seat.Index
	if !zimo && !qiang && fromSeat >= 0 && fromSeat < len(game.Seats) {
		game.Seats[fromSeat].FangPao = true
	}
	s.mjBroadcast(r, game, map[string]any{
		"actionType":     mjActHu,
		"actionId":       0,
		"cardNo":         card,
		"cardId":         card,
		"playerUserId":   seat.UserID,
		"fromUserId":     game.seatUserID(fromSeat),
		"tobeCardIds":    "",
		"tobeCards":      "",
		"isZimo":         zimo || qiang,
		"autoRun":        seat.Bot || seat.Trust,
		"gangKaiHua":     extra.GangKai,
		"huaShangKaiHua": false,
		"haiDiLaoYue":    extra.HaiDi,
	})
	s.mjSettle(r, game, seat.Index, card, zimo, fromSeat)
}

// mjAutoAct 是超时/机器人代打入口。
func (s *Service) mjAutoAct(r *Room, game *mjGame) {
	if game.Over {
		return
	}
	if game.Phase == "respond" {
		botPending := false
		for _, idx := range game.Waiting {
			if game.Responded[idx] {
				continue
			}
			seat := game.Seats[idx]
			if !seat.Bot && !seat.Trust {
				continue
			}
			botPending = true
			s.mjBotRespond(game, seat)
		}
		if botPending {
			if s.mjAllResponded(game) {
				s.mjResolveResponses(r, game)
				return
			}
			s.mjArmRespond(r, game)
			return
		}
		// 真人超时：全部按「过」处理
		for _, idx := range game.Waiting {
			game.Responded[idx] = true
		}
		s.mjResolveResponses(r, game)
		return
	}
	if game.Turn < 0 || game.Turn >= len(game.Seats) {
		return
	}
	seat := game.Seats[game.Turn]
	if seat == nil {
		return
	}
	if mjCheckCanHu(seat, game.Caishen) {
		s.mjClearActions(game)
		s.mjDoHu(r, game, seat, seat.LastDraw, true, -1)
		return
	}
	card := mjChooseDiscard(seat, game.Caishen)
	if card == 0 {
		s.mjSettle(r, game, -1, 0, false, -1)
		return
	}
	s.mjClearActions(game)
	s.mjDoDiscard(r, game, seat, card)
}

// mjChooseDiscard 机器人/托管出牌策略：优先打孤张小牌（边张、字牌）。
func mjChooseDiscard(seat *mjSeat, caishen int) int {
	if len(seat.Holds) == 0 {
		return 0
	}
	counts := make(map[int]int, len(seat.Holds))
	for _, card := range seat.Holds {
		counts[card]++
	}
	best := 0
	bestScore := 1 << 20
	for _, card := range seat.Holds {
		if card == caishen {
			continue
		}
		score := 0
		if mjIsZi(card) {
			score += 2
		}
		score += (counts[card] - 1) * 10
		kind := mjKind(card)
		if !mjIsZi(card) {
			suit := mjSuit(card)
			if kind < 9 && counts[mjCardOf(suit, kind+1)] > 0 {
				score += 6
			}
			if kind > 1 && counts[mjCardOf(suit, kind-1)] > 0 {
				score += 6
			}
			if kind < 8 && counts[mjCardOf(suit, kind+2)] > 0 {
				score += 3
			}
			if kind > 2 && counts[mjCardOf(suit, kind-2)] > 0 {
				score += 3
			}
			if kind == 1 || kind == 9 {
				score -= 2
			}
		}
		if score < bestScore {
			bestScore = score
			best = card
		}
	}
	if best == 0 {
		best = seat.Holds[len(seat.Holds)-1]
	}
	return best
}

// mjSameTiles 取手中指定牌面的最多 need 张真实牌。
func mjSameTiles(holds []int, card int, need int) []int {
	out := make([]int, 0, need)
	for _, c := range holds {
		if c == card && len(out) < need {
			out = append(out, c)
		}
	}
	return out
}

// mjCanHuWith 把一张牌试进手牌后判胡，不改变原手牌。
func mjCanHuWith(seat *mjSeat, card int, caishen int) bool {
	origin := seat.Holds
	seat.Holds = append(append([]int{}, origin...), card)
	ok := mjCheckCanHu(seat, caishen)
	seat.Holds = origin
	return ok
}

// mjChiCombos 对应 checkCanChi：返回可吃的两张手牌组合。
func mjChiCombos(seat *mjSeat, card int, caishen int) [][]int {
	if mjIsZi(card) || card == caishen {
		return nil
	}
	suit := mjSuit(card)
	kind := mjKind(card)
	combos := make([][]int, 0, 3)
	try := func(k1, k2 int) {
		if k1 < 1 || k1 > 9 || k2 < 1 || k2 > 9 {
			return
		}
		c1 := mjCardOf(suit, k1)
		c2 := mjCardOf(suit, k2)
		if c1 == caishen || c2 == caishen {
			return
		}
		t1 := mjSameTiles(seat.Holds, c1, 1)
		t2 := mjSameTiles(seat.Holds, c2, 1)
		if len(t1) == 1 && len(t2) == 1 {
			combos = append(combos, []int{c1, c2})
		}
	}
	try(kind-2, kind-1)
	try(kind-1, kind+1)
	try(kind+1, kind+2)
	return combos
}

// mjAnGangOptions 返回暗杠可选组合（每种的 4 张真实手牌）。
func mjAnGangOptions(seat *mjSeat, caishen int) [][]int {
	counts := make(map[int]int, len(seat.Holds))
	for _, card := range seat.Holds {
		counts[card]++
	}
	options := make([][]int, 0, 2)
	for card, count := range counts {
		if count < 4 {
			continue
		}
		if card == caishen {
			continue
		}
		if mjHasGanged(seat, card) {
			continue
		}
		options = append(options, []int{card, card, card, card})
	}
	sort.Slice(options, func(i, j int) bool { return options[i][0] < options[j][0] })
	return options
}

// mjBuGangOptions 返回补杠可选组合（碰过且手里还有一张）。
func mjBuGangOptions(seat *mjSeat, caishen int) [][]int {
	options := make([][]int, 0, 2)
	for _, pai := range seat.Pengs {
		if mjHasGanged(seat, pai) {
			continue
		}
		if mjContainsCard(seat.Holds, pai) {
			options = append(options, []int{pai})
		}
	}
	return options
}

// mjHasGanged 判断某牌面是否已经杠过。
func mjHasGanged(seat *mjSeat, pai int) bool {
	for _, gang := range seat.Gangs {
		if gang.Pai == pai {
			return true
		}
	}
	return false
}

// mjFindAction 按 actionId 找动作。
func mjFindAction(actions []*mjAction, actionID int) *mjAction {
	for _, act := range actions {
		if act.ActionID == actionID {
			return act
		}
	}
	return nil
}

// mjMatchOption 在可选组合里找出与请求完全一致的一组。
func mjMatchOption(options [][]int, picks []int) []int {
	for _, combo := range options {
		if mjSameSet(combo, picks) {
			return combo
		}
	}
	return nil
}

// mjRequest 处理 1231：出牌 / 吃碰杠胡 / 过（客户端「过」固定发 actionId=1）。
func (s *Service) mjRequest(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		ActionID    int    `json:"actionId"`
		TobeCardIds string `json:"tobeCardIds"`
		RequestID   string `json:"requestId"`
	}
	if err := json.Unmarshal(payload, &input); err != nil {
		return nil, badRequest("出牌参数无效")
	}
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil || r.mj == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.mj
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	seat := game.seatByUserID(userID)
	if seat == nil {
		return nil, badRequest("不在牌局中")
	}
	picks, err := mjParsePicks(input.TobeCardIds)
	if err != nil {
		return nil, badRequest("出牌参数无效")
	}

	if input.ActionID == mjPassActionID {
		if game.Phase != "respond" {
			return nil, badRequest("当前无需过牌")
		}
		if game.Responded[seat.Index] {
			return nil, badRequest("已经操作过了")
		}
		game.Responded[seat.Index] = true
		if s.mjAllResponded(game) {
			s.mjResolveResponses(r, game)
		}
		return map[string]any{"code": 0}, nil
	}

	act := mjFindAction(game.SeatActs[seat.Index], input.ActionID)
	if act == nil {
		return nil, badRequest("无效行为")
	}
	switch act.ActionType {
	case mjActDiscard:
		if game.Phase != "discard" || game.Turn != seat.Index {
			return nil, badRequest("还没轮到你出牌")
		}
		if len(picks) != 1 {
			return nil, badRequest("出牌参数无效")
		}
		card := picks[0]
		if !mjContainsCard(seat.Holds, card) {
			return nil, badRequest("手牌中没有这张牌")
		}
		s.mjClearActions(game)
		s.mjDoDiscard(r, game, seat, card)
		return map[string]any{"code": 0}, nil
	case mjActAnGang, mjActBuGang:
		if game.Phase != "discard" || game.Turn != seat.Index {
			return nil, badRequest("还没轮到你操作")
		}
		combo := mjMatchOption(act.Options, picks)
		if combo == nil && len(act.Options) == 1 && len(picks) == 0 {
			combo = act.Options[0]
		}
		if combo == nil {
			return nil, badRequest("杠牌组合非法")
		}
		left := append([]int{}, seat.Holds...)
		for _, card := range combo {
			next, ok := mjRemoveOne(left, card)
			if !ok {
				return nil, badRequest("手牌中没有这张牌")
			}
			left = next
		}
		s.mjClearActions(game)
		if act.ActionType == mjActAnGang {
			s.mjDoAnGang(r, game, seat, combo)
		} else {
			s.mjDoBuGang(r, game, seat, combo)
		}
		return map[string]any{"code": 0}, nil
	case mjActHu:
		if game.Phase == "discard" && game.Turn == seat.Index {
			// 自摸：直接胡
			s.mjClearActions(game)
			s.mjDoHu(r, game, seat, seat.LastDraw, true, -1)
			return map[string]any{"code": 0}, nil
		}
	}

	// 其余都是别人出牌后的响应动作：胡 / 碰 / 吃 / 明杠
	if game.Phase != "respond" {
		return nil, badRequest("现在不能操作")
	}
	if game.Responded[seat.Index] {
		return nil, badRequest("已经操作过了")
	}
	chosen := *act
	if len(act.Options) > 0 {
		combo := mjMatchOption(act.Options, picks)
		if combo == nil && len(act.Options) == 1 && len(picks) == 0 {
			combo = act.Options[0]
		}
		if combo == nil {
			return nil, badRequest("牌型组合非法")
		}
		for _, card := range combo {
			if !mjContainsCard(seat.Holds, card) {
				return nil, badRequest("手牌中没有这张牌")
			}
		}
		chosen.Pick = combo
	}
	game.Choices[seat.Index] = &chosen
	game.Responded[seat.Index] = true
	if chosen.ActionType == mjActHu || s.mjAllResponded(game) {
		s.mjResolveResponses(r, game)
	}
	return map[string]any{"code": 0}, nil
}

// mjPatternScore 把台项日志转换为客户端 huType key 和实际台数。
func mjPatternScore(log string) (string, int) {
	if strings.HasPrefix(log, "花牌") {
		count, _ := strconv.Atoi(strings.TrimSuffix(strings.TrimPrefix(log, "花牌"), "朵"))
		return "huapai", count * mjTaiRule("hua_tai")
	}
	if strings.HasPrefix(log, "连庄") {
		count, _ := strconv.Atoi(strings.TrimSuffix(strings.TrimPrefix(log, "连庄"), "次"))
		return "lianzhuang", count * mjTaiRule("lian_zhuang")
	}
	if strings.HasPrefix(log, "天胡") {
		return "tianhu", mjTaiRule("tian_hu")
	}
	if strings.HasPrefix(log, "地胡") {
		return "dihu", mjTaiRule("di_hu")
	}
	switch log {
	case "碰碰胡":
		return "duiduihu", mjTaiRule("peng_peng")
	case "平胡":
		return "pinghu", mjTaiRule("ping_hu")
	case "百六":
		return "bailiu", mjTaiRule("bai_liu")
	case "清一色(有字有花)":
		return "qingyise", mjTaiRule("qing_yise_youzi_youhua")
	case "清一色(有字无花)":
		return "qingyise", mjTaiRule("qing_yise_youzi_wuhua")
	case "清一色(有花无字)":
		return "qingyise", mjTaiRule("qing_yise_youhua_wuzi")
	case "清一色(无字无花)":
		return "qingyise", mjTaiRule("qing_yise_wuzi_wuhua")
	case "门清":
		return "menqing", mjTaiRule("men_qing")
	case "大三元":
		return "dasanyuan", mjTaiRule("da_san_yuan")
	case "大四喜":
		return "dasixi", mjTaiRule("da_si_xi")
	case "中刻":
		return "zhongke", mjTaiRule("honor_zhong")
	case "发刻":
		return "fake", mjTaiRule("honor_fa")
	case "白刻":
		return "baike", mjTaiRule("honor_bai")
	case "东刻":
		return "dongke", mjTaiRule("honor_dong")
	case "南刻":
		return "nanke", mjTaiRule("honor_nan")
	case "西刻":
		return "xike", mjTaiRule("honor_xi")
	case "北刻":
		return "beike", mjTaiRule("honor_bei")
	case "杠上开花":
		return "dagangkaihua", mjTaiRule("gang_kai")
	case "海底捞月":
		return "haidilao", mjTaiRule("hai_di")
	case "抢杠胡":
		return "qiangganghu", mjTaiRule("qiang_gang")
	case "自摸":
		return "zimo", mjTaiRule("zi_mo")
	case "底台":
		return "ditai", 1
	}
	return "", 0
}

func mjPatternKey(log string) string {
	key, _ := mjPatternScore(log)
	return key
}

// mjSettle 结算一局：算分、累加 RoomPlayer.Score、推 1261；打满 baNum 则推 1264。
func (s *Service) mjSettle(r *Room, game *mjGame, winnerSeat int, huPai int, zimo bool, fromSeat int) {
	if game.Over {
		return
	}
	game.stopGame()
	r.Phase = "waiting"

	huang := winnerSeat < 0 || winnerSeat >= len(game.Seats)
	qiang := !huang && !zimo && fromSeat >= 0 && game.QiangGangSeat == fromSeat
	zmul := mjTaiRule("zhuang_multiplier")
	if zmul <= 0 {
		zmul = 1
	}
	deltas := make(map[int64]int, len(game.Seats))
	if !huang {
		winner := game.Seats[winnerSeat]
		score := winner.HuScore
		if score <= 0 {
			score = r.Rule.difen
			if score <= 0 {
				score = 1
			}
		}
		if qiang {
			// 抢杠由补杠者按自摸口径全包；闲家抢杠不加庄倍。
			each := score
			if winner.Index == game.Dealer {
				each = score * zmul
			}
			amount := each * (len(game.Seats) - 1)
			deltas[winner.UserID] += amount
			deltas[game.Seats[fromSeat].UserID] -= amount
		} else if zimo {
			// 漳浦自摸：每家付 unit×(胡家是庄?zmul:1)。
			each := score
			if winner.Index == game.Dealer {
				each = score * zmul
			}
			for _, seat := range game.Seats {
				if seat.Index == winner.Index {
					deltas[seat.UserID] += each * (len(game.Seats) - 1)
					continue
				}
				deltas[seat.UserID] -= each
			}
		} else if fromSeat >= 0 && fromSeat < len(game.Seats) {
			// 漳浦点炮：点炮者付 unit×(胡家或点炮者是庄?zmul:1)。
			mul := 1
			if winner.Index == game.Dealer || fromSeat == game.Dealer {
				mul = zmul
			}
			amount := score * mul
			deltas[winner.UserID] += amount
			deltas[game.Seats[fromSeat].UserID] -= amount
		} else {
			deltas[winner.UserID] += score
		}
		game.WinnerSeat = winnerSeat
	} else {
		game.WinnerSeat = -1
	}
	// 漳浦：杠钱独立结算（与胡分分开）。明杠由点杠者付，暗杠/补杠由其余各家付。
	// 统一在小结算并入 deltas，随胡分一起参与抽水。
	mjSettleGangMoney(game, r.Rule.difen, deltas)
	for _, seat := range game.Seats {
		deltas[seat.UserID] = s.takeRake(r, seat.UserID, deltas[seat.UserID])
		if player := r.playerByUserID(seat.UserID); player != nil {
			player.Score += deltas[seat.UserID]
		}
	}

	// huDetail：客户端会直接 pairs(msg.huDetail)，荒庄也必须给合法的 "[]"。
	huDetail := make([]map[string]any, 0, 1)
	if !huang {
		winner := game.Seats[winnerSeat]
		paixinghua := make(map[string]int, len(winner.HuLogs)+1)
		for _, log := range winner.HuLogs {
			if key, tai := mjPatternScore(log); key != "" {
				paixinghua[key] += tai
			}
		}
		// 庄倍只放大付款金额，不是额外台数，不能用 zhuangTai 再显示“庄家+1台”。
		zhuangTai := 0
		huDetail = append(huDetail, map[string]any{
			"userId":          winner.UserID,
			"totalScore":      deltas[winner.UserID],
			"gangScore":       winner.GangScore,
			"mapaiScore":      0,
			"paixinghua":      paixinghua,
			"wuguifanbeiFlag": false,
			"qiangganghuFlag": qiang,
			"scoreDetail": map[string]any{
				"totalTai":   winner.HuTai,
				"fan":        winner.HuTai,
				"paixinghua": paixinghua,
				"zhuangTai":  zhuangTai,
				"angangTai":  0,
			},
		})
	}

	showdown := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		pengGang := make([]map[string]any, 0, len(seat.Chis)+len(seat.Pengs)+len(seat.Gangs))
		appendGroup := func(gType int, cards []int, targetCard int, targetID int64) {
			items := make([]map[string]any, 0, len(cards))
			for _, card := range cards {
				items = append(items, map[string]any{"id": card})
			}
			pengGang = append(pengGang, map[string]any{
				"gType":        gType,
				"scoringFlag":  true,
				"cardsList":    items,
				"targetCardId": targetCard,
				"targetId":     targetID,
			})
		}
		for _, chi := range seat.Chis {
			if len(chi) == 3 {
				appendGroup(mjActChi, chi, chi[len(chi)-1], 0)
			}
		}
		for _, pai := range seat.Pengs {
			appendGroup(mjActPeng, []int{pai, pai, pai}, pai, 0)
		}
		for _, gang := range seat.Gangs {
			gType := mjActAnGang
			switch gang.Type {
			case "ming":
				gType = mjActMingGang
			case "wan":
				gType = mjActBuGang
			}
			cards := []int{gang.Pai, gang.Pai, gang.Pai, gang.Pai}
			appendGroup(gType, cards, gang.Pai, gang.From)
		}
		hand := append([]int{}, seat.Holds...)
		showdown = append(showdown, map[string]any{
			"userId":        seat.UserID,
			"nickName":      r.playerNameOf(seat.UserID),
			"score":         deltas[seat.UserID],
			"handCardIds":   hand,
			"penggangCards": pengGang,
		})
	}

	huDetailJSON, _ := json.Marshal(huDetail)
	showdownJSON, _ := json.Marshal(showdown)
	winnerIDs := []int64{}
	loserIDs := []int64{}
	if !huang {
		winnerIDs = append(winnerIDs, game.Seats[winnerSeat].UserID)
		for _, seat := range game.Seats {
			if seat.Index != winnerSeat {
				loserIDs = append(loserIDs, seat.UserID)
			}
		}
	}
	isEnding := r.BaNo >= r.Rule.baNum
	payload := map[string]any{
		"code":          0,
		"roomId":        r.ID,
		"huangzhuang":   huang,
		"playType":      "baocaishen",
		"winnerUserIds": winnerIDs,
		"loserUserIds":  loserIDs,
		"zhongmaCount":  0,
		"mapais":        []int{},
		"zhongma":       []int{},
		"baopaiUserId":  0,
		"isZimo":        zimo || qiang,
		"huDetail":      string(huDetailJSON),
		"positionInfo":  "",
		"isEnding":      isEnding,
		"showdown":      string(showdownJSON),
		"huWhatCard":    huPai,
		"currentTime":   time.Now().UnixNano() / int64(time.Millisecond),
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "1261", payload)
	}

	if isEnding {
		s.mjFinish(r)
		return
	}
	s.scheduleRound(r, mjSettleDelay)
}

// mjSettleGangMoney 结算本局全部杠钱。明杠由点杠者付，暗杠/补杠由其余三家付。
// 杠钱与胡分分开记录到 seat.GangScore，最后并入本局净分；被抢的补杠不会进入 Gangs，因而不收杠钱。
func mjSettleGangMoney(game *mjGame, base int, deltas map[int64]int) {
	if base <= 0 {
		base = 1
	}
	transfer := func(from, to *mjSeat, amount int) {
		if from == nil || to == nil || amount <= 0 {
			return
		}
		deltas[from.UserID] -= amount
		deltas[to.UserID] += amount
		from.GangScore -= amount
		to.GangScore += amount
	}
	for _, seat := range game.Seats {
		for _, gang := range seat.Gangs {
			switch gang.Type {
			case "ming":
				transfer(game.seatByUserID(gang.From), seat, base*mjTaiRule("ming_gang_score"))
			case "an":
				amount := base * mjTaiRule("an_gang_score")
				for _, other := range game.Seats {
					if other.Index != seat.Index {
						transfer(other, seat, amount)
					}
				}
			case "wan":
				amount := base * mjTaiRule("ming_gang_score")
				for _, other := range game.Seats {
					if other.Index != seat.Index {
						transfer(other, seat, amount)
					}
				}
			}
		}
	}
}

// mjFinish 推 1264 总结算，本桌不再排下一局。
func (s *Service) mjFinish(r *Room) {
	items := make([]map[string]any, 0, len(r.Players))
	for _, player := range r.Players {
		items = append(items, map[string]any{"userId": player.UserID, "score": player.Score})
	}
	totalCalculate, _ := json.Marshal(items)
	playerInfo, _ := json.Marshal(r.playerInfo())
	for _, player := range r.Players {
		if player.Bot {
			continue
		}
		s.push(player.UserID, "1264", map[string]any{
			"totalCalculate": string(totalCalculate),
			"playerInfo":     string(playerInfo),
			"rule":           r.ruleInfoJSON(),
			"roomId":         r.ID,
			"ownerId":        r.OwnerID,
			"currentTime":    time.Now().UnixNano() / int64(time.Millisecond),
		})
	}
	r.BaNo = 0
	r.Phase = "waiting"
	if r.timer != nil {
		r.timer.Stop()
		r.timer = nil
	}
}

// playerNameOf 取座位昵称（结算下发用）。
func (r *Room) playerNameOf(userID int64) string {
	if player := r.playerByUserID(userID); player != nil {
		return player.Name
	}
	return ""
}

// mjSplit 是一种完整拆法（将 + 刻 + 顺 + 剩余财神），下同 JS _splitDfs 的 results 元素。
type mjSplit struct {
	Jiang  int
	Kes    []int
	Shuns  [][3]int
	CsLeft int
}

// mjSplitHolds 对应 JS splitHolds：把协议手牌拆成 algo 序号 countMap + 财神张数。
func mjSplitHolds(holds []int, caishen int) (map[int]int, int) {
	cm := make(map[int]int, len(holds))
	cs := 0
	for _, card := range holds {
		if card == caishen {
			cs++
			continue
		}
		cm[mjAlgo(card)]++
	}
	return cm, cs
}

// mjAlgoIsZi 判断 algo 序号是否字牌。
func mjAlgoIsZi(idx int) bool { return idx >= 27 }

// mjAlgoSuit 对应 JS getMJType：0/1/2 为三门数牌，3 为字牌。
func mjAlgoSuit(idx int) int {
	if idx >= 27 {
		return 3
	}
	return idx / 9
}

// mjSmallestTile 对应 smallestTile：取 countMap 里最小的有牌序号，没有返回 -1。
func mjSmallestTile(cm map[int]int) int {
	first := -1
	for key, count := range cm {
		if count <= 0 {
			continue
		}
		if first == -1 || key < first {
			first = key
		}
	}
	return first
}

// mjCanFormMelds 对应 canFormMelds：刻子 + 顺子（字牌只能刻），财神可替代，完全照抄 JS。
func mjCanFormMelds(cm map[int]int, cs int) bool {
	first := mjSmallestTile(cm)
	if first == -1 {
		return cs%3 == 0
	}
	c := cm[first]
	if c >= 3 {
		cm[first] -= 3
		if mjCanFormMelds(cm, cs) {
			cm[first] += 3
			return true
		}
		cm[first] += 3
	}
	if c == 2 && cs >= 1 {
		cm[first] -= 2
		if mjCanFormMelds(cm, cs-1) {
			cm[first] += 2
			return true
		}
		cm[first] += 2
	}
	if c == 1 && cs >= 2 {
		cm[first] -= 1
		if mjCanFormMelds(cm, cs-2) {
			cm[first] += 1
			return true
		}
		cm[first] += 1
	}
	if !mjAlgoIsZi(first) {
		v := first % 9
		switch {
		case v <= 6:
			p2, p3 := first+1, first+2
			c2, c3 := cm[p2], cm[p3]
			if c2 > 0 && c3 > 0 {
				cm[first]--
				cm[p2]--
				cm[p3]--
				if mjCanFormMelds(cm, cs) {
					cm[first]++
					cm[p2]++
					cm[p3]++
					return true
				}
				cm[first]++
				cm[p2]++
				cm[p3]++
			}
			if c2 > 0 && cs >= 1 {
				cm[first]--
				cm[p2]--
				if mjCanFormMelds(cm, cs-1) {
					cm[first]++
					cm[p2]++
					return true
				}
				cm[first]++
				cm[p2]++
			}
			if c3 > 0 && cs >= 1 {
				cm[first]--
				cm[p3]--
				if mjCanFormMelds(cm, cs-1) {
					cm[first]++
					cm[p3]++
					return true
				}
				cm[first]++
				cm[p3]++
			}
			if cs >= 2 {
				cm[first]--
				if mjCanFormMelds(cm, cs-2) {
					cm[first]++
					return true
				}
				cm[first]++
			}
		case v == 7:
			// 最小牌是 8：8+9+财神当 7，或两财补 678/789
			q2 := first + 1
			if cm[q2] > 0 && cs >= 1 {
				cm[first]--
				cm[q2]--
				if mjCanFormMelds(cm, cs-1) {
					cm[first]++
					cm[q2]++
					return true
				}
				cm[first]++
				cm[q2]++
			}
			if cs >= 2 {
				cm[first]--
				if mjCanFormMelds(cm, cs-2) {
					cm[first]++
					return true
				}
				cm[first]++
			}
		case v == 8:
			// 最小牌是 9：只能财神当 7、财神当 8
			if cs >= 2 {
				cm[first]--
				if mjCanFormMelds(cm, cs-2) {
					cm[first]++
					return true
				}
				cm[first]++
			}
		}
	}
	if cs >= 3 {
		cm[first]--
		if mjCanFormMelds(cm, cs-3) {
			cm[first]++
			return true
		}
		cm[first]++
	}
	return false
}

// mjCheckCanHu 对应 checkCanHu：手牌张数必须与副露匹配，再穷举将牌。
func mjCheckCanHu(seat *mjSeat, caishen int) bool {
	if seat == nil {
		return false
	}
	expected := mjBaseCount - 3*len(seat.Pengs) - 3*len(seat.Chis) - 3*len(seat.Gangs)
	if len(seat.Holds) != expected {
		return false
	}
	cm, cs := mjSplitHolds(seat.Holds, caishen)
	labels := make([]int, 0, len(cm))
	for key := range cm {
		labels = append(labels, key)
	}
	sort.Ints(labels)
	for _, pai := range labels {
		if cm[pai] >= 2 {
			cm[pai] -= 2
			if mjCanFormMelds(cm, cs) {
				cm[pai] += 2
				return true
			}
			cm[pai] += 2
		}
		if cm[pai] >= 1 && cs >= 1 {
			cm[pai] -= 1
			if mjCanFormMelds(cm, cs-1) {
				cm[pai] += 1
				return true
			}
			cm[pai] += 1
		}
	}
	if cs >= 2 && mjCanFormMelds(cm, cs-2) {
		return true
	}
	return false
}

// mjSplitDFS 对应 _splitDfs：记录每一种完整拆法。
func mjSplitDFS(cm map[int]int, cs int, cur *mjSplit, results *[]mjSplit) {
	first := mjSmallestTile(cm)
	if first == -1 {
		if cs%3 == 0 {
			split := mjSplit{Jiang: cur.Jiang, CsLeft: cs}
			split.Kes = append(split.Kes, cur.Kes...)
			split.Shuns = append(split.Shuns, cur.Shuns...)
			*results = append(*results, split)
		}
		return
	}
	c := cm[first]
	if c >= 3 {
		cm[first] -= 3
		cur.Kes = append(cur.Kes, first)
		mjSplitDFS(cm, cs, cur, results)
		cur.Kes = cur.Kes[:len(cur.Kes)-1]
		cm[first] += 3
	}
	if c >= 2 && cs >= 1 {
		cm[first] -= 2
		cur.Kes = append(cur.Kes, first)
		mjSplitDFS(cm, cs-1, cur, results)
		cur.Kes = cur.Kes[:len(cur.Kes)-1]
		cm[first] += 2
	}
	if c >= 1 && cs >= 2 {
		cm[first] -= 1
		cur.Kes = append(cur.Kes, first)
		mjSplitDFS(cm, cs-2, cur, results)
		cur.Kes = cur.Kes[:len(cur.Kes)-1]
		cm[first] += 1
	}
	if !mjAlgoIsZi(first) {
		v := first % 9
		switch {
		case v <= 6:
			p2, p3 := first+1, first+2
			c2, c3 := cm[p2], cm[p3]
			if c2 > 0 && c3 > 0 {
				cm[first]--
				cm[p2]--
				cm[p3]--
				cur.Shuns = append(cur.Shuns, [3]int{first, p2, p3})
				mjSplitDFS(cm, cs, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
				cm[p2]++
				cm[p3]++
			}
			if c2 > 0 && cs >= 1 {
				cm[first]--
				cm[p2]--
				cur.Shuns = append(cur.Shuns, [3]int{first, p2, -1})
				mjSplitDFS(cm, cs-1, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
				cm[p2]++
			}
			if c3 > 0 && cs >= 1 {
				cm[first]--
				cm[p3]--
				cur.Shuns = append(cur.Shuns, [3]int{first, -1, p3})
				mjSplitDFS(cm, cs-1, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
				cm[p3]++
			}
			if cs >= 2 {
				cm[first]--
				cur.Shuns = append(cur.Shuns, [3]int{first, -1, -1})
				mjSplitDFS(cm, cs-2, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
			}
		case v == 7:
			q2 := first + 1
			if cm[q2] > 0 && cs >= 1 {
				cm[first]--
				cm[q2]--
				cur.Shuns = append(cur.Shuns, [3]int{-1, first, q2})
				mjSplitDFS(cm, cs-1, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
				cm[q2]++
			}
			if cs >= 2 {
				cm[first]--
				cur.Shuns = append(cur.Shuns, [3]int{-1, first, -1})
				mjSplitDFS(cm, cs-2, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
			}
			if cs >= 2 {
				cm[first]--
				cur.Shuns = append(cur.Shuns, [3]int{-1, -1, first})
				mjSplitDFS(cm, cs-2, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
			}
		case v == 8:
			if cs >= 2 {
				cm[first]--
				cur.Shuns = append(cur.Shuns, [3]int{-1, -1, first})
				mjSplitDFS(cm, cs-2, cur, results)
				cur.Shuns = cur.Shuns[:len(cur.Shuns)-1]
				cm[first]++
			}
		}
	}
	if cs >= 3 {
		cm[first] -= 1
		cur.Kes = append(cur.Kes, first)
		mjSplitDFS(cm, cs-3, cur, results)
		cur.Kes = cur.Kes[:len(cur.Kes)-1]
		cm[first] += 1
	}
}

// mjFindAllHuSplits 对应 findAllHuSplits。
func mjFindAllHuSplits(seat *mjSeat, caishen int) []mjSplit {
	cm, cs := mjSplitHolds(seat.Holds, caishen)
	results := make([]mjSplit, 0, 4)
	labels := make([]int, 0, len(cm))
	for key := range cm {
		labels = append(labels, key)
	}
	sort.Ints(labels)
	for _, pai := range labels {
		if cm[pai] >= 2 {
			cm[pai] -= 2
			cur := &mjSplit{Jiang: pai}
			mjSplitDFS(cm, cs, cur, &results)
			cm[pai] += 2
		}
	}
	if cs >= 1 {
		for _, pai := range labels {
			if cm[pai] >= 1 {
				cm[pai] -= 1
				cur := &mjSplit{Jiang: pai}
				mjSplitDFS(cm, cs-1, cur, &results)
				cm[pai] += 1
			}
		}
	}
	if cs >= 2 {
		cur := &mjSplit{Jiang: -1}
		mjSplitDFS(cm, cs-2, cur, &results)
	}
	return results
}

// mjTaiRule 是本玩法的台数配置，数值由管理后台下发（默认值与 gamemgr_bmj.js 的 taiRule 一致）。
func mjTaiRule(key string) int {
	if value, ok := mjFanTable[key]; ok {
		return value
	}
	return 0
}

// mjHuExtra 是胡牌时的附加情形（对应 gamemgr_wujin.js 的 extra/opts）。
type mjHuExtra struct {
	GangKai   bool // 杠上开花
	HaiDi     bool // 海底捞月
	QiangGang bool // 抢杠胡
	Zimo      bool // 自摸
	TianHu    bool // 天胡
	DiHu      bool // 地胡
	huPai     int  // 所胡的牌（百六两面听判定用）
}

// mjIsMenQing 门清：无吃、无碰、无明杠/补杠（暗杠不破门清）。
func mjIsMenQing(seat *mjSeat) bool {
	if len(seat.Chis) > 0 || len(seat.Pengs) > 0 {
		return false
	}
	for _, g := range seat.Gangs {
		if g.Type != "an" {
			return false
		}
	}
	return true
}

// mjSuitInfo 统计整手牌（含副露）是否同一门数牌、是否含字牌；花牌不参与。
// 对应 JS calculateTai 里的 suitType/oneSuit/anyHonor 统计。
func mjSuitInfo(seat *mjSeat) (oneSuit, anyHonor bool) {
	suitType := -1
	oneSuit = true
	anyHonor = false
	add := func(card int) {
		if mjIsFlower(card) {
			return
		}
		if mjIsZi(card) {
			anyHonor = true
			return
		}
		s := mjSuit(card)
		if suitType < 0 {
			suitType = s
		} else if suitType != s {
			oneSuit = false
		}
	}
	for _, c := range seat.Holds {
		add(c)
	}
	for _, p := range seat.Pengs {
		add(p)
	}
	for _, g := range seat.Gangs {
		add(g.Pai)
	}
	for _, chi := range seat.Chis {
		for _, c := range chi {
			add(c)
		}
	}
	if suitType < 0 {
		oneSuit = false // 全字牌不算一色
	}
	return oneSuit, anyHonor
}

// mjCalcTaiFromSplit 对应 gamemgr_wujin.js calculateTai 里与拆法相关的台项：
// 碰碰胡/平胡/百六 + 清一色四档 + 字刻/大三元/大四喜。花牌/门清/自摸等在外层统一加。
func mjCalcTaiFromSplit(split mjSplit, seat *mjSeat, caishen int, huPai int) (int, []string) {
	tai := 0
	logs := make([]string, 0, 6)
	hasChi := len(seat.Chis) > 0
	hasPengGang := len(seat.Pengs) > 0 || len(seat.Gangs) > 0
	oneSuit, anyHonor := mjSuitInfo(seat)
	hasFlower := len(seat.Hua) > 0

	// 碰碰胡：无吃且没有顺子（5 组全是刻子+将）。
	pengPeng := !hasChi && len(split.Shuns) == 0
	// 平胡：无碰/杠副露且整手全顺子（无刻子）。
	allShun := len(split.Kes) == 0
	if pengPeng {
		if v := mjTaiRule("peng_peng"); v > 0 {
			tai += v
			logs = append(logs, "碰碰胡")
		}
	} else if !hasPengGang && allShun {
		// 百六：无字、无花、无碰杠、全顺子、两面听；清一色走下面档位不重复计。
		baiLiu := !anyHonor && !hasFlower && !oneSuit && mjIsLiangMianWin(seat, huPai)
		if baiLiu {
			if v := mjTaiRule("bai_liu"); v > 0 {
				tai += v
				logs = append(logs, "百六")
			}
		} else if !oneSuit {
			if v := mjTaiRule("ping_hu"); v > 0 {
				tai += v
				logs = append(logs, "平胡")
			}
		}
	}

	// 清一色（含混一色）按有无字/有无花分四档。
	if oneSuit {
		key, name := "", ""
		if anyHonor {
			if hasFlower {
				key, name = "qing_yise_youzi_youhua", "清一色(有字有花)"
			} else {
				key, name = "qing_yise_youzi_wuhua", "清一色(有字无花)"
			}
		} else {
			if hasFlower {
				key, name = "qing_yise_youhua_wuzi", "清一色(有花无字)"
			} else {
				key, name = "qing_yise_wuzi_wuhua", "清一色(无字无花)"
			}
		}
		if v := mjTaiRule(key); v > 0 {
			tai += v
			logs = append(logs, name)
		}
	}

	// 字刻统计：手牌刻子 + 碰 + 杠（algo：东27 南28 西29 北30 中31 发32 白33）。
	honorKe := map[int]int{}
	addKe := func(algo int) {
		if algo >= 27 {
			honorKe[algo]++
		}
	}
	for _, k := range split.Kes {
		addKe(k)
	}
	for _, p := range seat.Pengs {
		addKe(mjAlgo(p))
	}
	for _, g := range seat.Gangs {
		addKe(mjAlgo(g.Pai))
	}
	if honorKe[31] > 0 && honorKe[32] > 0 && honorKe[33] > 0 {
		if v := mjTaiRule("da_san_yuan"); v > 0 {
			tai += v
			logs = append(logs, "大三元")
		}
	}
	if honorKe[27] > 0 && honorKe[28] > 0 && honorKe[29] > 0 && honorKe[30] > 0 {
		if v := mjTaiRule("da_si_xi"); v > 0 {
			tai += v
			logs = append(logs, "大四喜")
		}
	}
	for _, hc := range []struct {
		algo int
		key  string
		name string
	}{
		{31, "honor_zhong", "中刻"}, {32, "honor_fa", "发刻"}, {33, "honor_bai", "白刻"},
		{27, "honor_dong", "东刻"}, {28, "honor_nan", "南刻"}, {29, "honor_xi", "西刻"}, {30, "honor_bei", "北刻"},
	} {
		if c := honorKe[hc.algo]; c > 0 {
			if v := mjTaiRule(hc.key); v > 0 {
				tai += v * c
				logs = append(logs, hc.name)
			}
		}
	}
	return tai, logs
}

// mjIsLiangMianWin 对应 JS isLiangMianWin：胡牌张必须是两面胡（非单钓/嵌张/边张）。
func mjIsLiangMianWin(seat *mjSeat, huPai int) bool {
	if huPai < 0 || mjIsZi(huPai) || mjIsFlower(huPai) {
		return false
	}
	hp := mjAlgo(huPai)
	cm := map[int]int{}
	for _, c := range seat.Holds {
		if mjIsFlower(c) {
			continue
		}
		cm[mjAlgo(c)]++
	}
	if cm[hp] <= 0 {
		return false
	}
	cm[hp]--
	for k := range cm {
		if cm[k] < 2 {
			continue
		}
		cm[k] -= 2
		ok := mjFormRunsWithWin(cm, hp, false)
		cm[k] += 2
		if ok {
			return true
		}
	}
	return false
}

// mjFormRunsWithWin 对应 JS formRunsWithWin：全顺子分解，且胡牌张用作顺子一端、另一侧可延伸。
func mjFormRunsWithWin(cm map[int]int, huPai int, usedWin bool) bool {
	t := mjSmallestTile(cm)
	if t < 0 {
		return usedWin
	}
	if t >= 27 { // 字牌不能成顺
		return false
	}
	v := t % 9
	hv := huPai % 9
	if v <= 6 && cm[t+1] > 0 && cm[t+2] > 0 {
		cm[t]--
		cm[t+1]--
		cm[t+2]--
		if mjFormRunsWithWin(cm, huPai, usedWin) {
			cm[t]++
			cm[t+1]++
			cm[t+2]++
			return true
		}
		cm[t]++
		cm[t+1]++
		cm[t+2]++
	}
	if usedWin {
		return false
	}
	// 胡牌张作顺子顶端：剩 huPai-2,huPai-1；另一侧 huPai-3 须同门有效（hv>=3）。
	if t == huPai-2 && cm[huPai-1] > 0 && hv >= 3 {
		cm[t]--
		cm[huPai-1]--
		if mjFormRunsWithWin(cm, huPai, true) {
			cm[t]++
			cm[huPai-1]++
			return true
		}
		cm[t]++
		cm[huPai-1]++
	}
	// 胡牌张作顺子底端：剩 huPai+1,huPai+2；另一侧 huPai+3 须同门有效（hv<=5）。
	if t == huPai+1 && cm[t+1] > 0 && hv <= 5 {
		cm[t]--
		cm[t+1]--
		if mjFormRunsWithWin(cm, huPai, true) {
			cm[t]++
			cm[t+1]++
			return true
		}
		cm[t]++
		cm[t+1]++
	}
	return false
}

// mjCaishenTotal 统计一手牌（含副露）里的财神张数，用于「无财」台。
func mjCaishenTotal(seat *mjSeat, caishen int) int {
	total := seat.CaishenInMelds
	for _, card := range seat.Holds {
		if card == caishen {
			total++
		}
	}
	for _, pai := range seat.Pengs {
		if pai == caishen {
			total += 3
		}
	}
	for _, gang := range seat.Gangs {
		if gang.Pai == caishen {
			total += 4
		}
	}
	for _, chi := range seat.Chis {
		for _, card := range chi {
			if card == caishen {
				total++
			}
		}
	}
	return total
}

// mjCalcTai 对应 calculateTai：枚举全部拆法取最高台，再加额外台、无财，最后封顶。
// mjCalcTai 对应 gamemgr_wujin.js calculateTai：枚举全部拆法取最高台，
// 再加花牌/门清/杠开/海底/抢杠/自摸/连庄，天地胡为固定台不叠加，最后底台兜底、封顶。
func mjCalcTai(seat *mjSeat, caishen int, extra mjHuExtra, dealer, lianzhuang int) (int, []string) {
	// 天地胡是固定总台数，不再叠加门清、牌型、自摸或连庄台。
	if extra.TianHu || extra.DiHu {
		key, name := "di_hu", "地胡"
		if extra.TianHu {
			key, name = "tian_hu", "天胡"
		}
		t := mjTaiRule(key)
		return t, []string{name + strconv.Itoa(t) + "台"}
	}
	splits := mjFindAllHuSplits(seat, caishen)
	bestTai := 0
	bestLogs := []string{}
	for _, split := range splits {
		tai, logs := mjCalcTaiFromSplit(split, seat, caishen, extra.huPai)
		if tai > bestTai {
			bestTai = tai
			bestLogs = logs
		}
	}
	tai := bestTai
	logs := append([]string{}, bestLogs...)
	// 花牌：不参与手牌组合，每朵计 hua_tai 台。
	if len(seat.Hua) > 0 {
		if v := mjTaiRule("hua_tai") * len(seat.Hua); v > 0 {
			tai += v
			logs = append(logs, "花牌"+strconv.Itoa(len(seat.Hua))+"朵")
		}
	}
	// 门清。
	if mjIsMenQing(seat) {
		if v := mjTaiRule("men_qing"); v > 0 {
			tai += v
			logs = append(logs, "门清")
		}
	}
	// 杠上开花 / 海底捞月 / 抢杠胡（与自摸互斥，命中任一即不再另计自摸台）。
	if extra.GangKai {
		if v := mjTaiRule("gang_kai"); v > 0 {
			tai += v
			logs = append(logs, "杠上开花")
		}
	}
	if extra.HaiDi {
		if v := mjTaiRule("hai_di"); v > 0 {
			tai += v
			logs = append(logs, "海底捞月")
		}
	}
	if extra.QiangGang {
		if v := mjTaiRule("qiang_gang"); v > 0 {
			tai += v
			logs = append(logs, "抢杠胡")
		}
	}
	if extra.Zimo && !extra.GangKai && !extra.HaiDi && !extra.QiangGang {
		if v := mjTaiRule("zi_mo"); v > 0 {
			tai += v
			logs = append(logs, "自摸")
		}
	}
	// 连庄只给庄家胡牌加台。
	if seat.Index == dealer && lianzhuang > 0 {
		if v := mjTaiRule("lian_zhuang") * lianzhuang; v > 0 {
			tai += v
			logs = append(logs, "连庄"+strconv.Itoa(lianzhuang)+"次")
		}
	}
	// 兜底：合法胡牌至少 1 台（底台），否则底分×0 结算为 0 会被客户端当成流局。
	if tai < 1 {
		tai = 1
		logs = append(logs, "底台")
	}
	if mjMaxTai > 0 && tai > mjMaxTai {
		tai = mjMaxTai
		logs = append(logs, "封顶"+strconv.Itoa(mjMaxTai)+"台")
	}
	return tai, logs
}

// mjCheckTingPai 对应 checkTingPai：遍历 34 种牌，能凑成胡即为听牌。
func mjCheckTingPai(seat *mjSeat, caishen int) map[int]bool {
	ting := make(map[int]bool, 4)
	origin := seat.Holds
	for _, kind := range mjAllKinds() {
		seat.Holds = append(append([]int{}, origin...), kind)
		if mjCheckCanHu(seat, caishen) {
			ting[mjAlgo(kind)] = true
		}
	}
	seat.Holds = origin
	return ting
}

// mjHasTing 判断该座位当前是否听牌。
func mjHasTing(seat *mjSeat, caishen int) bool {
	return len(mjCheckTingPai(seat, caishen)) > 0
}

// mjTing 处理 1265：报听/探牌，合法则广播 1266。
func (s *Service) mjTing(userID int64) (any, error) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil || r.mj == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.mj
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	seat := game.seatByUserID(userID)
	if seat == nil {
		return nil, badRequest("不在牌局中")
	}
	if !mjHasTing(seat, game.Caishen) {
		return nil, badRequest("当前未听牌")
	}
	seat.Ting = true
	for _, p := range r.Players {
		if p.Bot {
			continue
		}
		s.push(p.UserID, "1266", map[string]any{"userId": userID})
	}
	return map[string]any{"code": 0}, nil
}
