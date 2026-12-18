package model

import (
	"strings"
	"time"
)

type User struct {
	ID           int64     `json:"id"`
	Username     string    `json:"username"`
	PasswordHash string    `json:"passwordHash"`
	WeChatID     string    `json:"wechatId,omitempty"`
	NickName     string    `json:"nickName"`
	Head         string    `json:"head"`
	Sex          int       `json:"sex"`
	Diamond      int64     `json:"diamond"`
	RoomCard     int64     `json:"roomCard"`
	Gold         int64     `json:"gold"`
	InviteCode   int64     `json:"inviteCode"`
	CreatedAt    time.Time `json:"createdAt"`
}

type PublicUser struct {
	ID         int64  `json:"userId"`
	Username   string `json:"username,omitempty"`
	NickName   string `json:"nickName"`
	Head       string `json:"head"`
	Sex        int    `json:"sex"`
	Diamond    int64  `json:"diamond"`
	RoomCard   int64  `json:"roomCard"`
	Gold       int64  `json:"gold"`
	InviteCode int64  `json:"inviteCode"`
}

func (u User) Public() PublicUser {
	return PublicUser{
		ID:         u.ID,
		Username:   u.Username,
		NickName:   u.NickName,
		Head:       u.Head,
		Sex:        u.Sex,
		Diamond:    u.Diamond,
		RoomCard:   u.RoomCard,
		Gold:       u.Gold,
		InviteCode: u.InviteCode,
	}
}

// WeChatApp 是一个端（Android/iOS/H5）的微信开放平台应用参数。
type WeChatApp struct {
	AppID        string `json:"appId"`
	Secret       string `json:"secret"`
	UniversalLink string `json:"universalLink"` // iOS 专用：微信授权回跳的 universal link（https 域名）
}

// WeChatConfig 是微信登录配置，管理后台可改，存进数据文件后即时生效。
type WeChatConfig struct {
	Enabled bool      `json:"enabled"`
	Android WeChatApp `json:"android"`
	IOS     WeChatApp `json:"ios"`
	Web     WeChatApp `json:"web"`
}

// AppFor 按客户端平台取对应参数，未知平台回落到 H5 配置。
func (c WeChatConfig) AppFor(platform string) WeChatApp {
	switch strings.ToLower(strings.TrimSpace(platform)) {
	case "android":
		return c.Android
	case "ios":
		return c.IOS
	default:
		return c.Web
	}
}

type Notice struct {
	Enabled bool   `json:"enabled"`
	Notice  string `json:"notice"`
}

type NoticeConfig struct {
	Maintenance Notice `json:"maintenance"`
	ForceUpdate Notice `json:"forceUpdate"`
}

type Mail struct {
	ID        int64     `json:"id"`
	Title     string    `json:"title"`
	Content   string    `json:"content"`
	Received  bool      `json:"received"`
	CreatedAt time.Time `json:"createdAt"`
}

type ClubMember struct {
	UserID    int64     `json:"userId"`
	Position  int       `json:"position"`
	Status    int       `json:"status"`
	CreatedAt time.Time `json:"createdAt"`
	// WaterRate 是代理返点比例（0 表示不是代理），对应客户端 1108 的 waterRate 字段。
	WaterRate float64 `json:"waterRate,omitempty"`
	// InviteCode 是代理邀请码，-1 表示不是代理。
	InviteCode int64 `json:"inviteCode,omitempty"`
}

// ClubApply 是俱乐部申请单：Type=0 入群申请，Type=1 合并/解散申请（客户端 1170）。
type ClubApply struct {
	ID        int64     `json:"id"`
	UserID    int64     `json:"userId"`
	Type      int       `json:"type"`
	Status    int       `json:"status"`
	Remark    string    `json:"remark,omitempty"`
	CreatedAt time.Time `json:"createdAt"`
}

// ClubScoreOp 是俱乐部里的上分/下分流水，1140 上分记录、1157 分数统计都读它。
type ClubScoreOp struct {
	ID         int64     `json:"id"`
	OperatorID int64     `json:"operatorId"`
	TargetID   int64     `json:"targetId"`
	GoodsType  int       `json:"goodsType"`
	Amount     int64     `json:"amount"`
	Up         bool      `json:"up"`
	// Before / After 是被操作者操作前后的分数，客户端 1153 分数通知要显示这两个值。
	Before    int64     `json:"before"`
	After     int64     `json:"after"`
	CreatedAt time.Time `json:"createdAt"`
}

// ClubRakeOp 是牌桌抽水流水（1159 抽水记录）。
type ClubRakeOp struct {
	ID        int64     `json:"id"`
	RoomID    string    `json:"roomId"`
	UserID    int64     `json:"userId"`
	Amount    int64     `json:"amount"`
	CreatedAt time.Time `json:"createdAt"`
}

