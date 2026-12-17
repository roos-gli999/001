local Event = require "events"
local json = require "cjson"

require "Common.define"
require "Common.functions"
require "Common.GameEvent"
require "Logic.SoundManager"
require "Logic.UIManager"
require "Logic.Network"
local luaConfig = require "Common.LuaAppConfig"
local userData = require "Common.UserData"
local globalData = require "Common.GlobalData"
local tableHelper = require "Util.TableHelper"
local localDataUtils =  require "Util.LocalDataUtils"

--管理器--
Game = {}

local cmd_connection = require "Network.cmd.connection"
local cmd_login = require "Network.cmd.login"
local cmd_1001 = require "Network.cmd.1001"
local cmd_1002 = require "Network.cmd.1002"

local countDownTime = luaConfig.BeatTime
local countDownTimer = 0.0
local countDown = false
local beatEvent = nil

local backgroundEnterTime = 0
local BACKGROUND_LONG_SLEEP_SECONDS = 300 -- 5 minutes

local checkNetTime = luaConfig.CheckNetTime
local checkNetTimer = 0.0
local netAvailable = true --桌面端默认有网，避免启动时误触发自动重连
local fromBack = false
local reconnect = false

-- 主流棋牌统一配置：切后台10秒缓冲期。之前一切后台就立刻停心跳+断socket，
-- 回前台又立刻整体重连，导致切个通知栏/接个电话这种几秒钟的短暂切后台，
-- 也会触发一次完整的断线重连+重登录级联(正是"跑得快/十三水"反复卡死/花屏
-- 顽疾的最大放大器之一，比心跳误判更频繁)。改为：切后台先不动连接，只计时；
-- 10秒内切回前台就当没事发生，直接复用现有连接；超过10秒才真正判定"疑似离线"。
local backgroundGraceTimer = nil
local backgroundReallyOffline = false

-- 重连熔断:记录最近一段时间内StartReconnect被触发的时间点。弱网下断线->重连->再断线
-- 反复循环时，单次的maxLostCount(3次)容错只能挡住心跳误判，挡不住"确实一直连不上"这种
-- 持续性抖动——之前会无限自动重连+反复弹遮罩。触发次数在窗口内超过阈值就熔断:
-- 停止自动重连一段冷却时间，改显示常驻提示，冷却结束后自动恢复(没有可点的按钮UI，
-- 遮罩/提示面板都是纯文字倒计时资源，加按钮需要动Unity里的prefab，代码这边做不到)。
local reconnectAttemptTimes = {}
local RECONNECT_BREAKER_WINDOW = 60   -- 统计窗口(秒)
local RECONNECT_BREAKER_THRESHOLD = 4 -- 窗口内触发次数达到这个数就熔断
local RECONNECT_BREAKER_COOLDOWN = 30 -- 熔断后的冷却时间(秒)
local circuitBreakerUntil = 0
local breakerRetryTimer = nil         -- 熔断冷却结束后自动重连的计时器(可取消)
local breakerMaskShown = false        -- 冷却期内常驻提示只弹一次,避免Update里反复重刷
local lastReconnectAt = 0             -- 最近一次真正发起重连的时间点,用于去抖(与ReconnectLogin解耦)
local RECONNECT_DEBOUNCE_SECONDS = 10 -- 去抖窗口:上次发起重连后这段时间内重复触发一律忽略
local BACKGROUND_GRACE_SECONDS = 15

-- 解除熔断:重连已在其它路径真正成功接管(重登录成功)时调用,清掉冷却状态与待触发的
-- 重试计时器,免得冷却到点后对着一个已经健康的连接空放一次StartReconnect。
local function cancelCircuitBreaker()
	circuitBreakerUntil = 0
	breakerMaskShown = false
	reconnectAttemptTimes = {}
	-- 注意:这里【不要】清 lastReconnectAt。回前台(OnApplicationPause=false)也会调本函数,
	-- 若在此清零,正好在"切后台再切回来"这个场景把重连去抖清掉,让竞争入口(connection_lost/
	-- netAvailable翻转/resume)再各弹一次遮罩——这正是"提示两次网络重连中"的根因。
	-- lastReconnectAt 只在连接真正重新健康(重登成功)时才清,见 CallbackLogin。
	if breakerRetryTimer ~= nil then
		breakerRetryTimer:Stop()
		breakerRetryTimer = nil
	end
end

