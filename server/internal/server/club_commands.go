package server

import (
	"encoding/json"
	"strings"

	"xixiangfeng.local/server/internal/model"
)

// dispatchClub 处理俱乐部管理相关的全部命令（1104~1181）。
// 客户端 Network/cmd/11xx.lua 里读到的字段，这里逐个回填；command 不属于俱乐部时返回 handled=false。
func (s *Server) dispatchClub(account model.PublicUser, command string, payload json.RawMessage) (any, bool, error) {
	userID := account.ID
	decode := func(target any) error {
		if len(payload) == 0 || string(payload) == "null" {
			return nil
		}
		return json.Unmarshal(payload, target)
	}
	switch command {
	case "1104": // 入群申请列表
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.Applications(userID, input.ClubID)
		return result, true, err
	case "1106": // 审批入群申请
		var input struct {
			ClubApplyID int64 `json:"clubApplyId"`
			Status      int   `json:"status"`
			ClubID      int64 `json:"clubId"`
			PlayerID    int64 `json:"playerId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.DecideApplication(userID, input.ClubID, input.ClubApplyID, input.PlayerID, input.Status); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1107": // 牌桌列表（客户端已注释，保留兼容）
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		contents, err := s.clubs.Rooms(userID, input.ClubID)
		if err != nil {
			return nil, true, err
		}
		return map[string]any{"list": contents}, true, nil
	case "1108": // 成员列表
		var input struct {
			ClubID int64 `json:"clubId"`
			PageNo int   `json:"pageNo"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.Members(userID, input.ClubID, input.PageNo)
		return result, true, err
	case "1110": // 设/取消管理员
		var input struct {
			IsAdmin   int   `json:"isAdmin"`
			ClubManID int64 `json:"clubManId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SetAdmin(userID, input.IsAdmin, input.ClubManID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1111": // 解散俱乐部
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.Dissolve(userID, input.ClubID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1112": // 踢人
		var input struct {
			ClubManID  int64 `json:"clubManId"`
			ClubID     int64 `json:"clubId"`
			KickUserID int64 `json:"kickUserId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.KickMember(userID, input.ClubID, input.ClubManID, input.KickUserID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1113": // 退出俱乐部
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.Quit(userID, input.ClubID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1114": // 转让群主
		var input struct {
			TransferID int64 `json:"transferId"`
			ClubManID  int64 `json:"clubManId"`
			ClubID     int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.TransferOwner(userID, input.ClubID, input.TransferID, input.ClubManID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1116": // 修改公告
		var input struct {
			NoticeName string `json:"noticeName"`
			ClubID     int64  `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SetNotice(userID, input.ClubID, input.NoticeName); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1123": // 俱乐部战绩
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ClubRecords(userID, input.ClubID)
		return result, true, err
	case "1124": // 战绩详情
		var input struct {
			ClubID     int64  `json:"clubId"`
			RoomSoleID string `json:"roomSoleId"`
			RoomType   int    `json:"roomType"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.RecordDetail(userID, input.ClubID, input.RoomSoleID, input.RoomType)
		return result, true, err
	case "1125", "1132": // 修改牌桌参数（ bankers/门槛/人数 ）
		var input map[string]any
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		clubID := toInt64(input["clubId"])
		soleID, _ := input["roomSoleId"].(string)
		if _, err := s.clubs.SaveRoomRule(userID, clubID, soleID, input); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1127": // 钻石排行
		result, err := s.clubs.DiamondRanking()
		return result, true, err
	case "1129": // 设代理返点
		var input struct {
			ClubID int64   `json:"clubId"`
			Rate   float64 `json:"rate"`
			UserID int64   `json:"userId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SetAgent(userID, input.ClubID, input.UserID, input.Rate); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1130": // 上分/下分
		var input struct {
			GoodsType  int   `json:"goodsType"`
			GoodsNum   int64 `json:"goodsNum"`
			ClubID     int64 `json:"clubId"`
			UserID     int64 `json:"userId"`
			IsSupClubID int64 `json:"isSupClubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.AdjustScore(userID, input.ClubID, input.UserID, input.GoodsType, input.GoodsNum, input.IsSupClubID)
		return result, true, err
	case "1131": // 俱乐部整体上分/下分（群主给自己调钻石/积分）
		var input struct {
			GoodsType int   `json:"goodsType"`
			GoodsNum  int64 `json:"goodsNum"`
			ClubID    int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.AdjustSelfScore(userID, input.ClubID, input.GoodsType, input.GoodsNum)
		return result, true, err
	case "1133": // 代理返水统计
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ProxyStat(userID, input.ClubID)
		return result, true, err
	case "1135": // 改俱乐部名
		var input struct {
			ClubID   int64  `json:"clubId"`
			ClubName string `json:"clubName"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.Rename(userID, input.ClubID, input.ClubName); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1140": // 上/下分记录
		var input struct {
			GoodsType int  `json:"goodsType"`
			ClubID    int64 `json:"clubId"`
			IsUpScore int  `json:"isUpScore"`
			PageNo    int  `json:"pageNo"`
			IsSubClub int  `json:"isSubClub"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ScoreRecords(userID, input.ClubID, input.GoodsType, input.IsUpScore, input.PageNo, input.IsSubClub)
		return result, true, err
	case "1141": // 代理提取
		var input struct {
			ClubID     int64 `json:"clubId"`
			ExtractNum int64 `json:"extractNum"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.Extract(userID, input.ClubID, input.ExtractNum)
		return result, true, err
	case "1142": // 提取记录
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ExtractRecords(userID, input.ClubID)
		return result, true, err
	case "1143": // 返佣列表
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.Rebate(userID, input.ClubID)
		return result, true, err
	case "1146": // 开房设置读取
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.RoomSettings(userID, input.ClubID)
		return result, true, err
	case "1147": // 开房设置保存
		var input struct {
			ClubID     int64 `json:"clubId"`
			IsOwnerPay int   `json:"isOwnerPay"`
			IsDaiScore int   `json:"isDaiScore"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SaveRoomSettings(userID, input.ClubID, input.IsOwnerPay, input.IsDaiScore); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1149": // 设置带分门槛
		var input struct {
			ClubID   int64 `json:"clubId"`
			DaiScore int64 `json:"daiScore"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SetDaiScore(userID, input.ClubID, input.DaiScore); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1150": // 读取带分门槛
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.DaiScore(userID, input.ClubID)
		return result, true, err
	case "1153": // 分数变动通知
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ScoreChanges(userID, input.ClubID)
		return result, true, err
	case "1154": // 玩家战绩
		var input struct {
			ClubID     int64  `json:"clubId"`
			ToUserID   int64  `json:"toUserId"`
			StrartTime int64  `json:"strartTime"`
			EndTime    int64  `json:"endTime"`
			PageNo     int    `json:"pageNo"`
			IsSubClub  int    `json:"isSubClub"`
			GameCode   string `json:"gameCode"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.PlayerRecords(userID, input.ClubID, input.ToUserID, input.StrartTime, input.EndTime, input.PageNo, input.IsSubClub, input.GameCode)
		return result, true, err
	case "1156": // 牌桌参数读取
		var input struct {
			ClubID     int64  `json:"clubId"`
			RoomSoleID string `json:"roomSoleId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.RoomRule(userID, input.ClubID, input.RoomSoleID)
		return result, true, err
	case "1157": // 分数统计
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.Stats(userID, input.ClubID)
		return result, true, err
	case "1159": // 抽水记录
		var input struct {
			ClubID int64 `json:"clubId"`
			PageNo int   `json:"pageNo"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.RakeRecords(userID, input.ClubID, input.PageNo)
		return result, true, err
	case "1160": // 邀请进房（客户端上行时回显，服务端主动推送走 gaming 层）
		var input struct {
			FromUserID   int64  `json:"fromUserId"`
			FromUserName string `json:"fromUserName"`
			ClubID       int64  `json:"clubId"`
			RoomID       string `json:"roomId"`
			Token        string `json:"token"`
			Remark       string `json:"remark"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		return map[string]any{}, true, nil
	case "1161": // 踢出牌局中的玩家（由 gaming 层执行，这里只做权限校验）
		var input struct {
			ClubID     int64 `json:"clubId"`
			ToUserID   int64 `json:"toUserId"`
			RoomSoleID string `json:"roomSoleId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if _, err := s.clubs.Info(userID, input.ClubID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1170": // 申请加入/解散
		var input struct {
			CurrentClubID int64 `json:"currentClubId"`
			OtherClubID   int64 `json:"otherClubId"`
			ApplyType     int   `json:"applyType"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.ApplyMerge(userID, input.CurrentClubID, input.OtherClubID, input.ApplyType); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1171": // 合并审批
		var input struct {
			ClubMergeApplyID int64 `json:"clubMergeApplyId"`
			SupClubID        int64 `json:"sup_clubId"`
			SubClubID        int64 `json:"sub_clubId"`
			Status           int   `json:"status"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ApproveMerge(userID, input.ClubMergeApplyID, input.SupClubID, input.SubClubID, input.Status)
		return result, true, err
	case "1172": // 副俱乐部确认合并
		var input struct {
			ClubMergeID int64 `json:"clubMergeId"`
			SubClubID   int64 `json:"sub_clubId"`
			SupClubID   int64 `json:"sup_clubId"`
			Status      int   `json:"status"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.ResolveMerge(userID, input.ClubMergeID, input.SubClubID, input.SupClubID, input.Status); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1173": // 合并信息
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.MergeInfo(userID, input.ClubID)
		return result, true, err
	case "1174": // 关联成员
		var input struct {
			ClubID    int64 `json:"clubId"`
			ToUserID  int64 `json:"toUserId"`
			PageNo    int   `json:"pageNo"`
			SubClubID int64 `json:"sub_clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.MergeMembers(userID, input.ClubID, input.ToUserID, input.PageNo, input.SubClubID)
		return result, true, err
	case "1175": // 合并返点
		var input struct {
			ClubMergeID int64   `json:"clubMergeId"`
			SupClubID   int64   `json:"sup_clubId"`
			Rate        float64 `json:"rate"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SetMergeRate(userID, input.ClubMergeID, input.SupClubID, input.Rate); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1176": // 合并代收开关
		var input struct {
			ClubMergeID int64 `json:"clubMergeId"`
			SupClubID   int64 `json:"sup_clubId"`
			SubClubID   int64 `json:"sub_club_id"`
			IsDelegate  int   `json:"is_delegate"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if err := s.clubs.SetMergeDelegate(userID, input.ClubMergeID, input.SupClubID, input.SubClubID, input.IsDelegate); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1177": // 隐藏分数开关
		var input struct {
			ClubID         int64 `json:"clubId"`
			CloseScoreInfo int   `json:"closeScoreInfo"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.SetCloseScoreInfo(userID, input.ClubID, input.CloseScoreInfo)
		return result, true, err
	case "1180": // 邀请成员
		var input struct {
			ClubID       int64  `json:"clubId"`
			InviteUserID int64  `json:"inviteUserId"`
			Remark       string `json:"remark"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		if _, err := s.clubs.Info(userID, input.ClubID); err != nil {
			return nil, true, err
		}
		return map[string]any{}, true, nil
	case "1181": // 查询玩家所在俱乐部
		var input struct {
			ClubID   int64 `json:"clubId"`
			ToUserID int64 `json:"toUserId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.ClubQuery(userID, input.ClubID, input.ToUserID)
		return result, true, err
	case "1300": // 客服列表
		var input struct {
			ClubID int64 `json:"clubId"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.CustomerService(userID, input.ClubID)
		return result, true, err
	case "1302": // 单局回放/战绩详情
		var input struct {
			UniqueCode string `json:"uniqueCode"`
			GameCode   string `json:"gameCode"`
		}
		if err := decode(&input); err != nil {
			return nil, true, errInvalidRequest
		}
		result, err := s.clubs.RecordVideoDetail(userID, input.UniqueCode, input.GameCode)
		return result, true, err
	}
	return nil, false, nil
}

func toInt64(value any) int64 {
	switch typed := value.(type) {
	case float64:
		return int64(typed)
	case int64:
		return typed
	case int:
		return int64(typed)
	case string:
		typed = strings.TrimSpace(typed)
		var parsed int64
		for _, char := range typed {
			if char < '0' || char > '9' {
				return 0
			}
			parsed = parsed*10 + int64(char-'0')
		}
		return parsed
	}
	return 0
}
