package gaming

import (
	"encoding/json"
	"strconv"
	"time"
)

const (
	xiapaiActionTimeout = 15 * time.Second
	xiapaiBotDelay      = 900 * time.Millisecond
	xiapaiStreetCount   = 3 // 3 张明牌各一轮下注：第3/4/5张
)

// xiapaiSeat 对应 gamemgr_xiapai.js 里的 gameSeats 元素。
type xiapaiSeat struct {
	Index       int
	UserID      int64
	Name        string
	Sit         int
	Holds       []int
	RoundBet    int
	TotalBet    int
	Folded      bool
	Acted       bool
	Bot         bool
	AdvanceFold bool
	AdvanceBet  bool
}

// xiapaiGame 是漳浦吓牌(吹牛)单局状态，算法移植自 gamemgr_xiapai.js。
type xiapaiGame struct {
	Room        *Room
	Seats       []*xiapaiSeat
	Deck        []int
	Button      int
	Turn        int
	Street      int
	CurrentBet  int
	AwaitingBet bool
	CallerSeat  int
	Over        bool
	Seq         int
	Timer       *time.Timer
}

func (g *xiapaiGame) seatByUserID(userID int64) *xiapaiSeat {
	for _, seat := range g.Seats {
		if seat.UserID == userID {
			return seat
		}
	}
	return nil
}

func (g *xiapaiGame) seatUserID(index int) int64 {
	if index < 0 || index >= len(g.Seats) {
		return 0
	}
	return g.Seats[index].UserID
}

func (g *xiapaiGame) draw() int {
	if len(g.Deck) == 0 {
		return cardBack
	}
	card := g.Deck[len(g.Deck)-1]
	g.Deck = g.Deck[:len(g.Deck)-1]
	return card
}

func (g *xiapaiGame) totalPot() int {
	pot := 0
	for _, seat := range g.Seats {
		pot += seat.TotalBet
	}
	return pot
}

func visibleCards(cards []int) []int {
	if len(cards) <= 1 {
		return nil
	}
	return cards[1:]
}

// nextPending 对应 nextPendingSeat：从 from 之后找下一个未弃牌且未操作的人。
func (g *xiapaiGame) nextPending(from int) int {
	n := len(g.Seats)
	for k := 1; k <= n; k++ {
		idx := (from + k) % n
		seat := g.Seats[idx]
		if !seat.Folded && !seat.Acted {
			return idx
		}
	}
	return -1
}

// chooseBettingSeat 对应 chooseBettingSeat：明牌点数最高者先叫，同分按座次先到优先。
func (g *xiapaiGame) chooseBettingSeat() int {
	best := -1
	var bestScore handScore
	n := len(g.Seats)
	for k := 1; k <= n; k++ {
		idx := (g.Button + k) % n
		seat := g.Seats[idx]
		if seat.Folded {
			continue
		}
		current := scoreHand(visibleCards(seat.Holds), false, true)
		if best < 0 || compareHands(current, bestScore, true) > 0 {
			best = idx
			bestScore = current
		}
	}
	return best
}

func (r *Room) scoreOf(userID int64) int {
	if p := r.playerByUserID(userID); p != nil {
		return p.Score
	}
	return 0
}

// startXiapaiRound 对应 exports.begin/start：凑齐人数、洗牌、发底牌并开始第一轮下注。
func (s *Service) startXiapaiRound(r *Room) {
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

	game := &xiapaiGame{Room: r, Deck: buildXiapaiDeck(false)}
	shuffleDeck(game.Deck, s.rng)
	for _, player := range r.Players {
		game.Seats = append(game.Seats, &xiapaiSeat{
			Index:  len(game.Seats),
			UserID: player.UserID,
			Name:   player.Name,
			Sit:    player.Sit,
			Bot:    player.Bot,
		})
	}
	if len(game.Seats) == 0 {
		return
	}
	game.Button = r.button % len(game.Seats)
	r.button = (game.Button + 1) % len(game.Seats)
	r.game = game
	r.Phase = "playing"

	// 底注
	for _, seat := range game.Seats {
		seat.TotalBet = r.Rule.difen
	}

	// 每家两张暗牌，从庄家下家开始。
	for round := 0; round < 2; round++ {
		for k := 1; k <= len(game.Seats); k++ {
			idx := (game.Button + k) % len(game.Seats)
			game.Seats[idx].Holds = append(game.Seats[idx].Holds, game.draw())
		}
	}

	results := make([]map[string]any, 0, len(game.Seats))
	players := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		results = append(results, map[string]any{
			"userId": seat.UserID,
			"difen":  r.Rule.difen,
			"score":  r.scoreOf(seat.UserID),
		})
		players = append(players, map[string]any{"userId": seat.UserID, "score": r.scoreOf(seat.UserID)})
	}

	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "1711", map[string]any{
			"RESULT":       results,
			"currentBaNo":  r.BaNo,
			"banUserArr":   players,
		})
		s.push(seat.UserID, "1712", map[string]any{
			"handCardsInfo": formatCards(seat.Holds),
			"point":         scoreHand(seat.Holds, false, true).Score,
		})
		firstID := game.seatUserID((game.Button + 1) % len(game.Seats))
		s.push(seat.UserID, "1713", map[string]any{
			"handCardsNum": 2,
			"currentBaNo":  r.BaNo,
			"faPaiID":      firstID,
		})
	}

	s.dealXiapaiStreet(r, game)
}