-- 宽限期内回前台时，主动发一次心跳(1001)验活，而不是盲目相信连接还在——
-- 后台期间系统仍可能悄悄杀掉底层socket。收到回包(HeartbeatPong)就确认还连着；
-- 短时间内(VERIFY_PING_SECONDS)收不到才当作真断线,走完整重连。
local verifyPingTimer = nil
local verifyPingPending = false
local VERIFY_PING_SECONDS = 3

--初始化完成，发送链接服务器信息--
function Game.OnInitOK()
    logWarn("LuaFramework InitOK--->>>")
    UnityEditorLog("[ROBOT] OnInitOK begin")

	Event.AddListener(cmd_connection.cmd, Game.CallbackConnection)
	Event.AddListener(cmd_login.cmd, Game.CallbackLogin)
	local cmd_login_error = require "Network.cmd.login_error"
	Event.AddListener(cmd_login_error.cmd, Game.CallbackLoginError)
	Event.AddListener(cmd_1002.cmd, Game.OnAnnouncement)
	Event.AddListener(GameEvent.NetReconnectBySelf, Game.NetReconnectBySelf)
	Event.AddListener(GameEvent.StartBeat, Game.StartBeat)
	Event.AddListener(GameEvent.StopBeat, Game.StopBeat)
	Event.AddListener(GameEvent.HeartbeatPong, Game.OnHeartbeatPong)
	beatEvent = UpdateBeat:CreateListener(Game.Update)
	UpdateBeat:AddListener(beatEvent)

	SoundManager.Init()
	local sfxVolume = localDataUtils.GetSFX()
	local bgmVolume = localDataUtils.GetBGM()
	Event.Brocast(GameEvent.SFXVolume,sfxVolume)
	Event.Brocast(GameEvent.BGMVolume,bgmVolume)
	Event.Brocast(GameEvent.PlayBGM,1)

	local languageVal = localDataUtils.GetLanguage()
	userData.language = languageVal

	UIManager.Init()
	Event.Brocast(GameEvent.ShowUI,"LoginPanel")
	-- MarqueePanel(跑马灯)：后台公告 type=0 滚动展示，独立Canvas不挡点击
	Event.Brocast(GameEvent.ShowUI,"MarqueePanel")

	--local tblRule = gameRule.CheckPokerType({204,206,207,109,310,515})
	--log("tblRule:"..tableHelper.table_2_str(tblRule))
    --local out_card = {0x14,0x16,0x17,0x09,0x2a,0x4F}
    --local out_card = {0x01}	--单张
    --local tbl = logic.get_type(out_card)
    --log("tbl:"..tableHelper.table_2_str(tbl))

	--local tableHelper = require "Util.TableHelper"
	--local mtbl = gameRule.ZuHe({1,2,3,4,5,6,7,8,9,10,11,12,13}, 5)
	--print(#mtbl)
	--local tmpDstHead = gameRule.CheckPokerTypeByAuto({204, 304, 412})
	--local tmpDstMid = gameRule.CheckPokerTypeByAuto({103, 106, 109, 112, 113})
	--local tmpDstEnd = gameRule.CheckPokerTypeByAuto({205, 206, 211, 213, 201})
	--print(tableHelper.table_2_str(tmpDstHead))
	--print(tableHelper.table_2_str(tmpDstMid))
	--print(tableHelper.table_2_str(tmpDstEnd))

	--local tblSame3 = gameRule.CheckPokerSpecialType3Same({
		--101,103,105,108,110,
		--102,106,107,111,112,
		--301,302,303
	--})

	--print(tblSame3)

	--local tblContinue3 = gameRule.CheckPokerSpecialType3Continue({101,105,201,102,203,104,202,203,304,302,303,205,301})
	--print(tblContinue3)

	--local tblRule = gameRule.CheckPokerType({103, 104, 205, 305, 107})
	--log("1乌龙:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 203})
	--log("2对子:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 203, 104, 204})
	--log("3两对:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 203, 303})
	--log("4三条:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({201, 110, 111, 112, 113})
	--log("5顺子:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 104, 105, 106, 108})
	--log("6同花:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 203, 303, 105, 205})
	--log("7葫芦:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 203, 303, 403, 105})
	--log("8炸弹:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.CheckPokerType({103, 104, 105, 106, 107})
	--log("9同花顺:"..tableHelper.table_2_str(tblRule))
	--tblRule = gameRule.TipPoker({103, 104, 105, 106, 107, 208, 110, 210, 310, 111, 211, 112, 113})
	--log("提示:"..tableHelper.table_2_str(tblRule))
end

-- 后台公告(1002)：type=0 跑马灯由 MarqueePanel 处理，type=1/2 弹出框/维护在这里弹 DialogPanel。
function Game.OnAnnouncement(msg)
	if nil == msg then return end
	local t = msg.type or 0
	if t == 0 then return end -- 跑马灯交给 MarqueePanel.Callback1002
	local content = msg.content or ""
	local title = msg.title or ""
	local text = content
	if title ~= "" then
		text = title .. "\n" .. content
	end
	Event.Brocast(GameEvent.ShowUI,"DialogPanel",{content = text})
end

--原生系统调用Unity
---@param jsonContent string json字符串
function Game.NativeCallUnity(jsonContent)
    --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = jsonContent, time = 10})
    local jsonTable = json.decode(jsonContent)
	UnityEditorLog("Game.NativeCallUnity(jsonContent):"..getTableString("jsonTable"))
	if jsonTable.id == 0 then
		--安装apk
	elseif jsonTable.id == 1 then
		--alipay
	elseif jsonTable.id == 2 then
		--wxpay
	elseif jsonTable.id == 3 then
		--gallery
	elseif jsonTable.id == 4 then
		--screen_orientation
	elseif jsonTable.id == 5 then
		--clipboard_copy
	elseif jsonTable.id == 6 then
		--clipboard_get
    elseif jsonTable.id == 100 then
        --url唤醒
        --整理一下数据
        local tbl = {}
        tbl.gameCode = tonumber(jsonTable.content.gameCode)
        tbl.roomId = jsonTable.content.roomId
        tbl.ip = jsonTable.content.ip
        tbl.port = tonumber(jsonTable.content.port)
		tbl.zone = jsonTable.content.zone
        Event.Brocast(GameEvent.URLACTIVE, tbl)
        --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = string.format("url唤醒,gameCode:%d,roomId:%s,ip:%s,port:%d,zone:%s",tbl.gameCode,tbl.roomId,tbl.ip,tbl.port,tbl.zone)})
    end
end

---@param focus boolean true得到焦点,false丢失焦点
function Game.OnApplicationFocus(focus)
	--log("OnApplicationFocus:"..tostring(focus))
end

-- 宽限期内验活失败(收不到心跳回包)，走原有整体重连流程。
local function doResumeReconnect()
	local timer = Timer.New(function()
		Game.StartReconnect("resume")
	end, 0.3, 1, false)
	timer:Start()
end

-- 收到心跳(1001)回包：如果正等着验活，说明后台期间连接其实还活着，
-- 取消验活计时器，不用整体重连。
function Game.OnHeartbeatPong()
	if verifyPingPending then
		verifyPingPending = false
		if verifyPingTimer ~= nil then
			verifyPingTimer:Stop()
			verifyPingTimer = nil
		end
	end
end

---@param pause boolean true暂停,false开启
function Game.OnApplicationPause(pause)
	if globalData.LoginViewShowing == true then
		return
	end
	--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("OnApplicationPause:%s",pause), time = 5})

	if pause == false then
		-- 计算真实流逝时间
		local sleepDuration = 0
		if backgroundEnterTime > 0 then
			sleepDuration = os.time() - backgroundEnterTime
		end

		if backgroundEnterTime > 0 and sleepDuration >= BACKGROUND_LONG_SLEEP_SECONDS then
			backgroundEnterTime = 0
			-- 长时间后台切回：不再做整包冷重启（玩家看到的就是"App 自己退出重启"，牌桌也会丢）。
			-- 统一走原地重连：连接还活着就直接回原桌，真断了由重连流程接管，失败才回登录页。
			cancelCircuitBreaker()
			backgroundReallyOffline = false
			doResumeReconnect()
			return
		end
		
		backgroundEnterTime = 0

		-- 回前台：先取消还没到点的10秒宽限计时器(不管有没有，Stop()都是安全的)。
		if backgroundGraceTimer ~= nil then
			backgroundGraceTimer:Stop()
			backgroundGraceTimer = nil
		end
		-- 切回前台是真人主动操作(常伴随换网络,如坏WiFi→4G),应给一次干净的重连机会。
		-- 熔断防的是心跳丢包/看门狗那种机器式无限自动循环,不该压着人工介入后的回桌接管——
		-- 4个游戏都要求切后台自动回桌,这里不解除熔断玩家会卡在熔断遮罩最长一个冷却周期才回桌。
		cancelCircuitBreaker()
		if backgroundReallyOffline then
			-- 宽限期已经过了(后台呆了超过10秒)，连接已经被真断开，走原有整体重连流程。
			backgroundReallyOffline = false
			doResumeReconnect()
		else
			-- 10秒宽限期内切回前台：不盲目相信连接还在(后台期间系统可能悄悄杀掉socket)，
			-- 主动发一次心跳验活。收到回包(Game.OnHeartbeatPong)就直接复用，不弹提示不重连；
			-- VERIFY_PING_SECONDS内收不到回包才当作真断线，走整体重连。
			if verifyPingTimer ~= nil then
				verifyPingTimer:Stop()
				verifyPingTimer = nil
			end
			verifyPingPending = true
			Event.Brocast(GameEvent.StartBeat, {})
			cmd_1001.request()
			verifyPingTimer = Timer.New(function()
				verifyPingTimer = nil
				if verifyPingPending then
					verifyPingPending = false
					doResumeReconnect()
				end
			end, VERIFY_PING_SECONDS, 1, false)
			verifyPingTimer:Start()
		end
	else
		backgroundEnterTime = os.time()
		-- 切后台：不立刻断socket/触发重连，先给10秒宽限期，避免短暂切后台
		-- (下拉通知栏、接电话、切换App等)被误判成断线。心跳发送先停掉(带走请求队列)，
		-- 避免后台期间的墙钟流逝被LoopCheck误判成心跳丢包，白白消耗容错额度。
		if verifyPingTimer ~= nil then
			verifyPingTimer:Stop()
			verifyPingTimer = nil
		end
		verifyPingPending = false

		if backgroundGraceTimer ~= nil then
			backgroundGraceTimer:Stop()
			backgroundGraceTimer = nil
		end
		backgroundReallyOffline = false

		local cmdHandler = require "Network.CmdHandler"
		if cmdHandler ~= nil and cmdHandler.PauseHeartbeatForBackground ~= nil then
			cmdHandler.PauseHeartbeatForBackground()
		else
			Event.Brocast(GameEvent.StopBeat, {})
		end

		backgroundGraceTimer = Timer.New(function()
			-- 后台超过10秒仍未回来，此时才真正判定"疑似离线"：清请求队列、断socket。
			backgroundGraceTimer = nil
			backgroundReallyOffline = true
			fromBack = false
			reconnect = false
			globalData.ReconnectLogin = false
			local cmdHandler2 = require "Network.CmdHandler"
			if cmdHandler2 ~= nil and cmdHandler2.CleanupForReconnect ~= nil then
				cmdHandler2.CleanupForReconnect()
			else
				Event.Brocast(GameEvent.StopBeat, {})
				networkMgr:Stop()
			end
		end, BACKGROUND_GRACE_SECONDS, 1, false)
		backgroundGraceTimer:Start()
	end
	--log("OnApplicationPause:"..tostring(pause))
end

-- 长时间后台切回：不做"重连"，而是像"重新进入App"一样做一次完整的冷重启。
-- 参考主流棋牌/大厂手游：长时间后台会话已死，靠本地持久化的服务端 refresh_token 静默免登，
-- 全程无感，不重新拉起微信。真正的冷启动流程(健康忠告→热更检测→重建Lua→登录页静默免登)
-- 全部交给 C# 层 GameManager.DoColdRestart() 完成，这里只做一次转发。
-- 之前 Lua 侧自己"关面板+弹登录页"的写法不可靠：它依赖 Lua 运行时健康，而连接已死时
-- 心跳/请求回调可能先一步把 resourceReady 复位逻辑搅乱，导致"卡死健康忠告"。
function Game.TriggerColdRestart()
	LuaFramework.GameManager.DoColdRestart()
end

function Game.StartBeat(tbl)
	countDown = true
	countDownTimer = 0.0
end

function Game.StopBeat(tbl)
	countDown = false
end

function Game.StartReconnect(reason)
	if globalData.LoginViewShowing == true then
		fromBack = false
		return
	end
	if globalData.ReconnectLogin == true then
		fromBack = false
		return
	end
	if userData == nil or userData.Account == nil or userData.Account == "" then
		return
	end

	local now = os.time()

	-- 去抖:上次发起重连后的 RECONNECT_DEBOUNCE_SECONDS 内,无论哪个入口(心跳连丢3次/socket断开/
	-- 网络监测翻转/后台切回)再来触发都忽略。这些入口互相独立,失败回调又立刻把 ReconnectLogin
	-- 复位,若不去抖,同一次掉线会连弹两次"网络重连中"。用独立时间戳挡,不跟 ReconnectLogin 挂钩。
	if now - lastReconnectAt < RECONNECT_DEBOUNCE_SECONDS then
		fromBack = false
		return
	end

	-- 熔断期内:不再自动重连，只把常驻提示续到冷却结束，等冷却完自然恢复。
	-- 提示只弹一次(breakerMaskShown)：Game.Update里的网络检查会按checkNetTime反复触发
	-- StartReconnect，不加标志会每次都重刷遮罩、把倒计时不断打回起点。
	if now < circuitBreakerUntil then
		if not breakerMaskShown then
			breakerMaskShown = true
			Event.Brocast(GameEvent.ShowUI, "CommonMaskPanel", {content="网络不稳定，请检查网络后重新进入游戏", time=circuitBreakerUntil - now})
		end
		return
	end

	-- 记录本次触发时间点，清掉窗口外的旧记录，窗口内次数达阈值就熔断。
	table.insert(reconnectAttemptTimes, now)
	for i = #reconnectAttemptTimes, 1, -1 do
		if now - reconnectAttemptTimes[i] > RECONNECT_BREAKER_WINDOW then
			table.remove(reconnectAttemptTimes, i)
		end
	end
	if #reconnectAttemptTimes >= RECONNECT_BREAKER_THRESHOLD then
		reconnectAttemptTimes = {}
		circuitBreakerUntil = now + RECONNECT_BREAKER_COOLDOWN
		breakerMaskShown = true
		globalData.ReconnectLogin = false
		local cmdHandler0 = require "Network.CmdHandler"
		if cmdHandler0 ~= nil and cmdHandler0.CleanupForReconnect ~= nil then
			cmdHandler0.CleanupForReconnect()
		else
			Event.Brocast(GameEvent.StopBeat, {})
			networkMgr:Stop()
		end
		if IsPanelActive("TipPanel") then
			Event.Brocast(GameEvent.CloseUI, "TipPanel")
		end
		Event.Brocast(GameEvent.ShowUI, "CommonMaskPanel", {content="网络不稳定，请检查网络后重新进入游戏", time=RECONNECT_BREAKER_COOLDOWN})
		-- 熔断只是暂停,冷却结束后要自己再触发一次重连,不然socket已断、心跳已停，
		-- 没人再调StartReconnect，会一直卡在这个提示上出不来。用模块级可取消计时器:
		-- 若冷却期内重连已在其它路径成功接管(cancelCircuitBreaker),这个计时器会被Stop掉，
		-- 不会对着一个已经健康的连接空放一次StartReconnect。
		if breakerRetryTimer ~= nil then
			breakerRetryTimer:Stop()
		end
		breakerRetryTimer = Timer.New(function()
			breakerRetryTimer = nil
			breakerMaskShown = false
			Game.StartReconnect("breaker_cooldown_retry")
		end, RECONNECT_BREAKER_COOLDOWN, 1, false)
		breakerRetryTimer:Start()
		return
	end

	fromBack = false
	reconnect = true
	globalData.ReconnectLogin = true
	lastReconnectAt = now

	local cmdHandler = require "Network.CmdHandler"
	if cmdHandler ~= nil and cmdHandler.CleanupForReconnect ~= nil then
		cmdHandler.CleanupForReconnect()
	else
		Event.Brocast(GameEvent.StopBeat, {})
		networkMgr:Stop()
	end

	if IsPanelActive("TipPanel") then
		Event.Brocast(GameEvent.CloseUI, "TipPanel")
	end
	-- 【重连遮罩文案】牌局进行中(globalData.ReconnectMaskContent已被具体游戏面板设置)时，
	-- 直接显示游戏内等待提示，不显示"网络重连中"，避免两种文案来回跳字。
	local maskContent = globalData.ReconnectMaskContent or "网络重连中"
	-- 延迟0.5秒显示重连遮罩，避免断网瞬间触发重连又立刻失败导致的遮罩闪烁(即提示两次的问题)
	if Game.reconnectMaskTimer ~= nil then
		Game.reconnectMaskTimer:Stop()
		Game.reconnectMaskTimer = nil
	end
	Game.reconnectMaskTimer = Timer.New(function()
		Game.reconnectMaskTimer = nil
		Event.Brocast(GameEvent.ShowUI, "CommonMaskPanel", {content=maskContent, time=3})
	end, 0.5, 1, false)
	Game.reconnectMaskTimer:Start()

	AppConst.TcpPort = luaConfig.HallPort
	AppConst.WsPort = luaConfig.HallPort
	AppConst.Host = luaConfig.HallHost
	AppConst.Zone = luaConfig.HallZone

	-- 【修复 iOS 网络苏醒卡顿】延迟 0.5 秒发起 Socket 连接。
	-- 当从后台切回（或极端网络波动）时，iOS 底层网卡可能尚未获得正确的路由状态，
	-- 如果在 0 延迟下立刻发起 BeginConnect，会导致 C# 底层跑出死锁异常进而使整个网络线程挂起。
	if Game.reconnectSocketTimer ~= nil then
		Game.reconnectSocketTimer:Stop()
		Game.reconnectSocketTimer = nil
	end
	Game.reconnectSocketTimer = Timer.New(function()
		Game.reconnectSocketTimer = nil
		cmd_connection.request()
	end, 0.5, 1, false)
	Game.reconnectSocketTimer:Start()
end

function Game.NetReconnectBySelf()
	Game.StartReconnect("network")
end

function Game.Update()
	--网络监测提示
	checkNetTimer = checkNetTimer + Time.deltaTime
	if checkNetTimer >= checkNetTime then
		checkNetTimer = 0.0
		if Util.NetAvailable == false then
			if netAvailable == true then
				netAvailable = false
                Event.Brocast(GameEvent.StopBeat, {})
                networkMgr:Stop()
				Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="请检查网络", time=120})
			end
			return
		else
			if netAvailable == false then
				--断网之后重新连接
				netAvailable = true
				Game.StartReconnect("net_available")
			else
				--后台切换重新连接
				if fromBack == true then
					Game.StartReconnect("from_back")
				end
			end
		end
	end
		--心跳包
	if countDown == true then
		local delta = Time.deltaTime or Time.unscaledDeltaTime
		countDownTimer = countDownTimer + delta
		if countDownTimer >= countDownTime then
			countDownTimer = 0.0
			cmd_1001.request()
		end
	end
end

--@param msg table 回调数据
function Game.CallbackConnection(msg)
	if reconnect == true then
		if msg.state == true then
			if nil ~= globalData.AddGameCmd[globalData.CurGameCode] then
			--连接登陆服/游戏服
				globalData.AddGameCmd[globalData.CurGameCode]()
			end
			cmd_login.request(userData.Account,userData.Language,userData.Passwd,userData.AccountType,AppConst.Zone,userData.LoginType,userData.NickName,userData.Head,userData.Sex,userData.verifyCode,userData.loginToken,true)
		else
			reconnect = false
			globalData.ReconnectLogin = false
			LuaFramework.GameManager.resourceReady = true -- 网络重连失败，关闭转场遮罩
			if Game.reconnectMaskTimer ~= nil then
				Game.reconnectMaskTimer:Stop()
				Game.reconnectMaskTimer = nil
			end
			if IsPanelActive("CommonMaskPanel") then
				Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
			end
			Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="网络重连失败，请稍后重试", time=3})
		end
	end
