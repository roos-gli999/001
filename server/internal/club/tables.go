package club

import (
	"encoding/json"
	"errors"
	"sort"
	"strconv"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/rules"
	"xixiangfeng.local/server/internal/store"
)

var (
	// ErrNotClubManager 表示当前玩家不是俱乐部创建人/群主，不能管理牌桌。
	ErrNotClubManager = errors.New("only club owner can manage tables")
	ErrTableNotFound  = errors.New("club table not found")
	ErrTableSlotsFull = errors.New("club table slots full")
	ErrBadGameCode    = errors.New("unknown game code")
)

// clubTableExtraRoomBase 是"添加牌桌"追加牌桌的房号偏移；
// 房号规则与 Rooms() 保持一致：100000 + (clubID%10000)*100 + base + seq。
const clubTableExtraRoomBase = 100

// TableInput 是 1155x(保存牌桌参数) 的入参，字段与客户端建桌面板一致。
type TableInput struct {
	ClubID     int64
	RoomSoleID string
	GameCode   string
	Rate       float64
	Rule       map[string]any
}

// canManage 判断玩家是否有牌桌管理权限：俱乐部创建人，或群主(position>=2)。
func (s *Service) canManage(club model.Club, userID int64) bool {
	if userID <= 0 {
		return false
	}
	if club.OwnerID == userID {
		return true
	}
	member, ok := club.Members[idKey(userID)]
	return ok && member.Status == 1 && member.Position >= 2
}

func gameIndexOf(code string) int {
	for index, game := range clubRoomGames {
		if game.code == code {
			return index
		}
	}
	return -1
}

func standardSoleID(clubID int64, gameCode string, index int) string {
	return strconv.FormatInt(clubID, 10) + "-" + gameCode + "-" + strconv.Itoa(index)
}

func standardRoomID(clubID int64, gameIndex, index int) string {
	return strconv.FormatInt(100000+(clubID%10000)*100+int64(gameIndex*clubRoomsPerGame+index), 10)
}

// slotOfRoomID 把标准牌桌房号反解成玩法分组与桌号。
func slotOfRoomID(clubID int64, roomID string) (int, int, bool) {
	value, err := strconv.ParseInt(roomID, 10, 64)
	if err != nil {
		return 0, 0, false
	}
	offset := int(value - (100000 + (clubID%10000)*100))
	if offset < 1 || offset > len(clubRoomGames)*clubRoomsPerGame {
		return 0, 0, false
	}
	return (offset - 1) / clubRoomsPerGame, (offset-1)%clubRoomsPerGame + 1, true
}

// defaultRuleOf 返回某种玩法在牌桌上的默认参数（已用管理后台的规则覆盖）。
func defaultRuleOf(cfg rules.Config, code string) map[string]any {
	for _, item := range roomGamesFrom(cfg) {
		if item.code == code {
			rule := make(map[string]any, len(item.rule)+2)
			for key, value := range item.rule {
				rule[key] = value
			}
			rule["rate"] = 0.0
			rule["gameCode"] = code
			return rule
		}
	}
	return map[string]any{"rate": 0.0, "gameCode": code}
}

// mergeRule 把客户端提交的参数合并进默认参数，并同步抽水比例到 rate/commissionRate 两个键
// （不同玩法的建桌面板读的键不完全一样，两个都写保证回显一致）。
func mergeRule(base, patch map[string]any, rate float64) map[string]any {
	rule := make(map[string]any, len(base)+len(patch)+2)
	for key, value := range base {
		rule[key] = value
	}
	for key, value := range patch {
		switch key {
		case "clubId", "roomSoleId", "gameCode", "id", "rate", "commissionRate", "waterRate":
			continue
		}
		rule[key] = value
	}
	if rate < 0 {
		rate = 0
	}
	if rate > 0.5 {
		rate = 0.5
	}
	// 各玩法建桌面板读的抽水字段名不同(xiapai/mahjong 用 rate, 跑得快 commissionRate,
	// 十三水 waterRate), 三个都写, 保证回显一致。
	rule["rate"] = rate
	rule["commissionRate"] = rate
	rule["waterRate"] = rate
	return rule
}

