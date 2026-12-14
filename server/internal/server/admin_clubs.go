package server

import (
	"errors"
	"net/http"
	"sort"
	"strconv"
	"strings"
	"time"
	"unicode"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/store"
)

var (
	errAdminNotFound = errors.New("admin: not found")
	errAdminInvalid  = errors.New("admin: invalid")
)

func userKey(id int64) string     { return strconv.FormatInt(id, 10) }
func clubKey(id int64) string     { return strconv.FormatInt(id, 10) }
func isControlRune(r rune) bool   { return unicode.IsControl(r) }

// writeAdminWriteError 把 store.Update 内部返回的哨兵错误翻译成 HTTP 响应。
func writeAdminWriteError(w http.ResponseWriter, err error, fallback string) {
	switch {
	case errors.Is(err, errAdminNotFound):
		writeError(w, http.StatusNotFound, "数据不存在")
	case errors.Is(err, errAdminInvalid):
		writeError(w, http.StatusBadRequest, "操作不被允许")
	default:
		writeError(w, http.StatusInternalServerError, fallback)
	}
}

// 俱乐部/用户/战绩/系统配置的后台接口。
// 鉴权统一走 X-Admin-Token（见 admin.go 的 adminAuthorized）。

type adminClubRow struct {
	ID          int64     `json:"id"`
	Name        string    `json:"name"`
	Icon        string    `json:"icon"`
	Notice      string    `json:"notice"`
	OwnerID     int64     `json:"ownerId"`
	OwnerName   string    `json:"ownerName"`
	OwnerHead   string    `json:"ownerHead"`
	MemberCount int       `json:"memberCount"`
	TableCount  int       `json:"tableCount"`
	RakeTotal   int64     `json:"rakeTotal"`
	CreatedAt   time.Time `json:"createdAt"`
}

type adminMemberRow struct {
	UserID    int64     `json:"userId"`
	Username  string    `json:"username"`
	NickName  string    `json:"nickName"`
	Head      string    `json:"head"`
	Position  int       `json:"position"`
	Status    int       `json:"status"`
	RoomCard  int64     `json:"roomCard"`
	Diamond   int64     `json:"diamond"`
	Gold      int64     `json:"gold"`
	CreatedAt time.Time `json:"createdAt"`
}

type adminUserRow struct {
	ID        int64     `json:"id"`
	Username  string    `json:"username"`
	NickName  string    `json:"nickName"`
	Head      string    `json:"head"`
	WeChatID  string    `json:"wechatId"`
	RoomCard  int64     `json:"roomCard"`
	Diamond   int64     `json:"diamond"`
	Gold      int64     `json:"gold"`
	Clubs     []int64   `json:"clubs"`
	CreatedAt time.Time `json:"createdAt"`
}

// handleAdminClubs 俱乐部列表/新建/修改/删除。
func (s *Server) handleAdminClubs(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	if s.data == nil {
		writeError(w, http.StatusInternalServerError, "数据存储不可用")
		return
	}
	switch r.Method {
	case http.MethodGet:
		s.listAdminClubs(w, r)
	case http.MethodPost:
		s.createAdminClub(w, r)
	case http.MethodPut, http.MethodPatch:
		s.updateAdminClub(w, r)
	case http.MethodDelete:
		s.deleteAdminClub(w, r)
	default:
		w.Header().Set("Allow", "GET, POST, PUT, DELETE")
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
	}
}

func (s *Server) listAdminClubs(w http.ResponseWriter, r *http.Request) {
	keyword := strings.ToLower(strings.TrimSpace(r.URL.Query().Get("keyword")))
	rows := make([]adminClubRow, 0)
	s.data.View(func(state *store.State) {
		for _, club := range state.Clubs {
			owner := state.Users[userKey(club.OwnerID)]
			if !matchClubKeyword(club, owner, keyword) {
				continue
			}
			members, tables := 0, 0
			for _, member := range club.Members {
				if member.Status == 1 {
					members++
				}
			}
			for _, table := range club.Tables {
				if table.Enabled {
					tables++
				}
			}
			rows = append(rows, adminClubRow{
				ID: club.ID, Name: club.Name, Icon: club.Icon, Notice: club.Notice,
				OwnerID: club.OwnerID, OwnerName: owner.NickName, OwnerHead: owner.Head,
				MemberCount: members, TableCount: tables, RakeTotal: club.RakeTotal,
				CreatedAt: club.CreatedAt,
			})
		}
	})
	sort.Slice(rows, func(i, j int) bool { return rows[i].ID < rows[j].ID })
	writeJSON(w, http.StatusOK, map[string]any{"code": 0, "clubs": rows, "total": len(rows)})
}