end

--@param msg table 回调数据
function Game.CallbackLogin(msg)
	if reconnect == true then
		reconnect = false
		LuaFramework.GameManager.resourceReady = true -- 重连流程结束(不论成功失败)，隐藏转场遮罩
		if Game.reconnectMaskTimer ~= nil then
			Game.reconnectMaskTimer:Stop()
			Game.reconnectMaskTimer = nil
		end
		if msg.code == 0 then
			-- 重登录成功=连接已真正接管:解除任何熔断冷却状态,免得冷却计时器到点后
			-- 对着这条已经健康的连接再空放一次StartReconnect。
			cancelCircuitBreaker()
			lastReconnectAt = 0 -- 连接真正健康,清重连去抖,允许下次掉线立即重连
			userData.Reset()
            userData.ID = msg.uid
            userData.NickName = msg.nickName
            userData.Head = msg.head
            userData.Sex = msg.sex
            userData.Diamond = msg.diamond
            userData.Gold = msg.gold
            userData.NiuDou = msg.niuDou
            userData.RoomCard = msg.roomCard
            userData.MaQuan = msg.maQuan
            userData.InviteCode = msg.inviteCode
            userData.clientIP = msg.clientIP
			Event.Brocast(GameEvent.NetReconnect, {})

			if msg.roomId == nil or msg.roomId == "" or tostring(msg.roomId) == "0" then
				-- 服务器认为玩家不在任何房间（例如服务器刚重启，或者房间刚解散）
				-- 强制清理重连遮罩并退回大厅，防止卡在"网络重连中"
				if IsPanelActive("CommonMaskPanel") then 
					Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel") 
				end
				Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
				Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
				Event.Brocast(GameEvent.CloseUI, "JunLiMahjongGamePanel")
				Event.Brocast(GameEvent.CloseUI, "BaoZiGamePanel")
				Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
				Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "服务器已重启或房间已解散"})
				Event.Brocast(GameEvent.ShowUI, "MainPanel")
			end

			if msg.loginToken and msg.loginToken ~= "" then 
			    userData.loginToken = msg.loginToken
			    local timeStamp = tostring(msg.tokenValidTime*24*60*60 + os.time())
			    localDataUtils.SavePhone(msg.loginToken,timeStamp,2)
			end
		else
			if IsPanelActive("CommonMaskPanel") then 
				Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel") 
			end
			Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
			Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
			Event.Brocast(GameEvent.CloseUI, "JunLiMahjongGamePanel")
			Event.Brocast(GameEvent.CloseUI, "BaoZiGamePanel")
			Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
			Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = msg.error or msg.msg or "重连登录失败，请重新登录"})
			Event.Brocast(GameEvent.ShowUI, "LoginPanel")
		end
		local timer = Timer.New(function() globalData.ReconnectLogin = false end, 1, 1, false)
		timer:Start()
	end
