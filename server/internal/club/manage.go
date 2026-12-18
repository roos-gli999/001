package club

import (
	"encoding/json"
	"errors"
	"sort"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/store"
)

// jsonMarshal / toJSON / jsonUnmarshal 是协议里"SFSArray 用 JSON 字符串传"的桥接：
// 客户端 11xx.lua 对 items/RESULT 等字段做 json.decode，所以这些字段必须回字符串。
func jsonMarshal(value any) (string, error) {
	encoded, err := json.Marshal(value)
	return string(encoded), err
}

func toJSON(value any) string {
	encoded, err := jsonMarshal(value)
	if err != nil {
		return "[]"
	}
	return encoded
}

func jsonUnmarshal(contents string, target any) error {
	return json.Unmarshal([]byte(contents), target)
}

// 本文件实现俱乐部管理面板用到的全部协议（申请/成员/上分/代理/合并/战绩/抽水/房间设置）。
// 客户端对应的 Network/cmd/11xx.lua 里读哪些字段，这里就回哪些字段。

var (
	ErrNoPermission   = errors.New("no permission")
	ErrTargetNotFound = errors.New("target user not in club")
	ErrNotEnoughGold  = errors.New("not enough score")
	ErrSelfScore      = errors.New("不能给自己上下分")
)

// memberOf 取一个状态正常的成员。
func memberOf(club model.Club, userID int64) (model.ClubMember, bool) {
	member, ok := club.Members[idKey(userID)]
	if !ok || member.Status != 1 {
		return model.ClubMember{}, false
	}
	return member, true
}

// clubOf 读取俱乐部快照。
func (s *Service) clubOf(clubID int64) (model.Club, bool) {
	var club model.Club
	ok := false
	s.store.View(func(state *store.State) {
		club, ok = state.Clubs[idKey(clubID)]
	})
	return club, ok
}

func timeText(t time.Time) string {
	if t.IsZero() {
		return ""
	}
	return t.Local().Format("2006-01-02 15:04:05")
}

func dayText(t time.Time) string {
	if t.IsZero() {
		return ""
	}
	return t.Local().Format("2006-01-02")
}

// ==================== 申请/审批（1104 / 1106） ====================

func (s *Service) Applications(userID, clubID int64) (map[string]any, error) {
	items := make([]map[string]any, 0)
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		current, ok := memberOf(club, userID)
		if !ok {
			resultErr = ErrNotMember
			return
		}
		// 1102 申请加入时会把成员以 Status=0 挂在 Members 里，入群申请列表直接从这里取。
		pending := make([]model.ClubMember, 0)
		for _, member := range club.Members {
			if member.Status != 0 {
				continue
			}
			// 普通成员只看自己的申请；管理员看全部待审。
			if current.Position < 1 && member.UserID != userID {
				continue
			}
			pending = append(pending, member)
		}
		sort.Slice(pending, func(i, j int) bool { return pending[i].CreatedAt.After(pending[j].CreatedAt) })
		for _, member := range pending {
			account := state.Users[idKey(member.UserID)]
			items = append(items, map[string]any{
				"status":      0,
				"nickName":    account.NickName,
				"clubName":    club.Name,
				"createTime":  timeText(member.CreatedAt),
				"applyId":     member.UserID,
				"clubId":      club.ID,
				"playerId":    member.UserID,
				"messageType": 0,
			})
		}
	})
	if resultErr != nil {
		return nil, resultErr
	}
	return map[string]any{"items": items}, nil
}

// DecideApplication 处理 1106：status 1 通过（加入俱乐部），2 拒绝（移除待审记录）。
func (s *Service) DecideApplication(userID, clubID, applyID, playerID int64, status int) error {
	targetID := playerID
	if targetID <= 0 {
		targetID = applyID
	}
	if targetID <= 0 {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if current.Position < 1 && club.OwnerID != userID {
			return ErrNoPermission
		}
		member, ok := club.Members[idKey(targetID)]
		if !ok {
			return ErrTargetNotFound
		}
		if status == 1 {
			member.Status = 1
			if member.Position == 2 {
				member.Position = 0
			}
			if member.CreatedAt.IsZero() {
				member.CreatedAt = s.now().UTC()
			}
			club.Members[idKey(targetID)] = member
		} else {
			delete(club.Members, idKey(targetID))
		}
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// ==================== 成员管理（1108 / 1110 / 1112 / 1113 / 1114 / 1116 / 1135） ====================

func (s *Service) Members(userID, clubID int64, pageNo int) (map[string]any, error) {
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
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		members := make([]model.ClubMember, 0, len(club.Members))
		for _, member := range club.Members {
			if member.Status == 1 {
				members = append(members, member)
			}
		}
		sort.Slice(members, func(i, j int) bool {
			if members[i].Position != members[j].Position {
				return members[i].Position > members[j].Position
			}
			return members[i].UserID < members[j].UserID
		})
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
				"clubMemberId": member.UserID,
				"position":     member.Position,
				"card":         account.RoomCard,
				"playerId":     member.UserID,
				"nickName":     account.NickName,
				"head":         account.Head,
				"gold":         account.Gold,
				"waterRate":    member.WaterRate,
				"inviteCode":   member.InviteCode,
			})
		}
		totalPage := 0
		if len(members) > 0 {
			totalPage = (len(members) + pageSize - 1) / pageSize
		}
		result = map[string]any{
			"items": items, "size": len(members),
			"pageSize": pageSize, "pageNo": pageNo, "totalPage": totalPage,
		}
	})
	return result, resultErr
}

// SetAdmin 处理 1110：isAdmin=1 设管理员，0 取消管理员。
func (s *Service) SetAdmin(userID int64, isAdmin int, clubManID int64) error {
	return s.store.Update(func(state *store.State) error {
		for _, club := range state.Clubs {
			if club.OwnerID != userID {
				continue
			}
			member, ok := club.Members[idKey(clubManID)]
			if !ok || member.Status != 1 {
				continue
			}
			if isAdmin == 1 {
				member.Position = 1
			} else {
				member.Position = 0
			}
			club.Members[idKey(clubManID)] = member
			state.Clubs[idKey(club.ID)] = club
			return nil
		}
		return ErrNoPermission
	})
}

