package gaming

import (
	"encoding/json"
	"sort"
	"strconv"
	"strings"
	"time"
)

// 十三水对局节奏：玩家摆牌 15 秒、机器人 900ms 行动、全部确定后 800ms 比牌、局间 4 秒。
const (
	sssArrangeTimeout = 15 * time.Second
	sssBotDelay       = 900 * time.Millisecond
	sssCompareDelay   = 800 * time.Millisecond
	sssNextRoundDelay = 4 * time.Second
	sssHandSize       = 13
)

// 阶段号对齐客户端 3721.currRound：1-准备 3-摆牌 4-开牌 5-结算。
const (
	sssStageReady   = 1
	sssStageArrange = 3
	sssStageCompare = 4
	sssStageSettle  = 5
)

// 单墩牌型编号：客户端 fileImage.pt 的数组下标（1 起）。
const (
	sssTypeLoose         = 1  // 乌龙(散牌)
	sssTypePair          = 2  // 一对
	sssTypeTwoPair       = 3  // 两对
	sssTypeTriple        = 4  // 三条/三尖刀
	sssTypeStraight      = 5  // 顺子
	sssTypeFlush         = 6  // 同花
	sssTypeFullHouse     = 7  // 葫芦
	sssTypeBomb          = 8  // 铁支
	sssTypeStraightFlush = 9  // 同花顺
	sssTypeFiveKind      = 12 // 五同
)

// 特殊牌型编号：客户端 fileImage.ts 的数组下标（1 起）。
const (
	sssSpThreeFlush         = 1  // 三同花
	sssSpThreeStraight      = 2  // 三顺子
	sssSpSixPairs           = 3  // 六对半
	sssSpSameColor          = 8  // 凑一色
	sssSpAllSmall           = 9  // 全小
	sssSpAllBig             = 10 // 全大
	sssSpFourTriples        = 11 // 四套三条
	sssSpFivePairsTriple    = 12 // 五对三条
	sssSpThreeBombs         = 15 // 三套炸弹
	sssSpThreeStraightFlush = 16 // 三同花顺
	sssSpRoyal              = 18 // 十二皇族
	sssSpDragon             = 19 // 一条龙
	sssSpSupremeDragon      = 20 // 至尊青龙
)

// sssRule 对应 gamemgr_sss.js 里的 SSS_DEFAULTS，水数与特殊牌奖励照抄。
type sssRule struct {
	head3    int
	mid5k    int
	tail5k   int
	midSF    int
	tailSF   int
	midBomb  int
	tailBomb int
	midHL    int

	spZQL       int
	spYL        int
	sp12hz      int
	sp3ths      int
	sp3bomb     int
	spAlld      int
	spAlls      int
	spSameColor int
	sp4t3       int
	sp5d3       int
	sp6d        int
	sp3th       int
	sp3sz       int
	spStack     int
	gun         int
}

var sssRules = sssRule{
	head3:       3,
	mid5k:       20,
	tail5k:      10,
	midSF:       10,
	tailSF:      5,
	midBomb:     8,
	tailBomb:    4,
	midHL:       3,
	spZQL:       52,
	spYL:        26,
	sp12hz:      24,
	sp3ths:      20,
	sp3bomb:     20,
	spAlld:      15,
	spAlls:      12,
	spSameColor: 10,
	sp4t3:       6,
	sp5d3:       5,
	sp6d:        3,
	sp3th:       3,
	sp3sz:       3,
	spStack:     0,
	gun:         2,
}

// sssHand 对应 JS mkHand 返回值：lv 越大越强，先比 key 点数再比 suit 花色。
type sssHand struct {
	lv   int
	key  []int
	suit []int
	name string
}

// sssSpecial 是 13 张特殊牌型，mult 为水数，code 为客户端图标编号。
type sssSpecial struct {
	name string
	mult int
	code int
}

// sssSeat 是十三水单局里的一个座位。
type sssSeat struct {
	UserID    int64
	Name      string
	Head      string
	Sit       int
	Bot       bool
	Holds     []int
	HeadCards []int
	MidCards  []int
	TailCards []int
	HeadHand  sssHand
	MidHand   sssHand
	TailHand  sssHand
	Special   *sssSpecial
	Confirmed bool
	Delta     int
	Roads     [3]int
	GunCount  int
	Shots     []int64
	GotShot   []int64
}

// sssGame 是十三水单局状态，算法移植自 gamemgr_sss.js。
type sssGame struct {
	Room  *Room
	Seats []*sssSeat
	Stage int
	Over  bool
	Seq   int
	Timer *time.Timer
}

// stopGame 停掉本局所有定时器并置结束标记。
func (g *sssGame) stopGame() {
	if g.Timer != nil {
		g.Timer.Stop()
		g.Timer = nil
	}
	g.Seq++
	g.Over = true
}

func (g *sssGame) seatByUserID(userID int64) *sssSeat {
	for _, seat := range g.Seats {
		if seat.UserID == userID {
			return seat
		}
	}
	return nil
}

func (g *sssGame) allConfirmed() bool {
	for _, seat := range g.Seats {
		if !seat.Confirmed {
			return false
		}
	}
	return true
}

// ============ 牌面基础 ============

// buildShiSanShuiDeck 构造十三水牌堆：52 张，去掉大小王，与客户端图集同一编码。
func buildShiSanShuiDeck() []int {
	deck := make([]int, 0, 52)
	for suit := 1; suit <= 4; suit++ {
		for rank := 1; rank <= 13; rank++ {
			deck = append(deck, suit*100+rank)
		}
	}
	return deck
}

// sssRank 对应 rankVal：A=14，K=13 ... 2=2。
func sssRank(card int) int {
	rank := card % 100
	if rank == 1 {
		return 14
	}
	return rank
}

// sssSuit 对应 suitOf：花色 1..4（1 黑桃、2 红桃、3 梅花、4 方块）。
func sssSuit(card int) int { return card / 100 }

// sssSuitPow 对应 suitPow：黑桃 > 红桃 > 梅花 > 方块。
func sssSuitPow(card int) int { return 5 - sssSuit(card) }