end

--@param msg table 回调数据
function Game.CallbackLoginError(msg)
	if reconnect == true then
		reconnect = false
		LuaFramework.GameManager.resourceReady = true -- 重连流程结束(网络登录失败)，隐藏转场遮罩
		if Game.reconnectMaskTimer ~= nil then
			Game.reconnectMaskTimer:Stop()
			Game.reconnectMaskTimer = nil
		end
		if IsPanelActive("CommonMaskPanel") then
			Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
		end
		globalData.ReconnectLogin = false
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="重连认证失败，请重新登录", time=3})
		if not IsPanelActive("LoginPanel") then
			Event.Brocast(GameEvent.ShowUI, "LoginPanel")
		end
	end
end

function Game.OnAuthResultHandler(state, jsonContent)
	--log(string.format("OnAuthResultHandler state:%d, msg:%s",state, jsonContent))
	if state == 1 then
		--成功
		LuaHelper.GetShareSDKManager():GetUserInfo(cn.sharesdk.unity3d.PlatformType.WeChat)
		--Event.Brocast(GameEvent.OnAuthResultHandler,json.decode(jsonContent))
	elseif state ==2 then
		--失败
	elseif state == 3 then
		--取消
	end
	--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("OnAuthResultHandler %d,%s",state,jsonContent), time=5})
