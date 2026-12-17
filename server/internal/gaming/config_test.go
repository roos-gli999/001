package gaming

import (
	"testing"

	"xixiangfeng.local/server/internal/rules"
)

// TestApplyRulesUpdatesGameplay 验证管理后台下发的参数会写进牌桌规则和各玩法倍率。
func TestApplyRulesUpdatesGameplay(t *testing.T) {
	service := NewService(nil)
	defer service.ApplyRules(rules.Defaults())

	cfg := rules.Defaults()
	baozi := *cfg.Games[rules.CodeBaozi]
	baozi.Difen = 3
	baozi.Baozi = &rules.Baozi{LeopardMult: 7, NineMult: 4, NormalMult: 2, BuyRate: 3, BankerCanBuy: true}
	cfg.Games[rules.CodeBaozi] = &baozi

	pdk := *cfg.Games[rules.CodePaodekuai]
	pdk.Difen = 10
	pdk.Pdk = &rules.Pdk{BombMult: 3, SpringMult: 4}
	cfg.Games[rules.CodePaodekuai] = &pdk

	mahjong := *cfg.Games[rules.CodeMahjong]
	mahjong.Mj = &rules.Mj{MaxTai: 6, Fans: map[string]int{"qing_yise_wuzi_wuhua": 5}}
	cfg.Games[rules.CodeMahjong] = &mahjong

	sss := *cfg.Games[rules.CodeShisanshui]
	sss.Sss = &rules.Sss{GunMult: 3, Specials: map[string]int{"dragon": 30}, Waters: map[string]int{"head3": 4}}
	cfg.Games[rules.CodeShisanshui] = &sss

	applied := service.ApplyRules(cfg)
	if got := applied.Games[rules.CodeBaozi].Difen; got != 3 {
		t.Fatalf("baozi difen = %d", got)
	}
	if bzMultLeopard != 7 || bzMultNine != 4 || bzBuyRate != 3 || !bzBankerCanBuy {
		t.Fatalf("baozi mults not applied: leopard=%d nine=%d buy=%d bankerBuy=%v", bzMultLeopard, bzMultNine, bzBuyRate, bzBankerCanBuy)
	}
	if hand := bzEvalHand([]int{101, 201}); hand.Mult != 7 {
		t.Fatalf("baobao leopard mult = %d", hand.Mult)
	}
	if pdkBombMult != 3 || pdkSpringMult != 4 {
		t.Fatalf("pdk mults = %d/%d", pdkBombMult, pdkSpringMult)
	}
	if mjMaxTai != 6 || mjFanTable["qing_yise_wuzi_wuhua"] != 5 || mjFanTable["ping_hu"] != 1 {
		t.Fatalf("mahjong fan table = %v cap=%d", mjFanTable, mjMaxTai)
	}
	if sssRules.gun != 3 || sssRules.spYL != 30 || sssRules.head3 != 4 {
		t.Fatalf("shisanshui rules = %+v", sssRules)
	}
	if rule := ruleFor(rules.CodePaodekuai); rule.difen != 10 || rule.maxPlayer != 3 {
		t.Fatalf("pdk table rule = %+v", rule)
	}
}

// TestMahjongFanDefaultsMatchRules 保证管理后台展示的番项与麻将实现里实际使用的番项逐项一致，
// 避免后台改了「清一色」而计分用的是另一个键名。
func TestMahjongFanDefaultsMatchRules(t *testing.T) {
	mj := rules.Defaults().GameOf(rules.CodeMahjong).Mj
	if mj == nil {
		t.Fatal("rules 缺少麻将配置")
	}
	if mj.MaxTai != mjMaxTai {
		t.Fatalf("封顶台数不一致: rules=%d impl=%d", mj.MaxTai, mjMaxTai)
	}
	for key, value := range mjFanTable {
		got, ok := mj.Fans[key]
		if !ok {
			t.Fatalf("rules 缺少番项 %s", key)
		}
		if got != value {
			t.Fatalf("番项 %s 不一致: rules=%d impl=%d", key, got, value)
		}
	}
	for key := range mj.Fans {
		if _, ok := mjFanTable[key]; !ok {
			t.Fatalf("rules 多出实现未使用的番项 %s", key)
		}
	}
}