func sssSortDesc(cards []int) []int {
	out := append([]int(nil), cards...)
	for i := 1; i < len(out); i++ {
		current := out[i]
		currentRank := sssRank(current)
		currentSuit := sssSuitPow(current)
		j := i - 1
		for j >= 0 {
			rank := sssRank(out[j])
			if rank > currentRank || (rank == currentRank && sssSuitPow(out[j]) >= currentSuit) {
				break
			}
			out[j+1] = out[j]
			j--
		}
		out[j+1] = current
	}
	return out
}

// sssBestSuitOf 对应 bestSuitOf：取某点数里最大的花色。
func sssBestSuitOf(cards []int, rankValue int) int {
	best := -1
	for _, card := range cards {
		if sssRank(card) == rankValue && sssSuitPow(card) > best {
			best = sssSuitPow(card)
		}
	}
	return best
}

// ============ 牌型判定 ============

// sssEval5 对应 eval5：5 张牌牌型判定。
func sssEval5(cards []int) sssHand {
	cs := sssSortDesc(cards)
	vals := make([]int, len(cs))
	suits := make([]int, len(cs))
	var counts [15]int
	for i, card := range cs {
		rank := sssRank(card)
		vals[i] = rank
		suits[i] = sssSuitPow(card)
		if rank >= 0 && rank < len(counts) {
			counts[rank]++
		}
	}
	flush := true
	for i := 1; i < len(cs); i++ {
		if sssSuit(cs[i]) != sssSuit(cs[0]) {
			flush = false
			break
		}
	}
	// groups 按「张数降序、点数降序」排列，与 JS 的 cnt 排序一致。
	groups := make([]int, 0, 5)
	for count := 5; count >= 1; count-- {
		for rank := 14; rank >= 2; rank-- {
			if counts[rank] == count {
				groups = append(groups, rank)
			}
		}
	}
	c0, c1 := 0, 0
	if len(groups) > 0 {
		c0 = counts[groups[0]]
	}
	if len(groups) > 1 {
		c1 = counts[groups[1]]
	}
	stHigh := 0
	if len(groups) == 5 && len(vals) == 5 {
		if vals[0]-vals[4] == 4 {
			stHigh = vals[0]
		} else if vals[0] == 14 && vals[1] == 5 && vals[2] == 4 && vals[3] == 3 && vals[4] == 2 {
			stHigh = 5 // A2345
		}
	}
	if c0 == 5 {
		return sssHand{lv: 9, key: []int{groups[0]}, suit: []int{sssBestSuitOf(cs, groups[0])}, name: "五同"}
	}
	if stHigh > 0 && flush {
		name := "同花顺"
		if stHigh == 14 {
			name = "皇家同花顺"
		}
		return sssHand{lv: 8, key: []int{stHigh}, suit: []int{sssBestSuitOf(cs, stHigh)}, name: name}
	}
	if c0 == 4 {
		return sssHand{lv: 7,
			key:  []int{groups[0], groups[1]},
			suit: []int{sssBestSuitOf(cs, groups[0]), sssBestSuitOf(cs, groups[1])},
			name: "炸弹"}
	}
	if c0 == 3 && c1 == 2 {
		return sssHand{lv: 6,
			key:  []int{groups[0], groups[1]},
			suit: []int{sssBestSuitOf(cs, groups[0]), sssBestSuitOf(cs, groups[1])},
			name: "葫芦"}
	}
	if flush {
		return sssHand{lv: 5, key: vals, suit: suits, name: "同花"}
	}
	if stHigh > 0 {
		return sssHand{lv: 4, key: []int{stHigh}, suit: []int{sssBestSuitOf(cs, stHigh)}, name: "顺子"}
	}
	if c0 == 3 {
		keys := []int{groups[0]}
		suitKeys := []int{sssBestSuitOf(cs, groups[0])}
		for _, group := range groups {
			if counts[group] == 1 {
				keys = append(keys, group)
				suitKeys = append(suitKeys, sssBestSuitOf(cs, group))
			}
		}
		return sssHand{lv: 3, key: keys, suit: suitKeys, name: "三条"}
	}
	if c0 == 2 && c1 == 2 {
		pairHi, pairLo := groups[0], groups[1]
		if pairHi < pairLo {
			pairHi, pairLo = pairLo, pairHi
		}
		kicker := 0
		for _, group := range groups {
			if counts[group] == 1 {
				kicker = group
			}
		}
		return sssHand{lv: 2,
			key:  []int{pairHi, pairLo, kicker},
			suit: []int{sssBestSuitOf(cs, pairHi), sssBestSuitOf(cs, pairLo), sssBestSuitOf(cs, kicker)},
			name: "两对"}
	}
	if c0 == 2 {
		keys := []int{groups[0]}
		suitKeys := []int{sssBestSuitOf(cs, groups[0])}
		for i := 1; i < len(groups); i++ {
			keys = append(keys, groups[i])
			suitKeys = append(suitKeys, sssBestSuitOf(cs, groups[i]))
		}
		return sssHand{lv: 1, key: keys, suit: suitKeys, name: "一对"}
	}
	return sssHand{lv: 0, key: vals, suit: suits, name: "散牌"}
}

// sssEval3 对应 eval3：头道 3 张牌牌型判定。
func sssEval3(cards []int) sssHand {
	cs := sssSortDesc(cards)
	vals := make([]int, len(cs))
	suits := make([]int, len(cs))
	for i, card := range cs {
		vals[i] = sssRank(card)
		suits[i] = sssSuitPow(card)
	}
	if len(vals) < 3 {
		return sssHand{lv: 0, key: vals, suit: suits, name: "散牌"}
	}
	if vals[0] == vals[1] && vals[1] == vals[2] {
		return sssHand{lv: 3, key: []int{vals[0]}, suit: []int{sssBestSuitOf(cs, vals[0])}, name: "三尖刀"}
	}
	if vals[0] == vals[1] {
		return sssHand{lv: 1,
			key:  []int{vals[0], vals[2]},
			suit: []int{sssBestSuitOf(cs, vals[0]), sssBestSuitOf(cs, vals[2])},
			name: "对子"}
	}
	if vals[1] == vals[2] {
		return sssHand{lv: 1,
			key:  []int{vals[1], vals[0]},
			suit: []int{sssBestSuitOf(cs, vals[1]), sssBestSuitOf(cs, vals[0])},
			name: "对子"}
	}
	return sssHand{lv: 0, key: vals, suit: suits, name: "散牌"}
}