end

function Game.OnGetUserInfoResultHandler(state, jsonContent)
	--log(string.format("OnGetUserInfoResultHandler state:%d, msg:%s",state, jsonContent))
	if state == 1 then
		--成功
		Event.Brocast(GameEvent.OnGetUserInfoResultHandler,json.decode(jsonContent))
	elseif state ==2 then
		--失败
	elseif state == 3 then
		--取消
	end
	--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("OnGetUserInfoResultHandler %d,%s",state,jsonContent), time=5})

end

function Game.OnWechatAuthResp(jsonContent)
	local ok, msg = pcall(function() return json.decode(jsonContent) end)
	if ok and msg ~= nil then
		Event.Brocast(GameEvent.OnWechatAuthResp, msg)
	else
		Event.Brocast(GameEvent.OnWechatAuthResp, {errCode = -104, msg = "微信回调解析失败"})
	end
end

function Game.OnShareResultHandler(state, jsonContent)
	if state == 1 then
		--成功
		Event.Brocast(GameEvent.OnShareResultHandler,json.decode(jsonContent))
	elseif state ==2 then
		--失败
	elseif state == 3 then
		--取消
	end
	--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("OnShareResultHandler %d,%s",state,jsonContent), time=5})

end

function Game.OnGetFriendsResultHandler(state, jsonContent)
	if state == 1 then
		--成功
		Event.Brocast(GameEvent.OnGetFriendsResultHandler,json.decode(jsonContent))
	elseif state ==2 then
		--失败
	elseif state == 3 then
		--取消
	end
	--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("OnGetFriendsResultHandler %d,%s",state,jsonContent), time=5})