// KickMember 处理 1112：cluManId 是操作者，kickUserId 被踢。
func (s *Service) KickMember(userID, clubID, clubManID, kickUserID int64) error {
	return s.store.Update(func(state *store.State) error {
		clubID = s.resolveClubID(state, userID, clubID)
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		operator := userID
		if clubManID > 0 {
			operator = clubManID
		}
		current, ok := memberOf(club, operator)
		if !ok && club.OwnerID != operator {
			return ErrNoPermission
		}
		if club.OwnerID != operator && current.Position < 1 {
			return ErrNoPermission
		}
		if kickUserID <= 0 {
			return ErrInvalidInput
		}
		if target, ok := club.Members[idKey(kickUserID)]; ok && target.Position >= 2 {
			return ErrNoPermission
		}
		delete(club.Members, idKey(kickUserID))
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// Dissolve 处理 1111：只有群主能解散。
func (s *Service) Dissolve(userID, clubID int64) error {
	return s.store.Update(func(state *store.State) error {
		clubID = s.resolveClubID(state, userID, clubID)
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID != userID {
			return ErrNoPermission
		}
		delete(state.Clubs, idKey(clubID))
		return nil
	})
}

// Quit 处理 1113：群主退出等于解散；其他成员直接移除。
func (s *Service) Quit(userID, clubID int64) error {
	return s.store.Update(func(state *store.State) error {
		clubID = s.resolveClubID(state, userID, clubID)
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID == userID {
			delete(state.Clubs, idKey(clubID))
			return nil
		}
		if _, ok := club.Members[idKey(userID)]; !ok {
			return ErrNotMember
		}
		delete(club.Members, idKey(userID))
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// TransferOwner 处理 1114：把群主转让给另一个成员。
func (s *Service) TransferOwner(userID, clubID, transferID, clubManID int64) error {
	target := transferID
	if target <= 0 {
		target = clubManID
	}
	return s.store.Update(func(state *store.State) error {
		clubID = s.resolveClubID(state, userID, clubID)
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID != userID {
			return ErrNoPermission
		}
		member, ok := memberOf(club, target)
		if !ok {
			return ErrTargetNotFound
		}
		member.Position = 2
		club.Members[idKey(target)] = member
		if old, ok := club.Members[idKey(userID)]; ok {
			old.Position = 0
			old.Status = 1
			club.Members[idKey(userID)] = old
		}
		club.OwnerID = target
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// resolveClubID 兼容客户端部分协议（如 1116 改公告）不带 clubId 的情况：
// 优先取 "自己当群主" 的俱乐部，其次取自己所在并担任管理员的俱乐部。
func (s *Service) resolveClubID(state *store.State, userID, clubID int64) int64 {
	if clubID > 0 {
		return clubID
	}
	fallback := int64(0)
	for _, club := range state.Clubs {
		if club.OwnerID == userID {
			return club.ID
		}
		if fallback == 0 {
			if member, ok := club.Members[idKey(userID)]; ok && member.Status == 1 && member.Position >= 1 {
				fallback = club.ID
			}
		}
	}
	if fallback > 0 {
		return fallback
	}
	for _, club := range state.Clubs {
		if member, ok := club.Members[idKey(userID)]; ok && member.Status == 1 {
			return club.ID
		}
	}
	return 0
}

// SetNotice 处理 1116：修改公告。
func (s *Service) SetNotice(userID, clubID int64, notice string) error {
	if utf8.RuneCountInString(notice) > 500 || strings.IndexFunc(notice, unicode.IsControl) != -1 {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		clubID = s.resolveClubID(state, userID, clubID)
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if club.OwnerID != userID && current.Position < 1 {
			return ErrNoPermission
		}
		club.Notice = notice
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// Rename 处理 1135：修改俱乐部名字。
func (s *Service) Rename(userID, clubID int64, name string) error {
	name = strings.TrimSpace(name)
	if utf8.RuneCountInString(name) < 1 || utf8.RuneCountInString(name) > 32 {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID != userID {
			current, ok := memberOf(club, userID)
			if !ok || current.Position < 2 {
				return ErrNoPermission
			}
		}
		club.Name = name
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// ==================== 上分 / 下分（1130 / 1140 / 1157） ====================

// AdjustScore 处理 1130：管理员给成员上分/下分（goodsType 0=金币，1=钻石，2=积分）。
// goodsNum 为负数表示下分（客户端下分按钮就是这么传的）。
func (s *Service) AdjustScore(userID, clubID, targetUserID int64, goodsType int, goodsNum int64, isSupClubID int64) (map[string]any, error) {
	if goodsNum == 0 || targetUserID <= 0 {
		return nil, ErrInvalidInput
	}
	up := goodsNum > 0
	amount := goodsNum
	if amount < 0 {
		amount = -amount
	}
	var selfGold int64
	err := s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if club.OwnerID != userID && current.Position < 1 {
			return ErrNoPermission
		}
		if userID == targetUserID {
			return ErrSelfScore
		}
		targetAccount, ok := state.Users[idKey(targetUserID)]
		if !ok {
			return ErrTargetNotFound
		}
		if _, ok := memberOf(club, targetUserID); !ok {
			return ErrTargetNotFound
		}
		operator := state.Users[idKey(userID)]
		before := scoreField(&targetAccount, goodsType)
		if up {
			if scoreField(&operator, goodsType) < amount {
				return ErrNotEnoughGold
			}
			setScoreField(&operator, goodsType, scoreField(&operator, goodsType)-amount)
			setScoreField(&targetAccount, goodsType, before+amount)
		} else {
			if before < amount {
				return ErrNotEnoughGold
			}
			setScoreField(&operator, goodsType, scoreField(&operator, goodsType)+amount)
			setScoreField(&targetAccount, goodsType, before-amount)
		}
		state.Users[idKey(userID)] = operator
		state.Users[idKey(targetUserID)] = targetAccount
		club.NextOpID++
		club.ScoreOps = append(club.ScoreOps, model.ClubScoreOp{
			ID: club.NextOpID, OperatorID: userID, TargetID: targetUserID,
			GoodsType: goodsType, Amount: amount, Up: up,
			Before: before, After: scoreField(&targetAccount, goodsType),
			CreatedAt: s.now().UTC(),
		})
		if len(club.ScoreOps) > 2000 {
			club.ScoreOps = club.ScoreOps[len(club.ScoreOps)-2000:]
		}
		state.Clubs[idKey(clubID)] = club
		selfGold = operator.Gold
		return nil
	})
	if err != nil {
		return nil, err
	}
	return map[string]any{"selfGold": selfGold}, nil
}

// scoreField / setScoreField 把 goodsType 映射到账号字段：
// 客户端 1131 用 goodsType=0 调"钻石"，1130 用 goodsType=2 调"积分"(金币)，1 预留给房卡。
func scoreField(account *model.User, goodsType int) int64 {
	switch goodsType {
	case 0:
		return account.Diamond
	case 1:
		return account.RoomCard
	default:
		return account.Gold
	}
}

func setScoreField(account *model.User, goodsType int, value int64) {
	switch goodsType {
	case 0:
		account.Diamond = value
	case 1:
		account.RoomCard = value
	default:
		account.Gold = value
	}
}

// AdjustSelfScore 处理 1131：俱乐部整体上分/下分（群主给自己调积分）。
func (s *Service) AdjustSelfScore(userID, clubID int64, goodsType int, goodsNum int64) (map[string]any, error) {
	if goodsNum == 0 {
		return nil, ErrInvalidInput
	}
	var selfGold int64
	err := s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if club.OwnerID != userID && current.Position < 1 {
			return ErrNoPermission
		}
		account := state.Users[idKey(userID)]
		before := scoreField(&account, goodsType)
		after := before + goodsNum
		if after < 0 {
			return ErrNotEnoughGold
		}
		setScoreField(&account, goodsType, after)
		state.Users[idKey(userID)] = account
		club.NextOpID++
		club.ScoreOps = append(club.ScoreOps, model.ClubScoreOp{
			ID: club.NextOpID, OperatorID: userID, TargetID: userID,
			GoodsType: goodsType, Amount: absInt64(goodsNum), Up: goodsNum > 0,
			Before: before, After: after, CreatedAt: s.now().UTC(),
		})
		state.Clubs[idKey(clubID)] = club
		selfGold = account.Gold
		return nil
	})
	if err != nil {
		return nil, err
	}
	return map[string]any{"selfGold": selfGold}, nil
}

func absInt64(value int64) int64 {
	if value < 0 {
		return -value
	}
	return value
}

// ScoreChanges 处理 1153：分数变动通知（modifyInfo 正数上分/负数下分）。
func (s *Service) ScoreChanges(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		items := make([]map[string]any, 0, len(club.ScoreOps))
		for index := len(club.ScoreOps) - 1; index >= 0; index-- {
			op := club.ScoreOps[index]
			operatorName := "SYSTEM"
			operatorID := op.OperatorID
			if operatorID > 0 {
				if operator, ok := state.Users[idKey(operatorID)]; ok {
					operatorName = operator.NickName
				}
			}
			modify := op.Amount
			if !op.Up {
				modify = -op.Amount
			}
			items = append(items, map[string]any{
				"modifyInfo": modify, "beanId": op.TargetID, "modifyUserId": operatorID,
				"modifyNickName": operatorName, "modifyTime": timeText(op.CreatedAt),
				"beforeModify": op.Before, "afterModify": op.After,
			})
		}
		result = map[string]any{"size": len(items), "RESULT": toJSON(items)}
	})
	return result, resultErr
}

// ScoreRecords 处理 1140：上/下分流水。isUpScore 1=只看上分 0=只看下分，其他=全部。
func (s *Service) ScoreRecords(userID, clubID int64, goodsType, isUpScore, pageNo, isSubClub int) (map[string]any, error) {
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
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		records := make([]map[string]any, 0, len(club.ScoreOps))
		for index := len(club.ScoreOps) - 1; index >= 0; index-- {
			op := club.ScoreOps[index]
			if goodsType > 0 && op.GoodsType != goodsType {
				continue
			}
			if isUpScore == 1 && !op.Up {
				continue
			}
			if isUpScore == 0 && op.Up {
				continue
			}
			operator := state.Users[idKey(op.OperatorID)]
			target := state.Users[idKey(op.TargetID)]
			amount := op.Amount
			records = append(records, map[string]any{
				"modifyTime":     op.CreatedAt.Local().Format("2006-01-02 15:04:05"),
				"modifyNickName": operator.NickName,
				"modifyUserId":   op.OperatorID,
				"toUserName":     target.NickName,
				"beanId":         op.TargetID,
				"nickName":       target.NickName,
				"modifyInfo":     amount,
				"afterModify":    target.Gold,
				"beforeModify":   target.Gold - amount,
			})
		}
		const pageSize = 20
		start := pageNo * pageSize
		if start > len(records) {
			start = len(records)
		}
		end := start + pageSize
		if end > len(records) {
			end = len(records)
		}
		totalPage := 0
		if len(records) > 0 {
			totalPage = (len(records) + pageSize - 1) / pageSize
		}
		result = map[string]any{
			"RESULT": toJSON(records[start:end]), "recordList": toJSON(records[start:end]),
			"pageSize": pageSize, "pageNo": pageNo, "totalPage": totalPage,
		}
	})
	return result, resultErr
}

// Stats 处理 1157：俱乐部总分/总余额/近七天上下分与抽水。
func (s *Service) Stats(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		var totalBalance, totalScore, totalNegative int64
		for _, member := range club.Members {
			if member.Status != 1 {
				continue
			}
			account := state.Users[idKey(member.UserID)]
			totalBalance += account.Gold
			if account.Gold > 0 {
				totalScore += account.Gold
			} else {
				totalNegative += account.Gold
			}
		}
		days := make([]string, 7)
		for i := 0; i < 7; i++ {
			days[i] = s.now().AddDate(0, 0, -i).Local().Format("01-02")
		}
		up := make([]map[string]any, 0, 7)
		down := make([]map[string]any, 0, 7)
		water := make([]map[string]any, 0, 7)
		for i := 6; i >= 0; i-- {
			day := s.now().AddDate(0, 0, -i).Local().Format("2006-01-02")
			var upSum, downSum, waterSum int64
			for _, op := range club.ScoreOps {
				if op.CreatedAt.Local().Format("2006-01-02") != day {
					continue
				}
				if op.Up {
					upSum += op.Amount
				} else {
					downSum += op.Amount
				}
			}
			for _, op := range club.RakeOps {
				if op.CreatedAt.Local().Format("2006-01-02") == day {
					waterSum += op.Amount
				}
			}
			label := s.now().AddDate(0, 0, -i).Local().Format("01-02")
			up = append(up, map[string]any{"date": label, "totalUpScore": upSum, "value": upSum})
			down = append(down, map[string]any{"date": label, "totalDownScore": downSum, "value": downSum})
			water = append(water, map[string]any{"date": label, "totalWater": waterSum, "value": waterSum})
		}
		result = map[string]any{
			"clubId": clubID, "totalBalance": totalBalance, "totalScore": totalScore,
			"totalNegativeScore": totalNegative,
			"totalUpScoreArr":    up, "totalDownScoreArr": down, "totalWaterArr": water,
		}
	})
	return result, resultErr
}

// ==================== 代理（1129 / 1133 / 1141 / 1142 / 1143） ====================

// SetAgent 处理 1129：设置/取消成员的代理返点（rate<=0 表示取消）。
func (s *Service) SetAgent(userID, clubID, targetUserID int64, rate float64) error {
	if rate < 0 || rate > 0.5 {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID != userID {
			current, ok := memberOf(club, userID)
			if !ok || current.Position < 2 {
				return ErrNoPermission
			}
		}
		member, ok := memberOf(club, targetUserID)
		if !ok {
			return ErrTargetNotFound
		}
		member.WaterRate = rate
		if rate > 0 && member.InviteCode <= 0 {
			member.InviteCode = targetUserID
		}
		club.Members[idKey(targetUserID)] = member
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// ProxyStat 处理 1133：代理返水总览。
func (s *Service) ProxyStat(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		var extractTotal int64
		for _, op := range club.Extracts {
			extractTotal += op.Amount
		}
		list := make([]map[string]any, 0)
		for _, member := range club.Members {
			if member.Status != 1 || member.WaterRate <= 0 {
				continue
			}
			account := state.Users[idKey(member.UserID)]
			list = append(list, map[string]any{
				"beanId":      member.UserID,
				"nickName":    account.NickName,
				"head":        account.Head,
				"waterRate":   member.WaterRate,
				"count":       0,
				"totalWaterFee": int64(0),
				"totalCommissino": int64(0),
				"totalExtract":    extractTotal,
				"canExtract":      int64(0),
				"suborArr":        []map[string]any{},
			})
		}
		result = map[string]any{
			"totalProfit": 0, "notExtract": 0,
			"totalCommission": 0, "totalWaterFee": club.RakeTotal, "totalExtract": extractTotal,
			"clubProxyWaterList": toJSON(list),
		}
	})
	return result, resultErr
}

// Extract 处理 1141：代理提取返水。
func (s *Service) Extract(userID, clubID, amount int64) (map[string]any, error) {
	if amount < 0 {
		return nil, ErrInvalidInput
	}
	err := s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		member, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if member.WaterRate <= 0 {
			return ErrNoPermission
		}
		club.NextOpID++
		club.Extracts = append(club.Extracts, model.ClubExtractOp{
			ID: club.NextOpID, UserID: userID, Amount: amount, CreatedAt: s.now().UTC(),
		})
		state.Clubs[idKey(clubID)] = club
		return nil
	})
	if err != nil {
		return nil, err
	}
	return map[string]any{}, nil
}

// ExtractRecords 处理 1142：提取记录 + 每日返佣。
func (s *Service) ExtractRecords(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		extracts := make([]map[string]any, 0, len(club.Extracts))
		for index := len(club.Extracts) - 1; index >= 0; index-- {
			op := club.Extracts[index]
			account := state.Users[idKey(op.UserID)]
			extracts = append(extracts, map[string]any{
				"beanId": op.UserID, "nickName": account.NickName, "head": account.Head,
				"modifyTime": timeText(op.CreatedAt), "modifyInfo": op.Amount, "amount": op.Amount,
			})
		}
		result = map[string]any{
			"extractRecord": toJSON(extracts), "dailyRebate": "[]",
		}
	})
	return result, resultErr
}