// sssCmpHand 对应 cmpHand：先比牌型，再比点数，最后比花色，完全相同算和。
func sssCmpHand(a, b sssHand) int {
	if a.lv != b.lv {
		return a.lv - b.lv
	}
	n := len(a.key)
	if len(b.key) < n {
		n = len(b.key)
	}
	for i := 0; i < n; i++ {
		if a.key[i] != b.key[i] {
			return a.key[i] - b.key[i]
		}
	}
	sn := len(a.suit)
	if len(b.suit) < sn {
		sn = len(b.suit)
	}
	for i := 0; i < sn; i++ {
		if a.suit[i] != b.suit[i] {
			return a.suit[i] - b.suit[i]
		}
	}
	return 0
}

// sssRoadWater 对应 roadWater：该墩水数，普通墩 1 水，有牌型时取配置水数。
func sssRoadWater(road int, hand sssHand) int {
	if road == 0 {
		if hand.lv == 3 {
			return sssRules.head3
		}
		return 1
	}
	if road == 1 {
		switch hand.lv {
		case 9:
			return sssRules.mid5k
		case 8:
			return sssRules.midSF
		case 7:
			return sssRules.midBomb
		case 6:
			return sssRules.midHL
		}
		return 1
	}
	switch hand.lv {
	case 9:
		return sssRules.tail5k
	case 8:
		return sssRules.tailSF
	case 7:
		return sssRules.tailBomb
	}
	return 1
}

// sssStackWater 对应 stackWater：特殊牌型叠加中/尾墩的五同、同花顺、炸弹。
func sssStackWater(seat *sssSeat) int {
	water := 0
	switch seat.MidHand.lv {
	case 9:
		water += sssRules.mid5k
	case 8:
		water += sssRules.midSF
	case 7:
		water += sssRules.midBomb
	}
	switch seat.TailHand.lv {
	case 9:
		water += sssRules.tail5k
	case 8:
		water += sssRules.tailSF
	case 7:
		water += sssRules.tailBomb
	}
	return water
}

// sssIsFlush 对应 isFlush。
func sssIsFlush(cards []int) bool {
	if len(cards) == 0 {
		return false
	}
	suit := sssSuit(cards[0])
	for _, card := range cards[1:] {
		if sssSuit(card) != suit {
			return false
		}
	}
	return true
}

// sssIsStraight 对应 isStraight：3 张与 5 张顺子（含 A23/A2345）。
func sssIsStraight(cards []int) bool {
	if len(cards) == 0 {
		return false
	}
	vals := make([]int, len(cards))
	for i, card := range cards {
		vals[i] = sssRank(card)
	}
	sort.Sort(sort.Reverse(sort.IntSlice(vals)))
	if len(vals) == 3 {
		if vals[0] == 14 && vals[1] == 3 && vals[2] == 2 {
			return true
		}
		return vals[0]-vals[2] == 2 && vals[0] != vals[1] && vals[1] != vals[2]
	}
	if len(vals) != 5 {
		return false
	}
	if vals[0] == 14 && vals[1] == 5 && vals[2] == 4 && vals[3] == 3 && vals[4] == 2 {
		return true
	}
	return vals[0]-vals[4] == 4 && vals[0] != vals[1] && vals[1] != vals[2] &&
		vals[2] != vals[3] && vals[3] != vals[4]
}

// sssDetectSpecial 对应 detectSpecial：13 张特殊牌型，无则返回 nil。
func sssDetectSpecial(cards, head, mid, tail []int) *sssSpecial {
	if len(cards) == 0 {
		return nil
	}
	vals := make([]int, len(cards))
	for i, card := range cards {
		vals[i] = sssRank(card)
	}
	cnt := make(map[int]int, len(vals))
	for _, value := range vals {
		cnt[value]++
	}
	fourN, threeN, twoN, oneN := 0, 0, 0, 0
	for _, count := range cnt {
		switch {
		case count >= 4:
			fourN++
		case count == 3:
			threeN++
		case count == 2:
			twoN++
		default:
			oneN++
		}
	}

	oneSuit := true
	for i := 1; i < len(cards); i++ {
		if sssSuit(cards[i]) != sssSuit(cards[0]) {
			oneSuit = false
			break
		}
	}
	if oneSuit {
		return &sssSpecial{name: "至尊青龙", mult: sssRules.spZQL, code: sssSpSupremeDragon}
	}
	if len(cnt) == 13 {
		return &sssSpecial{name: "一条龙", mult: sssRules.spYL, code: sssSpDragon}
	}
	if len(cnt) == 12 {
		return &sssSpecial{name: "十二皇族", mult: sssRules.sp12hz, code: sssSpRoyal}
	}

	allFlush, allStraight := false, false
	if len(head) == 3 && len(mid) == 5 && len(tail) == 5 {
		allFlush = sssIsFlush(head) && sssIsFlush(mid) && sssIsFlush(tail)
		allStraight = sssIsStraight(head) && sssIsStraight(mid) && sssIsStraight(tail)
		if allFlush && allStraight {
			return &sssSpecial{name: "三同花顺", mult: sssRules.sp3ths, code: sssSpThreeStraightFlush}
		}
	}
	if fourN == 3 {
		return &sssSpecial{name: "三套炸弹", mult: sssRules.sp3bomb, code: sssSpThreeBombs}
	}
	allBig, allSmall := true, true
	for _, value := range vals {
		if value < 8 {
			allBig = false
		}
		if value > 8 {
			allSmall = false
		}
	}
	if allBig {
		return &sssSpecial{name: "全大", mult: sssRules.spAlld, code: sssSpAllBig}
	}
	if allSmall {
		return &sssSpecial{name: "全小", mult: sssRules.spAlls, code: sssSpAllSmall}
	}
	black, red := true, true
	for _, card := range cards {
		suit := sssSuit(card)
		if suit != 1 && suit != 3 {
			black = false
		}
		if suit != 2 && suit != 4 {
			red = false
		}
	}
	if black || red {
		return &sssSpecial{name: "凑一色", mult: sssRules.spSameColor, code: sssSpSameColor}
	}
	if threeN == 4 {
		return &sssSpecial{name: "四套三条", mult: sssRules.sp4t3, code: sssSpFourTriples}
	}
	if threeN == 1 && twoN == 5 {
		return &sssSpecial{name: "五对三条", mult: sssRules.sp5d3, code: sssSpFivePairsTriple}
	}
	if twoN == 6 && oneN == 1 {
		return &sssSpecial{name: "六对半", mult: sssRules.sp6d, code: sssSpSixPairs}
	}
	if allFlush {
		return &sssSpecial{name: "三同花", mult: sssRules.sp3th, code: sssSpThreeFlush}
	}
	if allStraight {
		return &sssSpecial{name: "三顺子", mult: sssRules.sp3sz, code: sssSpThreeStraight}
	}
	return nil
}

