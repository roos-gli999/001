package gaming

import (
	"reflect"
	"testing"
)

func zpWinningHand() []int {
	return []int{11, 12, 13, 14, 15, 16, 21, 22, 23, 31, 32, 33, 41, 41, 41, 19, 19}
}

func newZPTestGame(rate float64) (*Service, *Room, *mjGame, *int) {
	service := NewService(nil)
	rakeTotal := 0
	service.SetRakeSink(func(clubID int64, amount int) {
		if clubID != 100001 {
			panic("unexpected club id")
		}
		rakeTotal += amount
	})
	room := &Room{
		ID:       "100146",
		ClubID:   100001,
		GameCode: "mahjong",
		Phase:    "playing",
		BaNo:     1,
		RakeRate: rate,
		Rule:     gameRule{maxPlayer: 4, startNum: 4, difen: 1, baNum: 1},
	}
	game := &mjGame{
		Room:          room,
		Dealer:        0,
		Caishen:       -1,
		FanPai:        -1,
		ChuPai:        -1,
		ChuPaiSeat:    -1,
		QiangGangSeat: -1,
		WinnerSeat:    -1,
		Phase:         "discard",
		Responded:     make(map[int]bool),
		Choices:       make(map[int]*mjAction),
		SeatActs:      make(map[int][]*mjAction),
		ActionSeat:    make(map[int]int),
	}
	for index := 0; index < 4; index++ {
		userID := int64(index + 1)
		room.Players = append(room.Players, &RoomPlayer{UserID: userID, Name: "玩家", Sit: index})
		game.Seats = append(game.Seats, &mjSeat{Index: index, UserID: userID, TingMap: make(map[int]bool)})
	}
	room.mj = game
	return service, room, game, &rakeTotal
}

func TestZPDeckAndFlowerReplacement(t *testing.T) {
	deck := mjBuildDeck()
	if len(deck) != 144 {
		t.Fatalf("漳浦牌墙应为144张，实际%d", len(deck))
	}
	flowers := make(map[int]int)
	for _, card := range deck {
		if mjIsFlower(card) {
			flowers[card]++
		}
	}
	if len(flowers) != 8 {
		t.Fatalf("应有8种花牌，实际%v", flowers)
	}
	for _, card := range mjFlowers {
		if flowers[card] != 1 {
			t.Fatalf("花牌%d应只有1张，实际%d", card, flowers[card])
		}
	}

	service := NewService(nil)
	game := &mjGame{
		Seats:   []*mjSeat{{Index: 0, UserID: 1}},
		Wall:    []int{61, 11, 63},
		TailIdx: 3,
		Dealing: true,
	}
	if card := service.mjMopai(game, 0, false); card != 11 {
		t.Fatalf("连续补花后应补到11，实际%d", card)
	}
	seat := game.Seats[0]
	if !reflect.DeepEqual(seat.Hua, []int{61, 63}) || !reflect.DeepEqual(seat.Holds, []int{11}) {
		t.Fatalf("补花结果错误: hua=%v holds=%v", seat.Hua, seat.Holds)
	}
	if game.DrawIdx != 1 || game.TailIdx != 1 {
		t.Fatalf("牌墙游标错误: draw=%d tail=%d", game.DrawIdx, game.TailIdx)
	}
	if seat.HasDrawn {
		t.Fatal("开局发牌补花不能标记为中盘摸牌，否则天地胡失效")
	}

	game.Dealing = false
	game.Wall = []int{12}
	game.DrawIdx, game.TailIdx = 0, 1
	service.mjMopai(game, 0, false)
	if !seat.HasDrawn {
		t.Fatal("中盘摸到非花牌后应标记HasDrawn")
	}
}