func matchClubKeyword(club model.Club, owner model.User, keyword string) bool {
	if keyword == "" {
		return true
	}
	fields := []string{
		strings.ToLower(club.Name),
		strings.ToLower(owner.NickName),
		strings.ToLower(owner.Username),
		strconv.FormatInt(club.ID, 10),
		strconv.FormatInt(club.OwnerID, 10),
	}
	for _, field := range fields {
		if strings.Contains(field, keyword) {
			return true
		}
	}
	return false
}

func (s *Server) createAdminClub(w http.ResponseWriter, r *http.Request) {
	var input struct {
		Name    string `json:"name"`
		OwnerID int64  `json:"ownerId"`
	}
	if err := decodeJSON(w, r, &input); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	name := strings.TrimSpace(input.Name)
	if name == "" || len([]rune(name)) > 32 || strings.IndexFunc(name, isControlRune) != -1 {
		writeError(w, http.StatusBadRequest, "俱乐部名称需为 1~32 个字符")
		return
	}
	if input.OwnerID <= 0 {
		writeError(w, http.StatusBadRequest, "请指定会长用户ID")
		return
	}
	var created model.Club
	err := s.data.Update(func(state *store.State) error {
		owner, ok := state.Users[userKey(input.OwnerID)]
		if !ok {
			return errAdminNotFound
		}
		state.NextClubID++
		created = model.Club{
			ID:        state.NextClubID,
			Name:      name,
			OwnerID:   owner.ID,
			Members:   map[string]model.ClubMember{userKey(owner.ID): {UserID: owner.ID, Position: 2, Status: 1, CreatedAt: time.Now().UTC()}},
			Tables:    make(map[string]model.ClubTable),
			CreatedAt: time.Now().UTC(),
		}
		state.Clubs[clubKey(created.ID)] = created
		return nil
	})
	if err != nil {
		if err == errAdminNotFound {
			writeError(w, http.StatusNotFound, "会长用户不存在")
			return
		}
		writeError(w, http.StatusInternalServerError, "创建俱乐部失败")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0, "id": created.ID})
}