// sssCheckOrder 对应 checkOrder：头道 <= 中道 <= 尾道。
func sssCheckOrder(head, mid, tail []int) bool {
	if len(head) != 3 || len(mid) != 5 || len(tail) != 5 {
		return false
	}
	h := sssEval3(head)
	m := sssEval5(mid)
	t := sssEval5(tail)
	if sssCmpHand(h, m) > 0 {
		return false
	}
	if sssCmpHand(m, t) > 0 {
		return false
	}
	return true
}

// ============ 自动摆牌：穷举头/中/尾组合，取最强度且合法的方案 ============

type sssPlan struct {
	head  []int
	mid   []int
	tail  []int
	score int
}

// sssCombos 返回 0..n-1 里所有取 k 个的组合。
func sssCombos(n, k int) [][]int {
	result := make([][]int, 0, 16)
	acc := make([]int, 0, k)
	var walk func(start int)
	walk = func(start int) {
		if len(acc) == k {
			result = append(result, append([]int(nil), acc...))
			return
		}
		for i := start; i < n; i++ {
			acc = append(acc, i)
			walk(i + 1)
			acc = acc[:len(acc)-1]
		}
	}
	walk(0)
	return result
}

// sssPlanScore 对应 autoArrange 的强度评分：重点保尾道，其次中道。
func sssPlanScore(head, mid, tail sssHand) int {
	first := func(hand sssHand) int {
		if len(hand.key) == 0 {
			return 0
		}
		return hand.key[0]
	}
	return (tail.lv*1000000 + first(tail)*10000) +
		(mid.lv*1000 + first(mid)*10) +
		(head.lv*10 + first(head))
}

func sssSameCards(a, b []int) bool {
	if len(a) != len(b) {
		return false
	}
	left := append([]int(nil), a...)
	right := append([]int(nil), b...)
	sort.Ints(left)
	sort.Ints(right)
	for i := range left {
		if left[i] != right[i] {
			return false
		}
	}
	return true
}

func sssInsertPlan(plans []sssPlan, plan sssPlan, limit int) []sssPlan {
	for _, existing := range plans {
		if sssSameCards(existing.head, plan.head) && sssSameCards(existing.mid, plan.mid) &&
			sssSameCards(existing.tail, plan.tail) {
			return plans
		}
	}
	plans = append(plans, plan)
	sort.SliceStable(plans, func(i, j int) bool { return plans[i].score > plans[j].score })
	if len(plans) > limit {
		plans = plans[:limit]
	}
	return plans
}

// sssArrangePlans 对应 autoArrange：返回按强度降序的合法方案，以及忽略顺序约束的最强兜底方案。
func sssArrangePlans(cards []int, limit int) ([]sssPlan, *sssPlan) {
	if len(cards) != sssHandSize {
		return nil, nil
	}
	n := len(cards)
	tailCombos := sssCombos(n, 5)
	midCombos := sssCombos(n-5, 5)
	plans := make([]sssPlan, 0, limit)
	var loose *sssPlan
	for _, tailIdx := range tailCombos {
		inTail := make([]bool, n)
		for _, idx := range tailIdx {
			inTail[idx] = true
		}
		rest := make([]int, 0, n-5)
		for i := 0; i < n; i++ {
			if !inTail[i] {
				rest = append(rest, i)
			}
		}
		tailCards := make([]int, 5)
		for i, idx := range tailIdx {
			tailCards[i] = cards[idx]
		}
		tailHand := sssEval5(tailCards)
		for _, midIdx := range midCombos {
			midCards := make([]int, 5)
			usedRest := make([]bool, len(rest))
			for i, pos := range midIdx {
				midCards[i] = cards[rest[pos]]
				usedRest[pos] = true
			}
			headCards := make([]int, 0, 3)
			for i := range rest {
				if !usedRest[i] {
					headCards = append(headCards, cards[rest[i]])
				}
			}
			midHand := sssEval5(midCards)
			headHand := sssEval3(headCards)
			candidate := sssPlan{
				head:  headCards,
				mid:   midCards,
				tail:  tailCards,
				score: sssPlanScore(headHand, midHand, tailHand),
			}
			if loose == nil || candidate.score > loose.score {
				loose = &candidate
			}
			if sssCmpHand(headHand, midHand) > 0 || sssCmpHand(midHand, tailHand) > 0 {
				continue
			}
			plans = sssInsertPlan(plans, candidate, limit)
		}
	}
	return plans, loose
}

// sssBestPlan 返回服务端自动摆牌用方案：优先合法方案，特殊牌型退化为最强方案。
func sssBestPlan(cards []int) *sssPlan {
	plans, loose := sssArrangePlans(cards, 1)
	if len(plans) > 0 {
		plan := plans[0]
		return &plan
	}
	return loose
}

