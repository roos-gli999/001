package club

import (
	"encoding/json"
	"errors"
	"sort"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/rules"
	"xixiangfeng.local/server/internal/store"
)

var (
	ErrInvalidInput       = errors.New("invalid club input")
	ErrClubNotFound       = errors.New("club not found")
	ErrAlreadyMember      = errors.New("already a club member")
	ErrApplicationPending = errors.New("club application already pending")
	ErrNotMember          = errors.New("not a club member")
)

type Info struct {
	OwnerID         int64  `json:"owner_id"`
	DefaultGameCode bool   `json:"defaultGameCode"`
	ClubPost        int    `json:"clubPost"`
	ClubID          int64  `json:"clubId"`
	GameCode        string `json:"gameCode"`
	MergeFlag       int    `json:"mergeFlag"`
}

type Service struct {
	store *store.Store
	now   func() time.Time
}

func NewService(data *store.Store) *Service {
	return &Service{store: data, now: time.Now}
}

func (s *Service) Create(userID int64, name string) (int64, error) {
	name = strings.TrimSpace(name)
	if utf8.RuneCountInString(name) < 1 || utf8.RuneCountInString(name) > 32 || strings.IndexFunc(name, unicode.IsControl) != -1 {
		return 0, ErrInvalidInput
	}
	var clubID int64
	err := s.store.Update(func(state *store.State) error {
		if _, ok := state.Users[idKey(userID)]; !ok {
			return ErrInvalidInput
		}
		state.NextClubID++
		clubID = state.NextClubID
		state.Clubs[idKey(clubID)] = model.Club{
			ID:      clubID,
			Name:    name,
			OwnerID: userID,
			Members: map[string]model.ClubMember{
				idKey(userID): {UserID: userID, Position: 2, Status: 1, CreatedAt: s.now().UTC()},
			},
			Tables:    make(map[string]model.ClubTable),
			CreatedAt: s.now().UTC(),
		}
		return nil
	})
	return clubID, err
}

func (s *Service) Apply(userID, clubID int64) error {
	if userID <= 0 || clubID <= 0 {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if _, ok := state.Users[idKey(userID)]; !ok {
			return ErrInvalidInput
		}
		key := idKey(userID)
		member, exists := club.Members[key]
		if exists {
			switch member.Status {
			case 0:
				return ErrApplicationPending
			case 1:
				return ErrAlreadyMember
			}
		}
		member.UserID = userID
		member.Position = 0
		member.Status = 0
		member.CreatedAt = s.now().UTC()
		club.Members[key] = member
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

func (s *Service) List(userID int64) []model.ClubListItem {
	items := make([]model.ClubListItem, 0)
	s.store.View(func(state *store.State) {
		for _, club := range state.Clubs {
			member, ok := club.Members[idKey(userID)]
			if !ok || member.Status != 1 {
				continue
			}
			owner := state.Users[idKey(club.OwnerID)]
			playerNum := 0
			for _, candidate := range club.Members {
				if candidate.Status == 1 {
					playerNum++
				}
			}
			items = append(items, model.ClubListItem{
				ID:        club.ID,
				ClubName:  club.Name,
				ClubIcon:  club.Icon,
				PlayerNum: playerNum,
				RoomSize:  len(clubRoomGames) * clubRoomsPerGame,
				OwnerID:   club.OwnerID,
				OwnerName: owner.NickName,
				OwnerHead: owner.Head,
				MergeFlag: 0,
			})
		}
	})
	sort.Slice(items, func(i, j int) bool { return items[i].ID < items[j].ID })
	return items
}

func (s *Service) Info(userID, clubID int64) (Info, error) {
	if clubID <= 0 {
		return Info{}, ErrInvalidInput
	}
	var result Info
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		member, ok := club.Members[idKey(userID)]
		if !ok || member.Status != 1 {
			resultErr = ErrNotMember
			return
		}
		result = Info{
			OwnerID:         club.OwnerID,
			DefaultGameCode: true,
			ClubPost:        member.Position,
			ClubID:          club.ID,
			GameCode:        "xiapai",
			MergeFlag:       0,
		}
	})
	return result, resultErr
}