// dealXiapaiStreet 对应 dealNextStreet：给未弃牌的玩家各发一张明牌，并开启新一轮叫牌。
func (s *Service) dealXiapaiStreet(r *Room, game *xiapaiGame) {
	game.Street++
	dealt := make(map[int64]int, len(game.Seats))
	info := make([]map[string]any, 0, len(game.Seats))
	for k := 1; k <= len(game.Seats); k++ {
		idx := (game.Button + k) % len(game.Seats)
		seat := game.Seats[idx]
		if seat.Folded {
			continue
		}
		card := game.draw()
		seat.Holds = append(seat.Holds, card)
		dealt[seat.UserID] = card
		info = append(info, map[string]any{
			"userId":        seat.UserID,
			"handCardsNum":  len(seat.Holds),
			"handCardsInfo": strconv.Itoa(card),
			"point":         scoreHand(seat.Holds, false, true).Score,
		})
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		own := ""
		if card, ok := dealt[seat.UserID]; ok {
			own = strconv.Itoa(card)
		}
		s.push(seat.UserID, "1714", map[string]any{
			"fapaiInfo":     info,
			"currentBaNo":   r.BaNo,
			"handCardsInfo": own,
		})
	}
	s.startBetting(r, game)
}

// startBetting 对应 startBettingRound：重置本轮投注，推举叫牌人并广播 1717。
func (s *Service) startBetting(r *Room, game *xiapaiGame) {
	for _, seat := range game.Seats {
		seat.RoundBet = 0
		seat.Acted = seat.Folded
	}
	game.CurrentBet = 0
	game.AwaitingBet = true
	game.CallerSeat = game.chooseBettingSeat()
	game.Turn = game.CallerSeat
	if game.Turn < 0 {
		s.settleXiapai(r, game, true)
		return
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "1717", map[string]any{
			"code":       0,
			"callUserId": game.seatUserID(game.Turn),
			"currenNo":   game.Street,
		})
	}
	s.armTurn(r, game)
}

// armTurn 负责操作倒计时：机器人快速行动，玩家超时自动叫最低分/弃牌。
func (s *Service) armTurn(r *Room, game *xiapaiGame) {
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
	delay := xiapaiActionTimeout
	if seat.Bot {
		delay = xiapaiBotDelay
	}
	game.Timer = time.AfterFunc(delay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if game.Seq != seq || game.Over || game.Turn != seat.Index || r.game != game {
			return
		}
		s.autoAct(r, game, seat)
	})
}

func (s *Service) autoAct(r *Room, game *xiapaiGame, seat *xiapaiSeat) {
	if seat.Folded {
		return
	}
	if game.AwaitingBet {
		if seat.AdvanceFold {
			s.performFold(r, game, seat)
			return
		}
		amount := r.Rule.minBet
		if seat.Bot {
			span := r.Rule.maxBet - r.Rule.minBet
			if span > 0 {
				amount = r.Rule.minBet + s.rng.Intn(span+1)
			}
		}
		s.performCall(r, game, seat, amount)
		return
	}
	if seat.Bot {
		score := scoreHand(visibleCards(seat.Holds), false, true).Score
		if score < 24 && s.rng.Intn(100) < 45 {
			s.performFold(r, game, seat)
			return
		}
		s.performFollow(r, game, seat)
		return
	}
	if seat.AdvanceBet {
		s.performFollow(r, game, seat)
		return
	}
	s.performFold(r, game, seat)
}