// SaveTable 新增/修改一张牌桌的参数与抽水（1155x）。
func (s *Service) SaveTable(userID int64, in TableInput) (map[string]any, error) {
	if in.ClubID <= 0 || in.RoomSoleID == "" {
		return nil, ErrInvalidInput
	}
	var result map[string]any
	err := s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(in.ClubID)]
		if !ok {
			return ErrClubNotFound
		}
		if !s.canManage(club, userID) {
			return ErrNotClubManager
		}
		if club.Tables == nil {
			club.Tables = make(map[string]model.ClubTable)
		}
		table, exists := club.Tables[in.RoomSoleID]
		if !exists {
			table = model.ClubTable{RoomSoleID: in.RoomSoleID, Enabled: true}
		}
		code := in.GameCode
		if code == "" {
			code = table.GameCode
		}
		if gameIndexOf(code) < 0 {
			return ErrBadGameCode
		}
		if table.RoomID == "" {
			table.RoomID = s.roomIDForSoleID(club, table.RoomSoleID)
		}
		table.GameCode = code
		table.Enabled = true
		table.MaxPlayer = maxPlayerFrom(state.Rules, code)
		table.Rule = mergeRule(defaultRuleOf(state.Rules, code), in.Rule, in.Rate)
		if rate, ok := table.Rule["rate"].(float64); ok {
			table.Rate = rate
		}
		table.UpdatedBy = userID
		table.UpdatedAt = s.now().UTC()
		club.Tables[table.RoomSoleID] = table
		state.Clubs[idKey(club.ID)] = club
		result = tablePayload(table)
		return nil
	})
	return result, err
}

// SwitchTableGame 切换一张牌桌的玩法类别（1152），保留房号与桌位。
func (s *Service) SwitchTableGame(userID, clubID int64, roomSoleID, gameCode string) (map[string]any, error) {
	if clubID <= 0 || roomSoleID == "" || gameIndexOf(gameCode) < 0 {
		return nil, ErrInvalidInput
	}
	var result map[string]any
	err := s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if !s.canManage(club, userID) {
			return ErrNotClubManager
		}
		if club.Tables == nil {
			club.Tables = make(map[string]model.ClubTable)
		}
		table, exists := club.Tables[roomSoleID]
		if !exists {
			table = model.ClubTable{RoomSoleID: roomSoleID, Enabled: true}
		}
		if table.RoomID == "" {
			table.RoomID = s.roomIDForSoleID(club, roomSoleID)
		}
		table.GameCode = gameCode
		table.Enabled = true
		table.MaxPlayer = maxPlayerFrom(state.Rules, gameCode)
		table.Rule = mergeRule(defaultRuleOf(state.Rules, gameCode), nil, table.Rate)
		table.UpdatedBy = userID
		table.UpdatedAt = s.now().UTC()
		club.Tables[roomSoleID] = table
		state.Clubs[idKey(clubID)] = club
		result = tablePayload(table)
		return nil
	})
	return result, err
}

// AddTable 在指定玩法下追加一张新牌桌（房号使用追加区间，不影响默认 15 桌的房号规则）。
func (s *Service) AddTable(userID, clubID int64, gameCode string) (map[string]any, error) {
	if clubID <= 0 || gameIndexOf(gameCode) < 0 {
		return nil, ErrInvalidInput
	}
	var result map[string]any
	err := s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if !s.canManage(club, userID) {
			return ErrNotClubManager
		}
		if club.Tables == nil {
			club.Tables = make(map[string]model.ClubTable)
		}
		used := 0
		for _, table := range club.Tables {
			if table.Enabled && table.GameCode == gameCode {
				used++
			}
		}
		if used >= clubRoomsPerGame*2 {
			return ErrTableSlotsFull
		}
		club.ExtraSeq++
		seq := club.ExtraSeq
		soleID := "x" + strconv.Itoa(seq)
		table := model.ClubTable{
			RoomSoleID: soleID,
			RoomID:     strconv.FormatInt(100000+(clubID%10000)*100+clubTableExtraRoomBase+int64(seq), 10),
			GameCode:   gameCode,
			Enabled:    true,
			MaxPlayer:  maxPlayerFrom(state.Rules, gameCode),
			Rule:       mergeRule(defaultRuleOf(state.Rules, gameCode), nil, 0),
			UpdatedBy:  userID,
			UpdatedAt:  s.now().UTC(),
		}
		club.Tables[soleID] = table
		state.Clubs[idKey(clubID)] = club
		result = tablePayload(table)
		return nil
	})
	return result, err
}