// Rebate 处理 1143：返佣列表（下线代理）。
func (s *Service) Rebate(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		list := make([]map[string]any, 0)
		for _, member := range club.Members {
			if member.Status != 1 || member.WaterRate <= 0 {
				continue
			}
			account := state.Users[idKey(member.UserID)]
			list = append(list, map[string]any{
				"beanId": member.UserID, "nickName": account.NickName, "head": account.Head,
				"waterRate": member.WaterRate, "count": 0, "applyBankerTotalNum": 0,
				"totalWaterFee": 0, "totalCommissino": 0, "totalExtract": 0, "canExtract": 0,
				"suborArr": []map[string]any{},
			})
		}
		result = map[string]any{"clubRecommendList": toJSON(list)}
	})
	return result, resultErr
}

// ==================== 抽水记录（1159） / 战绩（1123 / 1124 / 1154） ====================

// ReportRake 记录一笔抽水（gaming 结算时回调）。
func (s *Service) ReportRake(clubID, userID int64, roomID string, amount int64) {
	if clubID == 0 || amount <= 0 {
		return
	}
	_ = s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return nil
		}
		club.NextOpID++
		club.RakeOps = append(club.RakeOps, model.ClubRakeOp{
			ID: club.NextOpID, RoomID: roomID, UserID: userID, Amount: amount, CreatedAt: s.now().UTC(),
		})
		if len(club.RakeOps) > 2000 {
			club.RakeOps = club.RakeOps[len(club.RakeOps)-2000:]
		}
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// RecordRound 记录一局战绩：写俱乐部战绩表，同时写每个玩家的个人战绩。
func (s *Service) RecordRound(clubID int64, rec model.Record) {
	_ = s.store.Update(func(state *store.State) error {
		if clubID != 0 {
			if club, ok := state.Clubs[idKey(clubID)]; ok {
				club.Records = append(club.Records, rec)
				if len(club.Records) > 500 {
					club.Records = club.Records[len(club.Records)-500:]
				}
				state.Clubs[idKey(clubID)] = club
			}
		}
		for _, player := range rec.PlayerArrInfo {
			if player.PlayerID <= 0 {
				continue
			}
			key := idKey(player.PlayerID)
			state.Records[key] = append(state.Records[key], rec)
			if len(state.Records[key]) > 200 {
				state.Records[key] = state.Records[key][len(state.Records[key])-200:]
			}
		}
		return nil
	})
}