// ============ 客户端牌型编号 ============

func sssCardType3(hand sssHand) int {
	switch hand.lv {
	case 3:
		return sssTypeTriple
	case 1:
		return sssTypePair
	}
	return sssTypeLoose
}

func sssCardType5(hand sssHand) int {
	switch hand.lv {
	case 1:
		return sssTypePair
	case 2:
		return sssTypeTwoPair
	case 3:
		return sssTypeTriple
	case 4:
		return sssTypeStraight
	case 5:
		return sssTypeFlush
	case 6:
		return sssTypeFullHouse
	case 7:
		return sssTypeBomb
	case 8:
		return sssTypeStraightFlush
	case 9:
		return sssTypeFiveKind
	}
	return sssTypeLoose
}

// sssTypeCodeOf 按牌张数返回客户端牌型编号。
func sssTypeCodeOf(cards []int) int {
	switch len(cards) {
	case 3:
		return sssCardType3(sssEval3(cards))
	case 5:
		return sssCardType5(sssEval5(cards))
	}
	return 0
}

// sssAchievableTypes 返回这批牌里还能组成的牌型编号（给客户端点亮牌型按钮）。
func sssAchievableTypes(cards []int) []int {
	seen := make(map[int]bool, 8)
	if len(cards) >= 3 {
		for _, combo := range sssCombos(len(cards), 3) {
			picked := make([]int, 0, 3)
			for _, idx := range combo {
				picked = append(picked, cards[idx])
			}
			code := sssCardType3(sssEval3(picked))
			if code > sssTypeLoose {
				seen[code] = true
			}
		}
	}
	if len(cards) >= 5 {
		for _, combo := range sssCombos(len(cards), 5) {
			picked := make([]int, 0, 5)
			for _, idx := range combo {
				picked = append(picked, cards[idx])
			}
			code := sssCardType5(sssEval5(picked))
			if code > sssTypeLoose {
				seen[code] = true
			}
		}
	}
	codes := make([]int, 0, len(seen))
	for code := range seen {
		codes = append(codes, code)
	}
	sort.Ints(codes)
	return codes
}

// sssFindCardsOfType 从给定牌里找出一副指定牌型，返回该组合（找不到返回 nil）。
func sssFindCardsOfType(cards []int, code int) []int {
	if code <= sssTypeLoose {
		return nil
	}
	best := []int(nil)
	bestScore := -1
	check := func(picked []int) {
		var hand sssHand
		if len(picked) == 3 {
			hand = sssEval3(picked)
			if sssCardType3(hand) != code {
				return
			}
		} else {
			hand = sssEval5(picked)
			if sssCardType5(hand) != code {
				return
			}
		}
		score := hand.lv * 1000000
		if len(hand.key) > 0 {
			score += hand.key[0] * 10000
		}
		if score > bestScore {
			bestScore = score
			best = append([]int(nil), picked...)
		}
	}
	for size := 3; size <= 5; size += 2 {
		if len(cards) < size {
			continue
		}
		for _, combo := range sssCombos(len(cards), size) {
			picked := make([]int, 0, size)
			for _, idx := range combo {
				picked = append(picked, cards[idx])
			}
			check(picked)
		}
	}
	return best
}

// sssParseCards 解析客户端逗号串牌列表。
func sssParseCards(raw string) []int {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return nil
	}
	parts := strings.Split(raw, ",")
	cards := make([]int, 0, len(parts))
	for _, part := range parts {
		part = strings.TrimSpace(part)
		if part == "" {
			continue
		}
		value, err := strconv.Atoi(part)
		if err != nil {
			continue
		}
		cards = append(cards, value)
	}
	return cards
}

// sssHandInfo 组装 3712 的手牌数据（RESULT 为 JSON 字符串，客户端会再解码一次）。
func sssHandInfo(holds []int) string {
	cards := append([]int(nil), holds...)
	sort.Ints(cards)
	info := map[string]any{
		"handCardsInfo": formatCards(cards),
		"commonType":    sssAchievableTypes(cards),
		"speType":       0,
	}
	encoded, _ := json.Marshal(info)
	return string(encoded)
}

// ============ 对局流程 ============

func (s *Service) sssPushAll(game *sssGame, command string, data map[string]any) {
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, command, data)
	}
}

// startShiSanShuiRound 开一局：洗牌、发牌、推送开局与手牌。
func (s *Service) startShiSanShuiRound(r *Room) {
	if r.Phase == "playing" {
		return
	}
	if len(r.Players) < 2 {
		return
	}
	r.BaNo++
	if r.BaNo > r.Rule.baNum || r.BaNo <= 0 {
		r.BaNo = 1
	}

	deck := buildShiSanShuiDeck()
	shuffleDeck(deck, s.rng)
	game := &sssGame{Room: r, Stage: sssStageArrange}
	for _, player := range r.Players {
		game.Seats = append(game.Seats, &sssSeat{
			UserID: player.UserID,
			Name:   player.Name,
			Head:   player.Head,
			Sit:    player.Sit,
			Bot:    player.Bot,
		})
	}
	if len(game.Seats) == 0 {
		return
	}
	// 每人 13 张，轮流发牌。
	for round := 0; round < sssHandSize; round++ {
		for _, seat := range game.Seats {
			if len(deck) == 0 {
				break
			}
			card := deck[len(deck)-1]
			deck = deck[:len(deck)-1]
			seat.Holds = append(seat.Holds, card)
		}
	}
	r.sss = game
	r.Phase = "playing"

	cardInfo := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		cardInfo = append(cardInfo, map[string]any{
			"userId":       seat.UserID,
			"handCardsNum": len(seat.Holds),
		})
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "3711", map[string]any{"currentBaNo": r.BaNo})
		s.push(seat.UserID, "3713", map[string]any{"cardInfo": cardInfo, "horseCard": 0})
		s.push(seat.UserID, "3712", map[string]any{"RESULT": sssHandInfo(seat.Holds)})
		s.push(seat.UserID, "3721", map[string]any{
			"currRound": sssStageArrange,
			"countdown": int(sssArrangeTimeout / time.Second),
		})
	}
	s.armShiSanShuiBots(r, game)
}