func TestZPSeventeenCardHuAndTai(t *testing.T) {
	seat := &mjSeat{Index: 1, Holds: zpWinningHand(), Hua: []int{61, 63}}
	if !mjCheckCanHu(seat, -1) {
		t.Fatal("5组面子+1将的17张牌应能胡")
	}
	tai, logs := mjCalcTai(seat, -1, mjHuExtra{Zimo: true, huPai: 19}, 0, 0)
	// 东刻1 + 两朵花2 + 门清1 + 自摸1。
	if tai != 5 {
		t.Fatalf("台数应为5，实际%d，明细%v", tai, logs)
	}
	if key, value := mjPatternScore("花牌2朵"); key != "huapai" || value != 2 {
		t.Fatalf("花牌结算明细映射错误: key=%s value=%d", key, value)
	}

	tianTai, tianLogs := mjCalcTai(seat, -1, mjHuExtra{TianHu: true, Zimo: true}, 0, 3)
	if tianTai != 8 || len(tianLogs) != 1 {
		t.Fatalf("天胡应固定8台且不叠加其他台: tai=%d logs=%v", tianTai, tianLogs)
	}

	seat.Holds = seat.Holds[:16]
	if mjCheckCanHu(seat, -1) {
		t.Fatal("缺少一张的16张牌不能按17张胡牌公式通过")
	}
}

func TestZPSettlePaymentsAndRake(t *testing.T) {
	tests := []struct {
		name     string
		winner   int
		from     int
		zimo     bool
		qiang    bool
		score    int
		want     []int
		wantRake int
	}{
		{name: "庄家自摸", winner: 0, from: -1, zimo: true, score: 20, want: []int{108, -40, -40, -40}, wantRake: 12},
		{name: "闲家自摸", winner: 1, from: -1, zimo: true, score: 6, want: []int{-6, 16, -6, -6}, wantRake: 2},
		{name: "庄家点炮闲家", winner: 1, from: 0, score: 6, want: []int{-12, 11, 0, 0}, wantRake: 1},
		{name: "闲家点炮庄家", winner: 0, from: 1, score: 6, want: []int{11, -12, 0, 0}, wantRake: 1},
		{name: "闲家抢杠由杠家全包", winner: 1, from: 0, qiang: true, score: 6, want: []int{-18, 16, 0, 0}, wantRake: 2},
		{name: "庄家抢杠按庄倍全包", winner: 0, from: 1, qiang: true, score: 6, want: []int{32, -36, 0, 0}, wantRake: 4},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			service, room, game, rakeTotal := newZPTestGame(0.1)
			winner := game.Seats[test.winner]
			winner.HuScore = test.score
			winner.HuTai = test.score
			winner.Hued = true
			if test.qiang {
				game.QiangGangSeat = test.from
			}
			service.mjSettle(room, game, test.winner, 19, test.zimo, test.from)
			for index, player := range room.Players {
				if player.Score != test.want[index] {
					t.Fatalf("座位%d得分=%d，期望%d；全部=%v", index, player.Score, test.want[index], test.want)
				}
			}
			if *rakeTotal != test.wantRake {
				t.Fatalf("抽水入账=%d，期望%d", *rakeTotal, test.wantRake)
			}
			net := 0
			for _, player := range room.Players {
				net += player.Score
			}
			if net != -*rakeTotal {
				t.Fatalf("扣水后净分之和应等于负抽水: net=%d rake=%d", net, *rakeTotal)
			}
		})
	}
}

func TestZPGangMoneyIndependent(t *testing.T) {
	service, room, game, rakeTotal := newZPTestGame(0)
	game.Seats[0].Gangs = []mjGang{{Pai: 11, Type: "ming", From: 2}}
	game.Seats[1].Gangs = []mjGang{{Pai: 22, Type: "an"}}
	game.Seats[2].Gangs = []mjGang{{Pai: 33, Type: "wan"}}

	service.mjSettle(room, game, -1, 0, false, -1)
	want := []int{-2, 4, 1, -3}
	for index, player := range room.Players {
		if player.Score != want[index] || game.Seats[index].GangScore != want[index] {
			t.Fatalf("座位%d杠钱错误: score=%d gangScore=%d want=%d", index, player.Score, game.Seats[index].GangScore, want[index])
		}
	}
	if *rakeTotal != 0 {
		t.Fatalf("未配置抽水不应入账，实际%d", *rakeTotal)
	}
}