end

function Game.OnFollowFriendResultHandler(state, jsonContent)
	if state == 1 then
		--成功
		Event.Brocast(GameEvent.OnFollowFriendResultHandler,json.decode(jsonContent))
	elseif state ==2 then
		--失败
	elseif state == 3 then
		--取消
	end
	--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("OnFollowFriendResultHandler %d,%s",state,jsonContent), time=5})

end

function Game.OnJoinRoomComplete(code, roomName, memberID)
	--log(string.format("OnJoinRoomComplete = %s",code))
	if code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_JOINROOM_SUCC then
		Event.Brocast(GameEvent.GCVoiceOnJoinRoomComplete, {roomName = roomName, memberID = memberID})
	else
		Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = string.format("join room error code:%s",code)})
		logError("Game.OnQuitRoomComplete(code, roomName, memberID) code:"..tostring(code).." roomName:"..tostring(roomName).." memberID:"..tostring(memberID))
	end
end

function Game.OnQuitRoomComplete(code, roomName, memberID)
	--log(string.format("OnQuitRoomComplete = %s",code))
	if code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_QUITROOM_SUCC then
		Event.Brocast(GameEvent.GCVoiceOnQuitRoomComplete, {roomName = roomName, memberID = memberID})
	else
		Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = string.format("quite room error code:%s",code)})
		logError("Game.OnQuitRoomComplete(code, roomName, memberID) code:"..tostring(code).." roomName:"..tostring(roomName).." memberID:"..tostring(memberID))
	end
