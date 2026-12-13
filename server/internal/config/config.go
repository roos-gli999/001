package config

import (
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

type Config struct {
	Addr        string
	DataFile    string
	TokenSecret []byte
	AccessTTL   time.Duration
	RefreshTTL  time.Duration
	GameHost    string
	GamePort    int
	AdminToken  string
}

func Load() (Config, error) {
	cfg := Config{
		Addr:       envOrDefault("XXF_ADDR", "127.0.0.1:8080"),
		DataFile:   envOrDefault("XXF_DATA_FILE", filepath.Join("data", "server.json")),
		GameHost:   envOrDefault("XXF_GAME_HOST", "127.0.0.1"),
		AdminToken: envOrDefault("XXF_ADMIN_TOKEN", "xixiangfeng-admin-2026"),
		AccessTTL:  2 * time.Hour,
		RefreshTTL: 30 * 24 * time.Hour,
	}
	cfg.TokenSecret = []byte(os.Getenv("XXF_TOKEN_SECRET"))

	var err error
	if value := os.Getenv("XXF_ACCESS_TTL"); value != "" {
		cfg.AccessTTL, err = time.ParseDuration(value)
		if err != nil || cfg.AccessTTL <= 0 {
			return Config{}, fmt.Errorf("XXF_ACCESS_TTL must be a positive duration")
		}
	}
	if value := os.Getenv("XXF_REFRESH_TTL"); value != "" {
		cfg.RefreshTTL, err = time.ParseDuration(value)
		if err != nil || cfg.RefreshTTL <= 0 {
			return Config{}, fmt.Errorf("XXF_REFRESH_TTL must be a positive duration")
		}
	}
	if value := os.Getenv("XXF_GAME_PORT"); value != "" {
		cfg.GamePort, err = strconv.Atoi(value)
		if err != nil || cfg.GamePort < 1 || cfg.GamePort > 65535 {
			return Config{}, fmt.Errorf("XXF_GAME_PORT must be a valid TCP port")
		}
	} else if _, port, splitErr := net.SplitHostPort(cfg.Addr); splitErr == nil {
		cfg.GamePort, _ = strconv.Atoi(port)
	}
	if cfg.GamePort == 0 {
		cfg.GamePort = 8080
	}
	if strings.TrimSpace(cfg.Addr) == "" || strings.TrimSpace(cfg.DataFile) == "" || strings.TrimSpace(cfg.GameHost) == "" {
		return Config{}, fmt.Errorf("address, data file and game host cannot be empty")
	}
	return cfg, nil
}

func envOrDefault(name, fallback string) string {
	if value := os.Getenv(name); value != "" {
		return value
	}
	return fallback
}