// RakeRecords 处理 1159：抽水记录分页。
func (s *Service) RakeRecords(userID, clubID int64, pageNo int) (map[string]any, error) {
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
		current, ok := memberOf(club, userID)
		if !ok {
			resultErr = ErrNotMember
			return
		}
		if club.OwnerID != userID && current.Position < 1 {
			resultErr = ErrNoPermission
			return
		}
		items := make([]map[string]any, 0, len(club.RakeOps))
		var totalWater int64
		for index := len(club.RakeOps) - 1; index >= 0; index-- {
			op := club.RakeOps[index]
			account := state.Users[idKey(op.UserID)]
			totalWater += op.Amount
			items = append(items, map[string]any{
				"roomId": op.RoomID, "nickName": account.NickName, "beanId": op.UserID,
				"modifyTime": timeText(op.CreatedAt), "modifyInfo": op.Amount,
				"modifyNickName": "SYSTEM", "modifyUserId": 0,
				"beforeModify": 0, "afterModify": op.Amount,
				"totalWater": op.Amount, "amount": op.Amount,
			})
		}
		const pageSize = 20
		start := pageNo * pageSize
		if start > len(items) {
			start = len(items)
		}
		end := start + pageSize
		if end > len(items) {
			end = len(items)
		}
		totalPage := 0
		if len(items) > 0 {
			totalPage = (len(items) + pageSize - 1) / pageSize
		}
		result = map[string]any{
			"clubId": clubID, "RESULT": toJSON(items[start:end]),
			"totalWater": totalWater,
			"pageSize": pageSize, "pageNo": pageNo, "totalPage": totalPage,
		}
	})
	return result, resultErr
}

