// Package rules 定义各玩法的可调参数（底分、局数、倍率、番数、特殊牌型水数等）。
// 这些值持久化在 store.State.Rules 里，可以在管理后台（/admin）随时修改并即时生效。
package rules

// Config 是全部玩法的参数集合，按玩法 code 索引。
type Config struct {
	Games map[string]*Game `json:"games"`
}

// Game 是单个玩法的牌桌参数。
type Game struct {
	Code      string `json:"code"`
	Name      string `json:"name"`
	MaxPlayer int    `json:"maxPlayer"`
	StartNum  int    `json:"startNum"`
	CardNum   int    `json:"cardNum"`
	Difen     int    `json:"difen"`
	BaNum     int    `json:"baNum"`
	MinBet    int    `json:"minBet"`
	MaxBet    int    `json:"maxBet"`
	JoinScore int    `json:"joinScore"`

	Baozi *Baozi `json:"baozi,omitempty"`
	Pdk   *Pdk   `json:"paodekuai,omitempty"`
	Sss   *Sss   `json:"shisanshui,omitempty"`
	Mj    *Mj    `json:"mahjong,omitempty"`
}

// Baozi 是豹子玩法的倍率配置。
type Baozi struct {
	LeopardMult  int  `json:"leopardMult"`  // 豹子倍率
	NineMult     int  `json:"nineMult"`     // 9 点倍率
	NormalMult   int  `json:"normalMult"`   // 其他点数倍率
	BuyRate      int  `json:"buyRate"`      // 每买一份牌额外增加的倍数
	BankerCanBuy bool `json:"bankerCanBuy"` // 庄家是否可以买牌
}

// Pdk 是跑得快玩法的倍数配置。
type Pdk struct {
	BombMult   int `json:"bombMult"`   // 每个炸弹的倍数
	SpringMult int `json:"springMult"` // 春天（关门）倍数
}

// Sss 是十三水的水数与倍率配置。
type Sss struct {
	GunMult  int            `json:"gunMult"`  // 打枪（三道全胜）倍数
	Waters   map[string]int `json:"waters"`   // 各牌型水数
	Specials map[string]int `json:"specials"` // 特殊牌型水数
}

// Mj 是麻将的番数配置。
type Mj struct {
	MaxTai int            `json:"maxTai"` // 封顶台数
	Fans   map[string]int `json:"fans"`   // 各番项台数
}

// 玩法 code，与客户端 gameCode 一致。
const (
	CodeXiapai     = "xiapai"
	CodeBaozi      = "baozi"
	CodePaodekuai  = "paodekuai"
	CodeMahjong    = "mahjong"
	CodeShisanshui = "shisanshui"
)

// Codes 是房间列表里的玩法顺序，也是房号分组顺序。
var Codes = []string{CodeXiapai, CodeBaozi, CodePaodekuai, CodeMahjong, CodeShisanshui}

// Defaults 返回出厂默认参数，数值与原先硬编码在代码里的规则一致。
func Defaults() Config {
	return Config{Games: map[string]*Game{
		CodeXiapai: {
			Code: CodeXiapai, Name: "吓牌", MaxPlayer: 4, StartNum: 2, CardNum: 5,
			Difen: 1, BaNum: 8, MinBet: 1, MaxBet: 5,
		},
		CodeBaozi: {
			Code: CodeBaozi, Name: "豹子", MaxPlayer: 12, StartNum: 6, CardNum: 2,
			Difen: 1, BaNum: 8, MinBet: 1, MaxBet: 5,
			Baozi: &Baozi{LeopardMult: 3, NineMult: 2, NormalMult: 1, BuyRate: 1, BankerCanBuy: false},
		},
		CodePaodekuai: {
			Code: CodePaodekuai, Name: "跑得快", MaxPlayer: 3, StartNum: 3, CardNum: 16,
			Difen: 5, BaNum: 8, MinBet: 1, MaxBet: 5,
			Pdk: &Pdk{BombMult: 2, SpringMult: 2},
		},
		CodeMahjong: {
			Code: CodeMahjong, Name: "麻将", MaxPlayer: 4, StartNum: 4, CardNum: 13,
			Difen: 1, BaNum: 8, MinBet: 1, MaxBet: 5,
			Mj: &Mj{MaxTai: 10, Fans: map[string]int{
				"hua_tai": 1, "peng_peng": 2, "ping_hu": 1, "bai_liu": 6,
				"qing_yise_youzi_youhua": 6, "qing_yise_youzi_wuhua": 12,
				"qing_yise_youhua_wuzi": 13, "qing_yise_wuzi_wuhua": 24,
				"men_qing": 1, "da_san_yuan": 8, "da_si_xi": 16,
				"honor_zhong": 2, "honor_fa": 2, "honor_bai": 2,
				"honor_dong": 1, "honor_nan": 1, "honor_xi": 1, "honor_bei": 1,
				"gang_kai": 2, "hai_di": 2, "qiang_gang": 2, "zi_mo": 1,
				"lian_zhuang": 1, "tian_hu": 8, "di_hu": 8,
				"zhuang_multiplier": 2, "ming_gang_score": 1, "an_gang_score": 2,
			}},
		},
		CodeShisanshui: {
			Code: CodeShisanshui, Name: "十三水", MaxPlayer: 4, StartNum: 4, CardNum: 13,
			Difen: 1, BaNum: 8, MinBet: 1, MaxBet: 5,
			Sss: &Sss{GunMult: 2, Waters: map[string]int{
				"head3": 3, "mid5k": 20, "tail5k": 10,
				"midSF": 10, "tailSF": 5, "midBomb": 8, "tailBomb": 4, "midHL": 3,
			}, Specials: map[string]int{
				"supremeDragon": 52, "dragon": 26, "royal": 24,
				"threeStraightFlush": 20, "threeBombs": 20,
				"allBig": 15, "allSmall": 12, "sameColor": 10,
				"fourTriples": 6, "fivePairsTriple": 5, "sixPairs": 3,
				"threeFlush": 3, "threeStraight": 3,
			}},
		},
	}}
}