end

function Game.OnApplyMessageKeyComplete(code)
	--log(string.format("OnApplyMessageKeyComplete = %s",code))
	if code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_MESSAGE_KEY_APPLIED_SUCC then
		Event.Brocast(GameEvent.GCVoiceOnApplyMessageKeyComplete, {})
	else
		Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = string.format("apply message key error code:%s",code)})
		logError("Game.OnApplyMessageKeyComplete(code) code:"..tostring(code))
	end
end

function Game.OnUploadReccordFileComplete(code,filepath, fileid)
	--log(string.format("OnUploadReccordFileComplete code:%s, filepath:%s, fileid:%s ",code,filepath,fileid))
	if code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_UPLOAD_RECORD_DONE then
		Event.Brocast(GameEvent.GCVoiceOnUploadReccordFileComplete, {filepath = filepath, fileid = fileid})
	else
		Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = string.format("upload reccord file error code:%s",code)})
		logError("Game.OnUploadReccordFileComplete(code,filepath, fileid) code:"..tostring(code).." filepath:"..tostring(filepath).." fileid:"..tostring(fileid))
	end
end

function Game.OnDownloadRecordFileComplete(code,filepath, fileid)
	--log(string.format("OnDownloadRecordFileComplete code:%s, filepath:%s, fileid:%s ",code,filepath,fileid))
	if code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_DOWNLOAD_RECORD_DONE then
		Event.Brocast(GameEvent.GCVoiceOnDownloadRecordFileComplete, {filepath = filepath, fileid = fileid})
	else
		Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = string.format("down reccord file error code:%s",code)})
		logError("Game.OnDownloadRecordFileComplete(code,filepath, fileid) code:"..tostring(code).." filepath:"..tostring(filepath).." fileid:"..tostring(fileid))
	end
end

function Game.OnPlayRecordFilComplete(code, filepath)
	if code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_PLAYFILE_DONE or code == gcloud_voice.IGCloudVoice.GCloudVoiceCompleteCode.GV_ON_RSTT_SUCC then
		Event.Brocast(GameEvent.GCVoiceOnPlayRecordFilComplete, {filepath = filepath})
	else
		Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = string.format("play reccord file error code:%s",code)})
		logError("Game.OnDownloadRecordFileComplete(code,filepath, fileid) code:"..tostring(code).." filepath:"..tostring(filepath))
	end
end