// ClubRecords 处理 1123：俱乐部战绩列表。
func (s *Service) ClubRecords(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		records := make([]map[string]any, 0, len(club.Records))
		for index := len(club.Records) - 1; index >= 0; index-- {
			records = append(records, recordEntry(state, club.Records[index]))
		}
		result = map[string]any{"recordInfo": records}
	})
	return result, resultErr
}

func recordEntry(state *store.State, rec model.Record) map[string]any {
	users := make([]map[string]any, 0, len(rec.PlayerArrInfo))
	for _, player := range rec.PlayerArrInfo {
		account := state.Users[idKey(player.PlayerID)]
		users = append(users, map[string]any{
			"userId": player.PlayerID, "name": player.PlayerName,
			"nickName": player.PlayerName, "score": player.GameScore, "icon": account.Head,
		})
	}
	return map[string]any{
		"roomSign": rec.RoomSoleID, "roomId": rec.RoomID, "clubId": 0,
		"timer": timeText(time.Unix(rec.CreateTime/1000, 0)),
		"consume": 0, "ownerId": 0, "ownerName": "",
		"roomSoleId": rec.RoomSoleID, "gameCode": rec.GameCode,
		"createTime": rec.CreateTime, "userInfo": users,
	}
}

// RecordDetail 处理 1124：单桌战绩详情。
func (s *Service) RecordDetail(userID, clubID int64, roomSoleID string, roomType int) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		details := make([]map[string]any, 0)
		for index := len(club.Records) - 1; index >= 0; index-- {
			rec := club.Records[index]
			if roomSoleID != "" && rec.RoomSoleID != roomSoleID {
				continue
			}
			details = append(details, recordEntry(state, rec))
		}
		result = map[string]any{
			"calculate": details, "roomSoleId": roomSoleID, "roomType": roomType,
		}
	})
	return result, resultErr
}

// PlayerRecords 处理 1154：玩家战绩（可按时间/玩法过滤）。
func (s *Service) PlayerRecords(userID, clubID, toUserID int64, start, end int64, pageNo, isSubClub int, gameCode string) (map[string]any, error) {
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
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		records := make([]map[string]any, 0, len(club.Records))
		for index := len(club.Records) - 1; index >= 0; index-- {
			rec := club.Records[index]
			if gameCode != "" && rec.GameCode != gameCode {
				continue
			}
			if start > 0 && rec.CreateTime < start {
				continue
			}
			if end > 0 && rec.CreateTime > end {
				continue
			}
			if toUserID > 0 {
				matched := false
				for _, player := range rec.PlayerArrInfo {
					if player.PlayerID == toUserID {
						matched = true
						break
					}
				}
				if !matched {
					continue
				}
			}
			records = append(records, recordEntry(state, rec))
		}
		const pageSize = 20
		pageStart := pageNo * pageSize
		if pageStart > len(records) {
			pageStart = len(records)
		}
		pageEnd := pageStart + pageSize
		if pageEnd > len(records) {
			pageEnd = len(records)
		}
		totalPage := 0
		if len(records) > 0 {
			totalPage = (len(records) + pageSize - 1) / pageSize
		}
		result = map[string]any{
			"RESULT": toJSON(records[pageStart:pageEnd]),
			"pageSize": pageSize, "pageNo": pageNo, "totalPage": totalPage,
		}
	})
	return result, resultErr
}

