package gaming

import "xixiangfeng.local/server/internal/rules"

// activeRules 是当前生效的玩法参数。
// 牌局逻辑全部在 Service.mu 内执行，ApplyRules 也在同一把锁内整体替换，因此各玩法的
// 倍率变量（sssRules/bzMultXxx/pdkXxx/mjFanTable）不需要再加额外的锁。
var activeRules = rules.Defaults()

// ruleFor 把管理后台的玩法参数转换成牌桌规格。
func ruleFor(code string) gameRule {
	game := activeRules.GameOf(code)
	return gameRule{
		maxPlayer: game.MaxPlayer,
		difen:     game.Difen,
		baNum:     game.BaNum,
		minBet:    game.MinBet,
		maxBet:    game.MaxBet,
		startNum:  game.StartNum,
		cardNum:   game.CardNum,
	}
}

// ApplyRules 应用管理后台下发的参数：刷新牌桌规格与各玩法倍率，从下一局开始生效。
func (s *Service) ApplyRules(cfg rules.Config) rules.Config {
	s.mu.Lock()
	defer s.mu.Unlock()
	rules.Normalize(&cfg)
	activeRules = cfg
	applyRuleGlobals(cfg)
	for _, room := range s.rooms {
		if rule := ruleFor(room.GameCode); rule.maxPlayer > 0 {
			room.Rule = rule
			s.applyTableSpec(room)
		}
	}
	return cfg
}

// CurrentRules 返回当前生效的参数，供管理后台读取。
func (s *Service) CurrentRules() rules.Config {
	s.mu.Lock()
	defer s.mu.Unlock()
	return activeRules
}

// applyRuleGlobals 把配置写进各玩法实际使用的倍率变量（调用方需持有 Service.mu）。
func applyRuleGlobals(cfg rules.Config) {
	if baozi := cfg.GameOf(rules.CodeBaozi).Baozi; baozi != nil {
		bzMultNormal = baozi.NormalMult
		bzMultNine = baozi.NineMult
		bzMultLeopard = baozi.LeopardMult
		bzBuyRate = baozi.BuyRate
		bzBankerCanBuy = baozi.BankerCanBuy
	}
	if pdk := cfg.GameOf(rules.CodePaodekuai).Pdk; pdk != nil {
		pdkBombMult = pdk.BombMult
		pdkSpringMult = pdk.SpringMult
	}
	if mj := cfg.GameOf(rules.CodeMahjong).Mj; mj != nil {
		mjMaxTai = mj.MaxTai
		for key, value := range mj.Fans {
			mjFanTable[key] = value
		}
	}
	if sss := cfg.GameOf(rules.CodeShisanshui).Sss; sss != nil {
		next := sssRules
		next.gun = sss.GunMult
		next.head3 = sss.Waters["head3"]
		next.mid5k = sss.Waters["mid5k"]
		next.tail5k = sss.Waters["tail5k"]
		next.midSF = sss.Waters["midSF"]
		next.tailSF = sss.Waters["tailSF"]
		next.midBomb = sss.Waters["midBomb"]
		next.tailBomb = sss.Waters["tailBomb"]
		next.midHL = sss.Waters["midHL"]
		next.spZQL = sss.Specials["supremeDragon"]
		next.spYL = sss.Specials["dragon"]
		next.sp12hz = sss.Specials["royal"]
		next.sp3ths = sss.Specials["threeStraightFlush"]
		next.sp3bomb = sss.Specials["threeBombs"]
		next.spAlld = sss.Specials["allBig"]
		next.spAlls = sss.Specials["allSmall"]
		next.spSameColor = sss.Specials["sameColor"]
		next.sp4t3 = sss.Specials["fourTriples"]
		next.sp5d3 = sss.Specials["fivePairsTriple"]
		next.sp6d = sss.Specials["sixPairs"]
		next.sp3th = sss.Specials["threeFlush"]
		next.sp3sz = sss.Specials["threeStraight"]
		sssRules = next
	}
}
