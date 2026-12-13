package notice

import (
	"strconv"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/store"
)

type Service struct {
	store *store.Store
}

func NewService(data *store.Store) *Service {
	return &Service{store: data}
}

func (s *Service) Current() model.NoticeConfig {
	var result model.NoticeConfig
	s.store.View(func(state *store.State) {
		result = state.Notice
	})
	return result
}

func (s *Service) UnreceivedCount(userID int64) int {
	count := 0
	s.store.View(func(state *store.State) {
		for _, mail := range state.Mail[strconv.FormatInt(userID, 10)] {
			if !mail.Received {
				count++
			}
		}
	})
	return count
}