// armShiSanShuiBots 机器人 900ms 后自动摆牌；之后给真人摆牌倒计时。
func (s *Service) armShiSanShuiBots(r *Room, game *sssGame) {
	if game.Over {
		return
	}
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
	seq := game.Seq
	game.Timer = time.AfterFunc(sssBotDelay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if game.Seq != seq || r.sss != game || game.Over {
			return
		}
		for _, seat := range game.Seats {
			if !seat.Bot || seat.Confirmed {
				continue
			}
			s.sssAutoConfirm(game, seat)
		}
		if game.allConfirmed() {
			s.armShiSanShuiCompare(r, game)
			return
		}
		s.armShiSanShuiTimeout(r, game, sssArrangeTimeout-sssBotDelay)
	})
}

// armShiSanShuiTimeout 真人摆牌超时：自动托管摆牌并比牌。
func (s *Service) armShiSanShuiTimeout(r *Room, game *sssGame, delay time.Duration) {
	if game.Over {
		return
	}
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
	seq := game.Seq
	game.Timer = time.AfterFunc(delay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if game.Seq != seq || r.sss != game || game.Over {
			return
		}
		for _, seat := range game.Seats {
			if seat.Confirmed {
				continue
			}
			s.sssAutoConfirm(game, seat)
		}
		s.compareShiSanShui(r, game)
	})
}

// armShiSanShuiCompare 全部摆好后 800ms 开始比牌。
func (s *Service) armShiSanShuiCompare(r *Room, game *sssGame) {
	if game.Over {
		return
	}
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
	seq := game.Seq
	game.Timer = time.AfterFunc(sssCompareDelay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if game.Seq != seq || r.sss != game || game.Over {
			return
		}
		s.compareShiSanShui(r, game)
	})
}

// sssAutoConfirm 用最优方案托管摆牌并提交。
func (s *Service) sssAutoConfirm(game *sssGame, seat *sssSeat) {
	plan := sssBestPlan(seat.Holds)
	if plan == nil {
		// 兜底：按顺序切 3/5/5，保证对局不会卡死。
		cards := append([]int(nil), seat.Holds...)
		if len(cards) < sssHandSize {
			return
		}
		plan = &sssPlan{head: cards[:3], mid: cards[3:8], tail: cards[8:13]}
	}
	sssApplyArrange(seat, plan)
	seat.Confirmed = true
	s.sssPushAll(game, "3720", map[string]any{"userId": seat.UserID})
}

// sssApplyArrange 对应 applyArrange：记录摆牌、算出该座位三墩牌型与特殊牌型。
func sssApplyArrange(seat *sssSeat, plan *sssPlan) {
	seat.HeadCards = append([]int(nil), plan.head...)
	seat.MidCards = append([]int(nil), plan.mid...)
	seat.TailCards = append([]int(nil), plan.tail...)
	seat.HeadHand = sssEval3(seat.HeadCards)
	seat.MidHand = sssEval5(seat.MidCards)
	seat.TailHand = sssEval5(seat.TailCards)
	seat.Special = sssDetectSpecial(seat.Holds, seat.HeadCards, seat.MidCards, seat.TailCards)
}

// sssValidateArrange 校验玩家提交的摆牌：张数、牌权、头中尾大小。
func sssValidateArrange(seat *sssSeat, plan *sssPlan) error {
	if len(plan.head) != 3 || len(plan.mid) != 5 || len(plan.tail) != 5 {
		return badRequest("摆牌数量不对（需要头3/中5/尾5）")
	}
	held := make(map[int]bool, len(seat.Holds))
	for _, card := range seat.Holds {
		held[card] = true
	}
	used := make(map[int]bool, sssHandSize)
	for _, group := range [][]int{plan.head, plan.mid, plan.tail} {
		for _, card := range group {
			if !held[card] || used[card] {
				return badRequest("有牌不在手上或重复")
			}
			used[card] = true
		}
	}
	special := sssDetectSpecial(seat.Holds, plan.head, plan.mid, plan.tail)
	if special == nil && !sssCheckOrder(plan.head, plan.mid, plan.tail) {
		return badRequest("牌型顺序错误：头道须小于等于中道，中道须小于等于尾道")
	}
	return nil
}

// sssComparePair 对应 comparePair：逐道比牌，返回 a 每道水数与总分差（打枪翻倍）。
func sssComparePair(a, b *sssSeat) (delta int, roads [3]int, gunA, gunB bool) {
	// 特殊牌型：按水数通吃，同水数算和。
	if a.Special != nil || b.Special != nil {
		waterA, waterB := 0, 0
		if a.Special != nil {
			waterA = a.Special.mult
			if sssRules.spStack == 1 {
				waterA += sssStackWater(a)
			}
		}
		if b.Special != nil {
			waterB = b.Special.mult
			if sssRules.spStack == 1 {
				waterB += sssStackWater(b)
			}
		}
		delta = waterA - waterB
		roads[2] = delta
		return
	}
	handsA := [3]sssHand{a.HeadHand, a.MidHand, a.TailHand}
	handsB := [3]sssHand{b.HeadHand, b.MidHand, b.TailHand}
	winA, winB := 0, 0
	for road := 0; road < 3; road++ {
		result := sssCmpHand(handsA[road], handsB[road])
		if result > 0 {
			gain := sssRoadWater(road, handsA[road])
			roads[road] += gain
			delta += gain
			winA++
			continue
		}
		if result < 0 {
			gain := sssRoadWater(road, handsB[road])
			roads[road] -= gain
			delta -= gain
			winB++
		}
	}
	// 三道全胜=打枪，该组水数按后台配置的倍数放大。
	if winA == 3 {
		delta *= sssRules.gun
		for i := range roads {
			roads[i] *= sssRules.gun
		}
		gunA = true
	} else if winB == 3 {
		delta *= sssRules.gun
		for i := range roads {
			roads[i] *= sssRules.gun
		}
		gunB = true
	}
	return
}

