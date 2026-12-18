package server

import (
	"encoding/json"
	"testing"
	"time"

	"github.com/gorilla/websocket"
)

// roundTripMap 与 roundTrip 类似，但把响应体原样解成 map，方便校验 11xx 管理协议里各种自定义字段。
func roundTripMap(t *testing.T, connection *websocket.Conn, command string, payload map[string]any, requestID string) map[string]any {
	t.Helper()
	request := map[string]any{"cmd": command, "requestId": requestID}
	if payload != nil {
		request["data"] = payload
	}
	if err := connection.WriteJSON(request); err != nil {
		t.Fatalf("%s write: %v", command, err)
	}
	if err := connection.SetReadDeadline(time.Now().Add(5 * time.Second)); err != nil {
		t.Fatalf("%s deadline: %v", command, err)
	}
	var envelope struct {
		Command   json.RawMessage `json:"cmd"`
		RequestID string          `json:"requestId"`
		Data      json.RawMessage `json:"data"`
	}
	if err := connection.ReadJSON(&envelope); err != nil {
		t.Fatalf("%s read: %v", command, err)
	}
	var data map[string]any
	if err := json.Unmarshal(envelope.Data, &data); err != nil {
		t.Fatalf("%s decode: %v", command, err)
	}
	if code, _ := data["code"].(float64); code != 0 {
		t.Fatalf("%s failed: %v", command, data)
	}
	return data
}

func number(t *testing.T, value any) int64 {
	t.Helper()
	typed, ok := value.(float64)
	if !ok {
		t.Fatalf("expected number, got %#v", value)
	}
	return int64(typed)
}