// DeleteTable 删除一张牌桌（默认 15 桌删除后不再出现在牌桌列表里）。
func (s *Service) DeleteTable(userID, clubID int64, roomSoleID string) error {
	if clubID <= 0 || roomSoleID == "" {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if !s.canManage(club, userID) {
			return ErrNotClubManager
		}
		table, exists := club.Tables[roomSoleID]
		if !exists {
			return ErrTableNotFound
		}
		table.Enabled = false
		table.UpdatedBy = userID
		table.UpdatedAt = s.now().UTC()
		club.Tables[roomSoleID] = table
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// AddRake 把一局抽水记到俱乐部账上。
func (s *Service) AddRake(clubID int64, amount int) {
	if clubID <= 0 || amount <= 0 {
		return
	}
	_ = s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return nil
		}
		club.RakeTotal += int64(amount)
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// TableOfRoom 返回某个房号对应的牌桌配置（牌局层进房时用来覆盖默认参数与抽水比例）。
func (s *Service) TableOfRoom(clubID int64, roomID string) (model.ClubTable, bool) {
	var table model.ClubTable
	found := false
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return
		}
		for _, candidate := range club.Tables {
			if !candidate.Enabled {
				continue
			}
			// 房号可能是在列表接口里按「玩法前缀 + 标准房号」补出来的，这里用同一规则比较。
			id := candidate.RoomID
			if id == "" {
				id = gameRoomPrefix[candidate.GameCode] + s.roomIDForSoleID(club, candidate.RoomSoleID)
			}
			if id == roomID {
				table = candidate
				found = true
				return
			}
		}
		gameIndex, index, ok := slotOfRoomID(clubID, roomID)
		if !ok {
			return
		}
		if candidate, ok := club.Tables[standardSoleID(clubID, clubRoomGames[gameIndex].code, index)]; ok && candidate.Enabled {
			table = candidate
			found = true
		}
	})
	return table, found
}

// gameRoomPrefix 与 game 服务下发的 room_id_prefix 保持一致：客户端用房号前缀识别玩法。
var gameRoomPrefix = map[string]string{
	"xiapai":     "1",
	"baozi":      "28",
	"mahjong":    "29",
	"shisanshui": "31",
	"paodekuai":  "32",
}

// roomIDForSoleID 计算一张牌桌的房号：标准桌按玩法分组算，追加桌沿用已有 RoomID。
func (s *Service) roomIDForSoleID(club model.Club, soleID string) string {
	for gameIndex, game := range clubRoomGames {
		for index := 1; index <= clubRoomsPerGame; index++ {
			if standardSoleID(club.ID, game.code, index) == soleID {
				return standardRoomID(club.ID, gameIndex, index)
			}
		}
	}
	return soleID
}

func maxPlayerFrom(cfg rules.Config, gameCode string) int {
	return cfg.GameOf(gameCode).MaxPlayer
}

// tablePayload 是返回给客户端的牌桌配置。
func tablePayload(table model.ClubTable) map[string]any {
	ruleInfo, _ := json.Marshal(table.Rule)
	return map[string]any{
		"code": 0, "roomSoleId": table.RoomSoleID, "roomId": table.RoomID,
		"gameCode": table.GameCode, "rate": table.Rate, "ruleInfo": string(ruleInfo),
		"maxPlayer": table.MaxPlayer, "enabled": table.Enabled,
	}
}

// tablesOf 返回俱乐部里已配置过的牌桌，按房号排序。
func tablesOf(club model.Club) []model.ClubTable {
	tables := make([]model.ClubTable, 0, len(club.Tables))
	for _, table := range club.Tables {
		tables = append(tables, table)
	}
	sort.Slice(tables, func(i, j int) bool { return tables[i].RoomID < tables[j].RoomID })
	return tables
}
