package gaming

import "testing"

func TestBuildXiapaiDeck(t *testing.T) {
	deck := buildXiapaiDeck(false)
	if len(deck) != 52 {
		t.Fatalf("deck size = %d, want 52 (只保留两张2，共52张含王)", len(deck))
	}
	seen := make(map[int]bool, len(deck))
	twos := 0
	for _, card := range deck {
		if seen[card] {
			t.Fatalf("duplicate card %d", card)
		}
		seen[card] = true
		if cardRank(card) == 2 {
			twos++
		}
	}
	if twos != 2 {
		t.Fatalf("deck keeps %d twos, want 2", twos)
	}
	if !seen[cardSmallJoker] || !seen[cardBigJoker] {
		t.Fatal("deck should contain both jokers by default")
	}

	noJoker := buildXiapaiDeck(true)
	if len(noJoker) != 50 {
		t.Fatalf("deck without jokers = %d, want 50", len(noJoker))
	}
}

func TestCardRankAndValue(t *testing.T) {
	cases := []struct {
		card  int
		rank  int
		value int
	}{
		{101, 14, 15}, // 黑桃A
		{102, 2, 2},   // 黑桃2
		{110, 10, 10}, // 黑桃10
		{111, 11, 11}, // 黑桃J
		{113, 13, 13}, // 黑桃K
		{cardSmallJoker, 15, 20},
		{cardBigJoker, 16, 20},
	}
	for _, item := range cases {
		if got := cardRank(item.card); got != item.rank {
			t.Fatalf("cardRank(%d) = %d, want %d", item.card, got, item.rank)
		}
		if got := cardValue(item.card, false); got != item.value {
			t.Fatalf("cardValue(%d) = %d, want %d", item.card, got, item.value)
		}
	}
	if got := cardValue(102, true); got != 20 {
		t.Fatalf("two as twenty = %d, want 20", got)
	}
}

func TestScoreHandCombinations(t *testing.T) {
	// 双王：20+20 再补 40 = 80
	if score := scoreHand([]int{cardSmallJoker, cardBigJoker}, false, true).Score; score != 80 {
		t.Fatalf("double joker score = %d, want 80", score)
	}
	// 对2(二当二十)：20+20 再补 40 = 80
	if score := scoreHand([]int{102, 202}, true, true).Score; score != 80 {
		t.Fatalf("double two score = %d, want 80", score)
	}
	// 三条：三张K 13*3 + 30 = 69
	if score := scoreHand([]int{113, 213, 313}, false, true).Score; score != 69 {
		t.Fatalf("triple score = %d, want 69", score)
	}
	// 炸弹(炸弹最大时不计四张分)：13*4 = 52，且标记炸弹
	bomb := scoreHand([]int{113, 213, 313, 413}, false, true)
	if !bomb.Bomb || bomb.BombRank != 13 || bomb.Score != 52 {
		t.Fatalf("bomb = %+v, want bomb rank 13 score 52", bomb)
	}
	// 非炸弹最大：13*4 + 40 = 92
	if score := scoreHand([]int{113, 213, 313, 413}, false, false).Score; score != 92 {
		t.Fatalf("non-bomb-max score = %d, want 92", score)
	}
	// A 最大单张：15 点
	if score := scoreHand([]int{101}, false, true).Score; score != 15 {
		t.Fatalf("ace score = %d, want 15", score)
	}
}

func TestCompareHands(t *testing.T) {
	plain := scoreHand([]int{101, 110}, false, true)
	bomb := scoreHand([]int{109, 209, 309, 409}, false, true)
	if compareHands(bomb, plain, true) <= 0 {
		t.Fatal("bomb should beat plain hand when bomb max enabled")
	}
	if compareHands(bomb, plain, false) <= 0 {
		// 非炸弹房只比总分：炸弹 4 张 9 合计 36 + 40 = 76，plain = 25
		t.Fatal("non bomb-max must compare total score")
	}
	if compareHands(plain, plain, true) != 0 {
		t.Fatal("same hand must be equal")
	}
}

func TestGameCodeOfRoom(t *testing.T) {
	cases := map[string]string{
		"1000001": "xiapai",
		"1000015": "xiapai",
		"1000016": "baozi",
		"1000031": "paodekuai",
		"1000046": "mahjong",
		"1000061": "shisanshui",
	}
	for roomID, want := range cases {
		if got := gameCodeOfRoom(roomID); got != want {
			t.Fatalf("gameCodeOfRoom(%s) = %s, want %s", roomID, got, want)
		}
	}
}