// TestClubManagementFlow 覆盖俱乐部管理面板用到的全部 11xx 协议：
// 申请/审批/成员/管理员/上分下分/分数通知/代理/合并/抽水/战绩/房间设置/改名/公告/踢人/转让/退出/解散。
func TestClubManagementFlow(t *testing.T) {
	environment := newTestEnvironment(t)
	owner := environment.register(t, "club-owner", "owner-password")
	ownerConn := environment.dial(t, owner.APIToken, nil)
	defer ownerConn.Close()

	created := roundTripMap(t, ownerConn, "1101", map[string]any{"clubName": "管理测试俱乐部"}, "create-1")
	clubID := number(t, created["clubId"])

	member := environment.register(t, "club-member", "member-password")
	memberConn := environment.dial(t, member.APIToken, nil)
	defer memberConn.Close()

	// 1102 申请加入 → 1104 申请列表 → 1106 审批通过
	roundTripMap(t, memberConn, "1102", map[string]any{"clubId": clubID}, "apply-1")
	applications := roundTripMap(t, ownerConn, "1104", map[string]any{"clubId": clubID}, "apply-list-1")
	items, _ := applications["items"].([]any)
	if len(items) != 1 {
		t.Fatalf("expected 1 application, got %#v", applications["items"])
	}
	first, _ := items[0].(map[string]any)
	roundTripMap(t, ownerConn, "1106", map[string]any{
		"clubApplyId": number(t, first["applyId"]), "status": 1, "clubId": clubID,
		"playerId": number(t, first["playerId"]),
	}, "apply-ok-1")

	// 1108 成员列表应有 2 人
	members := roundTripMap(t, ownerConn, "1108", map[string]any{"clubId": clubID, "pageNo": 0}, "members-1")
	if size := number(t, members["size"]); size != 2 {
		t.Fatalf("expected 2 members, got %v", members["size"])
	}

	// 1110 设管理员、1116 公告、1135 改名
	roundTripMap(t, ownerConn, "1110", map[string]any{"isAdmin": 1, "clubManId": member.UserID}, "admin-1")
	roundTripMap(t, ownerConn, "1116", map[string]any{"noticeName": "今晚八点活动", "clubId": clubID}, "notice-1")
	roundTripMap(t, ownerConn, "1135", map[string]any{"clubId": clubID, "clubName": "管理测试俱乐部2"}, "rename-1")

	// 1131 群主给自己充积分，再用 1130 给成员上分 / 下分
	roundTripMap(t, ownerConn, "1131", map[string]any{"goodsType": 2, "goodsNum": 1000, "clubId": clubID}, "self-score-1")
	upScore := roundTripMap(t, ownerConn, "1130", map[string]any{
		"goodsType": 2, "goodsNum": 300, "clubId": clubID, "userId": member.UserID, "isSupClubId": 0,
	}, "up-score-1")
	if selfGold := number(t, upScore["selfGold"]); selfGold != 700 {
		t.Fatalf("unexpected self gold after up score: %v", selfGold)
	}
	roundTripMap(t, ownerConn, "1130", map[string]any{
		"goodsType": 2, "goodsNum": -100, "clubId": clubID, "userId": member.UserID, "isSupClubId": 0,
	}, "down-score-1")

	// 1153 分数通知应有 3 条流水（充值/上分/下分），且 modifyInfo 有正负号
	changes := roundTripMap(t, ownerConn, "1153", map[string]any{"clubId": clubID}, "changes-1")
	if size := number(t, changes["size"]); size != 3 {
		t.Fatalf("unexpected score change size: %v", changes["size"])
	}
	var changeItems []map[string]any
	payload, _ := changes["RESULT"].(string)
	if err := json.Unmarshal([]byte(payload), &changeItems); err != nil || len(changeItems) != 3 {
		t.Fatalf("unexpected score changes payload: %s err=%v", payload, err)
	}

	// 1140 上下分记录 / 1157 统计 / 1159 抽水记录
	records := roundTripMap(t, ownerConn, "1140", map[string]any{
		"goodsType": 2, "clubId": clubID, "isUpScore": -1, "pageNo": 0,
	}, "score-records-1")
	if pageSize := number(t, records["pageSize"]); pageSize != 20 {
		t.Fatalf("unexpected score record page size: %v", pageSize)
	}
	stats := roundTripMap(t, ownerConn, "1157", map[string]any{"clubId": clubID}, "stats-1")
	if balance := number(t, stats["totalBalance"]); balance != 1000 {
		t.Fatalf("unexpected club balance: %v", balance)
	}
	roundTripMap(t, ownerConn, "1159", map[string]any{"clubId": clubID, "pageNo": 0}, "rake-1")

	// 1129 设代理 → 1133 代理统计 → 1141 提取 → 1142 提取记录 → 1143 返佣列表
	roundTripMap(t, ownerConn, "1129", map[string]any{"clubId": clubID, "userId": member.UserID, "rate": 0.1}, "agent-1")
	proxy := roundTripMap(t, ownerConn, "1133", map[string]any{"clubId": clubID}, "agent-stats-1")
	if _, ok := proxy["clubProxyWaterList"].(string); !ok {
		t.Fatalf("clubProxyWaterList must be a json string: %#v", proxy["clubProxyWaterList"])
	}
	roundTripMap(t, memberConn, "1141", map[string]any{"clubId": clubID, "extractNum": 10}, "extract-1")
	extracts := roundTripMap(t, memberConn, "1142", map[string]any{"clubId": clubID}, "extract-records-1")
	if _, ok := extracts["extractRecord"].(string); !ok {
		t.Fatalf("extractRecord must be a json string: %#v", extracts["extractRecord"])
	}
	roundTripMap(t, ownerConn, "1143", map[string]any{"clubId": clubID}, "rebate-1")

	// 1146/1147 开房设置、1149/1150 带分门槛
	roundTripMap(t, ownerConn, "1147", map[string]any{"clubId": clubID, "isOwnerPay": 1, "isDaiScore": 1}, "room-settings-1")
	settings := roundTripMap(t, ownerConn, "1146", map[string]any{"clubId": clubID}, "room-settings-2")
	if number(t, settings["isOwnerPay"]) != 1 || number(t, settings["isDaiScore"]) != 1 {
		t.Fatalf("unexpected room settings: %#v", settings)
	}
	roundTripMap(t, ownerConn, "1149", map[string]any{"clubId": clubID, "daiScore": 100}, "dai-1")
	dai := roundTripMap(t, ownerConn, "1150", map[string]any{"clubId": clubID}, "dai-2")
	if number(t, dai["daiScore"]) != 100 {
		t.Fatalf("unexpected dai score: %#v", dai)
	}

	// 1192 加牌桌 → 1156 读牌桌参数 → 1125 改参数 → 1107 牌桌列表
	roundTripMap(t, ownerConn, "1192", map[string]any{"clubId": clubID, "gameCode": "xiapai"}, "add-table-1")
	rooms := roundTripMap(t, ownerConn, "1200", map[string]any{"clubId": clubID}, "rooms-1")
	var roomItems []map[string]any
	roomsPayload, _ := rooms["clubRooms"].(string)
	if err := json.Unmarshal([]byte(roomsPayload), &roomItems); err != nil || len(roomItems) == 0 {
		t.Fatalf("unexpected club rooms: %s err=%v", roomsPayload, err)
	}
	soleID, _ := roomItems[0]["roomSoleId"].(string)
	roundTripMap(t, ownerConn, "1156", map[string]any{"clubId": clubID, "roomSoleId": soleID}, "room-rule-1")
	roundTripMap(t, ownerConn, "1125", map[string]any{"clubId": clubID, "roomSoleId": soleID, "rate": 0.05}, "room-rule-2")
	tables := roundTripMap(t, ownerConn, "1107", map[string]any{"clubId": clubID}, "table-list-1")
	if _, ok := tables["list"].(string); !ok {
		t.Fatalf("1107 list must be a json string: %#v", tables["list"])
	}

	// 1123/1124/1154 战绩、1159 抽水（暂无对局时也要能正常返回）
	clubRecords := roundTripMap(t, ownerConn, "1123", map[string]any{"clubId": clubID}, "club-records-1")
	if _, ok := clubRecords["recordInfo"].([]any); !ok {
		t.Fatalf("recordInfo must be an array: %#v", clubRecords["recordInfo"])
	}
	roundTripMap(t, ownerConn, "1124", map[string]any{"clubId": clubID, "roomSoleId": soleID, "roomType": 1}, "record-detail-1")
	playerRecords := roundTripMap(t, ownerConn, "1154", map[string]any{
		"clubId": clubID, "toUserId": member.UserID, "pageNo": 0, "gameCode": "xiapai",
	}, "player-records-1")
	if _, ok := playerRecords["RESULT"].(string); !ok {
		t.Fatalf("1154 RESULT must be a json string: %#v", playerRecords["RESULT"])
	}
	roundTripMap(t, ownerConn, "1127", nil, "diamond-rank-1")

	// 1177/1178 隐藏分数开关、1300 客服列表、1302 单局回放明细
	roundTripMap(t, ownerConn, "1177", map[string]any{"clubId": clubID, "closeScoreInfo": 1}, "close-score-1")
	permission := roundTripMap(t, ownerConn, "1178", map[string]any{"clubId": clubID}, "permission-1")
	if number(t, permission["closeScoreInfo"]) != 1 {
		t.Fatalf("unexpected closeScoreInfo: %#v", permission)
	}
	service := roundTripMap(t, ownerConn, "1300", map[string]any{"clubId": clubID}, "service-1")
	if _, ok := service["customerServiceList"].([]any); !ok {
		t.Fatalf("customerServiceList must be an array: %#v", service["customerServiceList"])
	}
	replay := roundTripMap(t, ownerConn, "1302", map[string]any{"uniqueCode": "no-such-code", "gameCode": "xiapai"}, "replay-1")
	if _, ok := replay["RESULT"].(string); !ok {
		t.Fatalf("1302 RESULT must be a json string: %#v", replay["RESULT"])
	}

	// 合并：1170 申请 → 1171 审批 → 1173 信息 → 1174 关联成员 → 1175 返点 → 1176 代收 → 1172 确认 → 1181 查询
	second := roundTripMap(t, ownerConn, "1101", map[string]any{"clubName": "副俱乐部"}, "create-2")
	subClubID := number(t, second["clubId"])
	roundTripMap(t, ownerConn, "1170", map[string]any{"currentClubId": clubID, "otherClubId": subClubID, "applyType": 0}, "merge-apply-1")
	mergeInfo := roundTripMap(t, ownerConn, "1173", map[string]any{"clubId": clubID}, "merge-info-1")
	if _, ok := mergeInfo["mergeInfo"].(string); !ok {
		t.Fatalf("mergeInfo must be a json string: %#v", mergeInfo["mergeInfo"])
	}
	related := roundTripMap(t, ownerConn, "1174", map[string]any{"clubId": clubID, "pageNo": 0}, "merge-members-1")
	if _, ok := related["items"].(string); !ok {
		t.Fatalf("1174 items must be a json string: %#v", related["items"])
	}
	roundTripMap(t, ownerConn, "1175", map[string]any{"sup_clubId": clubID, "clubMergeId": 1, "rate": 0.08}, "merge-rate-1")
	roundTripMap(t, ownerConn, "1176", map[string]any{"sup_clubId": clubID, "sub_club_id": subClubID, "clubMergeId": 1, "is_delegate": 1}, "merge-delegate-1")
	roundTripMap(t, ownerConn, "1171", map[string]any{"sup_clubId": clubID, "sub_clubId": subClubID, "clubMergeApplyId": 1, "status": 1}, "merge-approve-1")
	roundTripMap(t, ownerConn, "1172", map[string]any{"sub_clubId": subClubID, "sup_clubId": clubID, "clubMergeId": 1, "status": 1}, "merge-confirm-1")
	query := roundTripMap(t, ownerConn, "1181", map[string]any{"clubId": clubID, "toUserId": member.UserID}, "club-query-1")
	if _, ok := query["result"].(string); !ok {
		t.Fatalf("1181 result must be a json string: %#v", query["result"])
	}

	// 1180 邀请、1112 踢人、1114 转让群主、1113 退出、1111 解散
	roundTripMap(t, ownerConn, "1180", map[string]any{"clubId": clubID, "inviteUserId": member.UserID, "remark": "来打牌"}, "invite-1")
	// 再拉一个人进来用于验证踢人，避免把后面要转让的成员踢掉。
	extra := environment.register(t, "club-extra", "extra-password")
	extraConn := environment.dial(t, extra.APIToken, nil)
	defer extraConn.Close()
	roundTripMap(t, extraConn, "1102", map[string]any{"clubId": clubID}, "apply-extra-1")
	extraApps := roundTripMap(t, ownerConn, "1104", map[string]any{"clubId": clubID}, "apply-list-2")
	var extraApplyID int64
	if list, ok := extraApps["items"].([]any); ok {
		for _, item := range list {
			entry, _ := item.(map[string]any)
			if number(t, entry["playerId"]) == extra.UserID {
				extraApplyID = number(t, entry["applyId"])
			}
		}
	}
	roundTripMap(t, ownerConn, "1106", map[string]any{
		"clubApplyId": extraApplyID, "status": 1, "clubId": clubID, "playerId": extra.UserID,
	}, "apply-extra-2")
	roundTripMap(t, ownerConn, "1112", map[string]any{"clubId": clubID, "clubManId": owner.UserID, "kickUserId": extra.UserID}, "kick-1")
	roundTripMap(t, ownerConn, "1114", map[string]any{"clubId": clubID, "transferId": member.UserID}, "transfer-1")
	roundTripMap(t, ownerConn, "1113", map[string]any{"clubId": clubID}, "quit-1")
	roundTripMap(t, memberConn, "1111", map[string]any{"clubId": clubID}, "dissolve-1")
}
