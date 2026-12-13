package auth

import (
	"bytes"
	"errors"
	"strings"
	"testing"
	"time"
)

func TestTokenLifecycle(t *testing.T) {
	manager, err := NewManager(bytes.Repeat([]byte{7}, 32), time.Hour, 24*time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Unix(1_700_000_000, 0)
	manager.now = func() time.Time { return now }

	pair, err := manager.IssuePair(100001)
	if err != nil {
		t.Fatal(err)
	}
	access, err := manager.Parse(pair.Access.Value, AccessToken)
	if err != nil {
		t.Fatalf("parse access token: %v", err)
	}
	if access.UserID != 100001 || access.Type != AccessToken || access.ExpiresAt != now.Add(time.Hour).Unix() {
		t.Fatalf("unexpected access claims: %+v", access)
	}
	if _, err := manager.Parse(pair.Refresh.Value, RefreshToken); err != nil {
		t.Fatalf("parse refresh token: %v", err)
	}
	if _, err := manager.Parse(pair.Access.Value, RefreshToken); !errors.Is(err, ErrTokenType) {
		t.Fatalf("access token accepted as refresh token: %v", err)
	}

	parts := strings.Split(pair.Access.Value, ".")
	if parts[0][0] == 'a' {
		parts[0] = "b" + parts[0][1:]
	} else {
		parts[0] = "a" + parts[0][1:]
	}
	if _, err := manager.Parse(strings.Join(parts, "."), AccessToken); !errors.Is(err, ErrInvalidToken) {
		t.Fatalf("tampered token accepted: %v", err)
	}

	manager.now = func() time.Time { return now.Add(time.Hour + time.Second) }
	if _, err := manager.Parse(pair.Access.Value, AccessToken); !errors.Is(err, ErrExpiredToken) {
		t.Fatalf("expired token accepted: %v", err)
	}
	if _, err := manager.Parse(pair.Refresh.Value, RefreshToken); err != nil {
		t.Fatalf("refresh token expired too early: %v", err)
	}
}

func TestManagerRejectsWeakConfiguration(t *testing.T) {
	if _, err := NewManager([]byte("too-short"), time.Hour, time.Hour); err == nil {
		t.Fatal("short HMAC secret accepted")
	}
	if _, err := NewManager(nil, 0, time.Hour); err == nil {
		t.Fatal("zero access lifetime accepted")
	}
}
