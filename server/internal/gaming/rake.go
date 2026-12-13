package gaming

import "math"

// TableSpec 是俱乐部牌桌的自定义配置，由 club 包按房间号解析后交给牌局层。
// Rule 里的键与俱乐部牌桌卡片/建桌面板的 ruleInfo 一致（difen/baNum/cardNum/playerNum/baseScore/maxRound 等）。
type TableSpec struct {
	GameCode  string
	MaxPlayer int
	Rule      map[string]any
	Rate      float64
}

// SetTableSpecResolver 注入"房间号 -> 俱乐部牌桌配置"的解析函数（服务端启动时接线）。
func (s *Service) SetTableSpecResolver(fn func(clubID int64, roomID string) (TableSpec, bool)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.tableSpec = fn
}

// SetRakeSink 注入抽水入账函数（服务端启动时接线）。
func (s *Service) SetRakeSink(fn func(clubID int64, amount int)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.rakeSink = fn
}

// applyTableSpec 用俱乐部创建人配置的牌桌参数覆盖房间规格，并记录抽水比例。
func (s *Service) applyTableSpec(r *Room) {
	if r.ClubID == 0 || s.tableSpec == nil {
		return
	}
	spec, ok := s.tableSpec(r.ClubID, r.ID)
	if !ok {
		return
	}
	// 配置存在时每次都覆盖，0 表示关闭抽水；不能只处理 >0，否则从 10% 改成 0 后仍会继续抽。
	r.RakeRate = 0
	if spec.Rate > 0 && spec.Rate <= 1 {
		r.RakeRate = spec.Rate
	}
	rule := r.Rule
	if maxPlayer := intOf(spec.Rule, "playerNum"); maxPlayer > 0 {
		rule.maxPlayer = maxPlayer
		rule.startNum = maxPlayer
	}
	if spec.MaxPlayer > 0 {
		rule.maxPlayer = spec.MaxPlayer
	}
	if v := intOf(spec.Rule, "difen"); v > 0 {
		rule.difen = v
	}
	if v := intOf(spec.Rule, "baseScore"); v > 0 {
		rule.difen = v
	}
	if v := intOf(spec.Rule, "baNum"); v > 0 {
		rule.baNum = v
	}
	if v := intOf(spec.Rule, "maxRound"); v > 0 {
		rule.baNum = v
	}
	if v := intOf(spec.Rule, "cardNum"); v > 0 {
		rule.cardNum = v
	}
	r.Rule = rule
}

// takeRake 从一名玩家本局的赢分里按牌桌抽水比例抽成，返回扣水后的赢分。
// 只对赢家（delta > 0）抽水，抽水额直接记进俱乐部账目。
func (s *Service) takeRake(r *Room, userID int64, delta int) int {
	if r.RakeRate <= 0 || delta <= 0 {
		return delta
	}
	cut := int(math.Round(float64(delta) * r.RakeRate))
	if cut <= 0 {
		return delta
	}
	if cut > delta {
		cut = delta
	}
	if s.rakeSink != nil && r.ClubID != 0 {
		s.rakeSink(r.ClubID, cut)
	}
	return delta - cut
}

// intOf 从 ruleInfo 里取整数参数（JSON 数字解析后是 float64）。
func intOf(rule map[string]any, key string) int {
	if rule == nil {
		return 0
	}
	switch value := rule[key].(type) {
	case float64:
		return int(value)
	case int:
		return value
	case int64:
		return int(value)
	}
	return 0
}
