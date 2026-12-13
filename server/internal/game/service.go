package game

import "xixiangfeng.local/server/internal/model"

type Service struct {
	servers []model.GameServer
}

func NewService(host string, port int) *Service {
	return &Service{servers: []model.GameServer{
		{GameCode: 1, IP: host, Port: port, Zone: "xiapai", RoomIDPrefix: "1", Visible: false},
		{GameCode: 28, IP: host, Port: port, Zone: "baozi", RoomIDPrefix: "28", Visible: false},
		{GameCode: 29, IP: host, Port: port, Zone: "mahjong", RoomIDPrefix: "29", Visible: false},
		{GameCode: 31, IP: host, Port: port, Zone: "shisanshui", RoomIDPrefix: "31", Visible: false},
		{GameCode: 32, IP: host, Port: port, Zone: "paodekuai", RoomIDPrefix: "32", Visible: false},
	}}
}

func (s *Service) List() []model.GameServer {
	result := make([]model.GameServer, len(s.servers))
	copy(result, s.servers)
	return result
}
