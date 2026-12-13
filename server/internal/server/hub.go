package server

import (
	"log"
	"sync"
)

// wsHub 维护 userId → 在线连接，供牌桌主动推送使用（同一个账号可能有多条连接）。
type wsHub struct {
	mu    sync.RWMutex
	conns map[int64]map[*wsConnection]struct{}
}

func newWSHub() *wsHub {
	return &wsHub{conns: make(map[int64]map[*wsConnection]struct{})}
}

func (h *wsHub) add(userID int64, conn *wsConnection) {
	h.mu.Lock()
	defer h.mu.Unlock()
	set := h.conns[userID]
	if set == nil {
		set = make(map[*wsConnection]struct{})
		h.conns[userID] = set
	}
	set[conn] = struct{}{}
}

func (h *wsHub) remove(userID int64, conn *wsConnection) {
	h.mu.Lock()
	defer h.mu.Unlock()
	set, ok := h.conns[userID]
	if !ok {
		return
	}
	delete(set, conn)
	if len(set) == 0 {
		delete(h.conns, userID)
	}
}

// Push 实现 gaming.Pusher。
func (h *wsHub) Push(userID int64, command string, data map[string]any) {
	h.mu.RLock()
	conns := make([]*wsConnection, 0, 1)
	for conn := range h.conns[userID] {
		conns = append(conns, conn)
	}
	h.mu.RUnlock()
	if len(conns) == 0 {
		return
	}
	for _, conn := range conns {
		if err := conn.writePush(command, data); err != nil {
			log.Printf("push user=%d cmd=%s conns=%d err=%v", userID, command, len(conns), err)
			continue
		}
	}
}
