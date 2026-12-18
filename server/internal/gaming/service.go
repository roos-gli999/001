package gaming

import (
	"encoding/json"
	"fmt"
	"math/rand"
	"strings"
	"sync"
	"time"

	"xixiangfeng.local/server/internal/model"
)

// Error 是牌桌层可回传给客户端的业务错误，Code 直接作为协议 code 下发。
type Error struct {
	Code int
	Msg  string
}

func (e *Error) Error() string { return e.Msg }

func badRequest(msg string) error { return &Error{Code: 400, Msg: msg} }

// Pusher 把一条服务端推送写到指定玩家的连接上（玩家离线时为无操作）。
type Pusher interface {
	Push(userID int64, cmd string, data map[string]any)
}

// gameRule 是每种玩法在俱乐部房间里的固定牌桌规格。
type gameRule struct {
	maxPlayer int
	difen     int
	baNum     int
	minBet    int
	maxBet    int
	startNum  int
	cardNum   int
}

var botNames = []string{"阿强", "小美", "老王", "阿珍", "铁牛"}

// RoomPlayer 是牌桌上的一个座位。
type RoomPlayer struct {
	UserID int64
	Name   string
	Head   string
	Score  int
	Bot    bool
	Sit    int
}

// Room 是一张俱乐部牌桌的内存会话，按房间号聚合。
type Room struct {
	ID       string
	ClubID   int64
	GameCode string
	OwnerID  int64
	Rule     gameRule
	Players  []*RoomPlayer
	BaNo     int
	Phase    string // waiting / playing
	game     *xiapaiGame
	sss      *sssGame
	pdk      *pdkGame
	bz       *bzGame
	mj       *mjGame
	button   int
	timer    *time.Timer
	seq      int
	// RakeRate 是这张牌桌的抽水比例（0~1，来自俱乐部牌桌配置），结算时从赢家收益里按比例抽成。
	RakeRate float64
	// lastRecordScore 记录每个座位上一次落"战绩"时的累计分，用于算单局输赢。
	lastRecordScore map[int64]int
}

type Service struct {
	mu        sync.Mutex
	pusher    Pusher
	rooms     map[string]*Room
	rng       *rand.Rand
	tableSpec func(clubID int64, roomID string) (TableSpec, bool)
	rakeSink  func(clubID int64, amount int)
	recordSink func(clubID int64, rec model.Record)
	// autoBots 只给回归测试打开：正式服进桌不补机器人、人不满不开局。
	autoBots bool
}

// SetAutoFillBots 打开/关闭"进桌补机器人自动开局"。正式服保持关闭，测试环境显式打开。
func (s *Service) SetAutoFillBots(enabled bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.autoBots = enabled
}

func NewService(pusher Pusher) *Service {
	return &Service{
		pusher: pusher,
		rooms:  make(map[string]*Room),
		rng:    rand.New(rand.NewSource(time.Now().UnixNano())),
	}
}

func (s *Service) push(userID int64, command string, data map[string]any) {
	if s.pusher == nil || userID <= 0 {
		return
	}
	s.pusher.Push(userID, command, data)
}