// ==================== 房间设置（1125 / 1132 / 1146 / 1147 / 1149 / 1150 / 1156） ====================

// RoomRule 处理 1156：读取单张牌桌参数。
func (s *Service) RoomRule(userID, clubID int64, roomSoleID string) (map[string]any, error) {
	club, ok := s.clubOf(clubID)
	if !ok {
		return nil, ErrClubNotFound
	}
	if _, ok := memberOf(club, userID); !ok {
		return nil, ErrNotMember
	}
	table, ok := club.Tables[roomSoleID]
	if !ok {
		return map[string]any{"roomRuleInfo": "{}"}, nil
	}
	return map[string]any{"roomRuleInfo": tableRuleJSON(table)}, nil
}

func tableRuleJSON(table model.ClubTable) string {
	rule := make(map[string]any, len(table.Rule)+3)
	for key, value := range table.Rule {
		rule[key] = value
	}
	rule["rate"] = table.Rate
	rule["commissionRate"] = table.Rate
	rule["waterRate"] = table.Rate
	encoded, _ := jsonMarshal(rule)
	return encoded
}

// SaveRoomRule 处理 1125 / 1132：保存单张牌桌参数（与 1155x 等价）。
// 1132 只带 roomType、不带抽水比例，这种情况下要沿用牌桌原有比例，不能把 rate 写回 0。
func (s *Service) SaveRoomRule(userID, clubID int64, roomSoleID string, patch map[string]any) (map[string]any, error) {
	rate := 0.0
	if value, ok := patch["rate"].(float64); ok {
		rate = value
	} else if value, ok := patch["bankerWaterRate"].(float64); ok {
		rate = value
	}
	if rate == 0 {
		if club, ok := s.clubOf(clubID); ok {
			if table, ok := club.Tables[roomSoleID]; ok {
				rate = table.Rate
			}
		}
	}
	gameCode := ""
	if value, ok := patch["gameCode"].(string); ok {
		gameCode = value
	}
	return s.SaveTable(userID, TableInput{
		ClubID: clubID, RoomSoleID: roomSoleID, GameCode: gameCode, Rate: rate, Rule: patch,
	})
}

// RoomSettings 处理 1146：开房设置（群主支付/带分入场）。
func (s *Service) RoomSettings(userID, clubID int64) (map[string]any, error) {
	club, ok := s.clubOf(clubID)
	if !ok {
		return nil, ErrClubNotFound
	}
	if _, ok := memberOf(club, userID); !ok {
		return nil, ErrNotMember
	}
	return map[string]any{"isOwnerPay": club.IsOwnerPay, "isDaiScore": club.IsDaiScore}, nil
}

// SaveRoomSettings 处理 1147。
func (s *Service) SaveRoomSettings(userID, clubID int64, isOwnerPay, isDaiScore int) error {
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if club.OwnerID != userID && current.Position < 1 {
			return ErrNoPermission
		}
		club.IsOwnerPay = isOwnerPay
		club.IsDaiScore = isDaiScore
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// SetDaiScore 处理 1149：设置带分门槛。
func (s *Service) SetDaiScore(userID, clubID, daiScore int64) error {
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		if club.OwnerID != userID && current.Position < 1 {
			return ErrNoPermission
		}
		club.DaiScore = daiScore
		state.Clubs[idKey(clubID)] = club
		return nil
	})
}

// DaiScore 处理 1150：读取带分门槛。
func (s *Service) DaiScore(userID, clubID int64) (map[string]any, error) {
	club, ok := s.clubOf(clubID)
	if !ok {
		return nil, ErrClubNotFound
	}
	if _, ok := memberOf(club, userID); !ok {
		return nil, ErrNotMember
	}
	return map[string]any{"daiScore": club.DaiScore}, nil
}

// ==================== 合并俱乐部（1170~1176 / 1181 / 1127） ====================

// ApplyMerge 处理 1170：申请加入/申请解散（这里落成一条待审申请）。
func (s *Service) ApplyMerge(userID, currentClubID, otherClubID int64, applyType int) error {
	return s.store.Update(func(state *store.State) error {
		target := currentClubID
		if otherClubID > 0 {
			target = otherClubID
		}
		club, ok := state.Clubs[idKey(target)]
		if !ok {
			return ErrClubNotFound
		}
		if _, ok := memberOf(club, userID); !ok && club.OwnerID != userID {
			return ErrNotMember
		}
		if club.Applies == nil {
			club.Applies = make(map[string]model.ClubApply)
		}
		club.NextApplyID++
		club.Applies[idKey(club.NextApplyID)] = model.ClubApply{
			ID: club.NextApplyID, UserID: userID, Type: applyType,
			Status: 0, CreatedAt: s.now().UTC(),
		}
		state.Clubs[idKey(target)] = club
		return nil
	})
}