func (s *Server) updateAdminClub(w http.ResponseWriter, r *http.Request) {
	var input struct {
		ID      int64  `json:"id"`
		Name    string `json:"name"`
		OwnerID int64  `json:"ownerId"`
	}
	if err := decodeJSON(w, r, &input); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	if input.ID <= 0 {
		writeError(w, http.StatusBadRequest, "俱乐部ID不能为空")
		return
	}
	err := s.data.Update(func(state *store.State) error {
		club, ok := state.Clubs[clubKey(input.ID)]
		if !ok {
			return errAdminNotFound
		}
		if name := strings.TrimSpace(input.Name); name != "" {
			if len([]rune(name)) > 32 || strings.IndexFunc(name, isControlRune) != -1 {
				return errAdminInvalid
			}
			club.Name = name
		}
		if input.OwnerID > 0 && input.OwnerID != club.OwnerID {
			owner, ok := state.Users[userKey(input.OwnerID)]
			if !ok {
				return errAdminNotFound
			}
			if old, ok := club.Members[userKey(club.OwnerID)]; ok {
				old.Position = 0
				club.Members[userKey(club.OwnerID)] = old
			}
			club.Members[userKey(owner.ID)] = model.ClubMember{UserID: owner.ID, Position: 2, Status: 1, CreatedAt: time.Now().UTC()}
			club.OwnerID = owner.ID
		}
		state.Clubs[clubKey(club.ID)] = club
		return nil
	})
	if err != nil {
		writeAdminWriteError(w, err, "更新俱乐部失败")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}

func (s *Server) deleteAdminClub(w http.ResponseWriter, r *http.Request) {
	id, err := strconv.ParseInt(r.URL.Query().Get("id"), 10, 64)
	if err != nil || id <= 0 {
		writeError(w, http.StatusBadRequest, "俱乐部ID不正确")
		return
	}
	err = s.data.Update(func(state *store.State) error {
		if _, ok := state.Clubs[clubKey(id)]; !ok {
			return errAdminNotFound
		}
		delete(state.Clubs, clubKey(id))
		return nil
	})
	if err != nil {
		writeAdminWriteError(w, err, "删除俱乐部失败")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}

// handleAdminClubDetail 返回俱乐部基础信息 + 成员 + 牌桌。
func (s *Server) handleAdminClubDetail(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	if r.Method != http.MethodGet {
		w.Header().Set("Allow", http.MethodGet)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	id, err := strconv.ParseInt(r.URL.Query().Get("id"), 10, 64)
	if err != nil || id <= 0 {
		writeError(w, http.StatusBadRequest, "俱乐部ID不正确")
		return
	}
	var club model.Club
	var members []adminMemberRow
	var tables []model.ClubTable
	found := false
	s.data.View(func(state *store.State) {
		candidate, ok := state.Clubs[clubKey(id)]
		if !ok {
			return
		}
		club, found = candidate, true
		members = make([]adminMemberRow, 0, len(club.Members))
		for _, member := range club.Members {
			account := state.Users[userKey(member.UserID)]
			members = append(members, adminMemberRow{
				UserID: member.UserID, Username: account.Username, NickName: account.NickName,
				Head: account.Head, Position: member.Position, Status: member.Status,
				RoomCard: account.RoomCard, Diamond: account.Diamond, Gold: account.Gold,
				CreatedAt: member.CreatedAt,
			})
		}
		tables = make([]model.ClubTable, 0, len(club.Tables))
		for _, table := range club.Tables {
			tables = append(tables, table)
		}
	})
	if !found {
		writeError(w, http.StatusNotFound, "俱乐部不存在")
		return
	}
	sort.Slice(members, func(i, j int) bool {
		if members[i].Position != members[j].Position {
			return members[i].Position > members[j].Position
		}
		return members[i].UserID < members[j].UserID
	})
	sort.Slice(tables, func(i, j int) bool { return tables[i].RoomSoleID < tables[j].RoomSoleID })
	owner := model.User{}
	s.data.View(func(state *store.State) { owner = state.Users[userKey(club.OwnerID)] })
	writeJSON(w, http.StatusOK, map[string]any{
		"code": 0,
		"club": adminClubRow{
			ID: club.ID, Name: club.Name, Icon: club.Icon, Notice: club.Notice,
			OwnerID: club.OwnerID, OwnerName: owner.NickName, OwnerHead: owner.Head,
			MemberCount: len(members), TableCount: len(tables), RakeTotal: club.RakeTotal,
			CreatedAt: club.CreatedAt,
		},
		"members": members,
		"tables":  tables,
	})
}

// handleAdminClubMember 成员操作：踢人 / 调整职位 / 发放房卡钻石。
func (s *Server) handleAdminClubMember(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	if r.Method != http.MethodPost {
		w.Header().Set("Allow", http.MethodPost)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	var input struct {
		ClubID   int64  `json:"clubId"`
		UserID   int64  `json:"userId"`
		Action   string `json:"action"`
		Position int    `json:"position"`
		RoomCard int64  `json:"roomCard"`
		Diamond  int64  `json:"diamond"`
	}
	if err := decodeJSON(w, r, &input); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	if input.ClubID <= 0 || input.UserID <= 0 {
		writeError(w, http.StatusBadRequest, "俱乐部ID和用户ID不能为空")
		return
	}
	err := s.data.Update(func(state *store.State) error {
		club, ok := state.Clubs[clubKey(input.ClubID)]
		if !ok {
			return errAdminNotFound
		}
		member, ok := club.Members[userKey(input.UserID)]
		if !ok {
			return errAdminNotFound
		}
		switch input.Action {
		case "kick":
			if input.UserID == club.OwnerID {
				return errAdminInvalid
			}
			delete(club.Members, userKey(input.UserID))
		case "position":
			if input.Position < 0 || input.Position > 2 {
				return errAdminInvalid
			}
			member.Position = input.Position
			club.Members[userKey(input.UserID)] = member
			if input.Position == 2 {
				club.OwnerID = input.UserID
			}
		case "currency":
			account, ok := state.Users[userKey(input.UserID)]
			if !ok {
				return errAdminNotFound
			}
			account.RoomCard += input.RoomCard
			if account.RoomCard < 0 {
				account.RoomCard = 0
			}
			account.Diamond += input.Diamond
			if account.Diamond < 0 {
				account.Diamond = 0
			}
			state.Users[userKey(input.UserID)] = account
		default:
			return errAdminInvalid
		}
		state.Clubs[clubKey(club.ID)] = club
		return nil
	})
	if err != nil {
		writeAdminWriteError(w, err, "操作失败")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}

// handleAdminClubTable 保存/删除俱乐部牌桌配置。
func (s *Server) handleAdminClubTable(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	var input struct {
		ClubID     int64          `json:"clubId"`
		RoomSoleID string         `json:"roomSoleId"`
		RoomID     string         `json:"roomId"`
		GameCode   string         `json:"gameCode"`
		Enabled    bool           `json:"enabled"`
		MaxPlayer  int            `json:"maxPlayer"`
		Rate       float64        `json:"rate"`
		Rule       map[string]any `json:"rule"`
	}
	switch r.Method {
	case http.MethodGet:
		id, _ := strconv.ParseInt(r.URL.Query().Get("clubId"), 10, 64)
		if id <= 0 {
			writeError(w, http.StatusBadRequest, "俱乐部ID不正确")
			return
		}
		tables := make([]model.ClubTable, 0)
		s.data.View(func(state *store.State) {
			if club, ok := state.Clubs[clubKey(id)]; ok {
				for _, table := range club.Tables {
					tables = append(tables, table)
				}
			}
		})
		sort.Slice(tables, func(i, j int) bool { return tables[i].RoomSoleID < tables[j].RoomSoleID })
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "tables": tables})
		return
	case http.MethodDelete:
		err := decodeJSON(w, r, &input)
		if err != nil {
			writeError(w, http.StatusBadRequest, "参数格式不正确")
			return
		}
		if input.ClubID <= 0 || input.RoomSoleID == "" {
			writeError(w, http.StatusBadRequest, "俱乐部ID和牌桌标识不能为空")
			return
		}
		err = s.data.Update(func(state *store.State) error {
			club, ok := state.Clubs[clubKey(input.ClubID)]
			if !ok {
				return errAdminNotFound
			}
			delete(club.Tables, input.RoomSoleID)
			state.Clubs[clubKey(club.ID)] = club
			return nil
		})
		if err != nil {
			writeAdminWriteError(w, err, "删除牌桌失败")
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{"code": 0})
		return
	case http.MethodPost, http.MethodPut:
	default:
		w.Header().Set("Allow", "GET, POST, PUT, DELETE")
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	if err := decodeJSON(w, r, &input); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	if input.ClubID <= 0 || strings.TrimSpace(input.RoomSoleID) == "" {
		writeError(w, http.StatusBadRequest, "俱乐部ID和牌桌标识不能为空")
		return
	}
	if input.MaxPlayer <= 0 || input.MaxPlayer > 16 {
		writeError(w, http.StatusBadRequest, "最大人数需在 1~16 之间")
		return
	}
	if input.Rate < 0 || input.Rate > 1 {
		writeError(w, http.StatusBadRequest, "抽水比例需在 0~1 之间")
		return
	}
	err := s.data.Update(func(state *store.State) error {
		club, ok := state.Clubs[clubKey(input.ClubID)]
		if !ok {
			return errAdminNotFound
		}
		if club.Tables == nil {
			club.Tables = make(map[string]model.ClubTable)
		}
		club.Tables[input.RoomSoleID] = model.ClubTable{
			RoomSoleID: input.RoomSoleID, RoomID: input.RoomID, GameCode: input.GameCode,
			Enabled: input.Enabled, MaxPlayer: input.MaxPlayer, Rate: input.Rate,
			Rule: input.Rule, UpdatedAt: time.Now().UTC(),
		}
		state.Clubs[clubKey(club.ID)] = club
		return nil
	})
	if err != nil {
		writeAdminWriteError(w, err, "保存牌桌失败")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}

// handleAdminClubPurge 清空俱乐部整链数据（成员、牌桌、战绩、抽水）。
// 危险操作：必须传 confirmId 且与 id 一致。
func (s *Server) handleAdminClubPurge(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	if r.Method != http.MethodPost {
		w.Header().Set("Allow", http.MethodPost)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	var input struct {
		ID        int64 `json:"id"`
		ConfirmID int64 `json:"confirmId"`
	}
	if err := decodeJSON(w, r, &input); err != nil {
		writeError(w, http.StatusBadRequest, "参数格式不正确")
		return
	}
	if input.ID <= 0 {
		writeError(w, http.StatusBadRequest, "俱乐部ID不能为空")
		return
	}
	if input.ConfirmID != input.ID {
		writeError(w, http.StatusBadRequest, "确认ID不匹配，请重新输入")
		return
	}
	prefix := strconv.FormatInt(input.ID, 10) + "-"
	err := s.data.Update(func(state *store.State) error {
		club, ok := state.Clubs[clubKey(input.ID)]
		if !ok {
			return errAdminNotFound
		}
		keep := map[string]model.ClubMember{}
		if owner, ok := club.Members[userKey(club.OwnerID)]; ok {
			keep[userKey(club.OwnerID)] = owner
		}
		club.Members = keep
		club.Tables = make(map[string]model.ClubTable)
		club.RakeTotal = 0
		state.Clubs[clubKey(club.ID)] = club
		for userID, records := range state.Records {
			kept := records[:0]
			for _, record := range records {
				if strings.HasPrefix(record.RoomSoleID, prefix) {
					continue
				}
				kept = append(kept, record)
			}
			state.Records[userID] = kept
		}
		return nil
	})
	if err != nil {
		writeAdminWriteError(w, err, "清空俱乐部数据失败")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"code": 0})
}

// handleAdminUsers 用户列表 / 调整房卡钻石金币 / 删除用户。
func (s *Server) handleAdminUsers(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	switch r.Method {
	case http.MethodGet:
		keyword := strings.ToLower(strings.TrimSpace(r.URL.Query().Get("keyword")))
		page, _ := strconv.Atoi(r.URL.Query().Get("page"))
		if page < 0 {
			page = 0
		}
		const pageSize = 50
		rows := make([]adminUserRow, 0)
		s.data.View(func(state *store.State) {
			owned := map[int64][]int64{}
			for _, club := range state.Clubs {
				owned[club.OwnerID] = append(owned[club.OwnerID], club.ID)
			}
			for _, account := range state.Users {
				if !matchUserKeyword(account, keyword) {
					continue
				}
				clubs := owned[account.ID]
				sort.Slice(clubs, func(i, j int) bool { return clubs[i] < clubs[j] })
				rows = append(rows, adminUserRow{
					ID: account.ID, Username: account.Username, NickName: account.NickName,
					Head: account.Head, WeChatID: account.WeChatID, RoomCard: account.RoomCard,
					Diamond: account.Diamond, Gold: account.Gold, Clubs: clubs, CreatedAt: account.CreatedAt,
				})
			}
		})
		sort.Slice(rows, func(i, j int) bool { return rows[i].ID < rows[j].ID })
		total := len(rows)
		start := page * pageSize
		if start > total {
			start = total
		}
		end := start + pageSize
		if end > total {
			end = total
		}
		writeJSON(w, http.StatusOK, map[string]any{
			"code": 0, "users": rows[start:end], "total": total, "page": page, "pageSize": pageSize,
		})
	case http.MethodPost, http.MethodPut:
		var input struct {
			ID       int64  `json:"id"`
			RoomCard int64  `json:"roomCard"`
			Diamond  int64  `json:"diamond"`
			Gold     int64  `json:"gold"`
			NickName string `json:"nickName"`
		}
		if err := decodeJSON(w, r, &input); err != nil {
			writeError(w, http.StatusBadRequest, "参数格式不正确")
			return
		}
		if input.ID <= 0 {
			writeError(w, http.StatusBadRequest, "用户ID不能为空")
			return
		}
		err := s.data.Update(func(state *store.State) error {
			account, ok := state.Users[userKey(input.ID)]
			if !ok {
				return errAdminNotFound
			}
			account.RoomCard += input.RoomCard
			if account.RoomCard < 0 {
				account.RoomCard = 0
			}
			account.Diamond += input.Diamond
			if account.Diamond < 0 {
				account.Diamond = 0
			}
			account.Gold += input.Gold
			if account.Gold < 0 {
				account.Gold = 0
			}
			if name := strings.TrimSpace(input.NickName); name != "" {
				if len([]rune(name)) > 32 || strings.IndexFunc(name, isControlRune) != -1 {
					return errAdminInvalid
				}
				account.NickName = name
			}
			state.Users[userKey(account.ID)] = account
			return nil
		})
		if err != nil {
			writeAdminWriteError(w, err, "修改用户失败")
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{"code": 0})
	case http.MethodDelete:
		id, err := strconv.ParseInt(r.URL.Query().Get("id"), 10, 64)
		if err != nil || id <= 0 {
			writeError(w, http.StatusBadRequest, "用户ID不正确")
			return
		}
		err = s.data.Update(func(state *store.State) error {
			if _, ok := state.Users[userKey(id)]; !ok {
				return errAdminNotFound
			}
			for _, club := range state.Clubs {
				if club.OwnerID == id {
					return errAdminInvalid
				}
			}
			delete(state.Users, userKey(id))
			delete(state.Records, userKey(id))
			delete(state.Mail, userKey(id))
			for clubID, club := range state.Clubs {
				if _, ok := club.Members[userKey(id)]; ok {
					delete(club.Members, userKey(id))
					state.Clubs[clubID] = club
				}
			}
			return nil
		})
		if err != nil {
			if err == errAdminInvalid {
				writeError(w, http.StatusBadRequest, "该用户是俱乐部会长，请先转移会长身份")
				return
			}
			writeAdminWriteError(w, err, "删除用户失败")
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{"code": 0})
	default:
		w.Header().Set("Allow", "GET, POST, DELETE")
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
	}
}

func matchUserKeyword(account model.User, keyword string) bool {
	if keyword == "" {
		return true
	}
	fields := []string{
		strings.ToLower(account.Username),
		strings.ToLower(account.NickName),
		strings.ToLower(account.WeChatID),
		strconv.FormatInt(account.ID, 10),
	}
	for _, field := range fields {
		if strings.Contains(field, keyword) {
			return true
		}
	}
	return false
}

// handleAdminRecords 战绩查询：可按俱乐部或用户过滤。
func (s *Server) handleAdminRecords(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	if r.Method != http.MethodGet {
		w.Header().Set("Allow", http.MethodGet)
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}
	clubID, _ := strconv.ParseInt(r.URL.Query().Get("clubId"), 10, 64)
	userID, _ := strconv.ParseInt(r.URL.Query().Get("userId"), 10, 64)
	gameCode := strings.TrimSpace(r.URL.Query().Get("gameCode"))
	page, _ := strconv.Atoi(r.URL.Query().Get("page"))
	if page < 0 {
		page = 0
	}
	const pageSize = 50
	prefix := ""
	if clubID > 0 {
		prefix = strconv.FormatInt(clubID, 10) + "-"
	}
	records := make([]model.Record, 0)
	s.data.View(func(state *store.State) {
		for key, stored := range state.Records {
			if userID > 0 && key != userKey(userID) {
				continue
			}
			for _, record := range stored {
				if prefix != "" && !strings.HasPrefix(record.RoomSoleID, prefix) {
					continue
				}
				if gameCode != "" && record.GameCode != gameCode {
					continue
				}
				records = append(records, record)
			}
		}
	})
	sort.Slice(records, func(i, j int) bool { return records[i].CreateTime > records[j].CreateTime })
	total := len(records)
	start := page * pageSize
	if start > total {
		start = total
	}
	end := start + pageSize
	if end > total {
		end = total
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"code": 0, "records": records[start:end], "total": total, "page": page, "pageSize": pageSize,
	})
}

// handleAdminNotice 读写系统公告（维护 / 强制更新）。
func (s *Server) handleAdminNotice(w http.ResponseWriter, r *http.Request) {
	if !s.adminAuthorized(r) {
		writeError(w, http.StatusUnauthorized, "管理密钥无效")
		return
	}
	switch r.Method {
	case http.MethodGet:
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "notice": s.notices.Current()})
	case http.MethodPut, http.MethodPost:
		var cfg model.NoticeConfig
		if err := decodeJSON(w, r, &cfg); err != nil {
			writeError(w, http.StatusBadRequest, "参数格式不正确")
			return
		}
		cfg.Maintenance.Notice = strings.TrimSpace(cfg.Maintenance.Notice)
		cfg.ForceUpdate.Notice = strings.TrimSpace(cfg.ForceUpdate.Notice)
		if s.data != nil {
			if err := s.data.Update(func(state *store.State) error {
				state.Notice = cfg
				return nil
			}); err != nil {
				writeError(w, http.StatusInternalServerError, "保存公告失败")
				return
			}
		}
		writeJSON(w, http.StatusOK, map[string]any{"code": 0, "notice": s.notices.Current()})
	default:
		w.Header().Set("Allow", "GET, PUT")
		writeError(w, http.StatusMethodNotAllowed, "method not allowed")
	}
}