// Handle 处理所有牌局相关的 17xx 协议。调用方保证 user 已登录。
func (s *Service) Handle(user model.PublicUser, command string, payload json.RawMessage) (any, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	switch command {
	case "1706":
		var input struct {
			RoomID string `json:"roomId"`
			ClubID int64  `json:"clubId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.join(user, input.RoomID, input.ClubID, "xiapai")
	case "3706":
		var input struct {
			RoomID string `json:"roomId"`
			ClubID int64  `json:"clubId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.join(user, input.RoomID, input.ClubID, "shisanshui")
	case "6712":
		var input struct {
			RoomID string `json:"roomId"`
			ClubID int64  `json:"clubId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.join(user, input.RoomID, input.ClubID, "paodekuai")
	case "1405":
		var input struct {
			RoomID string `json:"roomId"`
			ClubID int64  `json:"clubId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.join(user, input.RoomID, input.ClubID, "baozi")
	case "1212":
		var input struct {
			RoomID string `json:"roomId"`
			ClubID int64  `json:"clubId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.join(user, input.RoomID, input.ClubID, "mahjong")
	case "1708":
		return s.leave(user.ID)
	case "1715":
		var input struct {
			CallCardScore int `json:"callCardScore"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, badRequest("叫牌分数无效")
		}
		return s.call(user.ID, input.CallCardScore)
	case "1718":
		var input struct {
			BetScore int `json:"betScore"`
		}
		if err := json.Unmarshal(payload, &input); err != nil {
			return nil, badRequest("跟注分数无效")
		}
		return s.follow(user.ID, input.BetScore)
	case "1720":
		return s.fold(user.ID, false)
	case "1726":
		var input struct {
			RoomID string `json:"roomId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.reconnect(user, input.RoomID)
	case "1730":
		var input struct {
			ToUserID int64 `json:"toUserId"`
		}
		_ = json.Unmarshal(payload, &input)
		return s.playerInfo(user.ID, input.ToUserID)
	case "1732":
		return s.refreshPoint(user.ID)
	case "1733":
		return s.fold(user.ID, true)
	case "1735":
		return s.advanceCall(user.ID)
	case "1736":
		return s.clubMembers(user.ID)
	case "1737":
		return map[string]any{"code": 0}, nil
	case "1739":
		return s.currentCallScore(user.ID)
	case "3708", "1214":
		return s.leave(user.ID)
	}
	if isShiSanShuiCommand(command) {
		return s.handleShiSanShui(user.ID, command, payload)
	}
	if isPaoDeKuaiCommand(command) {
		return s.handlePaoDeKuai(user.ID, command, payload)
	}
	if isBaoZiCommand(command) {
		return s.handleBaoZi(user.ID, command, payload)
	}
	if isMahjongCommand(command) {
		return s.handleMahjong(user.ID, command, payload)
	}
	return nil, nil
}

// Handles 判断协议号是否属于牌局层。
func Handles(command string) bool {
	switch command {
	case "1706", "1708", "1715", "1718", "1720", "1726",
		"1730", "1732", "1733", "1735", "1736", "1737", "1739":
		return true
	case "3706", "3708", "6712", "1405", "1212", "1214": // 各玩法进房/退出命令，先于各自白名单被 Handle 捕获
		return true
	}
	// 各玩法自己的对局命令，具体白名单在各自的实现文件里维护。
	return isShiSanShuiCommand(command) || isPaoDeKuaiCommand(command) ||
		isBaoZiCommand(command) || isMahjongCommand(command)
}

func (s *Service) join(user model.PublicUser, roomID string, clubID int64, gameCode string) (any, error) {
	roomID = strings.TrimSpace(roomID)
	if roomID == "" {
		return nil, badRequest("房间号不能为空")
	}
	r := s.rooms[roomID]
	if r == nil {
		r = &Room{
			ID:       roomID,
			ClubID:   clubID,
			GameCode: gameCodeOfRoom(roomID),
			OwnerID:  user.ID,
			Players:  make([]*RoomPlayer, 0, 4),
		}
		if gameCode != "" {
			r.GameCode = gameCode
		}
		r.Rule = ruleFor(r.GameCode)
		if r.Rule.maxPlayer == 0 {
			r.Rule = ruleFor("xiapai")
		}
		s.rooms[roomID] = r
	}
	if r.ClubID == 0 && clubID != 0 {
		r.ClubID = clubID
	}
	// 俱乐部创建人配置过的牌桌：用牌桌自己的参数与抽水比例覆盖默认规格。
	s.applyTableSpec(r)
	existing := r.playerByUserID(user.ID)
	if existing == nil {
		// 正式上线规则：牌桌按人数开局，人没坐满就不再塞机器人占位。
		if len(r.Players) >= r.Rule.maxPlayer && r.Rule.maxPlayer > 0 {
			return nil, badRequest("房间已满")
		}
		if r.Phase == "playing" {
			// 对局进行中有人新入座：本局作废重开，避免新玩家看不到牌。
			s.abortGame(r)
		}
		r.Players = append(r.Players, &RoomPlayer{
			UserID: user.ID,
			Name:   user.NickName,
			Head:   user.Head,
			Bot:    false,
			Sit:    r.nextSit(),
		})
	}
	if r.Phase != "playing" {
		if s.autoBots {
			// 回归测试用：测试环境允许补机器人开局（正式服默认关闭）。
			r.fillBots(s.rng)
			s.scheduleRound(r, 800*time.Millisecond)
		} else if r.humanCount() >= r.startNum() {
			// 正式上线规则：真人坐满开局人数才开局；人不够就停在等待阶段，等后面的人进来再触发。
			s.scheduleRound(r, 800*time.Millisecond)
		}
	}
	return r.enterPayload(), nil
}

// enterPayload 是各玩法进房响应：平铺字段 + info_room 嵌套结构，兼容不同面板的读取方式。
func (r *Room) enterPayload() map[string]any {
	payload := r.joinPayload()
	payload["status"] = 2
	payload["lastStepTime"] = time.Now().UnixNano() / int64(time.Millisecond)
	payload["currentTime"] = time.Now().UnixNano() / int64(time.Millisecond)
	info := r.reconnectPayload(0)
	payload["info_room"] = info["info_room"]
	if r.GameCode == "shisanshui" {
		// 十三水面板进房后会直接拿这条响应调 Callback1721，里面会做 msg.countdown > 0 比较，
		// 少字段就是「attempt to compare number with nil」，牌桌打不开。刚进房即未开始阶段。
		payload["currRound"] = 0
		payload["countdown"] = 0
	}
	return payload
}

// gameCodeOfRoom 依据俱乐部房号前缀推断玩法：club/service.go 里房号形如
// 100000 + gameIndex*15 + index，gameIndex 顺序为 xiapai/baozi/paodekuai/mahjong/shisanshui。
func gameCodeOfRoom(roomID string) string {
	order := []string{"xiapai", "baozi", "paodekuai", "mahjong", "shisanshui"}
	id := 0
	for _, ch := range roomID {
		if ch < '0' || ch > '9' {
			continue
		}
		id = id*10 + int(ch-'0')
		if id > 1<<30 {
			id = 0
		}
	}
	if id <= 0 {
		return "xiapai"
	}
	index := (id % 100) - 1
	if index < 0 {
		index = 0
	}
	group := index / 15
	if group < 0 || group >= len(order) {
		return "xiapai"
	}
	return order[group]
}

func (s *Service) leave(userID int64) (any, error) {
	for roomID, r := range s.rooms {
		player := r.playerByUserID(userID)
		if player == nil {
			continue
		}
		r.removePlayer(userID)
		for _, other := range r.Players {
			s.push(other.UserID, "1709", map[string]any{"code": 0, "userId": userID})
		}
		if r.humanCount() == 0 {
			s.abortGame(r)
			delete(s.rooms, roomID)
		}
		break
	}
	return map[string]any{"code": 0}, nil
}

// Disconnect 在连接断开时把玩家从牌桌移除。
func (s *Service) Disconnect(userID int64) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.leaveLocked(userID)
}

func (s *Service) leaveLocked(userID int64) {
	for roomID, r := range s.rooms {
		if r.playerByUserID(userID) == nil {
			continue
		}
		r.removePlayer(userID)
		for _, other := range r.Players {
			s.push(other.UserID, "1709", map[string]any{"code": 0, "userId": userID})
		}
		if r.humanCount() == 0 {
			s.abortGame(r)
			delete(s.rooms, roomID)
		}
		return
	}
}

func (r *Room) playerByUserID(userID int64) *RoomPlayer {
	for _, p := range r.Players {
		if p.UserID == userID {
			return p
		}
	}
	return nil
}

func (r *Room) removePlayer(userID int64) {
	for i, p := range r.Players {
		if p.UserID == userID {
			r.Players = append(r.Players[:i], r.Players[i+1:]...)
			return
		}
	}
}

func (r *Room) humanCount() int {
	count := 0
	for _, p := range r.Players {
		if !p.Bot {
			count++
		}
	}
	return count
}

// startNum 是本桌开局需要的真人座位数（来自玩法配置 startNum）。
// 正式上线不补机器人，人不够就一直停在等待阶段。
func (r *Room) startNum() int {
	start := r.Rule.startNum
	if start <= 0 {
		start = r.Rule.maxPlayer
	}
	if start <= 0 {
		start = 2
	}
	return start
}

func (r *Room) nextSit() int {
	used := make(map[int]bool, len(r.Players))
	for _, p := range r.Players {
		used[p.Sit] = true
	}
	for i := 0; i < r.Rule.maxPlayer; i++ {
		if !used[i] {
			return i
		}
	}
	return len(r.Players)
}

func (r *Room) fillBots(rng *rand.Rand) {
	target := r.Rule.maxPlayer
	if r.GameCode != "xiapai" {
		target = r.Rule.startNum
	}
	for len(r.Players) < target {
		index := len(r.Players)
		name := botNames[index%len(botNames)]
		r.Players = append(r.Players, &RoomPlayer{
			UserID: -int64(index + 1),
			Name:   name,
			Bot:    true,
			Sit:    r.nextSit(),
		})
	}
	if len(r.Players) > r.Rule.maxPlayer {
		r.Players = r.Players[:r.Rule.maxPlayer]
	}
}

func (r *Room) playerInfo() []map[string]any {
	items := make([]map[string]any, 0, len(r.Players))
	for _, p := range r.Players {
		status := 1
		if r.Phase == "playing" {
			status = 2
		}
		items = append(items, map[string]any{
			"userId":       p.UserID,
			"nickName":     p.Name,
			"icon":         p.Head,
			"sitDownIndex": p.Sit,
			"score":        p.Score,
			"status":       status,
			"onlineStatus": 0,
			"sex":          0,
			"seat":         p.Sit,
		})
	}
	return items
}

func (r *Room) ruleInfoJSON() string {
	playTypes := []string{}
	if r.GameCode == "paodekuai" {
		playTypes = append(playTypes, "YINGCALL")
	}
	info := map[string]any{
		"difen":          r.Rule.difen,
		"baNum":          r.Rule.baNum,
		"minBetNum":      r.Rule.minBet,
		"maxBetNum":      r.Rule.maxBet,
		"startNum":       r.Rule.startNum,
		"maxUserNum":     r.Rule.maxPlayer,
		"cardNum":        r.Rule.cardNum,
		"playerNum":      r.Rule.startNum,
		"gameUserNum":    r.Rule.maxPlayer,
		"baseScore":      r.Rule.difen,
		"playTypes":      playTypes,
		"payType":        0,
		"startScore":     0,
		"rate":           r.RakeRate,
		"yingCall":       false,
		"isGuipai":       false,
		"twoIstwenty":    false,
		"zhadanMax":      true,
		"roomSoleId":     r.ID,
		"roomType":       1,
		"isMustOwnerPay": 0,
		"isDaiFen":       0,
		"trusteeship":    false,
		"notSamllCard":   0,
		// 跑得快面板(ShengSiDuGamePanel 1284/1288)会直接读这三个字段做位运算与文案，
		// 缺一个就是「attempt to perform arithmetic on a nil value」，整个牌桌面板打不开。
		"canVoice":          0,
		"bigWinnerMinScore": 0,
		"isShowCardNum":     1,
		"callPoliceNum":     0,
		"firstOut":          2,
	}
	encoded, _ := json.Marshal(info)
	return string(encoded)
}

// roomStatus 是客户端认定的房间状态：0=未开始/等待，1=准备，2=游戏中，3=结算，4=结束。
// 客户端把 1~3 当成“牌局进行中”，此时点退出会直接被本地拦下来提示“不允许退出”，
// 所以未开局必须回 0，否则等桌阶段退不出房间。
func (r *Room) roomStatus() int {
	if r.Phase == "playing" {
		return 2
	}
	return 0
}

func (r *Room) joinPayload() map[string]any {
	return map[string]any{
		"code":          0,
		"roomId":        r.ID,
		"roomToken":     "",
		"displayRoomId": r.ID,
		"roomType":      1,
		"roomStatus":    r.roomStatus(),
		"owner":         r.OwnerID,
		"currentBaNo":   r.BaNo,
		"playerInfo":    r.playerInfo(),
		"ruleInfo":      r.ruleInfoJSON(),
		"clubId":        r.ClubID,
		"roomClubId":    r.ClubID,
		"serverTime":    time.Now().Unix(),
	}
}

func (s *Service) scheduleRound(r *Room, delay time.Duration) {
	if r.timer != nil {
		r.timer.Stop()
	}
	seq := r.seq
	r.timer = time.AfterFunc(delay, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		if r.seq != seq || s.rooms[r.ID] != r {
			return
		}
		if r.Phase == "playing" {
			return
		}
		// 正式上线规则：真人不足开局人数就只等待，不再补机器人开局。
		if !s.autoBots && r.humanCount() < r.startNum() {
			r.Phase = "waiting"
			return
		}
		// 上一局已结束：先把每个座位的输赢落成俱乐部战绩，再开下一局。
		s.recordRound(r)
		// 每局开始前刷新一次牌桌规格，管理后台改完底分/局数后下一局即生效。
		r.Rule = ruleFor(r.GameCode)
		s.applyTableSpec(r)
		switch r.GameCode {
		case "xiapai":
			s.startXiapaiRound(r)
		case "shisanshui":
			s.startShiSanShuiRound(r)
		case "paodekuai":
			s.startPaoDeKuaiRound(r)
		case "baozi":
			s.startBaoZiRound(r)
		case "mahjong":
			s.startMahjongRound(r)
		}
	})
}

func (s *Service) abortGame(r *Room) {
	if r.timer != nil {
		r.timer.Stop()
		r.timer = nil
	}
	r.seq++
	if r.game != nil {
		if r.game.Timer != nil {
			r.game.Timer.Stop()
		}
		r.game.Over = true
		r.game = nil
	}
	if r.sss != nil {
		r.sss.stopGame()
		r.sss = nil
	}
	if r.pdk != nil {
		r.pdk.stopGame()
		r.pdk = nil
	}
	if r.bz != nil {
		r.bz.stopGame()
		r.bz = nil
	}
	if r.mj != nil {
		r.mj.stopGame()
		r.mj = nil
	}
	r.Phase = "waiting"
}

func (s *Service) roomOfUser(userID int64) (*Room, *RoomPlayer) {
	for _, r := range s.rooms {
		if p := r.playerByUserID(userID); p != nil {
			return r, p
		}
	}
	return nil, nil
}

func (s *Service) playerInfo(userID, toUserID int64) (any, error) {
	r, me := s.roomOfUser(userID)
	if r == nil || me == nil {
		return nil, badRequest("不在牌桌中")
	}
	if toUserID == 0 {
		toUserID = userID
	}
	target := r.playerByUserID(toUserID)
	if target == nil {
		return nil, badRequest("该玩家不在牌桌中")
	}
	return map[string]any{
		"code":           0,
		"toUserIp":       "",
		"toUserHead":     target.Head,
		"toUserNickName": target.Name,
		"toUserLocation": "",
	}, nil
}

func (s *Service) clubMembers(userID int64) (any, error) {
	r, me := s.roomOfUser(userID)
	if r == nil || me == nil {
		return map[string]any{"code": 0, "clubManberInfos": "null"}, nil
	}
	users := make([]map[string]any, 0, len(r.Players))
	for _, p := range r.Players {
		users = append(users, map[string]any{"userId": p.UserID, "nickName": p.Name})
	}
	payload := map[string]any{"code": 0, "clubId": r.ClubID, "userArr": users}
	encoded, _ := json.Marshal(payload)
	return map[string]any{"code": 0, "clubManberInfos": string(encoded)}, nil
}

func (s *Service) reconnect(user model.PublicUser, roomID string) (any, error) {
	r := s.rooms[roomID]
	if r == nil {
		if roomID = s.roomIDOfUser(user.ID); roomID == "" {
			return nil, badRequest("房间不存在")
		}
		r = s.rooms[roomID]
		if r == nil {
			return nil, badRequest("房间不存在")
		}
	}
	if r.playerByUserID(user.ID) == nil {
		return nil, badRequest("不在牌桌中")
	}
	return r.reconnectPayload(user.ID), nil
}

func (s *Service) roomIDOfUser(userID int64) string {
	if r, _ := s.roomOfUser(userID); r != nil {
		return r.ID
	}
	return ""
}

func (s *Service) currentCallScore(userID int64) (any, error) {
	r, me := s.roomOfUser(userID)
	if r == nil || me == nil || r.game == nil {
		return map[string]any{"code": 0, "callCardScore": 0}, nil
	}
	return map[string]any{"code": 0, "callCardScore": r.game.CurrentBet}, nil
}

func (s *Service) refreshPoint(userID int64) (any, error) {
	r, me := s.roomOfUser(userID)
	if r == nil || me == nil || r.game == nil {
		return map[string]any{"code": 0, "point": 0}, nil
	}
	seat := r.game.seatByUserID(userID)
	if seat == nil {
		return map[string]any{"code": 0, "point": 0}, nil
	}
	return map[string]any{"code": 0, "point": scoreHand(seat.Holds, false, true).Score}, nil
}

func (s *Service) advanceCall(userID int64) (any, error) {
	r, seat := s.gameSeatOf(userID)
	if r == nil || seat == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.game
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	seat.AdvanceBet = true
	if game.Turn == seat.Index {
		s.performCall(r, game, seat, r.Rule.minBet)
	}
	return map[string]any{"code": 0}, nil
}

func (s *Service) gameSeatOf(userID int64) (*Room, *xiapaiSeat) {
	r, p := s.roomOfUser(userID)
	if r == nil || p == nil || r.game == nil {
		return nil, nil
	}
	return r, r.game.seatByUserID(userID)
}

func (s *Service) call(userID int64, amount int) (any, error) {
	r, seat := s.gameSeatOf(userID)
	if r == nil || seat == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.game
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	if game.Turn != seat.Index {
		return nil, badRequest("还没轮到你操作")
	}
	if !game.AwaitingBet {
		return nil, badRequest("当前不是叫牌阶段")
	}
	if amount < r.Rule.minBet || amount > r.Rule.maxBet {
		return nil, badRequest("叫牌分数超出范围")
	}
	s.performCall(r, game, seat, amount)
	return map[string]any{"code": 0}, nil
}

func (s *Service) follow(userID int64, amount int) (any, error) {
	r, seat := s.gameSeatOf(userID)
	if r == nil || seat == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.game
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	if game.Turn != seat.Index {
		return nil, badRequest("还没轮到你操作")
	}
	if game.AwaitingBet || game.CurrentBet <= 0 {
		return nil, badRequest("当前不是跟注阶段")
	}
	if amount > 0 && amount != game.CurrentBet {
		return nil, badRequest("跟注分数必须等于当前叫牌分数")
	}
	s.performFollow(r, game, seat)
	return map[string]any{"code": 0}, nil
}

func (s *Service) fold(userID int64, advance bool) (any, error) {
	r, seat := s.gameSeatOf(userID)
	if r == nil || seat == nil {
		return nil, badRequest("不在牌局中")
	}
	game := r.game
	if game.Over {
		return nil, badRequest("本局已结束")
	}
	if advance {
		seat.AdvanceFold = true
		if game.Turn != seat.Index {
			return map[string]any{"code": 0, "point": scoreHand(seat.Holds, false, true).Score}, nil
		}
	} else if game.Turn != seat.Index {
		return nil, badRequest("还没轮到你操作")
	}
	s.performFold(r, game, seat)
	return map[string]any{"code": 0, "point": scoreHand(seat.Holds, false, true).Score}, nil
}

// roomReconnectPayload 组装 1726 断线重连快照。
func (r *Room) reconnectPayload(userID int64) map[string]any {
	info := map[string]any{
		"roomId":        r.ID,
		"roomToken":     "",
		"roomType":      1,
		"roomStatus":    r.roomStatus(),
		"owner":         r.OwnerID,
		"currentBaNo":   r.BaNo,
		"ruleInfo":      r.ruleInfoJSON(),
		"playerInfo":    r.playerInfo(),
		"displayRoomId": r.ID,
		"clubId":        r.ClubID,
		"roomClubId":    r.ClubID,
	}
	payload := map[string]any{
		"code":           0,
		"status":         2,
		"roomStatus":     r.roomStatus(),
		"info_room":      info,
		"currentBaNo":    r.BaNo,
		"lastStepTime":   time.Now().UnixNano() / int64(time.Millisecond),
		"currentTime":    time.Now().UnixNano() / int64(time.Millisecond),
		"clubId":         r.ClubID,
		"advanceDirCard": 0,
	}
	if r.game != nil {
		game := r.game
		cards := make([]map[string]any, 0, len(game.Seats))
		bets := make([]map[string]any, 0, len(game.Seats))
		for _, seat := range game.Seats {
			visible := seat.Holds
			if len(visible) > 1 {
				visible = visible[1:]
			}
			own := ""
			if seat.UserID == userID {
				own = formatCards(seat.Holds)
			}
			cards = append(cards, map[string]any{
				"totalBetNum":  seat.TotalBet,
				"userId":       seat.UserID,
				"handCardSize": len(seat.Holds),
				"isDisCard":    seat.Folded,
				"mingCardInfo": formatCards(visible),
				"handCards":    own,
				"point":        scoreHand(seat.Holds, false, true).Score,
				"revealed":     true,
			})
			bets = append(bets, map[string]any{
				"userId":      seat.UserID,
				"totalBetNum": seat.TotalBet,
				"betInfo":     []map[string]any{{"score": seat.TotalBet}},
			})
		}
		payload["info_card"] = cards
		payload["betInfoArr"] = bets
		payload["callUserId"] = game.seatUserID(game.CallerSeat)
		payload["doUserId"] = game.seatUserID(game.Turn)
		payload["doScore"] = game.CurrentBet
		payload["calculatedTime"] = time.Now().UnixNano() / int64(time.Millisecond)
	}
	return payload
}

func (r *Room) String() string {
	return fmt.Sprintf("room=%s game=%s ba=%d", r.ID, r.GameCode, r.BaNo)
}