func (s *Service) stopTimer(game *xiapaiGame) {
	if game.Timer != nil {
		game.Timer.Stop()
		game.Timer = nil
	}
	game.Seq++
}

// performCall 对应 performAction(action=bet)：叫牌，决定本轮跟注分数。
func (s *Service) performCall(r *Room, game *xiapaiGame, seat *xiapaiSeat, amount int) {
	if game.Over || game.Turn != seat.Index || !game.AwaitingBet || seat.Folded {
		return
	}
	s.stopTimer(game)
	seat.RoundBet += amount
	seat.TotalBet += amount
	seat.Acted = true
	game.CurrentBet = amount
	game.AwaitingBet = false
	game.CallerSeat = seat.Index

	pot := game.totalPot()
	next := game.nextPending(seat.Index)
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "1716", map[string]any{
			"callCardScore":  amount,
			"callUserId":     seat.UserID,
			"myScore":        r.scoreOf(seat.UserID),
			"doUserId":       game.seatUserID(next),
			"totalBetNum":    pot,
			"advanceDirCard": 0,
		})
	}
	s.advanceAfterBet(r, game, seat.Index)
}

// performFollow 对应 performAction(action=call)：跟注。
func (s *Service) performFollow(r *Room, game *xiapaiGame, seat *xiapaiSeat) {
	if game.Over || game.Turn != seat.Index || game.AwaitingBet || game.CurrentBet <= 0 || seat.Folded {
		return
	}
	s.stopTimer(game)
	moved := game.CurrentBet - seat.RoundBet
	if moved < 0 {
		moved = 0
	}
	seat.RoundBet += moved
	seat.TotalBet += moved
	seat.Acted = true

	pot := game.totalPot()
	next := game.nextPending(seat.Index)
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "1719", map[string]any{
			"betScore":       moved,
			"betUserId":      seat.UserID,
			"doUserId":       game.seatUserID(next),
			"myScore":        r.scoreOf(seat.UserID),
			"isBet":          next >= 0,
			"totalBetNum":    pot,
			"advanceDirCard": 0,
		})
	}
	s.advanceAfterBet(r, game, seat.Index)
}

// performFold 对应 performAction(action=fold)：弃牌；若弃牌的是叫牌人则重新推举。
func (s *Service) performFold(r *Room, game *xiapaiGame, seat *xiapaiSeat) {
	if game.Over || seat.Folded {
		return
	}
	if game.Turn != seat.Index {
		return
	}
	s.stopTimer(game)
	seat.Folded = true
	seat.Acted = true
	next := game.nextPending(seat.Index)
	for _, other := range game.Seats {
		if other.Bot {
			continue
		}
		s.push(other.UserID, "1721", map[string]any{
			"disUserId":      seat.UserID,
			"doUserId":       game.seatUserID(next),
			"callScore":      game.CurrentBet,
			"isBet":          next >= 0,
			"advanceDirCard": 0,
		})
	}
	if game.AwaitingBet {
		// 还没叫牌就弃牌：重新在剩余玩家中选叫牌人。
		game.Turn = game.chooseBettingSeat()
		if game.Turn < 0 {
			s.settleXiapai(r, game, true)
			return
		}
		for _, other := range game.Seats {
			if other.Bot {
				continue
			}
			s.push(other.UserID, "1717", map[string]any{
				"code":       0,
				"callUserId": game.seatUserID(game.Turn),
				"currenNo":   game.Street,
			})
		}
		s.armTurn(r, game)
		return
	}
	s.advanceAfterBet(r, game, seat.Index)
}

// advanceAfterBet 对应 finishAction：推进到下一位、下一轮明牌或结算。
func (s *Service) advanceAfterBet(r *Room, game *xiapaiGame, from int) {
	if game.Over {
		return
	}
	active := 0
	for _, seat := range game.Seats {
		if !seat.Folded {
			active++
		}
	}
	if active <= 1 {
		s.settleXiapai(r, game, true)
		return
	}
	if next := game.nextPending(from); next >= 0 {
		game.Turn = next
		s.armTurn(r, game)
		return
	}
	if game.Street >= xiapaiStreetCount {
		s.settleXiapai(r, game, false)
		return
	}
	s.dealXiapaiStreet(r, game)
}

