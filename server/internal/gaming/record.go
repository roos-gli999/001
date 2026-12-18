package gaming

import (
	"time"

	"xixiangfeng.local/server/internal/model"
)

// SetRecordSink 注入战绩落库函数（服务端启动时接线到俱乐部服务）。
func (s *Service) SetRecordSink(fn func(clubID int64, rec model.Record)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.recordSink = fn
}

// recordRound 在一局结束时把每个座位的本局输赢写成一条战绩。
// 差额基于 Room.lastRecordScore 计算，所以同一张桌连续多局也能得到每局独立的分数。
func (s *Service) recordRound(r *Room) {
	if s.recordSink == nil || r == nil || r.ClubID == 0 || len(r.Players) == 0 {
		return
	}
	if r.lastRecordScore == nil {
		r.lastRecordScore = make(map[int64]int, len(r.Players))
	}
	players := make([]model.RecordPlayer, 0, len(r.Players))
	total := 0
	for _, player := range r.Players {
		delta := player.Score - r.lastRecordScore[player.UserID]
		r.lastRecordScore[player.UserID] = player.Score
		total += delta
		if player.Bot || player.UserID <= 0 {
			continue
		}
		players = append(players, model.RecordPlayer{
			PlayerID:   player.UserID,
			PlayerName: player.Name,
			GameScore:  int64(delta),
		})
	}
	// 全员 0 分（首局开始时/空局）不写记录，避免战绩里出现一堆 0 分流水。
	if len(players) == 0 || total == 0 {
		return
	}
	rec := model.Record{
		RoomID:     r.ID,
		RoomSoleID: r.ID,
		GameCode:   r.GameCode,
		UniqueCode: time.Now().Format("20060102150405"),
		RoomType:   1,
		BaNum:      r.BaNo,
		CreateTime: time.Now().UnixMilli(),
		PlayerArrInfo: players,
	}
	s.recordSink(r.ClubID, rec)
}
