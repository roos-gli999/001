package store

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sync"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/rules"
)

const currentVersion = 1

type State struct {
	Version    int                       `json:"version"`
	NextUserID int64                     `json:"nextUserId"`
	NextClubID int64                     `json:"nextClubId"`
	Users      map[string]model.User     `json:"users"`
	Clubs      map[string]model.Club     `json:"clubs"`
	Mail       map[string][]model.Mail   `json:"mail"`
	Records    map[string][]model.Record `json:"records"`
	Notice     model.NoticeConfig        `json:"notice"`
	Rules      rules.Config              `json:"rules"`
	WeChat     model.WeChatConfig        `json:"wechat"`
	Admin      model.AdminAccount        `json:"admin"`
}

type Store struct {
	mu    sync.RWMutex
	path  string
	state State
}

func NewState() State {
	return State{
		Version:    currentVersion,
		NextUserID: 100000,
		NextClubID: 100000,
		Users:      make(map[string]model.User),
		Clubs:      make(map[string]model.Club),
		Mail:       make(map[string][]model.Mail),
		Records:    make(map[string][]model.Record),
		Notice: model.NoticeConfig{
			Maintenance: model.Notice{Enabled: false},
			ForceUpdate: model.Notice{Enabled: false},
		},
	}
}

func Open(path string) (*Store, error) {
	state := NewState()
	contents, err := os.ReadFile(path)
	switch {
	case err == nil:
		if err := json.Unmarshal(contents, &state); err != nil {
			return nil, fmt.Errorf("decode data file: %w", err)
		}
	case errors.Is(err, os.ErrNotExist):
		contents = nil
	default:
		return nil, fmt.Errorf("read data file: %w", err)
	}
	normalize(&state)
	s := &Store{path: path, state: state}
	if contents == nil {
		if err := s.save(state); err != nil {
			return nil, err
		}
	}
	return s, nil
}

func (s *Store) Path() string {
	return s.path
}

func (s *Store) View(fn func(*State)) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	fn(&s.state)
}

func (s *Store) Update(fn func(*State) error) error {
	s.mu.Lock()
	defer s.mu.Unlock()

	contents, err := json.Marshal(s.state)
	if err != nil {
		return err
	}
	var next State
	if err := json.Unmarshal(contents, &next); err != nil {
		return err
	}
	if err := fn(&next); err != nil {
		return err
	}
	normalize(&next)
	if err := s.save(next); err != nil {
		return err
	}
	s.state = next
	return nil
}

func normalize(state *State) {
	state.Version = currentVersion
	if state.NextUserID < 100000 {
		state.NextUserID = 100000
	}
	if state.NextClubID < 100000 {
		state.NextClubID = 100000
	}
	if state.Users == nil {
		state.Users = make(map[string]model.User)
	}
	if state.Clubs == nil {
		state.Clubs = make(map[string]model.Club)
	}
	if state.Mail == nil {
		state.Mail = make(map[string][]model.Mail)
	}
	if state.Records == nil {
		state.Records = make(map[string][]model.Record)
	}
	for id, club := range state.Clubs {
		if club.Members == nil {
			club.Members = make(map[string]model.ClubMember)
		}
		if club.Tables == nil {
			club.Tables = make(map[string]model.ClubTable)
		}
		if club.Applies == nil {
			club.Applies = make(map[string]model.ClubApply)
		}
		state.Clubs[id] = club
	}
	rules.Normalize(&state.Rules)
}

func (s *Store) save(state State) error {
	directory := filepath.Dir(s.path)
	if err := os.MkdirAll(directory, 0o700); err != nil {
		return fmt.Errorf("create data directory: %w", err)
	}
	contents, err := json.MarshalIndent(state, "", "  ")
	if err != nil {
		return fmt.Errorf("encode data file: %w", err)
	}
	contents = append(contents, '\n')

	temporary, err := os.CreateTemp(directory, ".server-*.tmp")
	if err != nil {
		return fmt.Errorf("create temporary data file: %w", err)
	}
	temporaryPath := temporary.Name()
	defer os.Remove(temporaryPath)
	if err := temporary.Chmod(0o600); err != nil {
		temporary.Close()
		return fmt.Errorf("secure temporary data file: %w", err)
	}
	if _, err := temporary.Write(contents); err != nil {
		temporary.Close()
		return fmt.Errorf("write temporary data file: %w", err)
	}
	if err := temporary.Sync(); err != nil {
		temporary.Close()
		return fmt.Errorf("sync temporary data file: %w", err)
	}
	if err := temporary.Close(); err != nil {
		return fmt.Errorf("close temporary data file: %w", err)
	}
	if err := os.Rename(temporaryPath, s.path); err != nil {
		return fmt.Errorf("replace data file: %w", err)
	}
	return nil
}