// Normalize 用默认值补齐缺失字段，并把明显非法的值夹回合法区间。
func Normalize(cfg *Config) {
	defaults := Defaults()
	if cfg.Games == nil {
		cfg.Games = make(map[string]*Game, len(defaults.Games))
	}
	for code, def := range defaults.Games {
		game := cfg.Games[code]
		if game == nil {
			game = def
			cfg.Games[code] = game
		}
		keepGame(game, def)
	}
	for code := range cfg.Games {
		if _, ok := defaults.Games[code]; !ok {
			delete(cfg.Games, code)
		}
	}
}

func keepGame(game, def *Game) {
	game.Code = def.Code
	// 名称只做展示，一律用内置值覆盖，避免脏数据/乱码回写。
	game.Name = def.Name
	clamp(&game.MaxPlayer, def.MaxPlayer, 1, 16)
	clamp(&game.StartNum, def.StartNum, 1, game.MaxPlayer)
	clamp(&game.CardNum, def.CardNum, 1, 30)
	clamp(&game.Difen, def.Difen, 1, 1000)
	clamp(&game.BaNum, def.BaNum, 1, 99)
	clamp(&game.MinBet, def.MinBet, 1, 1000)
	clamp(&game.MaxBet, def.MaxBet, game.MinBet, 10000)
	if game.JoinScore < 0 {
		game.JoinScore = 0
	}

	switch game.Code {
	case CodeBaozi:
		if game.Baozi == nil {
			game.Baozi = def.Baozi
		}
		clamp(&game.Baozi.LeopardMult, def.Baozi.LeopardMult, 1, 100)
		clamp(&game.Baozi.NineMult, def.Baozi.NineMult, 1, 100)
		clamp(&game.Baozi.NormalMult, def.Baozi.NormalMult, 1, 100)
		clamp(&game.Baozi.BuyRate, def.Baozi.BuyRate, 0, 100)
	case CodePaodekuai:
		if game.Pdk == nil {
			game.Pdk = def.Pdk
		}
		clamp(&game.Pdk.BombMult, def.Pdk.BombMult, 1, 100)
		clamp(&game.Pdk.SpringMult, def.Pdk.SpringMult, 1, 100)
	case CodeMahjong:
		if game.Mj == nil {
			game.Mj = def.Mj
		}
		clamp(&game.Mj.MaxTai, def.Mj.MaxTai, 1, 100)
		if game.Mj.Fans == nil {
			game.Mj.Fans = map[string]int{}
		}
		for key, value := range def.Mj.Fans {
			if _, ok := game.Mj.Fans[key]; !ok {
				game.Mj.Fans[key] = value
			}
			if game.Mj.Fans[key] < 0 {
				game.Mj.Fans[key] = 0
			}
		}
		pruneKeys(game.Mj.Fans, def.Mj.Fans)
	case CodeShisanshui:
		if game.Sss == nil {
			game.Sss = def.Sss
		}
		clamp(&game.Sss.GunMult, def.Sss.GunMult, 1, 100)
		if game.Sss.Waters == nil {
			game.Sss.Waters = map[string]int{}
		}
		for key, value := range def.Sss.Waters {
			if _, ok := game.Sss.Waters[key]; !ok {
				game.Sss.Waters[key] = value
			}
			if game.Sss.Waters[key] < 0 {
				game.Sss.Waters[key] = 0
			}
		}
		pruneKeys(game.Sss.Waters, def.Sss.Waters)
		if game.Sss.Specials == nil {
			game.Sss.Specials = map[string]int{}
		}
		for key, value := range def.Sss.Specials {
			if _, ok := game.Sss.Specials[key]; !ok {
				game.Sss.Specials[key] = value
			}
			if game.Sss.Specials[key] < 0 {
				game.Sss.Specials[key] = 0
			}
		}
		pruneKeys(game.Sss.Specials, def.Sss.Specials)
	}
}

// pruneKeys 删掉默认表里不存在的键（历史遗留的旧番项/水数），
// 保证后台展示的每一项都是实现真正会读取的参数。
func pruneKeys(target, defaults map[string]int) {
	for key := range target {
		if _, ok := defaults[key]; !ok {
			delete(target, key)
		}
	}
}

func clamp(value *int, fallback, min, max int) {
	if *value == 0 {
		*value = fallback
	}
	if *value < min {
		*value = min
	}
	if max > min && *value > max {
		*value = max
	}
}

// GameOf 返回指定玩法的参数（已归一化），不存在时返回默认值。
func (c Config) GameOf(code string) Game {
	Normalize(&c)
	return *c.Games[code]
}