// settleXiapai 对应 doGameOver：比牌、结算奖池、下发 1722/1729。
func (s *Service) settleXiapai(r *Room, game *xiapaiGame, winByFold bool) {
	if game.Over {
		return
	}
	s.stopTimer(game)
	game.Over = true
	r.Phase = "waiting"

	active := make([]*xiapaiSeat, 0, len(game.Seats))
	for _, seat := range game.Seats {
		if !seat.Folded {
			active = append(active, seat)
		}
	}
	winners := make([]*xiapaiSeat, 0, 1)
	if winByFold && len(active) == 1 {
		winners = append(winners, active[0])
	} else if len(active) > 0 {
		var best handScore
		for i, seat := range active {
			current := scoreHand(seat.Holds, false, true)
			if i == 0 {
				best = current
				winners = append(winners, seat)
				continue
			}
			switch compareHands(current, best, true) {
			case 1:
				best = current
				winners = []*xiapaiSeat{seat}
			case 0:
				winners = append(winners, seat)
			}
		}
	}

	pot := game.totalPot()
	winMap := make(map[*xiapaiSeat]int, len(winners))
	if len(winners) > 0 {
		share := pot / len(winners)
		allocated := 0
		for i, seat := range winners {
			gain := share
			if i == len(winners)-1 {
				gain = pot - allocated
			}
			winMap[seat] = gain
			allocated += gain
		}
	}

	cardInfo := make([]map[string]any, 0, len(game.Seats))
	resultInfo := make([]map[string]any, 0, len(game.Seats))
	scoreInfo := make([]map[string]any, 0, len(game.Seats))
	for _, seat := range game.Seats {
		win := winMap[seat]
		delta := win - seat.TotalBet
		delta = s.takeRake(r, seat.UserID, delta)
		if player := r.playerByUserID(seat.UserID); player != nil {
			player.Score += delta
		}
		hand := scoreHand(seat.Holds, false, true)
		isZha := 0
		if hand.Bomb {
			isZha = 1
		}
		cardInfo = append(cardInfo, map[string]any{
			"userId":   seat.UserID,
			"cardInfo": formatCards(seat.Holds),
			"point":    hand.Score,
			"isZha":    isZha,
			"isFold":   seat.Folded,
		})
		resultInfo = append(resultInfo, map[string]any{
			"userId":   seat.UserID,
			"score":    r.scoreOf(seat.UserID),
			"winScore": delta,
		})
		scoreInfo = append(scoreInfo, map[string]any{
			"userId": seat.UserID,
			"score":  r.scoreOf(seat.UserID),
		})
	}

	winnerID := int64(0)
	if len(winners) > 0 {
		winnerID = winners[0].UserID
	}
	for _, seat := range game.Seats {
		if seat.Bot {
			continue
		}
		s.push(seat.UserID, "1722", map[string]any{
			"code":            0,
			"winUserId":       winnerID,
			"totalScore":      pot,
			"palyerCardInfo":  cardInfo,
			"resultInfo":      resultInfo,
		})
		s.push(seat.UserID, "1729", map[string]any{"scoreInfo": scoreInfo})
	}

	if r.BaNo >= r.Rule.baNum {
		s.finishXiapai(r, game, winnerID)
		return
	}
	s.scheduleRound(r, 4*time.Second)
}

// finishXiapai 对应总结算：下发 1724/1725，本桌回到等待状态。
func (s *Service) finishXiapai(r *Room, game *xiapaiGame, winnerID int64) {
	items := make([]map[string]any, 0, len(r.Players))
	for _, player := range r.Players {
		isWinner := 0
		if player.UserID == winnerID {
			isWinner = 1
		}
		items = append(items, map[string]any{
			"userId":      player.UserID,
			"score":       player.Score,
			"head":        player.Head,
			"isBinWinner": isWinner,
		})
	}
	encoded, _ := json.Marshal(items)
	for _, player := range r.Players {
		if player.Bot {
			continue
		}
		s.push(player.UserID, "1724", map[string]any{"code": 0, "playerInfo": string(encoded)})
		s.push(player.UserID, "1725", map[string]any{"code": 0})
	}
	r.BaNo = 0
	if r.timer != nil {
		r.timer.Stop()
		r.timer = nil
	}
}
