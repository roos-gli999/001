package gaming

import (
	"encoding/json"
	"math/rand"
	"strconv"
	"strings"
)

// 牌面使用客户端图集编码：花色(1-4)*100 + 点数(1-13)，A=1，J/Q/K=11/12/13。
// 王牌 514(小王)/515(大王)，牌背 520。
const (
	cardSmallJoker = 514
	cardBigJoker   = 515
	cardBack       = 520
)

// handScore 对应 gamemgr_xiapai.js 的 scoreCards 返回值。
type handScore struct {
	Score    int
	Bomb     bool
	BombRank int
}

// cardRank 对应 rankOf：A=14，2..13 原值，大小王=15/16。
func cardRank(card int) int {
	switch card {
	case cardSmallJoker:
		return 15
	case cardBigJoker:
		return 16
	}
	rank := card % 100
	if rank == 1 {
		return 14
	}
	return rank
}

// cardValue 对应 cardValue：王 20 点，A 15 点，2 可配置为 20 点。
func cardValue(card int, twoAsTwenty bool) int {
	if card == cardSmallJoker || card == cardBigJoker {
		return 20
	}
	rank := cardRank(card)
	if rank == 14 {
		return 15
	}
	if rank == 2 && twoAsTwenty {
		return 20
	}
	return rank
}

// buildXiapaiDeck 对应 buildDeck：只保留两张 2，其余 3..A，可选带王。
func buildXiapaiDeck(removeJokers bool) []int {
	deck := make([]int, 0, 54)
	deck = append(deck, 102, 202)
	for suit := 1; suit <= 4; suit++ {
		for rank := 3; rank <= 13; rank++ {
			deck = append(deck, suit*100+rank)
		}
		deck = append(deck, suit*100+1)
	}
	if !removeJokers {
		deck = append(deck, cardSmallJoker, cardBigJoker)
	}
	return deck
}

func shuffleDeck(deck []int, rng *rand.Rand) {
	for i := len(deck) - 1; i > 0; i-- {
		j := rng.Intn(i + 1)
		deck[i], deck[j] = deck[j], deck[i]
	}
}

// scoreHand 对应 scoreCards：先累加单张分，再补双王/对2/三条/四条。
func scoreHand(cards []int, twoAsTwenty, bombMax bool) handScore {
	counts := make(map[int]int, len(cards))
	score := 0
	hasSmall, hasBig := false, false
	for _, card := range cards {
		score += cardValue(card, twoAsTwenty)
		rank := cardRank(card)
		counts[rank]++
		if card == cardSmallJoker {
			hasSmall = true
		}
		if card == cardBigJoker {
			hasBig = true
		}
	}
	if hasSmall && hasBig {
		score += 40
	}
	if twoAsTwenty && counts[2] == 2 {
		score += 40
	}
	result := handScore{Score: score}
	for rank, count := range counts {
		switch count {
		case 3:
			result.Score += 30
		case 4:
			result.Bomb = true
			result.BombRank = rank
			if !bombMax {
				result.Score += 40
			}
		}
	}
	return result
}

// compareHands 对应 compareScores：炸弹房先比炸弹与炸弹点数，否则比总分。
func compareHands(a, b handScore, bombMax bool) int {
	if bombMax && (a.Bomb || b.Bomb) {
		if a.Bomb != b.Bomb {
			if a.Bomb {
				return 1
			}
			return -1
		}
		if a.BombRank != b.BombRank {
			return a.BombRank - b.BombRank
		}
		return 0
	}
	return a.Score - b.Score
}

// formatCards 把牌数组编码成客户端逗号串（handCardsInfo/handCards/cardInfo 字段）。
func formatCards(cards []int) string {
	parts := make([]string, len(cards))
	for i, card := range cards {
		parts[i] = strconv.Itoa(card)
	}
	return strings.Join(parts, ",")
}

// mustJSONString 把结构体编码成 JSON 字符串字段：部分协议(如 6751 的 RESULT)客户端会二次 json.decode，
// 直接发对象会被当成 table 再 decode 一次而报错。
func mustJSONString(value any) string {
	encoded, err := json.Marshal(value)
	if err != nil {
		return "{}"
	}
	return string(encoded)
}