func TestZPQiangGangBeforeCommit(t *testing.T) {
	service, room, game, rakeTotal := newZPTestGame(0.1)
	game.Seats[0].Pengs = []int{11}
	game.Seats[0].PengCards = [][]int{{11, 11, 11}}
	game.Seats[0].Holds = []int{11, 22, 23}
	game.Seats[1].Holds = []int{12, 13, 14, 15, 16, 21, 22, 23, 31, 32, 33, 41, 41, 41, 19, 19}
	game.Seats[1].HasDrawn = true
	if !mjCanHuWith(game.Seats[1], 11, -1) {
		t.Fatal("固定牌例应能抢杠胡11")
	}

	service.mjDoBuGang(room, game, game.Seats[0], []int{11})
	if game.Phase != "respond" || game.QiangGangSeat != 0 || len(game.Waiting) != 1 {
		t.Fatalf("补杠应先等待抢杠: phase=%s qiang=%d waiting=%v", game.Phase, game.QiangGangSeat, game.Waiting)
	}
	if len(game.Seats[0].Gangs) != 0 || len(game.Seats[0].Pengs) != 1 {
		t.Fatal("抢杠响应前不能提前落杠")
	}

	game.Choices[1] = game.SeatActs[1][0]
	game.Responded[1] = true
	service.mjResolveResponses(room, game)
	if !game.Over || !game.Seats[1].Hued || game.Seats[1].HuTai != 4 {
		t.Fatalf("抢杠胡台数应为东刻1+门清1+抢杠2=4: over=%v tai=%d logs=%v", game.Over, game.Seats[1].HuTai, game.Seats[1].HuLogs)
	}
	if len(game.Seats[0].Gangs) != 0 {
		t.Fatal("被抢的补杠不能记录杠子或收杠钱")
	}
	if room.Players[0].Score != -12 || room.Players[1].Score != 11 || room.Players[2].Score != 0 || room.Players[3].Score != 0 {
		t.Fatalf("抢杠付款/抽水错误: %d %d %d %d", room.Players[0].Score, room.Players[1].Score, room.Players[2].Score, room.Players[3].Score)
	}
	if *rakeTotal != 1 {
		t.Fatalf("抢杠赢家12分抽10%%应为1，实际%d", *rakeTotal)
	}
	if game.Seats[0].FangPao {
		t.Fatal("被抢杠不应记为点炮")
	}
}

func TestZPLiujuKeepsSixteenTiles(t *testing.T) {
	service, room, game, _ := newZPTestGame(0)
	game.Wall = make([]int, mjLiujuLeft)
	game.TailIdx = len(game.Wall)
	service.mjAdvanceTo(room, game, 0)
	if !game.Over || game.WinnerSeat != -1 {
		t.Fatalf("剩余16张应直接荒庄: over=%v winner=%d", game.Over, game.WinnerSeat)
	}
	if len(game.Seats[0].Holds) != 0 || game.DrawIdx != 0 {
		t.Fatalf("荒庄前不能再普通摸牌: holds=%v draw=%d", game.Seats[0].Holds, game.DrawIdx)
	}
}

func TestZPNoSelfDrawHuImmediatelyAfterChiOrPeng(t *testing.T) {
	service, room, game, _ := newZPTestGame(0)
	seat := game.Seats[0]
	seat.Chis = [][]int{{11, 12, 13}}
	seat.Holds = []int{14, 15, 16, 21, 22, 23, 31, 32, 33, 41, 41, 41, 19, 19}
	if !mjCheckCanHu(seat, -1) {
		t.Fatal("固定牌例在纯牌型上应满足胡牌结构")
	}
	service.mjOfferTurnOptionsMode(room, game, seat, false)
	actions := game.SeatActs[0]
	if len(actions) != 1 || actions[0].ActionType != mjActDiscard {
		t.Fatalf("吃/碰后未摸牌只能出牌，实际动作=%v", actions)
	}
	game.stopGame()
}