// compareShiSanShui 对应 doCompare：两两比牌、累计分数、推小结算与总结算。
func (s *Service) compareShiSanShui(r *Room, game *sssGame) {
	if game == nil || game.Over {
		return
	}
	game.stopGame()
	game.Stage = sssStageCompare
	r.Phase = "waiting"

	for _, seat := range game.Seats {
		seat.Delta = 0
		seat.Roads = [3]int{}
		seat.GunCount = 0
		seat.Shots = nil
		seat.GotShot = nil
	}
	for i := 0; i < len(game.Seats); i++ {
		for j := i + 1; j < len(game.Seats); j++ {
			a, b := game.Seats[i], game.Seats[j]
			delta, roads, gunA, gunB := sssComparePair(a, b)
			a.Delta += delta
			b.Delta -= delta
			for road := 0; road < 3; road++ {
				a.Roads[road] += roads[road]
				b.Roads[road] -= roads[road]
			}
			if gunA {
				a.GunCount++
				a.Shots = append(a.Shots, b.UserID)
				b.GotShot = append(b.GotShot, a.UserID)
			}
			if gunB {
				b.GunCount++
				b.Shots = append(b.Shots, a.UserID)
				a.GotShot = append(a.GotShot, b.UserID)
			}
		}
	}
	game.Stage = sssStageSettle

	s.sssPushAll(game, "3721", map[string]any{"currRound": sssStageCompare, "countdown": 0})

	cardInfos := make([]map[string]any, 0, len(game.Seats))
	results := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		seat.Delta = s.takeRake(r, seat.UserID, seat.Delta)
		if player := r.playerByUserID(seat.UserID); player != nil {
			player.Score += seat.Delta
		}
		cardInfos = append(cardInfos, map[string]any{
			"userId":     seat.UserID,
			"cardIdStr1": formatCards(seat.HeadCards),
			"cardIdStr2": formatCards(seat.MidCards),
			"cardIdStr3": formatCards(seat.TailCards),
		})
		specialCode := 0
		if seat.Special != nil {
			specialCode = seat.Special.code
		}
		shots := make([]int64, len(seat.Shots))
		copy(shots, seat.Shots)
		homeRun := len(game.Seats) > 1 && len(seat.Shots) == len(game.Seats)-1
		results = append(results, map[string]any{
			"userId":     seat.UserID,
			"nickName":   seat.Name,
			"icon":       seat.Head,
			"cardInfo1":  formatCards(seat.HeadCards),
			"cardInfo2":  formatCards(seat.MidCards),
			"cardInfo3":  formatCards(seat.TailCards),
			"cardType1":  sssCardType3(seat.HeadHand),
			"cardType2":  sssCardType5(seat.MidHand),
			"cardType3":  sssCardType5(seat.TailHand),
			"score1":     seat.Roads[0],
			"score2":     seat.Roads[1],
			"score3":     seat.Roads[2],
			"totalScore": seat.Delta,
			"speType":    specialCode,
			"heShui":     specialCode > 0 || len(seat.Shots) > 0,
			"gunIdList":  shots,
			"homeRun":    homeRun,
		})
	}

	encodedCards, _ := json.Marshal(cardInfos)
	s.sssPushAll(game, "3718", map[string]any{"cardInfos": string(encodedCards)})
	encodedResults, _ := json.Marshal(results)
	s.sssPushAll(game, "3722", map[string]any{"RESULT": string(encodedResults), "hoserCard": 0})
	s.sssPushAll(game, "3729", map[string]any{"scoreInfo": s.sssScoreInfo(r)})

	if r.BaNo >= r.Rule.baNum {
		s.finishShiSanShui(r, game)
		return
	}
	s.scheduleRound(r, sssNextRoundDelay)
}

func (s *Service) sssScoreInfo(r *Room) []map[string]any {
	items := make([]map[string]any, 0, len(r.Players))
	for _, player := range r.Players {
		items = append(items, map[string]any{"userId": player.UserID, "score": player.Score})
	}
	return items
}

// finishShiSanShui 整场结束：推总结算，不再开下一局。
func (s *Service) finishShiSanShui(r *Room, game *sssGame) {
	items := make([]map[string]any, 0, len(r.Players))
	for _, player := range r.Players {
		change := 0
		if seat := game.seatByUserID(player.UserID); seat != nil {
			change = seat.Delta
		}
		items = append(items, map[string]any{
			"userId":      player.UserID,
			"score":       player.Score,
			"scoreChange": change,
		})
	}
	s.sssPushAll(game, "3724", map[string]any{
		"scoreInfo":   items,
		"isDisband":   0,
		"currentBaNo": r.BaNo,
	})
	if r.timer != nil {
		r.timer.Stop()
		r.timer = nil
	}
}

// ============ 协议入口 ============

// isShiSanShuiCommand 只包含本文件真正处理的十三水命令号。
func isShiSanShuiCommand(command string) bool {
	switch command {
	case "3716", "3719", "3730", "3731", "3733", "3734":
		return true
	}
	return false
}

func (s *Service) handleShiSanShui(userID int64, command string, payload json.RawMessage) (any, error) {
	switch command {
	case "3716":
		return s.sssReady(userID)
	case "3719":
		return s.sssSubmit(userID, payload)
	case "3730":
		return s.sssCardsOfType(userID, payload)
	case "3731":
		return s.sssQueryType(userID, payload)
	case "3733":
		return s.sssRecommend(userID)
	case "3734":
		return s.sssPlayerInfo(userID, payload)
	}
	return nil, nil
}

// sssContext 取玩家所在十三水牌桌与当前对局。
func (s *Service) sssContext(userID int64) (*Room, *sssSeat, *sssGame) {
	r, player := s.roomOfUser(userID)
	if r == nil || player == nil || r.GameCode != "shisanshui" {
		return nil, nil, nil
	}
	game := r.sss
	if game == nil {
		return r, nil, nil
	}
	return r, game.seatByUserID(userID), game
}

