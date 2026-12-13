package user

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"golang.org/x/crypto/bcrypt"

	"xixiangfeng.local/server/internal/model"
	"xixiangfeng.local/server/internal/store"
)

var (
	ErrInvalidInput       = errors.New("invalid user input")
	ErrUsernameExists     = errors.New("username already exists")
	ErrInvalidCredentials = errors.New("invalid username or password")
	ErrUserNotFound       = errors.New("user not found")
)

type Service struct {
	store     *store.Store
	hashCost  int
	dummyHash []byte
	now       func() time.Time
}

func NewService(data *store.Store, hashCost int) (*Service, error) {
	if hashCost == 0 {
		hashCost = bcrypt.DefaultCost
	}
	dummyHash, err := bcrypt.GenerateFromPassword([]byte("dummy-password-for-timing"), hashCost)
	if err != nil {
		return nil, err
	}
	return &Service{store: data, hashCost: hashCost, dummyHash: dummyHash, now: time.Now}, nil
}

func (s *Service) Register(username, password, nickname, head string, sex int) (model.PublicUser, error) {
	username = strings.TrimSpace(username)
	if !validUsername(username) || len(password) < 8 || len(password) > 72 || !validSex(sex) || !validHead(head) {
		return model.PublicUser{}, ErrInvalidInput
	}
	nickname = strings.TrimSpace(nickname)
	if nickname == "" {
		nickname = username
	}
	if !validNickname(nickname) {
		return model.PublicUser{}, ErrInvalidInput
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), s.hashCost)
	if err != nil {
		return model.PublicUser{}, err
	}

	var created model.User
	err = s.store.Update(func(state *store.State) error {
		for _, existing := range state.Users {
			if strings.EqualFold(existing.Username, username) {
				return ErrUsernameExists
			}
		}
		state.NextUserID++
		created = model.User{
			ID:           state.NextUserID,
			Username:     username,
			PasswordHash: string(hash),
			NickName:     nickname,
			Head:         head,
			Sex:          sex,
			InviteCode:   state.NextUserID,
			CreatedAt:    s.now().UTC(),
		}
		state.Users[userKey(created.ID)] = created
		return nil
	})
	if err != nil {
		return model.PublicUser{}, err
	}
	return created.Public(), nil
}

func (s *Service) Login(username, password string) (model.PublicUser, error) {
	username = strings.TrimSpace(username)
	var account model.User
	found := false
	s.store.View(func(state *store.State) {
		for _, candidate := range state.Users {
			if strings.EqualFold(candidate.Username, username) {
				account = candidate
				found = true
				return
			}
		}
	})
	hash := s.dummyHash
	if found {
		hash = []byte(account.PasswordHash)
	}
	if bcrypt.CompareHashAndPassword(hash, []byte(password)) != nil || !found {
		return model.PublicUser{}, ErrInvalidCredentials
	}
	return account.Public(), nil
}

func (s *Service) WeChatLogin(code, nickname, head string, sex int) (model.PublicUser, error) {
	code = strings.TrimSpace(code)
	if code == "" || len(code) > 256 || !validSex(sex) || !validHead(head) {
		return model.PublicUser{}, ErrInvalidInput
	}
	nickname = strings.TrimSpace(nickname)
	if nickname == "" {
		nickname = "微信玩家"
	}
	if !validNickname(nickname) {
		return model.PublicUser{}, ErrInvalidInput
	}

	// 本地复刻环境不调用微信远端接口；授权码仅用于生成稳定的本地测试身份。
	digest := sha256.Sum256([]byte("xixiangfeng-local-wechat\x00" + code))
	wechatID := hex.EncodeToString(digest[:])
	var result model.User
	err := s.store.Update(func(state *store.State) error {
		for _, existing := range state.Users {
			if existing.WeChatID == wechatID {
				result = existing
				return nil
			}
		}
		state.NextUserID++
		result = model.User{
			ID:         state.NextUserID,
			Username:   "wx_" + wechatID[:16],
			WeChatID:   wechatID,
			NickName:   nickname,
			Head:       head,
			Sex:        sex,
			InviteCode: state.NextUserID,
			CreatedAt:  s.now().UTC(),
		}
		state.Users[userKey(result.ID)] = result
		return nil
	})
	if err != nil {
		return model.PublicUser{}, err
	}
	return result.Public(), nil
}

// WeChatLoginByOpenID 走真实微信授权：按 openid 建号或复用已有账号，并同步最新昵称/头像。
func (s *Service) WeChatLoginByOpenID(openid, nickname, head string, sex int) (model.PublicUser, error) {
	openid = strings.TrimSpace(openid)
	if openid == "" || len(openid) > 128 {
		return model.PublicUser{}, ErrInvalidInput
	}
	nickname = strings.TrimSpace(nickname)
	if nickname == "" {
		nickname = "微信玩家"
	}
	if !validNickname(nickname) {
		nickname = "微信玩家"
	}
	if !validHead(head) {
		head = ""
	}
	if !validSex(sex) {
		sex = 0
	}

	var result model.User
	err := s.store.Update(func(state *store.State) error {
		for _, existing := range state.Users {
			if existing.WeChatID == openid {
				existing.NickName = nickname
				existing.Head = head
				existing.Sex = sex
				state.Users[userKey(existing.ID)] = existing
				result = existing
				return nil
			}
		}
		state.NextUserID++
		result = model.User{
			ID:         state.NextUserID,
			Username:   "wx_" + openid,
			WeChatID:   openid,
			NickName:   nickname,
			Head:       head,
			Sex:        sex,
			InviteCode: state.NextUserID,
			CreatedAt:  s.now().UTC(),
		}
		state.Users[userKey(result.ID)] = result
		return nil
	})
	if err != nil {
		return model.PublicUser{}, err
	}
	return result.Public(), nil
}

func (s *Service) Get(id int64) (model.PublicUser, error) {
	var result model.User
	found := false
	s.store.View(func(state *store.State) {
		result, found = state.Users[userKey(id)]
	})
	if !found {
		return model.PublicUser{}, ErrUserNotFound
	}
	return result.Public(), nil
}

func validUsername(username string) bool {
	length := utf8.RuneCountInString(username)
	if length < 3 || length > 64 {
		return false
	}
	return strings.IndexFunc(username, func(r rune) bool {
		return unicode.IsSpace(r) || unicode.IsControl(r)
	}) == -1
}

func validNickname(nickname string) bool {
	length := utf8.RuneCountInString(nickname)
	return length >= 1 && length <= 32 && strings.IndexFunc(nickname, unicode.IsControl) == -1
}

func validHead(head string) bool {
	return len(head) <= 512 && strings.IndexFunc(head, unicode.IsControl) == -1
}

func validSex(sex int) bool {
	return sex == 0 || sex == 1
}

func userKey(id int64) string {
	return strconv.FormatInt(id, 10)
}