// ApproveMerge 处理 1171：同意/拒绝合并申请。
func (s *Service) ApproveMerge(userID, applyID, supClubID, subClubID int64, status int) (map[string]any, error) {
	err := s.store.Update(func(state *store.State) error {
		sup, ok := state.Clubs[idKey(supClubID)]
		if !ok {
			return ErrClubNotFound
		}
		if sup.OwnerID != userID {
			current, ok := memberOf(sup, userID)
			if !ok || current.Position < 2 {
				return ErrNoPermission
			}
		}
		if status == 1 {
			sub, ok := state.Clubs[idKey(subClubID)]
			if !ok {
				return ErrClubNotFound
			}
			sub.MergeID = supClubID
			sub.MergeRate = sup.MergeRate
			state.Clubs[idKey(subClubID)] = sub
		}
		if applyID > 0 {
			if apply, ok := sup.Applies[idKey(applyID)]; ok {
				apply.Status = status
				sup.Applies[idKey(applyID)] = apply
			}
		}
		state.Clubs[idKey(supClubID)] = sup
		return nil
	})
	if err != nil {
		return nil, err
	}
	return map[string]any{"repeatMember": "[]"}, nil
}

// ResolveMerge 处理 1172：副俱乐部同意/拒绝合并。
func (s *Service) ResolveMerge(userID, mergeID, subClubID, supClubID int64, status int) error {
	return s.store.Update(func(state *store.State) error {
		sub, ok := state.Clubs[idKey(subClubID)]
		if !ok {
			return ErrClubNotFound
		}
		if sub.OwnerID != userID {
			current, ok := memberOf(sub, userID)
			if !ok || current.Position < 2 {
				return ErrNoPermission
			}
		}
		if status == 1 {
			sub.MergeID = supClubID
		} else if sub.MergeID == supClubID {
			sub.MergeID = 0
		}
		state.Clubs[idKey(subClubID)] = sub
		return nil
	})
}

// MergeInfo 处理 1173：合并信息与合并申请列表。
func (s *Service) MergeInfo(userID, clubID int64) (map[string]any, error) {
	var result map[string]any
	var resultErr error
	s.store.View(func(state *store.State) {
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			resultErr = ErrClubNotFound
			return
		}
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		mergeInfo := map[string]any{
			"supClubId": club.MergeID, "rate": club.MergeRate,
			"isDelegate": club.MergeAccount, "clubId": club.ID, "clubName": club.Name,
		}
		applyList := make([]map[string]any, 0)
		subList := make([]map[string]any, 0)
		for _, other := range state.Clubs {
			if other.MergeID == club.ID {
				subList = append(subList, map[string]any{
					"clubId": other.ID, "clubName": other.Name, "rate": club.MergeRate,
				})
			}
			if other.MergeID == club.ID || other.ID == club.MergeID {
				applyList = append(applyList, map[string]any{
					"clubMergeApplyId": other.ID, "sup_clubId": club.ID, "sub_clubId": other.ID,
					"clubName": other.Name, "status": 0,
				})
			}
		}
		result = map[string]any{
			"mergeInfo":      toJSON(mergeInfo),
			"mergeApplyInfo": toJSON(applyList),
			"subClubList":    toJSON(subList),
		}
	})
	return result, resultErr
}

// MergeMembers 处理 1174：合并后的成员（关联成员）列表。
func (s *Service) MergeMembers(userID, clubID, toUserID int64, pageNo int, subClubID int64) (map[string]any, error) {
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
		if _, ok := memberOf(club, userID); !ok {
			resultErr = ErrNotMember
			return
		}
		items := make([]map[string]any, 0)
		for _, target := range state.Clubs {
			if target.ID != club.ID && target.MergeID != club.ID && club.MergeID != target.ID {
				continue
			}
			for _, member := range target.Members {
				if member.Status != 1 {
					continue
				}
				if toUserID > 0 && member.UserID != toUserID {
					continue
				}
				account := state.Users[idKey(member.UserID)]
				items = append(items, map[string]any{
					"playerId": member.UserID, "nickName": account.NickName, "head": account.Head,
					"gold": account.Gold, "clubId": target.ID, "clubName": target.Name,
					"position": member.Position, "subClubId": target.ID,
				})
			}
		}
		const pageSize = 20
		start := pageNo * pageSize
		if start > len(items) {
			start = len(items)
		}
		end := start + pageSize
		if end > len(items) {
			end = len(items)
		}
		totalPage := 0
		if len(items) > 0 {
			totalPage = (len(items) + pageSize - 1) / pageSize
		}
		result = map[string]any{
			"items": toJSON(items[start:end]),
			"pageSize": pageSize, "pageNo": pageNo, "totalPage": totalPage,
		}
	})
	return result, resultErr
}

// SetMergeRate 处理 1175：设置合并返点。
func (s *Service) SetMergeRate(userID, mergeID, supClubID int64, rate float64) error {
	if rate < 0 || rate > 0.5 {
		return ErrInvalidInput
	}
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(supClubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID != userID {
			current, ok := memberOf(club, userID)
			if !ok || current.Position < 2 {
				return ErrNoPermission
			}
		}
		club.MergeRate = rate
		state.Clubs[idKey(supClubID)] = club
		return nil
	})
}

// SetMergeDelegate 处理 1176：开启/关闭合并代收。
func (s *Service) SetMergeDelegate(userID, mergeID, supClubID, subClubID int64, delegate int) error {
	return s.store.Update(func(state *store.State) error {
		club, ok := state.Clubs[idKey(supClubID)]
		if !ok {
			return ErrClubNotFound
		}
		if club.OwnerID != userID {
			current, ok := memberOf(club, userID)
			if !ok || current.Position < 2 {
				return ErrNoPermission
			}
		}
		club.MergeAccount = delegate
		state.Clubs[idKey(supClubID)] = club
		return nil
	})
}