func (s *Service) Details(userID, clubID int64, pageNo int) (map[string]any, error) {
	if pageNo < 0 {
		pageNo = 0
	}
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		current, ok := club.Members[idKey(userID)]
		if !ok || current.Status != 1 {
			resultErr = ErrNotMember
			return
		}
		members := make([]model.ClubMember, 0, len(club.Members))
		for _, member := range club.Members {
			if member.Status == 1 {
				members = append(members, member)
			}
		}
		sort.Slice(members, func(i, j int) bool { return members[i].UserID < members[j].UserID })
		const pageSize = 20
		start := pageNo * pageSize
		if start > len(members) {
			start = len(members)
		}
		end := start + pageSize
		if end > len(members) {
			end = len(members)
		}
		items := make([]map[string]any, 0, end-start)
		for _, member := range members[start:end] {
			account := state.Users[idKey(member.UserID)]
			items = append(items, map[string]any{
				"id": member.UserID, "head": account.Head, "nickName": account.NickName,
				"cmid": member.UserID, "position": member.Position, "gold": account.Gold,
			})
		}
		owner := state.Users[idKey(club.OwnerID)]
		result = map[string]any{
			"size": len(members), "clubName": club.Name, "clubId": club.ID,
			"ownerName": owner.NickName, "ownerNickName": owner.NickName,
			"clubInfo": club.Notice, "ownerId": club.OwnerID,
			"pageSize": pageSize, "pageNo": pageNo, "totalPage": (len(members) - 1) / pageSize,
			"mergeFlag": 0, "clubPost": current.Position, "items": items, "defaultGameCode": true,
		}
	})
	return result, resultErr
}

func (s *Service) Balance(userID, clubID, toUserID int64) (map[string]any, error) {
	if toUserID == 0 {
		toUserID = userID
	}
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		current, ok := club.Members[idKey(userID)]
		if !ok || current.Status != 1 {
			resultErr = ErrNotMember
			return
		}
		targetMember, ok := club.Members[idKey(toUserID)]
		if !ok || targetMember.Status != 1 {
			resultErr = ErrNotMember
			return
		}
		account := state.Users[idKey(toUserID)]
		result = map[string]any{
			"gold": account.Gold, "diamond": account.Diamond,
			"totalFund": 0, "totalExtract": 0, "fund": 0, "toUserId": toUserID,
		}
	})
	return result, resultErr
}

func (s *Service) Events(userID, clubID int64) ([]map[string]string, error) {
	if _, err := s.Info(userID, clubID); err != nil {
		return nil, err
	}
	events := make([]map[string]string, 0)
	s.store.View(func(state *store.State) {
		club := state.Clubs[idKey(clubID)]
		if club.Members[idKey(userID)].Position < 1 {
			return
		}
		for _, member := range club.Members {
			if member.Status == 0 {
				events = append(events, map[string]string{"event": "CLUB_MANGE_MESSAGE"})
				return
			}
		}
	})
	return events, nil
}

// clubRoomGame 描述一种玩法在俱乐部里默认生成的牌桌规格。
// ruleInfo 字段必须与客户端 ClubRoomPanel 各 gameCode 分支读取的键严格一致，
// 否则牌桌卡片上的"局数/底分/进场"会显示为空。
type clubRoomGame struct {
	code      string
	maxPlayer int
	rule      map[string]any
}

var clubRoomGames = []clubRoomGame{
	{code: "xiapai", maxPlayer: 4, rule: map[string]any{"baNum": 8, "difen": 1, "joinGameScore": 0, "sxe": true}},
	{code: "baozi", maxPlayer: 12, rule: map[string]any{"baseScore": 1, "joinScore": 0, "maxRound": 8}},
	{code: "paodekuai", maxPlayer: 3, rule: map[string]any{"baNum": 8, "gameScore": 0, "defineScore": "", "difen": 5, "cardNum": 16, "playerNum": 3}},
	{code: "mahjong", maxPlayer: 4, rule: map[string]any{"mapai": 0, "tanpai": false, "baNum": 8, "chahua": 0, "difen": 1, "zhangfen": 1, "limitEnter": 0}},
	{code: "shisanshui", maxPlayer: 4, rule: map[string]any{"baNum": 8, "sitDownScore": 0, "baseScore": 1}},
}

const clubRoomsPerGame = 15

// roomGames 用管理后台保存的玩法参数覆盖牌桌卡片上的局数/底分/人数等展示值。
func (s *Service) roomGames() []clubRoomGame {
	cfg := rules.Defaults()
	s.store.View(func(state *store.State) { cfg = state.Rules })
	return roomGamesFrom(cfg)
}

