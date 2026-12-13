package record

import (
	"strconv"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/store"
)

type Page struct {
	Results   []model.Record `json:"RESULT"`
	PageSize  int            `json:"pageSize"`
	PageNo    int            `json:"pageNo"`
	TotalPage int            `json:"totalPage"`
}

type Service struct {
	store *store.Store
}

func NewService(data *store.Store) *Service {
	return &Service{store: data}
}

func (s *Service) List(userID int64, pageNo, pageSize int, gameCode string) Page {
	if pageNo < 0 {
		pageNo = 0
	}
	if pageSize <= 0 {
		pageSize = 20
	}
	if pageSize > 100 {
		pageSize = 100
	}
	records := make([]model.Record, 0)
	s.store.View(func(state *store.State) {
		stored := state.Records[strconv.FormatInt(userID, 10)]
		for index := len(stored) - 1; index >= 0; index-- {
			if gameCode == "" || stored[index].GameCode == gameCode {
				records = append(records, stored[index])
			}
		}
	})
	totalPage := 0
	if len(records) > 0 {
		totalPage = (len(records) + pageSize - 1) / pageSize
	}
	start := pageNo * pageSize
	if start > len(records) {
		start = len(records)
	}
	end := start + pageSize
	if end > len(records) {
		end = len(records)
	}
	return Page{Results: records[start:end], PageSize: pageSize, PageNo: pageNo, TotalPage: totalPage}
}