// ClubQuery 处理 1181：查询目标玩家是否已在俱乐部（合并用）。
func (s *Service) ClubQuery(userID, clubID, toUserID int64) (map[string]any, error) {
	club, ok := s.clubOf(clubID)
	if !ok {
		return nil, ErrClubNotFound
	}
	if _, ok := memberOf(club, userID); !ok {
		return nil, ErrNotMember
	}
	result := map[string]any{"inClub": 0, "clubId": 0, "clubName": ""}
	if member, ok := club.Members[idKey(toUserID)]; ok && member.Status == 1 {
		result["inClub"] = 1
		result["clubId"] = club.ID
		result["clubName"] = club.Name
	}
	for _, other := range stateClubs(s) {
		if member, ok := other.Members[idKey(toUserID)]; ok && member.Status == 1 {
			result["inClub"] = 1
			result["clubId"] = other.ID
			result["clubName"] = other.Name
			break
		}
	}
	return map[string]any{"result": toJSON(result)}, nil
}

func stateClubs(s *Service) []model.Club {
	clubs := make([]model.Club, 0)
	s.store.View(func(state *store.State) {
		for _, club := range state.Clubs {
			clubs = append(clubs, club)
		}
	})
	return clubs
}

// Permission 处理 1178：读取俱乐部权限（目前只有"隐藏分数"）。
func (s *Service) Permission(userID, clubID int64) (map[string]any, error) {
	club, ok := s.clubOf(clubID)
	if !ok {
		return nil, ErrClubNotFound
	}
	if _, ok := memberOf(club, userID); !ok {
		return nil, ErrNotMember
	}
	return map[string]any{"closeScoreInfo": club.CloseScoreInfo}, nil
}

// SetCloseScoreInfo 处理 1177：俱乐部"隐藏分数"开关。
func (s *Service) SetCloseScoreInfo(userID, clubID int64, closeScoreInfo int) (map[string]any, error) {
	var result int
	err := s.store.Update(func(state *store.State) error {
		clubID = s.resolveClubID(state, userID, clubID)
		club, ok := state.Clubs[idKey(clubID)]
		if !ok {
			return ErrClubNotFound
		}
		current, ok := memberOf(club, userID)
		if !ok {
			return ErrNotMember
		}
		value := club.CloseScoreInfo
		if closeScoreInfo >= 0 && (club.OwnerID == userID || current.Position >= 1) {
			club.CloseScoreInfo = closeScoreInfo
			value = closeScoreInfo
			state.Clubs[idKey(clubID)] = club
		}
		result = value
		return nil
	})
	if err != nil {
		return nil, err
	}
	// 客户端 1178 读 closeScoreInfo，1177 只回 code，这里两个都带上。
	return map[string]any{"closeScoreInfo": result}, nil
}

// RecordVideoDetail 处理 1302：按 uniqueCode 查单局回放明细。
func (s *Service) RecordVideoDetail(userID int64, uniqueCode, gameCode string) (map[string]any, error) {
	items := make([]map[string]any, 0)
	s.store.View(func(state *store.State) {
		for _, record := range state.Records[idKey(userID)] {
			if uniqueCode != "" && record.UniqueCode != uniqueCode {
				continue
			}
			if gameCode != "" && record.GameCode != gameCode {
				continue
			}
			items = append(items, map[string]any{
				"id":           len(items) + 1,
				"currentBaNo":  record.BaNum,
				"videoContent": "",
			})
		}
	})
	return map[string]any{"RESULT": toJSON(items)}, nil
}

// CustomerService 处理 1300：客服列表（俱乐部里没有配置客服时返回空数组，客户端不会报错）。
func (s *Service) CustomerService(userID, clubID int64) (map[string]any, error) {
	items := make([]map[string]any, 0)
	if clubID > 0 {
		if club, ok := s.clubOf(clubID); ok {
			if member, ok := memberOf(club, userID); ok && club.OwnerID > 0 && member.Status == 1 {
				if ownerAccount, ok := s.accountOf(club.OwnerID); ok && ownerAccount.WeChatID != "" {
					items = append(items, map[string]any{
						"serviceNumber": ownerAccount.WeChatID, "servicerType": 1,
					})
				}
			}
		}
	}
	return map[string]any{"customerServiceList": items}, nil
}

func (s *Service) accountOf(userID int64) (model.User, bool) {
	var account model.User
	ok := false
	s.store.View(func(state *store.State) {
		account, ok = state.Users[idKey(userID)]
	})
	return account, ok
}

// DiamondRanking 处理 1127：钻石排行（按成员钻石降序）。
func (s *Service) DiamondRanking() (map[string]any, error) {
	type entry struct {
		userID int64
		name   string
		head   string
		diamond int64
	}
	list := make([]entry, 0)
	s.store.View(func(state *store.State) {
		for _, user := range state.Users {
			list = append(list, entry{userID: user.ID, name: user.NickName, head: user.Head, diamond: user.Diamond})
		}
	})
	sort.Slice(list, func(i, j int) bool { return list[i].diamond > list[j].diamond })
	if len(list) > 50 {
		list = list[:50]
	}
	items := make([]map[string]any, 0, len(list))
	for index, item := range list {
		items = append(items, map[string]any{
			"rank": index + 1, "userId": item.userID, "nickName": item.name,
			"head": item.head, "diamond": item.diamond,
		})
	}
	return map[string]any{"rankingInfo": toJSON(items)}, nil
}

// ==================== 房间列表（1153） ====================

// RoomList 处理 1153：真实牌桌列表（含房号/玩法/人数）。
func (s *Service) RoomList(userID, clubID int64) (map[string]any, error) {
	contents, err := s.Rooms(userID, clubID)
	if err != nil {
		return nil, err
	}
	var rooms []map[string]any
	if err := jsonUnmarshal(contents, &rooms); err != nil {
		return nil, err
	}
	items := make([]map[string]any, 0, len(rooms))
	for _, room := range rooms {
		items = append(items, map[string]any{
			"roomId": room["roomId"], "roomSoleId": room["roomSoleId"],
			"gameCode": room["gameCode"], "maxPlayer": room["maxPlayer"],
			"currentPlayers": room["currentPlayers"], "currentBaNo": room["currentBaNo"],
			"ruleInfo": room["ruleInfo"], "rate": room["rate"],
		})
	}
	return map[string]any{"size": len(items), "RESULT": toJSON(items)}, nil
}