// roomGamesFrom 是 roomGames 的无锁版本，供已在 store.Update 内部时调用（避免嵌套加锁）。
func roomGamesFrom(cfg rules.Config) []clubRoomGame {
	games := make([]clubRoomGame, 0, len(clubRoomGames))
	for _, item := range clubRoomGames {
		game := cfg.GameOf(item.code)
		rule := make(map[string]any, len(item.rule))
		for key, value := range item.rule {
			rule[key] = value
		}
		switch item.code {
		case rules.CodeXiapai:
			rule["baNum"], rule["difen"] = game.BaNum, game.Difen
		case rules.CodeBaozi:
			rule["maxRound"], rule["baseScore"], rule["joinScore"] = game.BaNum, game.Difen, game.JoinScore
		case rules.CodePaodekuai:
			rule["baNum"], rule["difen"] = game.BaNum, game.Difen
			rule["cardNum"], rule["playerNum"] = game.CardNum, game.StartNum
		case rules.CodeMahjong:
			rule["baNum"], rule["difen"] = game.BaNum, game.Difen
		case rules.CodeShisanshui:
			rule["baNum"], rule["baseScore"] = game.BaNum, game.Difen
		}
		games = append(games, clubRoomGame{code: item.code, maxPlayer: game.MaxPlayer, rule: rule})
	}
	return games
}

func (s *Service) Rooms(userID, clubID int64) (string, error) {
	if _, err := s.Info(userID, clubID); err != nil {
		return "", err
	}
	gameList := s.roomGames()
	byCode := make(map[string]clubRoomGame, len(gameList))
	for _, game := range gameList {
		byCode[game.code] = game
	}
	var tables map[string]model.ClubTable
	s.store.View(func(state *store.State) {
		if club, ok := state.Clubs[idKey(clubID)]; ok {
			tables = club.Tables
		}
	})
	rooms := make([]map[string]any, 0, len(gameList)*clubRoomsPerGame)
	for gameIndex, game := range gameList {
		for index := 1; index <= clubRoomsPerGame; index++ {
			soleID := standardSoleID(clubID, game.code, index)
			code, maxPlayer, rule := game.code, game.maxPlayer, game.rule
			rate := 0.0
			if table, ok := tables[soleID]; ok {
				if !table.Enabled {
					continue
				}
				if target, ok := byCode[table.GameCode]; ok {
					code, maxPlayer = target.code, target.maxPlayer
					rule = target.rule
				}
				rule = tableRuleWithDefaults(rule, table.Rule)
				rate = table.Rate
			} else {
				rule = tableRuleWithDefaults(rule, nil)
			}
			rooms = append(rooms, clubRoomEntry(clubID, standardRoomID(clubID, gameIndex, index), soleID, code, maxPlayer, rule, rate))
		}
	}
	// 追加牌桌（"添加牌桌"）不在默认 15 桌分组里，按 roomId 追加到列表末尾。
	extra := tablesOf(model.Club{Tables: tables})
	for _, table := range extra {
		if !table.Enabled || table.RoomID == "" {
			continue
		}
		if _, _, ok := slotOfRoomID(clubID, table.RoomID); ok {
			continue
		}
		game, ok := byCode[table.GameCode]
		if !ok {
			continue
		}
		rule := tableRuleWithDefaults(game.rule, table.Rule)
		rooms = append(rooms, clubRoomEntry(clubID, table.RoomID, table.RoomSoleID, game.code, game.maxPlayer, rule, table.Rate))
	}
	contents, err := json.Marshal(rooms)
	return string(contents), err
}

// tableRuleWithDefaults 把牌桌自己的参数叠加到玩法默认参数上，保证卡片/建桌面板字段齐全。
func tableRuleWithDefaults(base, override map[string]any) map[string]any {
	rule := make(map[string]any, len(base)+len(override)+2)
	for key, value := range base {
		rule[key] = value
	}
	for key, value := range override {
		rule[key] = value
	}
	if _, ok := rule["rate"]; !ok {
		rule["rate"] = 0.0
	}
	return rule
}

func clubRoomEntry(clubID int64, roomID, soleID, code string, maxPlayer int, rule map[string]any, rate float64) map[string]any {
	ruleInfo, _ := json.Marshal(rule)
	return map[string]any{
		"roomId": roomID, "roomSoleId": soleID,
		"gameCode": code, "maxPlayer": maxPlayer, "currentPlayers": 0,
		"currentBaNo": 0, "createUserName": "", "token": "", "level": 1,
		"playerList": make([]map[string]any, 0), "ruleInfo": string(ruleInfo), "rate": rate,
	}
}

func idKey(id int64) string {
	return strconv.FormatInt(id, 10)
}