// ClubExtractOp 是代理提取流水（1141 提取、1142 提取记录）。
type ClubExtractOp struct {
	ID        int64     `json:"id"`
	UserID    int64     `json:"userId"`
	Amount    int64     `json:"amount"`
	CreatedAt time.Time `json:"createdAt"`
}

type Club struct {
	ID      int64  `json:"id"`
	Name    string `json:"clubName"`
	Icon    string `json:"clubIcon"`
	Notice  string `json:"clubInfo"`
	OwnerID int64  `json:"ownerId"`
	Members map[string]ClubMember `json:"members"`
	// Tables 是俱乐部创建人配置过的牌桌，按 roomSoleId 索引；没配置过的牌桌走默认玩法参数。
	Tables map[string]ClubTable `json:"tables,omitempty"`
	// RakeTotal 是该俱乐部累计抽水（结算时按 rakePercent 从赢家收益里抽成）。
	RakeTotal int64 `json:"rakeTotal"`
	// ExtraSeq 是"添加牌桌"追加牌桌的自增序号。
	ExtraSeq  int       `json:"extraSeq"`
	CreatedAt time.Time `json:"createdAt"`

	// 以下是俱乐部管理面板（申请/上分/代理/合并/抽水/战绩）用到的数据。
	Applies      map[string]ClubApply `json:"applies,omitempty"`
	ScoreOps     []ClubScoreOp        `json:"scoreOps,omitempty"`
	RakeOps      []ClubRakeOp         `json:"rakeOps,omitempty"`
	Extracts     []ClubExtractOp      `json:"extracts,omitempty"`
	Records      []Record             `json:"records,omitempty"`
	NextApplyID  int64                `json:"nextApplyId,omitempty"`
	NextOpID     int64                `json:"nextOpId,omitempty"`
	IsOwnerPay   int                  `json:"isOwnerPay,omitempty"`
	IsDaiScore   int                  `json:"isDaiScore,omitempty"`
	DaiScore     int64                `json:"daiScore,omitempty"`
	MergeID      int64                `json:"mergeId,omitempty"`
	MergeRate    float64              `json:"mergeRate,omitempty"`
	MergeAccount int                  `json:"mergeAccount,omitempty"`
	// CloseScoreInfo 是 1177 的"隐藏分数"开关（1=隐藏普通成员看到的分数）。
	CloseScoreInfo int `json:"closeScoreInfo,omitempty"`
}

// ClubTable 是俱乐部里一张牌桌的参数配置（对应客户端 1152 切换玩法 / 1155x 修改参数）。
type ClubTable struct {
	RoomSoleID string `json:"roomSoleId"`
	RoomID     string `json:"roomId"`
	GameCode   string `json:"gameCode"`
	Enabled    bool   `json:"enabled"`
	MaxPlayer  int    `json:"maxPlayer"`
	Rule       map[string]any `json:"rule"`
	// Rate 是抽水比例（0~1 的小数，如 0.07 表示 7%），结算时从赢家收益里扣除。
	Rate      float64   `json:"rate"`
	UpdatedBy int64     `json:"updatedBy"`
	UpdatedAt time.Time `json:"updatedAt"`
}

type ClubListItem struct {
	ID        int64  `json:"id"`
	ClubName  string `json:"clubName"`
	ClubIcon  string `json:"clubIcon"`
	PlayerNum int    `json:"playerNum"`
	RoomSize  int    `json:"roomSize"`
	OwnerID   int64  `json:"ownerId"`
	OwnerName string `json:"ownerName"`
	OwnerHead string `json:"ownerHead"`
	MergeFlag int    `json:"mergeFlag"`
}

type GameServer struct {
	GameCode     int    `json:"gameCode"`
	IP           string `json:"ip"`
	Port         int    `json:"port"`
	Zone         string `json:"zone"`
	RoomIDPrefix string `json:"room_id_prefix"`
	Visible      bool   `json:"visible"`
}

type RecordPlayer struct {
	PlayerID   int64  `json:"playerId"`
	PlayerName string `json:"playerName"`
	GameScore  int64  `json:"gameScore"`
}

type Record struct {
	RoomID        string         `json:"roomId"`
	GameCode      string         `json:"gameCode"`
	RoomSoleID    string         `json:"roomSoleId"`
	UniqueCode    string         `json:"uniqueCode"`
	RoomType      int            `json:"roomType"`
	BaNum         int            `json:"baNum"`
	CreateTime    int64          `json:"createTime"`
	PlayerArrInfo []RecordPlayer `json:"playerArrInfo"`
}