// sssReady 处理 3716 准备：本局结束后由服务端定时开下一局，这里只回执并广播准备状态。
func (s *Service) sssReady(userID int64) (any, error) {
	r, _, _ := s.sssContext(userID)
	if r == nil {
		return nil, badRequest("不在牌桌中")
	}
	if r.Phase != "playing" {
		for _, player := range r.Players {
			if player.Bot {
				continue
			}
			s.push(player.UserID, "3717", map[string]any{"userId": userID})
		}
	}
	return map[string]any{"code": 0}, nil
}

// sssSubmit 处理 3719 提交比牌：校验摆牌、记录方案，全部提交后进入比牌。
func (s *Service) sssSubmit(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		CardIDStr1  []int `json:"cardIdStr1"`
		CardIDStr2  []int `json:"cardIdStr2"`
		CardIDStr3  []int `json:"cardIdStr3"`
		SpeCardType int   `json:"speCardType"`
	}
	if err := json.Unmarshal(payload, &input); err != nil {
		return nil, badRequest("摆牌数据无效")
	}
	r, seat, game := s.sssContext(userID)
	if r == nil {
		return nil, badRequest("不在牌桌中")
	}
	if game == nil || seat == nil {
		return nil, badRequest("本局未开始")
	}
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	if seat.Confirmed {
		// 重复提交按幂等处理，与 JS 一致。
		return map[string]any{"code": 0}, nil
	}
	plan := &sssPlan{head: input.CardIDStr1, mid: input.CardIDStr2, tail: input.CardIDStr3}
	if err := sssValidateArrange(seat, plan); err != nil {
		return nil, err
	}
	sssApplyArrange(seat, plan)
	seat.Confirmed = true
	s.sssPushAll(game, "3720", map[string]any{"userId": seat.UserID})
	if game.allConfirmed() {
		s.armShiSanShuiCompare(r, game)
	}
	return map[string]any{"code": 0}, nil
}

// sssRecommend 处理 3733 推荐摆法：返回按强度排序的若干方案。
func (s *Service) sssRecommend(userID int64) (any, error) {
	_, seat, game := s.sssContext(userID)
	if seat == nil || game == nil {
		return nil, badRequest("本局未开始")
	}
	plans := make([]sssPlan, 0, 3)
	if seat.Confirmed {
		plans = append(plans, sssPlan{head: seat.HeadCards, mid: seat.MidCards, tail: seat.TailCards})
	} else {
		strict, loose := sssArrangePlans(seat.Holds, 3)
		plans = append(plans, strict...)
		if len(plans) == 0 && loose != nil {
			plans = append(plans, *loose)
		}
	}
	list := make([]map[string]any, 0, len(plans))
	for _, plan := range plans {
		list = append(list, map[string]any{
			"cardIdStr1": formatCards(plan.head),
			"cardIdStr2": formatCards(plan.mid),
			"cardIdStr3": formatCards(plan.tail),
			// 客户端“推荐牌型”面板按 cardType1/2/3 显示头/中/尾道牌型名，
			// 缺这三个字段时三行都会退化成 "?"，所以必须一起下发。
			"cardType1": sssTypeCodeOf(plan.head),
			"cardType2": sssTypeCodeOf(plan.mid),
			"cardType3": sssTypeCodeOf(plan.tail),
		})
	}
	return map[string]any{"code": 0, "arrangeList": list}, nil
}

// sssQueryType 处理 3731 通过牌获取类型：返回当前墩牌型与剩余可组牌型。
func (s *Service) sssQueryType(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		CurrentCompCardIDArray string `json:"currentCompCardIdArray"`
		SurplusCardIDArray     string `json:"surplusCardIdArray"`
	}
	if err := json.Unmarshal(payload, &input); err != nil {
		return nil, badRequest("参数无效")
	}
	_, seat, game := s.sssContext(userID)
	if seat == nil || game == nil {
		return nil, badRequest("本局未开始")
	}
	current := sssParseCards(input.CurrentCompCardIDArray)
	surplus := sssParseCards(input.SurplusCardIDArray)
	if len(surplus) == 0 {
		surplus = seat.Holds
	}
	return map[string]any{
		"code":                0,
		"currentCompCardType": sssTypeCodeOf(current),
		"surplusCardTypes":    sssAchievableTypes(surplus),
	}, nil
}

// sssCardsOfType 处理 3730 通过类型获取牌：按牌型从剩余手牌里挑一组。
func (s *Service) sssCardsOfType(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		CardType           int    `json:"cardType"`
		SurplusCardIDArray string `json:"surplusCardIdArray"`
	}
	if err := json.Unmarshal(payload, &input); err != nil {
		return nil, badRequest("参数无效")
	}
	_, seat, game := s.sssContext(userID)
	if seat == nil || game == nil {
		return nil, badRequest("本局未开始")
	}
	surplus := sssParseCards(input.SurplusCardIDArray)
	if len(surplus) == 0 {
		surplus = seat.Holds
	}
	picked := sssFindCardsOfType(surplus, input.CardType)
	if len(picked) == 0 {
		return nil, badRequest("手牌里没有该牌型")
	}
	return map[string]any{
		"code":        0,
		"cardType":    input.CardType,
		"cardIdArray": []string{formatCards(picked)},
	}, nil
}

// sssPlayerInfo 处理 3734 查看玩家信息。
func (s *Service) sssPlayerInfo(userID int64, payload json.RawMessage) (any, error) {
	var input struct {
		ToUserID int64 `json:"toUserId"`
	}
	_ = json.Unmarshal(payload, &input)
	r, _ := s.roomOfUser(userID)
	if r == nil {
		return nil, badRequest("不在牌桌中")
	}
	target := r.playerByUserID(input.ToUserID)
	if target == nil {
		return nil, badRequest("该玩家不在牌桌中")
	}
	return map[string]any{
		"code":           0,
		"toUserIp":       "",
		"toUserHead":     target.Head,
		"toUserNickName": target.Name,
		"toUserLocation": "中国",
		"toUserSex":      0,
		"sex":            0,
	}, nil
}
