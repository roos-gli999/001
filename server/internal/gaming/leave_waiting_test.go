package gaming

import (
	"testing"

	"xixiangfeng.local/server/internal/model"
)

// TestWaitingRoomStatusAndLeave：人不够没开局时，房间状态必须是 0（未开始），
// 各玩法的退桌命令要能正常把人移出牌桌——客户端靠 roomStatus 判断能否退出，
// 回了 1~3 会被客户端本地拦成“当前游戏不允许退出”。
func TestWaitingRoomStatusAndLeave(t *testing.T) {
	cases := []struct {
		game     string
		joinCmd  string
		leaveCmd string
		roomID   string
	}{
		{"xiapai", "1706", "1708", "100101"},
		{"paodekuai", "6712", "6714", "100301"},
		{"shisanshui", "3706", "3708", "100401"},
		{"baozi", "1405", "1408", "100201"},
		{"mahjong", "1212", "1214", "100501"},
	}
	for _, item := range cases {
		pusher := &recordingPusher{}
		service := NewService(pusher)
		user := model.PublicUser{ID: 2001, NickName: "等待中玩家"}
		reply, err := service.Handle(user, item.joinCmd, []byte(`{"roomId":"`+item.roomID+`","clubId":100001}`))
		if err != nil {
			t.Fatalf("%s join failed: %v", item.game, err)
		}
		payload, ok := reply.(map[string]any)
		if !ok {
			t.Fatalf("%s join 返回类型异常: %T", item.game, reply)
		}
		if status, _ := payload["roomStatus"].(int); status != 0 {
			t.Fatalf("%s 等待阶段 roomStatus=%v，期望 0", item.game, payload["roomStatus"])
		}
		leave, err := service.Handle(user, item.leaveCmd, nil)
		if err != nil {
			t.Fatalf("%s leave failed: %v", item.game, err)
		}
		leavePayload, ok := leave.(map[string]any)
		if !ok || leavePayload["code"] != 0 {
			t.Fatalf("%s 退桌被拒: %#v", item.game, leave)
		}
		// 退桌后房间应已清空：再进一次只有自己一个人。
		again, err := service.Handle(user, item.joinCmd, []byte(`{"roomId":"`+item.roomID+`","clubId":100001}`))
		if err != nil {
			t.Fatalf("%s rejoin failed: %v", item.game, err)
		}
		rejoin, _ := again.(map[string]any)
		if players, ok := rejoin["playerInfo"].([]map[string]any); ok && len(players) != 1 {
			t.Fatalf("%s 退桌后重进人数=%d，期望 1", item.game, len(players))
		}
	}
}
