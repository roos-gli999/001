package auth

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"
)

var (
	ErrInvalidToken = errors.New("invalid token")
	ErrExpiredToken = errors.New("token expired")
	ErrTokenType    = errors.New("wrong token type")
)

type TokenType string

const (
	AccessToken  TokenType = "access"
	RefreshToken TokenType = "refresh"
)

type Claims struct {
	UserID    int64     `json:"sub"`
	Type      TokenType `json:"typ"`
	IssuedAt  int64     `json:"iat"`
	ExpiresAt int64     `json:"exp"`
	Nonce     string    `json:"jti"`
}

type Token struct {
	Value     string
	ExpiresAt time.Time
}

type Pair struct {
	Access           Token
	Refresh          Token
	AccessExpiresIn  int64
	RefreshExpiresIn int64
}

type Manager struct {
	secret     []byte
	accessTTL  time.Duration
	refreshTTL time.Duration
	now        func() time.Time
}

func NewManager(secret []byte, accessTTL, refreshTTL time.Duration) (*Manager, error) {
	if len(secret) == 0 {
		secret = make([]byte, 32)
		if _, err := rand.Read(secret); err != nil {
			return nil, fmt.Errorf("generate token secret: %w", err)
		}
	}
	if len(secret) < 32 {
		return nil, fmt.Errorf("token secret must contain at least 32 bytes")
	}
	if accessTTL <= 0 || refreshTTL <= 0 {
		return nil, fmt.Errorf("token lifetimes must be positive")
	}
	return &Manager{
		secret:     append([]byte(nil), secret...),
		accessTTL:  accessTTL,
		refreshTTL: refreshTTL,
		now:        time.Now,
	}, nil
}

func (m *Manager) IssuePair(userID int64) (Pair, error) {
	if userID <= 0 {
		return Pair{}, fmt.Errorf("user ID must be positive")
	}
	now := m.now()
	access, err := m.issue(userID, AccessToken, m.accessTTL, now)
	if err != nil {
		return Pair{}, err
	}
	refresh, err := m.issue(userID, RefreshToken, m.refreshTTL, now)
	if err != nil {
		return Pair{}, err
	}
	return Pair{
		Access:           access,
		Refresh:          refresh,
		AccessExpiresIn:  int64(m.accessTTL / time.Second),
		RefreshExpiresIn: int64(m.refreshTTL / time.Second),
	}, nil
}

func (m *Manager) issue(userID int64, tokenType TokenType, ttl time.Duration, now time.Time) (Token, error) {
	nonce := make([]byte, 16)
	if _, err := rand.Read(nonce); err != nil {
		return Token{}, fmt.Errorf("generate token nonce: %w", err)
	}
	claims := Claims{
		UserID:    userID,
		Type:      tokenType,
		IssuedAt:  now.Unix(),
		ExpiresAt: now.Add(ttl).Unix(),
		Nonce:     base64.RawURLEncoding.EncodeToString(nonce),
	}
	payload, err := json.Marshal(claims)
	if err != nil {
		return Token{}, err
	}
	encoded := base64.RawURLEncoding.EncodeToString(payload)
	signature := m.sign(encoded)
	return Token{
		Value:     encoded + "." + base64.RawURLEncoding.EncodeToString(signature),
		ExpiresAt: time.Unix(claims.ExpiresAt, 0),
	}, nil
}

func (m *Manager) Parse(value string, expected TokenType) (Claims, error) {
	if len(value) == 0 || len(value) > 4096 {
		return Claims{}, ErrInvalidToken
	}
	parts := strings.Split(value, ".")
	if len(parts) != 2 {
		return Claims{}, ErrInvalidToken
	}
	suppliedSignature, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil || !hmac.Equal(suppliedSignature, m.sign(parts[0])) {
		return Claims{}, ErrInvalidToken
	}
	payload, err := base64.RawURLEncoding.DecodeString(parts[0])
	if err != nil {
		return Claims{}, ErrInvalidToken
	}
	var claims Claims
	if err := json.Unmarshal(payload, &claims); err != nil || claims.UserID <= 0 || claims.Nonce == "" {
		return Claims{}, ErrInvalidToken
	}
	if claims.Type != expected {
		return Claims{}, ErrTokenType
	}
	if !m.now().Before(time.Unix(claims.ExpiresAt, 0)) {
		return Claims{}, ErrExpiredToken
	}
	return claims, nil
}

func (m *Manager) sign(payload string) []byte {
	mac := hmac.New(sha256.New, m.secret)
	_, _ = mac.Write([]byte(payload))
	return mac.Sum(nil)
}
