---
--- Created by Tool
--- DateTime: 
--- Des: 游戏界面 
---

require "Common.define"
local Event = require "events"
require "Logic.XiaPai.XiaPaiPlayer"
require "Logic.ObjectPool"
local gameData = require "Logic.XiaPai.XiaPaiGameData"
local userData = require "Common.UserData"
local xiaPaiData = require "Logic.XiaPai.XiaPaiData"
local globalData = require "Common.GlobalData"
local localDataUtils =  require "Util.LocalDataUtils"
local uiUtils = require "Util.UiUtils"
local luaAppConfig = require "Common.LuaAppConfig"
local shareUtils = require "Util.ShareUtils"

local cmd_login = require "Network.cmd.login"
local Cmd_1017 = require "Network.cmd.1017"
local Cmd_1037 = require "Network.cmd.1037"
local Cmd_1099 = require "Network.cmd.1099"
local cmd_1703 = require "Network.cmd.XiaPai.1703"
local cmd_1707 = require "Network.cmd.XiaPai.1707"
local cmd_1708 = require "Network.cmd.XiaPai.1708"
local cmd_1709 = require "Network.cmd.XiaPai.1709"
local cmd_1710 = require "Network.cmd.XiaPai.1710"
local cmd_1711 = require "Network.cmd.XiaPai.1711"
local cmd_1712 = require "Network.cmd.XiaPai.1712"
local cmd_1713 = require "Network.cmd.XiaPai.1713"
local cmd_1714 = require "Network.cmd.XiaPai.1714"
local cmd_1715 = require "Network.cmd.XiaPai.1715"
local cmd_1716 = require "Network.cmd.XiaPai.1716"
local cmd_1717 = require "Network.cmd.XiaPai.1717"
local cmd_1718 = require "Network.cmd.XiaPai.1718"
local cmd_1719 = require "Network.cmd.XiaPai.1719"
local cmd_1720 = require "Network.cmd.XiaPai.1720"
local cmd_1721 = require "Network.cmd.XiaPai.1721"
local cmd_1722 = require "Network.cmd.XiaPai.1722"
local cmd_1724 = require "Network.cmd.XiaPai.1724"
local cmd_1725 = require "Network.cmd.XiaPai.1725"
local cmd_1726 = require "Network.cmd.XiaPai.1726"
local cmd_1727 = require "Network.cmd.XiaPai.1727"
local cmd_1728 = require "Network.cmd.XiaPai.1728"
local cmd_1729 = require "Network.cmd.XiaPai.1729"
local cmd_1730 = require "Network.cmd.XiaPai.1730"
local cmd_1731 = require "Network.cmd.XiaPai.1731"
local cmd_1732 = require "Network.cmd.XiaPai.1732"
local cmd_1733 = require "Network.cmd.XiaPai.1733"
local cmd_1734 = require "Network.cmd.XiaPai.1734"
local cmd_1735 = require "Network.cmd.XiaPai.1735"
local cmd_1738 = require "Network.cmd.XiaPai.1738"
local cmd_1799 = require "Network.cmd.XiaPai.1799"

local transform;
local gameObject;
local luaBehaviour;

local Desktops;
local RoomID_Txt;
local Round_Txt;
local PlayerNum_Txt;
local Time_Txt;
local RoomInfo_Txt;
local Versions_Txt;
local Countdown_Img;
local Countdown_Txt;
local Ready_Txt;
local BetTf;
local Bet_Img;
local Bet_Txt;
local ToTalBet_Img;
local ToTalBet_Txt;
local Voice;
local Image_Frame;
local Exit_Btn;
local Set_Btn;
local UploadLog_Btn;
local Position_Btn;
local Round_Btn;
local Video_Btn;
local Chat_Btn;
local IsFold_Btn;
local IsBet_Btn;
local Bet_Btn;
local ButtonBg_Img;
local WeChat_Btn;
local XianLiao_Btn;
local Invite_Btn;
local CopyRoomInfo_Btn;
local TotalSettlement_Btn;

local AnimRoot;
local Bet;
local Card;
local Face;
local BigWinner_Img;

local preTab = {};              --预制体

----------------------------------------------------------------------------------------
local tblClientPlayers = {}; 
local mainSeatIndex;                --主玩家下标 ，从0开始的

local objPool = {};              --预制体对象池

local sendCardTweenr = {};

local countdownTimer;			--倒计时
local countdownFillListener;	--倒计时圆环动画监听

local bigWinnerTweenr = {};			--大赢家动画

local betTimers = {};            --延时出现投注界面的定时器组合

---@type table key:语音文件路径,value:位置
local tblVoice
---@type number 语音计时器
local voiceTimer

local totalSettlementFun  --進入總結的函數
-----------------------------------------const-----------------------------------------
local jettonLevelList = xiaPaiData.jettonListConfig
local versions = ""
local chatConfig = {1,2,4,8};--1为是否屏蔽语音，2为是否屏蔽发表情，4为是否发文字聊天，8为是否禁止中途退出游戏，都可以就加起来
---------------------------------------------------------------------------------------
local chatCoolTab = {};--各聊天的冷却时间 记录时间戳

local getTimer = nil;
-------------------------------回放的数据----------------------------------------
--local playbackData = {}
-----------------------------------------------------------------------
local betBtnFun;
local betPhaseToken = 0; -- 每次 betting 阶段切换时递增，用于作废旧的 DelayDisplayBet 定时器
local latestActorId = 0; -- 最近一次"轮到谁操作"的玩家ID(收到轮转消息即同步更新);用于作废被下注动画延迟的旧回合UI(防两家跑马灯/面板误关)
local ReconnectGate = require "Common.ReconnectGate"
local xpGate = ReconnectGate.New({timeoutSec = 10})
local ActionId = require "Common.ActionId"
local xpPendingActions = {}
local reconnecting = false -- 重连进行中标志：避免 ShowViewByArgs 与 CallbackLogin 双发1726、且防 Rest 清空刚重建好的牌桌
local listenersAdded = false -- 防止重连 ShowUI 重复触发 OnEnable 后重复注册协议监听，导致下注广播被处理多次
local function xpBeginReconnect()
	if not xpGate:TryBegin() then
		return false
	end
	reconnecting = true
	return true
end
local function xpEndReconnect()
	xpGate:End()
	reconnecting = false
	-- 延迟0.2秒关闭遮罩，解决异步加载时IsPanelActive检测不到导致遮罩关不掉的问题，且满足只显示1秒左右的需求
	Timer.New(function()
		Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
	end, 0.2, 1, false):Start()
end
-------------------------------------------------------------------------
local isInteractiveExpressionBlocked = true; --是否屏蔽互动表情(需求:写死屏蔽,默认true)
-------------------------------------------------------------------------
local cannotExit = false; --是否禁止中途退出游戏

XiaPaiGamePanel = {};
local this = XiaPaiGamePanel;

--启动事件--
function XiaPaiGamePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiGamePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	if listenersAdded then
		UnityEditorLog("XiaPaiGamePanel.OnEnableView ignored duplicate listeners")
		return
	end
	listenersAdded = true
	Event.AddListener(cmd_login.cmd, this.CallbackLogin)
	Event.AddListener(Cmd_1017.cmd, this.Callback1017)
	Event.AddListener(Cmd_1037.cmd, this.Callback1037)
	Event.AddListener(Cmd_1099.cmd, this.Callback1099)
	Event.AddListener(cmd_1703.cmd, this.CallBack1703)
	Event.AddListener(cmd_1707.cmd, this.CallBack1707)
	Event.AddListener(cmd_1708.cmd, this.CallBack1708)
	Event.AddListener(cmd_1709.cmd, this.CallBack1709)
	Event.AddListener(cmd_1710.cmd, this.CallBack1710)
	Event.AddListener(cmd_1711.cmd, this.CallBack1711)
	Event.AddListener(cmd_1712.cmd, this.CallBack1712)
	Event.AddListener(cmd_1713.cmd, this.CallBack1713)
	Event.AddListener(cmd_1714.cmd, this.CallBack1714)
	Event.AddListener(cmd_1715.cmd, this.CallBack1715)
	Event.AddListener(cmd_1716.cmd, this.CallBack1716)
	Event.AddListener(cmd_1717.cmd, this.CallBack1717)
	Event.AddListener(cmd_1718.cmd, this.CallBack1718)
	Event.AddListener(cmd_1719.cmd, this.CallBack1719)
	Event.AddListener(cmd_1720.cmd, this.CallBack1720)
	Event.AddListener(cmd_1721.cmd, this.CallBack1721)
	Event.AddListener(cmd_1722.cmd, this.CallBack1722)
	Event.AddListener(cmd_1724.cmd, this.CallBack1724)
	Event.AddListener(cmd_1725.cmd, this.CallBack1725)
	Event.AddListener(cmd_1726.cmd, this.CallBack1726)
	Event.AddListener(cmd_1727.cmd, this.CallBack1727)
	Event.AddListener(cmd_1728.cmd, this.CallBack1728)
	Event.AddListener(cmd_1729.cmd, this.CallBack1729)
	Event.AddListener(cmd_1730.cmd, this.CallBack1730)
	Event.AddListener(cmd_1731.cmd, this.CallBack1731)
	Event.AddListener(cmd_1732.cmd, this.CallBack1732)
	Event.AddListener(cmd_1733.cmd, this.CallBack1733)
	Event.AddListener(cmd_1734.cmd, this.CallBack1734)
	Event.AddListener(cmd_1735.cmd, this.CallBack1735)
	Event.AddListener(cmd_1738.cmd, this.CallBack1738)
	Event.AddListener(cmd_1799.cmd, this.CallBack1799)
	------------------------------------------------------------------
	Event.AddListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
	Event.AddListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
	Event.AddListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
	Event.AddListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
	Event.AddListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
	-----------------------------------------------------------------
	Event.AddListener("ChangeDesktop", this.ChangeDesktop)


end

function XiaPaiGamePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiGamePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	if not listenersAdded then
		return
	end
	listenersAdded = false
	Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)
	Event.RemoveListener(Cmd_1017.cmd, this.Callback1017)
	Event.RemoveListener(Cmd_1037.cmd, this.Callback1037)
	Event.RemoveListener(Cmd_1099.cmd, this.Callback1099)
	Event.RemoveListener(cmd_1703.cmd, this.CallBack1703)
	Event.RemoveListener(cmd_1707.cmd, this.CallBack1707)
	Event.RemoveListener(cmd_1708.cmd, this.CallBack1708)
	Event.RemoveListener(cmd_1709.cmd, this.CallBack1709)
	Event.RemoveListener(cmd_1710.cmd, this.CallBack1710)
	Event.RemoveListener(cmd_1711.cmd, this.CallBack1711)
	Event.RemoveListener(cmd_1712.cmd, this.CallBack1712)
	Event.RemoveListener(cmd_1713.cmd, this.CallBack1713)
	Event.RemoveListener(cmd_1714.cmd, this.CallBack1714)
	Event.RemoveListener(cmd_1715.cmd, this.CallBack1715)
	Event.RemoveListener(cmd_1716.cmd, this.CallBack1716)
	Event.RemoveListener(cmd_1717.cmd, this.CallBack1717)
	Event.RemoveListener(cmd_1718.cmd, this.CallBack1718)
	Event.RemoveListener(cmd_1719.cmd, this.CallBack1719)
	Event.RemoveListener(cmd_1720.cmd, this.CallBack1720)
	Event.RemoveListener(cmd_1721.cmd, this.CallBack1721)
	Event.RemoveListener(cmd_1722.cmd, this.CallBack1722)
	Event.RemoveListener(cmd_1724.cmd, this.CallBack1724)
	Event.RemoveListener(cmd_1725.cmd, this.CallBack1725)
	Event.RemoveListener(cmd_1726.cmd, this.CallBack1726)
	Event.RemoveListener(cmd_1727.cmd, this.CallBack1727)
	Event.RemoveListener(cmd_1728.cmd, this.CallBack1728)
	Event.RemoveListener(cmd_1729.cmd, this.CallBack1729)
	Event.RemoveListener(cmd_1730.cmd, this.CallBack1730)
	Event.RemoveListener(cmd_1731.cmd, this.CallBack1731)
	Event.RemoveListener(cmd_1732.cmd, this.CallBack1732)
	Event.RemoveListener(cmd_1733.cmd, this.CallBack1733)
	Event.RemoveListener(cmd_1734.cmd, this.CallBack1734)
	Event.RemoveListener(cmd_1735.cmd, this.CallBack1735)
	Event.RemoveListener(cmd_1738.cmd, this.CallBack1738)
	Event.RemoveListener(cmd_1799.cmd, this.CallBack1799)
	---------------------------------------------------------------------
	Event.RemoveListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
	Event.RemoveListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
	Event.RemoveListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
	Event.RemoveListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
	Event.RemoveListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
	---------------------------------------------------------------------
	Event.RemoveListener("ChangeDesktop", this.ChangeDesktop)
end

function XiaPaiGamePanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);

	Desktops={};
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("Desktops/Desktop%d_Img",i), "Image");
		table.insert(Desktops,temp);
	end

	RoomID_Txt= LuaHelper.FindComponent(transform, "RoomID_Txt", "Text");
	Round_Txt= LuaHelper.FindComponent(transform, "Round_Txt", "Text");

	PlayerNum_Txt= LuaHelper.FindComponent(transform, "PlayerNum_Txt", "Text");
	Time_Txt= LuaHelper.FindComponent(transform, "Time_Txt", "Text");
	RoomInfo_Txt= LuaHelper.FindComponent(transform, "RoomInfo_Txt", "Text");
	if nil ~= RoomInfo_Txt then LuaHelper.SetActive(RoomInfo_Txt.gameObject, false) end
	Versions_Txt= LuaHelper.FindComponent(transform, "Versions_Txt", "Text");
	Countdown_Img= LuaHelper.FindComponent(transform, "Countdown_Img", "Image");
	LuaHelper.SetActive(Countdown_Img, false)

	Countdown_Txt= LuaHelper.FindComponent(transform, "Countdown_Img/Countdown_Txt", "Text");

	-- 用十三水的 Timer_Img 样式替换倒计时组件
	local countdownRt = LuaHelper.FindRectTransform(transform, "Countdown_Img")
	LuaHelper.LoadAndCloneTimerImg(transform, countdownRt, function(cloneRt)
		if cloneRt ~= nil then
			LuaHelper.SetActive(Countdown_Img, false)
			LuaHelper.SetSizeDelta(cloneRt, 110, 120)
			Countdown_Img = cloneRt:GetComponent("Image")
			Countdown_Txt = LuaHelper.FindComponent(cloneRt, "Text", "Text")
			LuaHelper.SetActive(Countdown_Img, false)
		end
	end)

	Ready_Txt= LuaHelper.FindComponent(transform, "Ready_Txt", "Text");
	BetTf = LuaHelper.FindComponent(transform, "Bet", "RectTransform");
	Bet_Img= LuaHelper.FindComponent(transform, "Bet/Bet_Img", "Image");
	Bet_Txt= LuaHelper.FindComponent(transform, "Bet/Bet_Img/Bet_Txt", "Text");

	ToTalBet_Img= LuaHelper.FindComponent(transform, "Bet/ToTalBet_Img", "Image");
	ToTalBet_Txt= LuaHelper.FindComponent(transform, "Bet/ToTalBet_Img/ToTalBet_Txt", "Text");
	Voice= LuaHelper.FindComponent(transform, "Voice", "RectTransform");
	Image_Frame = LuaHelper.FindComponent(transform, "Voice/Image_Frame", "Image");

	local listener = nil;
	Exit_Btn = LuaHelper.FindComponent(transform, "Exit_Btn", "Button")
	listener = UIEventListener.Get(Exit_Btn.gameObject)
	listener.onClick = this.ExitBtnEvent

	Set_Btn = LuaHelper.FindComponent(transform, "Set_Btn", "Button")
	listener = UIEventListener.Get(Set_Btn.gameObject)
	listener.onClick = this.SetBtnEvent

	UploadLog_Btn = LuaHelper.FindComponent(transform, "UploadLog_Btn", "Button")
	listener = UIEventListener.Get(UploadLog_Btn.gameObject)
	listener.onClick = this.UploadLogBtnEvent

	Position_Btn = LuaHelper.FindComponent(transform, "Position_Btn", "Button")
	listener = UIEventListener.Get(Position_Btn.gameObject)
	listener.onClick = this.PositionBtnEvent

	Round_Btn = LuaHelper.FindComponent(transform, "Round_Btn", "Button")
	listener = UIEventListener.Get(Round_Btn.gameObject)
	listener.onClick = this.RoundBtnEvent

	Video_Btn = LuaHelper.FindComponent(transform, "Video_Btn", "Button")
	listener = UIEventListener.Get(Video_Btn.gameObject)
	listener.onDown = this.OnDownVoice
    listener.onUp = this.OnUpVoice

	Chat_Btn = LuaHelper.FindComponent(transform, "Chat_Btn", "Button")
	listener = UIEventListener.Get(Chat_Btn.gameObject)
	listener.onClick = this.ChatBtnEvent

	IsFold_Btn = LuaHelper.FindComponent(transform, "IsFold_Btn", "Button")
	listener = UIEventListener.Get(IsFold_Btn.gameObject)
	listener.onClick = this.IsFoldBtnEvent

	IsBet_Btn = LuaHelper.FindComponent(transform, "IsBet_Btn", "Button")
	listener = UIEventListener.Get(IsBet_Btn.gameObject)
	listener.onClick = this.IsBetBtnEvent

	Bet_Btn = LuaHelper.FindComponent(transform, "Bet_Btn", "Button")
	listener = UIEventListener.Get(Bet_Btn.gameObject)
	listener.onClick = this.BetBtnEvent

	ButtonBg_Img = LuaHelper.FindComponent(transform, "Button/ButtonBg_Img", "Image")

	WeChat_Btn = LuaHelper.FindComponent(transform, "Button/WeChat_Btn", "Button")
	listener = UIEventListener.Get(WeChat_Btn.gameObject)
	listener.onClick = this.WeChatBtnEvent

	XianLiao_Btn = LuaHelper.FindComponent(transform, "Button/XianLiao_Btn", "Button")
	listener = UIEventListener.Get(XianLiao_Btn.gameObject)
	listener.onClick = this.XianLiaoBtnEvent

	Invite_Btn = LuaHelper.FindComponent(transform, "Button/Invite_Btn", "Button")
	listener = UIEventListener.Get(Invite_Btn.gameObject)
	listener.onClick = this.InviteBtnEvent

	CopyRoomInfo_Btn = LuaHelper.FindComponent(transform, "Button/CopyRoomInfo_Btn", "Button")
	listener = UIEventListener.Get(CopyRoomInfo_Btn.gameObject)
	listener.onClick = this.CopyRoomInfoBtnEvent

	-- 牌桌开始只保留"复制房间信息"，隐藏 微信邀请好友、邀请在线人员
	LuaHelper.SetActive(WeChat_Btn, false)
	LuaHelper.SetActive(Invite_Btn, false)

	-- 需求：隐藏麦克风(语音Video_Btn)和聊天(Chat_Btn)按钮
	LuaHelper.SetActive(Video_Btn, false)
	LuaHelper.SetActive(Chat_Btn, false)

	TotalSettlement_Btn = LuaHelper.FindComponent(transform, "Button/TotalSettlement_Btn", "Button")
	listener = UIEventListener.Get(TotalSettlement_Btn.gameObject)
	listener.onClick = this.TotalSettlementBtnEvent

    tblClientPlayers = {}
    for i = 1, 10 do
        -- local transPlayer = transform:Find(string.format("PlayerRoot/Player%d", i));
        local transPlayer = LuaHelper.FindComponent(transform, string.format("PlayerRoot/Player%d", i), "RectTransform")
        local player = XiaPaiPlayer.new();
        player:InitUi(transPlayer);
        tblClientPlayers[i] = player;
        LuaHelper.SetActive(transPlayer, false)
    end

    AnimRoot = transform:Find("AnimRoot")
    Bet = transform:Find("AnimRoot/Bet")
    Card = transform:Find("AnimRoot/Card")
	Face = transform:Find("AnimRoot/Face")
	BigWinner_Img = LuaHelper.FindComponent(transform, "AnimRoot/BigWinner_Img", "Image")

    preTab = {}
    preTab.CardPre = transform:Find("AnimRoot/Prefabs/CardPre")
    preTab.BetPre = {}
    for i = 1, 5 do
        local pre = transform:Find(string.format("AnimRoot/Prefabs/BetPre%d", i))
        table.insert(preTab.BetPre, pre)
    end

	preTab.FacePre = {}
    for i = 1, 5 do
        local pre = transform:Find(string.format("AnimRoot/Prefabs/FacePre%d", i))
        table.insert(preTab.FacePre, pre)
    end

    objPool = {}
    objPool.CardPool = ObjectPool:New(Card, preTab.CardPre.gameObject)
	objPool.BetPool = {}
    for i = 1, 5 do
        local pool = ObjectPool:New(Bet, preTab.BetPre[i].gameObject)
        table.insert(objPool.BetPool, pool)
    end
	objPool.FacePool = {}
    for i = 1, 5 do
        local pool = ObjectPool:New(Face, preTab.FacePre[i].gameObject)
        table.insert(objPool.FacePool, pool)
    end
    
end

function XiaPaiGamePanel.ShowViewByArgs(argTable)
  --logWarn("ShowViewByArgs---->>>"..gameObject.name);
  print("XP_RECONN ShowViewByArgs reconnectRoomId="..tostring(argTable and argTable.reconnectRoomId).." roomId="..tostring(argTable and argTable.roomId).." displayRoomId="..tostring(argTable and argTable.displayRoomId).." playerInfo#="..tostring(argTable and argTable.playerInfo and #argTable.playerInfo))
  if nil ~= argTable then
        if argTable.reconnectRoomId ~= nil and argTable.reconnectRoomId ~= "" then
            if not xpBeginReconnect() then
                print("XP_RECONN 重连进行中,忽略重复1726")
                return
            end
            print("XP_RECONN 发送1726请求")
            cmd_1726.request(argTable.reconnectRoomId)
            return
        end
	    -------------------------------------------------------设置数据---------------------------------------------------------------------
 	--   	luaEditor-> -----s2c----1706msg---->>:
		-- {
		--     owner = 450
		--     ruleInfo = 
		--     {
		--         difen = 25
		--         minBetNum = 31
		--         baNum = 8
		--         [yingCall] = true
		--         [isGuipai] = true
		--         maxUserNum = 7
		--         startScore = 0
		--         startNum = 2
		--         maxBetNum = 50
		--         rate = 0
		--         [trusteeship] = false
		--         roomSettingId = 0
		--         roomSoleId = '6ddf1e74-891a-4928-b136-657cde064a08'
		--         payType = 0
		--         isDaiFen = 0
		--         roomType = 0
		--         [twoIstwenty] = false
		--         [zhadanMax] = true
		--         isMustOwnerPay = 0
		--     }
		--     roomStatus = 0
		--     playerInfo = 
		--     {
		--         [1] = 
		--         {
		--             tatus = 0
		--             icon = 'https://image101.oss-cn-shenzhen.aliyuncs.com/upload/20e8ac1f-6e2a-4378-a09d-563ccf64f769_-1_417718CPS150x150.jpg'
		--             onlineStatus = 0
		--             userId = 450
		--             nickName = '21'
		--             sitDownIndex = 0
		--             score = 0
		--         }
		--     }
		--     roomType = 1
		--     code = 0
		--     roomId = '428090'
		--     currentBaNo = 0
		-- }

		xp_svrOffset = (tonumber(argTable.serverTime) or os.time()) - os.time() -- 服务器时间偏移(牌桌时钟)
 	  	gameData.roomId = argTable.roomId             --房间号
 	  	gameData.roomToken = argTable.roomToken             --房间令牌
	    gameData.roomType = argTable.roomType          --房间类型：0-大厅，1-俱乐部房间
	    gameData.roomStatus = argTable.roomStatus            --房间状态：0-初始化，1-准备，2-游戏中，3-结算，4-结束
	    gameData.owner = argTable.owner          --房主的ID
	    gameData.currentBaNo = argTable.currentBaNo          --当前把数

	    gameData.playerInfo = argTable.playerInfo      --玩家基本信息(参考下文示例)
	    gameData.ruleInfo = argTable.ruleInfo          --规则信息(参考下文示例)
	  	gameData.clubId = argTable.clubId          --俱乐部ID
	  	gameData.roomClubId = argTable.roomClubId          --当前房间的俱乐部
	  	gameData.chahuaTimeout = argTable.chahuaTimeout		--插花的时间
	  	gameData.displayRoomId = argTable.displayRoomId     --显示用房间号
	  	gameData.isReplay = argTable.isReplay               --回放标记：>0时本面板只读，禁用一切操作
	  	-- 兜底：只要处于回放(全局标记由XiaPaiReplayPanel最早置位)，本面板就是回放，
	  	-- 不依赖服务器roomInfo里的isReplay字段(之前正是该字段没传进来导致仍翻牌、出空位)。
	  	if (nil == gameData.isReplay) and (nil ~= IS_XIAPAI_REPLAY) then
	  		gameData.isReplay = 1
	  	end
	  	-- 同步到玩家类(回放时牌面直接平放、不翻牌，避免空位)。普通对局为 nil，OnDestroy 里复位。
	  	XiaPaiPlayer.IsReplay = gameData.isReplay

	  	-- 【修复·"牌局结束马上点回放就少牌乱牌/像多个回放一起播"】牌桌面板是池化复用的:进回放时,
	  	-- 刚结束的那局(或上一次回放)可能还有在途的异步定时器/延迟回调——倒计时、延时投注面板(betTimers)、
	  	-- 发牌/下注动画回调——它们会在本次回放刚起步时晚到,把旧数据贴进来、乱点跑马灯 → 回放没法看。
	  	-- 进回放前统一清掉这些遗留异步状态并作废旧阶段token(不动牌面,随后首个1711会RoundReset重铺)。
	  	if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then
	  		betPhaseToken = betPhaseToken + 1
	  		latestActorId = 0
	  		betBtnFun = nil
	  		this.DelayDisplayBet() -- 取消所有延时投注定时器
	  		if nil ~= countdownTimer then
	  			countdownTimer:Stop()
	  			countdownTimer = nil
	  		end
	  	end

		if (nil ~= argTable.playerInfo) then
	    	this.InitPlayer(argTable.playerInfo)
	    end

	    this.InitRoomInfo()

	end

	----------------------------------------------设置桌布------------------------------------
	local desktop = localDataUtils.GetDesktop()
	if (nil == desktop) or (0 == desktop) then
		desktop = 1
		localDataUtils.SaveDesktop(1)
	end
	this.ChangeDesktop(desktop)

	-------------------------------------------------------------------------------------------
	local fun = function()
		Event.Brocast(GameEvent.PlayBGM,2)
	end
	local timer = Timer.New(fun,0.1,1,false)
	timer:Start()
	-----------------------------------------------------------------------------------------

    local fun = function()
		-- GCloudVoice语音只在移动端使用，桌面端跳过（Application未注册到toLua）
    end
    local timer = Timer.New(fun, 0.1, 1, false)
    timer:Start()

	--if IsPanelActive("RequestingPanel") then
	--	UnityEditorLog("XiaPaiGamePanel.ShowViewByArgs(argTable) CloseUI RequestingPanel")
	--	Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
	--end
	this.ShowTime()
end

function XiaPaiGamePanel.OnDestroy()
	XiaPaiPlayer.IsReplay = nil  -- 退出(含回放)时复位回放标记，退出只读模式
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Desktops = {};
	RoomID_Txt = nil;
	Round_Txt = nil;
	PlayerNum_Txt = nil;
	Time_Txt= nil;
	RoomInfo_Txt = nil;
	Versions_Txt= nil;
	if nil ~= countdownFillListener then
		UpdateBeat:RemoveListener(countdownFillListener)
		countdownFillListener = nil
	end
	Countdown_Img = nil;
	Countdown_Txt = nil;
	Ready_Txt = nil;
	Bet_Img = nil;
	Bet_Txt = nil;
	ToTalBet_Img = nil;
	ToTalBet_Txt = nil;
	Voice = nil;
	Image_Frame = nil;
	Exit_Btn = nil;
	Set_Btn = nil;
	Position_Btn = nil;
	Round_Btn = nil;
	Video_Btn = nil;
	Chat_Btn = nil;
	IsFold_Btn = nil;
	IsBet_Btn = nil;
	Bet_Btn = nil;
	ButtonBg_Img = nil;
	WeChat_Btn = nil;
	XianLiao_Btn = nil;
	Invite_Btn = nil;
	CopyRoomInfo_Btn = nil;
	TotalSettlement_Btn = nil;

	AnimRoot = nil;
	Bet = nil;
	Card = nil;
	Face = nil;
	BigWinner_Img = nil;

	preTab = {};              --预制体

	tblClientPlayers = {}; 
	------------------------------------------------------------
	this.Rest();
	Event.Brocast(GameEvent.PlayBGM,1)
  --logWarn("XiaPaiGamePanel.OnDestroy---->>>");
end

-----------------------------------------内部事件------------------------------------------------

function XiaPaiGamePanel.IsSelf(id)
	return (userData.ID == id)
end

function XiaPaiGamePanel.SeatIndexGetPlayer(sitDownIndex)
    if nil ~= mainSeatIndex then
        -- 【需求·改逆时针(对齐原版)】自己=Player1(底部)。座位节点Player1..10在预制里是顺时针排布,
        -- 原映射 d+1 让"下家"(sitDownIndex+1)落到顺时针邻座=出牌顺时针;现改为落到逆时针邻座(底部偏右Player10),
        -- 即 index = ((10 - d) % 10) + 1,使整圈轮转/发牌/下注都按逆时针显示(服务端轮转顺序不变,完全自洽)。
        local d = sitDownIndex - mainSeatIndex
        if d < 0 then
            d = d + 10
        end
        local index = ((10 - d) % 10) + 1
        if index <= 0 or index >= 11 then
            logError("位置信息错误 mainSeatIndex:" .. tostring(mainSeatIndex) .. " sitDownIndex:" .. tostring(sitDownIndex))
        end
        if nil ~= tblClientPlayers[index] then
            return tblClientPlayers[index]
        else
            logError("玩家数据为空！")
			UploadLogToOss("jinniulog","xiapai/3/" ..tostring(userData.ID))
        end
    else
        logError("主玩家下标为空！")
		UploadLogToOss("jinniulog","xiapai/4/" ..tostring(userData.ID))
    end
    return nil
end

function XiaPaiGamePanel.GetClientPlayer(userId)
    for k, v in ipairs(tblClientPlayers) do
        if v:IsObject(userId) then
            return v
        end
    end
    logError("获取不到座位玩家~ userId:" .. tostring(userId))
    return nil
end

function XiaPaiGamePanel.InitPlayer(arg)
    -- items.nickName = arrayObj:GetUtfString("nickName");--昵称,
    -- items.userId = arrayObj:GetInt("userId");--玩家id
    -- items.icon = arrayObj:GetUtfString("icon");--玩家头像url
    -- items.sitDownIndex = arrayObj:GetInt("sitDownIndex");--坐标下标
    -- items.score = arrayObj:GetInt("score");--分数
    -- items.status = arrayObj:GetInt("status");--玩家状态：0初始化，1准备，2战斗中
    -- items.onlineStatus = arrayObj:GetInt("onlineStatus");--在线状态:0在线,1离线

    UnityEditorLog("XiaPaiGamePanel.InitPlayer(arg) Start")
    mainSeatIndex = nil
    local tab = {}
    for k, v in ipairs(arg) do
        if this.IsSelf(v.userId) then
            mainSeatIndex = v.sitDownIndex
            tblClientPlayers[1]:InitData(v)
            --if v.status == 0 then
            --	--显示准备按钮
            --	--LuaHelper.SetActive(Prepare_Btn, true)
            --else
            --	--LuaHelper.SetActive(Prepare_Btn, false)
            --end
            -- if nil ~= v.takeinScore then
            --     gameData.takeinScore = v.takeinScore
            -- end
            -- if nil ~= v.score then
            --     gameData.score = v.score
            -- end
        else
            if nil ~= mainSeatIndex then
                local player = this.SeatIndexGetPlayer(v.sitDownIndex)
                player:InitData(v)
            else
                table.insert(tab, v)
            end
        end
    end
    -- if nil == mainSeatIndex then
    --     UnityEditorLog("自己处于站起状态！")
    --     mainSeatIndex = 0
    --     LuaHelper.SetActive(Face_Btn, false);
    --     LuaHelper.SetActive(Voice_Btn, false);
    --     LuaHelper.SetActive(Shuffle_Btn, false);
    -- else
    --     LuaHelper.SetActive(Face_Btn, true);
    --     LuaHelper.SetActive(Voice_Btn, true);
    --     LuaHelper.SetActive(Shuffle_Btn, true);
    -- end
    if nil == mainSeatIndex then
		UnityEditorLog("一般是观看视频状态~")
		mainSeatIndex = 0
    end
    for k, v in ipairs(tab) do
        local player = this.SeatIndexGetPlayer(v.sitDownIndex)
        player:InitData(v)
    end
    this.SetSeatIDAndBtnEvent()
    UnityEditorLog("XiaPaiGamePanel.InitPlayer(arg) End")
end

function XiaPaiGamePanel.SetSeatIDAndBtnEvent()
    --设置座位号和坐下按钮事件
    for k, v in ipairs(tblClientPlayers) do
    	-----------------------------------------------------------------------------
    	local playerInfoFun = function ()
    		if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then return end -- 回放只读：禁止点头像
			Event.Brocast(GameEvent.PlaySFX,17002)
    		local userId = v:GetUserId()
			if nil ~= userId then
				Event.Brocast(GameEvent.ShowUI, "XiaPaiPlayerInfoPanel", { userId = userId, chatCoolTab = chatCoolTab ,isInteractiveExpressionBlocked = isInteractiveExpressionBlocked})
			else
				UnityEditorLog("playerInfoFun userId为空~")
			end
    	end
    	v:SetPlayerInfoFun(playerInfoFun)
    	----------------------------------------------------------------------------
    	local rubCardFun = function ()
    		if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then return end -- 回放只读：禁止搓牌
    		local userId = v:GetUserId()
    		-- 只有自己才能搓牌看暗牌
    		if nil ~= userId and this.IsSelf(userId) then
				local player = this.GetClientPlayer(userId)
				local pokerIds = player:GetRubCard()
			    if (nil ~= pokerIds) and (2 == #pokerIds) then
			    	local tab = {}
			    	tab.callFunc = function ()
		    			player:ShowHideCard()
		    			cmd_1732.request()
		    		end
			    	tab.pokerIds = pokerIds
			    	Event.Brocast(GameEvent.ShowUI,"XiaPaiRubCardPanel",tab)
			    end
    		end
 
    		-- local tab = {}
    		-- tab.callFunc = function ()
    		-- 	v:ShowHideCard()
    		-- end
    		-- local pokerIds = v:GetRubCard()
		    -- UnityEditorLog("搓牌~ pokerIds:"..tostring(pokerIds))
		    -- if (nil ~= pokerIds) and (2 == #pokerIds) then
		    -- 	tab.pokerIds = pokerIds
		    -- 	Event.Brocast(GameEvent.ShowUI,"XiaPaiRubCardPanel",tab)
		    -- end
    	end
    	v:SetRubCardFun(rubCardFun)
    	-----------------------------------------------------------------------------
    --     UnityEditorLog("XiaPaiGamePanel.SetTakeBtnEvent() k:" .. tostring(k))
    --     local player = this.SeatIndexGetPlayer(k - 1)
    --     ----------------------------------------------------------------------------
    --     local takeBtnEvent = function(go)
    --         UnityEditorLog("点击了坐下 Index:" .. tostring(k - 1))
    --         cmd_1891.request(k - 1)
    --     end
    --     player:SetTakeBtnEvent(takeBtnEvent)
    --     ----------------------------------------------------------------------------
    --     local userId = player:GetUserId()
    --     local nickName = player:GetNickName()
    --     local betBtnEvent = function()
    --         if gameData.takeinScore <= 0 then
    --             Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请先带入~" });
    --             return
    --         end
    --         if IsPanelActive("SanGongXiaZhuPanel") then
    --             Event.Brocast(GameEvent.CloseUI, "SanGongXiaZhuPanel")
    --         end
    --         Event.Brocast(GameEvent.ShowUI, "SanGongXiaZhuPanel", { nickName = nickName, followUid = userId, maxBet = gameData.score, previousBet = gameData.previousBet })
    --     end
    --     player:SetBetBtnEvent(betBtnEvent)
    --     ----------------------------------------------------------------------------
    --     local getBackBtnEvent = function()
    --         if this.IsSelf(userId) then
    --             cmd_1899.request()
    --         end
    --     end
    --     player:SetGetBackBtnEvent(getBackBtnEvent)
    --     ----------------------------------------------------------------------------
    --     player:UpdataIndex(k - 1)
    end
end

function XiaPaiGamePanel.InitCostRoomInfo()
	
end

-- function XiaPaiGamePanel.BetAnimation(fromPos, toPos, interval, callFun)
--     local mySequence = LuaHelper.DOTweenSequence();
--     local bet = objPool.BetPool:Spawn(true)
--     bet.localPosition = fromPos
--     mySequence:Append(bet:DOLocalMove(toPos, interval));
--     if nil ~= callFun then
--         mySequence:AppendCallback(callFun)
--     end
-- end

-- function XiaPaiGamePanel.SendBetAnimation(betTf, toPos, interval, callFun)
--     local mySequence = LuaHelper.DOTweenSequence();
--     mySequence:Append(betTf:DOLocalMove(toPos, interval));
--     if nil ~= callFun then
--         mySequence:AppendCallback(callFun)
--     end
-- end

function XiaPaiGamePanel.SendBetAnimation(betPreList, toPos, interval, callFun)
	if (nil ~= betPreList) and (nil ~= next(betPreList)) then
		for k, v in ipairs(betPreList) do
			local mySequence = LuaHelper.DOTweenSequence();
			mySequence:Append(v:DOLocalMove(this.GetBetToPos(toPos), interval));
			if k == #betPreList then
				if nil ~= callFun then
					mySequence:AppendCallback(callFun)
				end
			end
			Event.Brocast(GameEvent.PlaySFX, 17007) --播放:下注
		end
	else
		if nil ~= callFun then
			callFun()
		end
	end
end

-- function XiaPaiGamePanel.GetBetFromPosAndPre(userId, betNum)
--     local fromPos
--     local pre

--     if (nil == jettonLevelList) or (next(jettonLevelList) == nil) then
--         UnityEditorLog("数据错误jettonLevelList为nil")
--         return
--     end

--     for k, v in ipairs(tblClientPlayers) do
--         if v:IsObject(userId) then
--             fromPos = v:GetLocalPostion()
--         end
--     end
--     -- if fromPos == nil then
--     --     fromPos = PlayerList_Btn.transform.localPosition
--     -- end


--     if pre == nil then
--         for k, v in ipairs(jettonLevelList) do
--             if v == betNum then
--                 pre = objPool.BetPool[k]:Spawn(true)
--                 pre.localPosition = fromPos
--             end
--         end
--     end

--     return fromPos, pre
-- end

--function XiaPaiGamePanel.GetBetPre(betNum)
--	local pre
--
--    if (nil == jettonLevelList) or (next(jettonLevelList) == nil) then
--        UnityEditorLog("数据错误jettonLevelList为nil")
--        return
--    end
--
--    for k, v in ipairs(jettonLevelList) do
--        if v == betNum then
--            pre = objPool.BetPool[k]:Spawn(true)
--            pre.localPosition = fromPos
--        end
--    end
--
--    return pre
--end

function XiaPaiGamePanel.ChangePlayerInfo(tab)
	--UnityEditorLog("XiaPaiGamePanel.ChangePlayerInfo(tab) tab:"..getTableString(tab))
	if tab == nil then
        -- for k, v in ipairs(gameData.playerInfo) do
        --     if v.userId == userId then
        --         table.remove(gameData.playerInfo, k)
        --     end
        -- end
    else
    	if nil == tab.userId then
    		tab.userId = userData.ID
		end

		for k, v in ipairs(gameData.playerInfo) do
			if tab.userId == v.userId then
				if nil ~= tab.score then
					v.score = tab.score
				end
				if nil ~= tab.onlineStatus then
					v.onlineStatus = tab.onlineStatus
				end
				------------------下面信息每盘开始都需要重置的-------------
				if nil ~= tab.cardInfo then
					if #tab.cardInfo == 1 then
			            if nil == v.cardInfo then
			                v.cardInfo = {}
			                for i=1,2 do
			                	table.insert(v.cardInfo,"520")
			                end
			            end
			            table.insert(v.cardInfo,tab.cardInfo[1])
			        else
			        	v.cardInfo = tab.cardInfo
			        end
				end
				if nil ~= tab.isActive then
					v.isActive = tab.isActive
				end
				if nil ~= tab.isShowBid then
					v.isShowBid = tab.isShowBid
				end
				if nil ~= tab.isShowBigWin then
					v.isShowBigWin = tab.isShowBigWin
				end
				if nil ~= tab.point then
					v.point = tab.point
				end
				if nil ~= tab.isFold then
					v.isFold = tab.isFold
					if tab.isFold then
						v.isActive = false
					end
				end
				if nil ~= tab.win then
					v.win = tab.win
				end
				if nil ~= tab.totalBetNum then
					v.totalBetNum = tab.totalBetNum
				end
				if nil ~= tab.isCall then
					v.isCall = tab.isCall
				end
				if nil ~= tab.status then
					v.status = tab.status
				end
			else
				--非该玩家时
				if nil ~= tab.isCall then
					v.isCall = nil
				end
				
			end
		end
		for k, v in ipairs(tblClientPlayers) do
			if v:IsObject(tab.userId) then
				if nil ~= tab.score then
					v:UpdataScore(tab.score)
				end
				if nil ~= tab.onlineStatus then
					v:UpdataOnlineStatus(tab.onlineStatus)
				end
				------------------下面信息每盘开始都需要重置的-------------
				if nil ~= tab.cardInfo then
					-- UnityEditorLog("设置牌信息 tab.cardInfo："..getTableString(tab.cardInfo))
					v:SetCards(tab.cardInfo, tab.revealed)
					v:ShowCards()
				end
				if nil ~= tab.isActive then
					v:IsActive(tab.isActive)
				end
				if nil ~= tab.isShowBid then
					v:IsShowBid(tab.isShowBid)
				end
				if nil ~= tab.isShowBigWin then
					v:IsShowBigWin(tab.isShowBigWin)
				end
				if nil ~= tab.point then
					v:ShowPoint(tab.point)
				end
				if nil ~= tab.isFold then
					v:ShowIsFold(tab.isFold)
					if tab.isFold then
						v:IsActive(false)
					end
				end
				if nil ~= tab.win then
					v:ShowWin(tab.win)
				end
				if nil ~= tab.totalBetNum then
					v:UpdateTotalBetNum(tab.totalBetNum)
				end
				if nil ~= tab.isCall then
					v:ShowIsCall(tab.isCall)
				end
				if nil ~= tab.status then
					v:UpdateStatus(tab.status)
				end
			else
				--非该玩家时
				if nil ~= tab.isCall then
					v:ShowIsCall(nil)
				end
			end
		end

	end
end

function XiaPaiGamePanel.GetCardToPosPlayerList(userId)
	local toPosPlayerList = {}
	local tab = {}
	local isGetPlayer = false
	for k,v in ipairs(tblClientPlayers) do
		if (not v:IsVacancy()) then 
			if (v:IsObject(userId)) then
				isGetPlayer = true
			end
			if isGetPlayer then
				if v:IsActive() then
					table.insert(toPosPlayerList,v)
				end
			else
				table.insert(tab,v)
			end
		end
	end
	for k,v in ipairs(tab) do
		if v:IsActive() then
			table.insert(toPosPlayerList,v)
		end
	end
	return toPosPlayerList
end

function XiaPaiGamePanel.SendCardAnimation(toPosPlayerList,cardsNum,interval, callFun)
	UnityEditorLog("XiaPaiGamePanel.SendCardAnimation(toPosPlayerList,cardsNum,interval, callFun)---Start")
 	for k, v in ipairs(sendCardTweenr) do
        DG.Tweening.Tween.Kill(v, false)
    end
    objPool.CardPool:DespawnAll()
    sendCardTweenr = {};

    --local intervalUnit = interval-- / (#playerTab)
    --local intervalDelay = intervalUnit / 20
    --local fromPos = Vector3.zero
    for k, v in ipairs(toPosPlayerList) do
        --local cards = {}
        --local toPos = v:GetLocalPostion()
        for i = 1, cardsNum do
            --local card = objPool.CardPool:Spawn(true)
            --if nil ~= card then
            --    table.insert(cards, card);
            --    ------------------------------------------------------------------
            --	local cardBack = localDataUtils.GetCardBack()
			--    if (nil == cardBack) or ("" == cardBack) then
			--        cardBack = "521"
			--        localDataUtils.SaveCardBack("521")
			--    end
			--    local card_Img = card.transform:GetComponent("Image")
			--    if nil ~= card_Img then
			--    	uiUtils.UpdatePokerSprite(cardBack, card_Img, uiUtils.Tiles)
			--	end
            --    ------------------------------------------------------------------
            --    card.localPosition = fromPos
            --    local waitingTime = ((i - 1) * intervalDelay * cardsNum)-- + ((k - 1) * intervalUnit)
            --    local doTweenSequence = LuaHelper.DOTweenSequence();
            --    if waitingTime > 0 then
            --        doTweenSequence:SetDelay(waitingTime);
            --    end
            --     local soundFun = function()
			--		 Event.Brocast(GameEvent.PlaySFX, 17008) --播放:发牌
            --     end
            --    doTweenSequence:AppendCallback(soundFun)
            --    doTweenSequence:Append(card:DOLocalMove(toPos, intervalDelay * 10));
            --    if i == cardsNum then
            --        local fun = function()
            --            for k1, v1 in ipairs(cards) do
            --                objPool.CardPool:Despawn(v1.gameObject)
            --            end
            --            -- UnityEditorLog("显示牌1~ v："..tostring(v))
            --            v:ShowCards()
            --            -- UnityEditorLog("显示牌~")
            --            --还有playerInfo的数据
            --        end
            --        doTweenSequence:AppendCallback(fun)
            --        if k == (#toPosPlayerList) then
            --            if nil ~= callFun then
            --                doTweenSequence:AppendCallback(callFun)
            --            end
            --        end
            --    end
            --    table.insert(sendCardTweenr, doTweenSequence)
            --    -- if k == 1 then
            --    --     -- Event.Brocast(GameEvent.PlaySFX, 41007) --播放:发牌
            --    --     --UnityEditorLog("发牌:"..tostring(i))
            --    -- end
            --end
			-------------------------------------------------------------------------------------------
			v:ShowCards()
        end
    end
end

function XiaPaiGamePanel.GetBetPreList(betScore,pos)
	local betPreList = {}
	if (betScore >= 0) and (nil ~= jettonLevelList) and (nil ~= next(jettonLevelList)) then
		for i = #jettonLevelList,1,-1 do
			while (nil ~= jettonLevelList[i]) and (betScore > 0) and (betScore >= jettonLevelList[i]) do
				betScore = betScore - jettonLevelList[i]
				if nil ~= objPool.BetPool[i]then
				    local pre = objPool.BetPool[i]:Spawn(true)
	                local text = LuaHelper.FindComponent(pre.transform, "Text", "Text");
        			text.text = jettonLevelList[i]
		            pre.localPosition = pos
		            table.insert(betPreList,pre)
		        else
		        	logError("获取对象池筹码失败~ i:"..tostring(i))
	        	end
			end
		end
	
		if betScore > 0 then
			logError("获取筹码列表不完整~ betScore:"..tostring(betScore))
		end
	end
	return betPreList
end

function XiaPaiGamePanel.GetBetToPos(pos)
    return pos + Vector3.New(math.random(-140, 140), math.random(-100, 100), 0)
end

function XiaPaiGamePanel.RoundReset()
	UnityEditorLog("XiaPaiGamePanel.RoundReset()")
	-- 新一局：作废所有旧的 BetPanel 定时器，清理按钮残留状态
	betPhaseToken = betPhaseToken + 1
	this.DelayDisplayBet()
	betBtnFun = nil
	if IsPanelActive("XiaPaiBetPanel") then
		Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
	end
	if nil ~= Bet_Btn then LuaHelper.SetActive(Bet_Btn, false) end
	if nil ~= IsFold_Btn then LuaHelper.SetActive(IsFold_Btn, false) end
	if nil ~= IsBet_Btn then LuaHelper.SetActive(IsBet_Btn, false) end
	for k, v in ipairs(gameData.playerInfo) do
		------------------下面信息每盘开始都需要重置的-------------
    	v.cardInfo = nil
		v.isActive = nil
		v.isShowBid = nil
		v.isShowBigWin = nil
		v.point = nil
		v.isFold = nil
		v.win = nil
		v.totalBetNum = nil
		v.isCall = nil
	end
	for k, v in ipairs(tblClientPlayers) do
		------------------下面信息每盘开始都需要重置的-------------
		v:SetCards(nil)
		v:ShowCards()
		v:IsActive(nil)
		v:IsShowBid(nil)
		v:IsShowBigWin(nil)
		v:ShowPoint(nil)
		v:ShowIsFold(nil)
		v:ShowWin(nil)
		v:UpdateTotalBetNum(nil)
		v:ShowIsCall(nil)
		v:UpdateStatus(2)
	end
    -- objPool.CardPool:DespawnAll()
    for k,v in ipairs(objPool.BetPool) do
    	v:DespawnAll()
    end
    for k,v in ipairs(objPool.FacePool) do
    	v:DespawnAll()
    end

    gameData.callBetNum = 0
	this.ShowDesktopBet({toTalBet = 0, bet = 0})
end

function XiaPaiGamePanel.ShowDesktopBet(tab)
	if nil ~= tab then
		if nil ~= tab.toTalBet then
			gameData.toTalBet = tab.toTalBet
		end 
		if nil ~= tab.bet then
			gameData.bet = tab.bet
		end 
	end

	if (nil ~= gameData.toTalBet) and (gameData.toTalBet > 0) then
		ToTalBet_Txt.text = gameData.toTalBet
		LuaHelper.SetActive(ToTalBet_Img,true)
	else
		LuaHelper.SetActive(ToTalBet_Img,false)
	end
	if (nil ~= gameData.bet) and (gameData.bet > 0) then
		Bet_Txt.text = gameData.bet
		LuaHelper.SetActive(Bet_Img,true)
	else
		LuaHelper.SetActive(Bet_Img,false)
	end
end

function XiaPaiGamePanel.Countdown(time, continueFun,reminderTime)
    if nil ~= countdownTimer then
        countdownTimer:Stop()
        countdownTimer = nil;
    end
    -- 停止圆环动画
    if nil ~= countdownFillListener then
        UpdateBeat:RemoveListener(countdownFillListener)
        countdownFillListener = nil
    end

    if (nil == time) or (time <= 0) then
    	LuaHelper.SetActive(Countdown_Img,false)
    	return
    end
    Countdown_Txt.text = tostring(time)
	LuaHelper.SetActive(Countdown_Img,true)


    local index = time
    local fun = function()
        index = index - 1
		if (nil ~= reminderTime) and (index <= reminderTime) then
			Event.Brocast(GameEvent.PlaySFX,17000)
		end
        if index <= 0 then
            index = 0
            countdownTimer:Stop()
            countdownTimer = nil
            -- 停止旋转动画并重置角度
            if nil ~= countdownFillListener then
                UpdateBeat:RemoveListener(countdownFillListener)
                countdownFillListener = nil
            end
			LuaHelper.SetActive(Countdown_Img,false)
            if nil ~= continueFun then
                continueFun()
                return
            end
        end
        Countdown_Txt.text = tostring(index)
    end
    countdownTimer = Timer.New(fun, 1, -1, false)
    countdownTimer:Start()
end

function XiaPaiGamePanel.ShowTime()
	if nil ~= getTimer then
		getTimer:Stop()
		getTimer = nil;
	end
	local fun = function()
		if nil ~= Time_Txt then
			-- 时间显示服务器时间(按进桌/重连下发的 serverTime 算偏移)
			Time_Txt.text = os.date("%m-%d %H:%M:%S", os.time() + (xp_svrOffset or 0))
		end
	end
	getTimer = Timer.New(fun, 1, -1, false)
	getTimer:Start()
end

function XiaPaiGamePanel.InitRoomInfo()
	if (nil ~= gameData.displayRoomId) then
		RoomID_Txt.text = "房间号:" .. gameData.displayRoomId
	elseif (nil ~= gameData.roomId) then
		RoomID_Txt.text = "房间号:" .. gameData.roomId
	end

	if (nil ~= gameData.ruleInfo) then
		if (nil ~= gameData.ruleInfo.maxUserNum) and (nil ~= gameData.ruleInfo.baNum) and (nil ~= gameData.ruleInfo.startNum)
				and (nil ~= gameData.ruleInfo.payType) and (nil ~= gameData.ruleInfo.difen) and (nil ~= gameData.ruleInfo.minBetNum)
				and (nil ~= gameData.ruleInfo.maxBetNum) and (nil ~= gameData.ruleInfo.yingCall) and (nil ~= gameData.ruleInfo.isGuipai)
				and (nil ~= gameData.ruleInfo.zhadanMax) and (nil ~= gameData.ruleInfo.twoIstwenty) then
			--------------------------------------------------------------------------
			local payType = ""
			if (gameData.ruleInfo.payType == 0) then
				payType = "群主支付"
			elseif (gameData.ruleInfo.payType == 0) then
				payType = "AA"
			elseif (gameData.ruleInfo.payType == 0) then
				payType = "大赢家"
			end
			-------------------------------------------------------------------------
			local yingCall = ""
			if gameData.ruleInfo.yingCall then
				yingCall = "硬叫"
			else
				yingCall = "软叫"
			end
			-------------------------------------------------------------------------
			local isGuipai = ""
			if gameData.ruleInfo.isGuipai then
				isGuipai = "有大小王"
			else
				isGuipai = "无大小王"
			end
			--------------------------------------------------------------------------
			local zhadanMax = ""
			if gameData.ruleInfo.zhadanMax then
				zhadanMax = "炸弹最大"
			else
				zhadanMax = "炸弹80分"
			end
			--------------------------------------------------------------------------
			local twoIstwenty = ""
			if gameData.ruleInfo.twoIstwenty then
				twoIstwenty = "2当20分"
			else
				twoIstwenty = "2当2分"
			end
			-------------------------------------------------------------------------
			local notSmallCard = ""
			if 0 == gameData.ruleInfo.notSmallCard then
				notSmallCard = "要小牌"
			else
				notSmallCard = "不要小牌"
			end
			--------------------------------------------------------------------------
			local info = string.format("%d人%d局%d人开局 %s 底分%d 押注%d-%d %s %s %s %s %s",
					gameData.ruleInfo.maxUserNum,
					gameData.ruleInfo.baNum,
					gameData.ruleInfo.startNum,
					payType,
					gameData.ruleInfo.difen,
					gameData.ruleInfo.minBetNum,
					gameData.ruleInfo.maxBetNum,
					yingCall,
					isGuipai,
					zhadanMax,
					twoIstwenty,
					notSmallCard
			)
			-- RoomInfo_Txt 只显示:底分 / 有大小王 / 2当20 / 炸弹最大 / 进场(这几项),并显示出来(该框默认隐藏)
			local twoStr = gameData.ruleInfo.twoIstwenty and "2当20" or "2当2"
			local zhaStr = gameData.ruleInfo.zhadanMax and "炸弹最大" or "炸弹80分"
			local jinChang = ""
			if gameData.ruleInfo.joinGameScore and gameData.ruleInfo.joinGameScore > 0 then
				jinChang = "  进场:" .. gameData.ruleInfo.joinGameScore
			end
			RoomInfo_Txt.text = string.format("底分:%d分  %s  %s  %s%s", gameData.ruleInfo.difen, isGuipai, twoStr, zhaStr, jinChang)
			if nil ~= RoomInfo_Txt then LuaHelper.SetActive(RoomInfo_Txt.gameObject, true) end
		end
		-- 【需求·写死屏蔽】语音/聊天/互动表情一律屏蔽,不受房间参数(canVoice)影响:
		-- 语音、聊天按钮始终隐藏;互动表情始终不可点。只有"禁止中途退出"仍按房间配置。
		LuaHelper.SetActive(Video_Btn, false)
		LuaHelper.SetActive(Chat_Btn, false)
		isInteractiveExpressionBlocked = true
		if (nil ~= gameData.ruleInfo.canVoice) then
			local configtab = this.GetConfigData(gameData.ruleInfo.canVoice,chatConfig)
            if (nil ~= configtab[4]) and (configtab[4]) then
                cannotExit = true
            else
                cannotExit = false
            end
		end
		--if (nil ~= gameData.ruleInfo.canVoice) and (1 == gameData.ruleInfo.canVoice) then
		--	LuaHelper.SetActive(Video_Btn, false)
		--else
		--	LuaHelper.SetActive(Video_Btn, true)
		--end
	end

	Versions_Txt.text = tostring(versions)

	this.ShowRoomInfo()
end

function XiaPaiGamePanel.ShowRoomInfo()
	if (nil ~= gameData.currentBaNo) and (nil ~= gameData.ruleInfo) and (nil ~= gameData.ruleInfo.baNum) then
    	Round_Txt.text = "局数："..(gameData.currentBaNo).."/"..(gameData.ruleInfo.baNum)
    end

	if (nil ~= gameData.playerInfo) then
    	PlayerNum_Txt.text = "人数："..(#gameData.playerInfo).."人"
    end

	if (nil ~= gameData.roomStatus) and (0 == gameData.roomStatus) then
    	LuaHelper.SetActive(WeChat_Btn,false)    -- 隐藏微信邀请好友
		--LuaHelper.SetActive(XianLiao_Btn,true)
		LuaHelper.SetActive(Invite_Btn,false)    -- 隐藏邀请在线人员
		LuaHelper.SetActive(CopyRoomInfo_Btn,true)  -- 只保留复制房间信息
	else
		LuaHelper.SetActive(WeChat_Btn,false)
		--LuaHelper.SetActive(XianLiao_Btn,false)
		LuaHelper.SetActive(Invite_Btn,false)
		LuaHelper.SetActive(CopyRoomInfo_Btn,false)
    end

end

function XiaPaiGamePanel.RestUI()
    UnityEditorLog("重置一下每局的UI数据")

    if IsPanelActive("XiaPaiBetPanel") then
        --关闭下注界面
        Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
    end
	---------------------------------------------------------------------------------------------------
	if nil ~= Bet_Btn then
		LuaHelper.SetActive(Bet_Btn, false)
	end

    if IsPanelActive("XiaPaiChatPanel") then

        Event.Brocast(GameEvent.CloseUI, "XiaPaiChatPanel")
    end

    if IsPanelActive("XiaPaiPlayerInfoPanel") then

        Event.Brocast(GameEvent.CloseUI, "XiaPaiPlayerInfoPanel")
    end

    if IsPanelActive("XiaPaiRubCardPanel") then

        Event.Brocast(GameEvent.CloseUI, "XiaPaiRubCardPanel")
    end
 
	if IsPanelActive("XiaPaiRulePanel") then

        Event.Brocast(GameEvent.CloseUI, "XiaPaiRulePanel")
    end

    if IsPanelActive("XiaPaiSetPanel") then

        Event.Brocast(GameEvent.CloseUI, "XiaPaiSetPanel")
    end

    if IsPanelActive("XiaPaiResultPanel") then

        Event.Brocast(GameEvent.CloseUI, "XiaPaiResultPanel")
    end

	if nil ~= IsFold_Btn then
		LuaHelper.SetActive(IsFold_Btn,false)
	end
	if nil ~= IsBet_Btn then
		LuaHelper.SetActive(IsBet_Btn,false)
	end
end

function XiaPaiGamePanel.Rest()
	this.RestUI()
	
 	mainSeatIndex = nil;                --主玩家下标 ，从0开始的

	objPool.CardPool:DespawnAll()
	for k,v in ipairs(objPool.BetPool) do
		v:DespawnAll()
	end
	for k,v in ipairs(objPool.FacePool) do
		v:DespawnAll()
	end

 	for k, v in ipairs(sendCardTweenr) do
        DG.Tweening.Tween.Kill(v, false)
    end
	sendCardTweenr = {}

	for k, v in ipairs(bigWinnerTweenr) do
		DG.Tweening.Tween.Kill(v, false)
	end
	bigWinnerTweenr = {}
	if nil ~= BigWinner_Img then
		LuaHelper.SetActive(BigWinner_Img, false)
	end

	--for k, v in ipairs(betTimers) do
	--	v:Stop()
	--end
	--betTimers = {}
	this.DelayDisplayBet()

    if nil ~= countdownTimer then
        countdownTimer:Stop()
        countdownTimer = nil;
    end

	for k, v in ipairs(tblClientPlayers) do
		v:QuitGame()
	end

	if nil ~= getTimer then
		getTimer:Stop()
		getTimer = nil;
	end

	betBtnFun = nil;

	isInteractiveExpressionBlocked = true; --需求:写死屏蔽,清理也保持true

    tblVoice = nil
    voiceTimer = nil
    totalSettlementFun = nil
    gameData.Destroy();
	chatCoolTab = {};--各聊天的冷却时间 记录时间戳
end

function XiaPaiGamePanel.DelayDisplayBet(fun, time) --这个延时显示投注界面是处理服务器返回的数据太快了~客户端的隐藏界面和显示界面可能没有那么快~
    if nil ~= fun then
		if nil == time then
			time = 0.3
		end
		local timer = Timer.New(fun, time, 1, false)
		table.insert(betTimers, timer)
		timer:Start()
	else
		for k, v in ipairs(betTimers) do
			v:Stop()
		end
		betTimers = {}
	end
end

function XiaPaiGamePanel.GetConfigData(value, config)
	local tab = {}
	if (nil ~= value) and (nil ~= config) then
		local value1 = value
		for i = #config, 1, -1 do
			if (nil ~= config[i]) then
				if value1 >= config[i] then
					value1 = value1 - config[i]
					tab[i] = true
				else
					tab[i] = false
				end
			end
		end
	end
	return tab
end
-----------------------------------------点击事件------------------------------------------------

function XiaPaiGamePanel.ExitBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.ExitBtnEvent(go) 点击")
    -- 回放模式：退出按钮 = 关闭回放(同时关回放控制面板与牌桌)
    if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then
        if IsPanelActive("XiaPaiReplayPanel") then
            Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel")
        end
        Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
        Event.Brocast(GameEvent.PlaySFX,10)
        return
    end
    -- 游戏进行中（status 1~3）不允许退出；status 0=未开始或4=已结算 才能退出
    if (nil ~= gameData.roomStatus) and (gameData.roomStatus > 0) and (gameData.roomStatus < 4) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="当前游戏不允许退出，请等待本局结束~"})
        return
    end
    local tab = {}
    tab.content = "是否返回俱乐部？";
    tab.btnData = {
        [1] = { fun = function() cmd_1708.request() end, mess = "确定" },
        [2] = { fun = function() UnityEditorLog("取消") end, mess = "取消" }
    };
    Event.Brocast(GameEvent.ShowUI,"CommonDisposePanel",tab);
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.SetBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.SetBtnEvent(go) 点击")
	if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then return end -- 回放只读
	Event.Brocast(GameEvent.ShowUI, "XiaPaiSetPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.UploadLogBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.UploadLogBtnEvent(go) 点击")
	-- 需求：报错按钮改为点击无反应（保留按钮显示，不再上传日志/不弹任何提示）
	do return end
	--local index = 0;
	--local fun = function()
	--	if (Application.platform == RuntimePlatform.Android) then
	--		local outPath = LuaHelper.GetOutPath()
	--		if (nil ~= outPath) and ("" ~= outPath) then
	--			index = index + 1
	--			UnityEditorLog("--------------------------------这是第"..index.."次上传log-------------------------------------")
	--			UnityEditorLog("输出log地址：" .. tostring(outPath))
	--			local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
	--			--UnityEditorLog("#outPath:"..tostring(#outPath))
	--			--UnityEditorLog("txtName:"..tostring(txtName))
	--			local bucketName = "jinniulog"
	--			local objectName = "xiapai/" ..tostring(userData.ID).."/" ..txtName--..".txt"
	--			local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
	--			local fun = function(url)
	--				--url 为上传成功的图片地址
	--				UnityEditorLog("上传成功~url：" .. tostring(url))
	--				--if nil ~= callFun then
	--				--	callFun(url)
	--				--end
	--				if 1 == index then
	--					Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
	--				end
	--			end
	--			PutFileToOss(bucketName, objectName, bytes, fun)
	--		else
	--			UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
	--		end
	--	else
	--		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "功能未开放~"})
	--	end
	--end
	--local timer = Timer.New(fun, 3, 2, false)
	--timer:Start()
	------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
	--local timer1 = Timer.New(fun, 60, 2, false)
	--timer1:Start()
	----------------------------------------------------------------------------------------------------------------------------------------
	UploadLogToOss("jinniulog","xiapai/" ..tostring(userData.ID),true)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.PositionBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.PositionBtnEvent(go) 点击")
end

function XiaPaiGamePanel.RoundBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.RoundBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI, "XiaPaiRulePanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.VideoBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.VideoBtnEvent(go) 点击")
end

function XiaPaiGamePanel.ChatBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.ChatBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI, "XiaPaiChatPanel",{chatCoolTab = chatCoolTab})
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.IsFoldBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.IsFoldBtnEvent(go) 点击")
	if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then return end -- 回放只读
	local id = ActionId.Ensure(xpPendingActions, "earlyFold", "1")
	cmd_1733.request(id)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.IsBetBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.IsBetBtnEvent(go) 点击")
	if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then return end -- 回放只读
	local id = ActionId.Ensure(xpPendingActions, "earlyFollow", "1")
	cmd_1735.request(id)
end

function XiaPaiGamePanel.BetBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.BetBtnEvent(go) 点击")
	if (nil ~= gameData.isReplay) and (gameData.isReplay > 0) then return end -- 回放只读
	if nil ~= betBtnFun then
		betBtnFun()
		betBtnFun = nil;
	end
	--------------------------------------------------------------------------------------------------
	--local index = 0;
	--local fun = function()
	--	if (Application.platform == RuntimePlatform.Android) then
	--		local outPath = LuaHelper.GetOutPath()
	--		if (nil ~= outPath) and ("" ~= outPath) then
	--			index = index + 1
	--			UnityEditorLog("--------------------------------这是第" .. index .. "次上传log-------------------------------------")
	--			UnityEditorLog("输出log地址：" .. tostring(outPath))
	--			local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
	--			--UnityEditorLog("#outPath:"..tostring(#outPath))
	--			--UnityEditorLog("txtName:"..tostring(txtName))
	--			local bucketName = "jinniulog"
	--			local objectName = "xiapai/0/" ..tostring(userData.ID).."/" ..txtName--..".txt"
	--			local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
	--			local fun = function(url)
	--				--url 为上传成功的图片地址
	--				UnityEditorLog("上传成功~url：" .. tostring(url))
	--				--if nil ~= callFun then
	--				--	callFun(url)
	--				--end
	--				--Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
	--			end
	--			PutFileToOss(bucketName, objectName, bytes, fun)
	--		else
	--			UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
	--		end
	--	end
	--end
	--local timer = Timer.New(fun, 3, 2, false)
	--timer:Start()
	------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
	--local timer1 = Timer.New(fun, 60, 2, false)
	--timer1:Start()
    ----------------------------------------------------------------------------------------------------------------------------------------
	UploadLogToOss("jinniulog","xiapai/0/" ..tostring(userData.ID))
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.WeChatBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.WeChatBtnEvent(go) 点击")
    local content = cn.sharesdk.unity3d.ShareContent.New()
    content:SetText("房间号："..gameData.roomId)
    content:SetTitle("[欢乐吓牌]")
    content:SetImageUrl(luaAppConfig.LogoImageUrl)
    content:SetUrl("www.baidu.com")
    content:SetShareType(cn.sharesdk.unity3d.ContentType.Webpage)
    shareUtils.ShareWeChat(content)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.XianLiaoBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.XianLiaoBtnEvent(go) 点击")
end

function XiaPaiGamePanel.InviteBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.InviteBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI,"XiaPaiInvitePanel",{clubId = gameData.roomClubId,roomId = gameData.roomId ,roomToken = gameData.roomToken,roomInfo = RoomInfo_Txt.text})
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.CopyRoomInfoBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.CopyRoomInfoBtnEvent(go) 点击")
    -- 复制当前显示的房号(displayRoomId，即顶部"房间号:"那个6位号)，无则退回内部roomId
    local roomNo = tostring(gameData.displayRoomId or gameData.roomId or "")
    LuaHelper.OnCopy(roomNo)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "已复制房间号："..roomNo})
	Event.Brocast(GameEvent.PlaySFX,10)
end

function XiaPaiGamePanel.TotalSettlementBtnEvent(go)
	UnityEditorLog("XiaPaiGamePanel.TotalSettlementBtnEvent(go) 点击")
	if nil ~= totalSettlementFun then
		totalSettlementFun()
		totalSettlementFun = nil;
		LuaHelper.SetActive(ButtonBg_Img, false)
		LuaHelper.SetActive(TotalSettlement_Btn, false)
		Event.Brocast(GameEvent.PlaySFX,17006)
	end
end
------------------------------------------------------------------------------------------------------

function XiaPaiGamePanel.OnDownVoice(go)
	if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[4]) and ((os.time() - chatCoolTab[4]) < 5) and (nil ~= chatCoolTab[1]) and ((os.time() - chatCoolTab[1]) < 5) then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
		return
	end

    LuaHelper.SetActive(Voice, true)

    Event.Brocast(GameEvent.CloseBGM, {})
    Event.Brocast(GameEvent.CloseSFX, {})
    LuaHelper.GetGCloudVoiceManager():StartRecording(string.format("%s/recording1.dat", luaAppConfig.GCloundVoiceLocalPath))

    if voiceTimer == nil then
        voiceTimer = UpdateBeat:CreateListener(this.VoiceAnim)
    end
    Image_Frame.fillAmount = 0
    UpdateBeat:AddListener(voiceTimer)
end

function XiaPaiGamePanel.VoiceAnim()
    local delta = Time.deltaTime or Time.unscaledDeltaTime
    if Image_Frame == nil then
        if voiceTimer ~= nil then
            UpdateBeat:RemoveListener(voiceTimer)
        end
    else
        Image_Frame.fillAmount = Image_Frame.fillAmount + (delta / 10.0)
        if Image_Frame.fillAmount >= 1 then
            Image_Frame.fillAmount = 1
            if voiceTimer ~= nil then
                UpdateBeat:RemoveListener(voiceTimer)
            end
        end
    end
end

function XiaPaiGamePanel.OnUpVoice(go)

    LuaHelper.SetActive(Voice, false)
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX, {})
    local ret = LuaHelper.GetGCloudVoiceManager():StopRecording()
    if ret == 0 then
        local recordFilePath = string.format("%s/recording1.dat", luaAppConfig.GCloundVoiceLocalPath)
        LuaHelper.GetGCloudVoiceManager():PlayRecordedFile(recordFilePath)
        LuaHelper.GetGCloudVoiceManager():UploadRecordedFile(recordFilePath, 10000)

        if nil == tblVoice then
            tblVoice = {}
        end
        tblVoice[recordFilePath] = userData.ID
        --local player = this.MoveSeaId(tblVoice[recordFilePath])
        --if nil ~= player then
        --    -- player:Talking(true)
        --end
    end

end

function XiaPaiGamePanel.GCVoiceOnJoinRoomComplete(msg)
    LuaHelper.GetGCloudVoiceManager():ApplyMessageKey(5000)
end

function XiaPaiGamePanel.GCVoiceOnApplyMessageKeyComplete(msg)
    -- canUseRecordVoice = true
    LuaHelper.GetGCloudVoiceManager():SetMaxMessageLength(10000)
end

function XiaPaiGamePanel.GCVoiceOnUploadReccordFileComplete(msg)
    Cmd_1017.request(4, msg.fileid)
end

function XiaPaiGamePanel.GCVoiceOnDownloadRecordFileComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local userId = tblVoice[msg.filepath]
        local player = this.GetClientPlayer(userId)
        if nil ~= player then
            player:ShowTalking(true)
        end
    end
    LuaHelper.GetGCloudVoiceManager():PlayRecordedFile(msg.filepath)
end

function XiaPaiGamePanel.GCVoiceOnPlayRecordFilComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local userId = tblVoice[msg.filepath]
        local player = this.GetClientPlayer(userId)
        if nil ~= player then
            player:ShowTalking(false)
        end
        tblVoice[msg.filepath] = nil
    end
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX, {})
    --for k,v in ipairs(tblClientPlayers) do
    --    v:ShowTalking(false)
    --end
end
------------------------------------------------------------------------------------------------------------
function XiaPaiGamePanel.CallbackLogin(msg)
    if msg.roomId ~= nil and msg.roomId ~= "" then
        -- 回桌重连统一由 ShowViewByArgs(reconnectRoomId) 发1726、CallBack1726重建牌桌。
        -- 此处【不再】Rest+发1726：登录事件派发时本回调会抢先触发，若在此 Rest 会清空刚重建的牌桌、
        -- 还和 ShowViewByArgs 双发1726打架，导致重连后进到空房、房号显示旧值。
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "房间不存在或者已解散", time = 3 })
        local fun = function()
            if not IsPanelActive("MainPanel") then
                Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "XiaPai" , clubId = gameData.clubId})
            end
            if IsPanelActive("XiaPaiGamePanel") then
                Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
            end
        end
        if globalData.ReconnectLogin then   --如果出现重连的时候，等待重连完成再返回大厅，延迟的时间需要大于延迟设置重连完成的时间
            local timer = Timer.New(fun, 1, 1, false)
            timer:Start()
        else
            fun()
        end
    end
end

function XiaPaiGamePanel.Callback1017(msg)
    UnityEditorLog("XiaPaiGamePanel.Callback1017(msg) msg:" .. getTableString(msg))

end

function XiaPaiGamePanel.Callback1037(msg)
    UnityEditorLog("XiaPaiGamePanel.Callback1037(msg) msg:" .. getTableString(msg))
	local player = this.GetClientPlayer(msg.userId)
	if nil == chatCoolTab then
		chatCoolTab = {}
	end
	if nil ~= player then
		chatCoolTab[msg.msgType] = os.time() --记录对应的时间戳
		if msg.msgType == 1 then
			--固定聊天内容
			local index = tonumber(msg.content) % 10
			local str = xiaPaiData.WordContent[index]
			player:ShowChatTextWord(str)
			Event.Brocast(GameEvent.PlaySFX, 17020 + index)  --聊天
		elseif msg.msgType == 2 then
			--自定义聊天内容
			player:ShowChatTextWord(msg.content)
		elseif msg.msgType == 3 then
			--表情
			local index = tonumber(msg.content)
			local tab = {}
			tab.abName = xiaPaiData.FaceContent[index].abName
			tab.fileName = xiaPaiData.FaceContent[index].fileName
			tab.count = xiaPaiData.FaceContent[index].count
			tab.frame = xiaPaiData.FaceContent[index].frame
			player:ShowChatFace(tab)
		elseif msg.msgType == 4 then
			--
			local recordFilePath = string.format("%s/%s1.dat", luaAppConfig.GCloundVoiceLocalPath, msg.content)
			if nil == tblVoice then
				tblVoice = {}
			end
			tblVoice[recordFilePath] = msg.userId
			LuaHelper.GetGCloudVoiceManager():DownloadRecordedFile(msg.content, recordFilePath, 10000)

			Event.Brocast(GameEvent.CloseBGM, {})
			Event.Brocast(GameEvent.CloseSFX, {})
		elseif msg.msgType == 5 then
			--5网址，

		elseif msg.msgType == 6 then
			--6固定消息

		elseif msg.msgType == 7 then
			--7互动表情
			local strArr = string.split(msg.content, ',')
			if 2 == #strArr then
				local index = tonumber(strArr[1])
				local toUserId = tonumber(strArr[2])
				if (nil ~= index) and (nil ~= toUserId) then
					local toPlayer = this.GetClientPlayer(toUserId)
					local fromPos = player:GetLocalPostion()
					local toPos = toPlayer:GetLocalPostion()
					local pre = objPool.FacePool[index]:Spawn(true)
					pre.localPosition = fromPos
					local fun = function()
						objPool.FacePool[index]:Despawn(pre.gameObject)
						local tab = {}
						tab.abName = xiaPaiData.InteractiveEmoticons[index].abName
						tab.fileName = xiaPaiData.InteractiveEmoticons[index].fileName
						tab.count = xiaPaiData.InteractiveEmoticons[index].count
						tab.frame = xiaPaiData.InteractiveEmoticons[index].frame
						toPlayer:ShowChatFace(tab)
						Event.Brocast(GameEvent.PlaySFX,17030 + index)
					end
					local mySequence = LuaHelper.DOTweenSequence();
					mySequence:Append(pre:DOLocalMove(toPos, 0.5));
					mySequence:AppendCallback(fun)
				end
			end
		end
	end
end

function XiaPaiGamePanel.Callback1099(msg)
    UnityEditorLog("XiaPaiGamePanel.Callback1099(msg) msg:" .. getTableString(msg))
    if msg.msgCode == "OTHER_DEVICE_LOGIN" then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "该账号在其他设备上登陆了" });
    elseif msg.msgCode == "FORCED_OFFLINE" then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "强制下线" });
    end
end

function XiaPaiGamePanel.CallBack1703(msg)
	UnityEditorLog(string.format("-----s2c----1703msg---->>:%s",getTableString(msg)))
	this.ChangePlayerInfo(msg)
end

function XiaPaiGamePanel.CallBack1707(msg)
	UnityEditorLog(string.format("-----s2c----1707msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		for i = #gameData.playerInfo, 1, -1 do
			if (gameData.playerInfo[i].userId == msg.userId) then
				table.remove(gameData.playerInfo, i)
			end
		end
		table.insert(gameData.playerInfo, msg)
		local player = this.SeatIndexGetPlayer(msg.sitDownIndex)
		player:InitData(msg)
		this.ShowRoomInfo()
	end
end

function XiaPaiGamePanel.CallBack1708(msg)
	UnityEditorLog(string.format("-----s2c----1708msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		-- 退出后返回【俱乐部牌桌列表】(不是停在大厅)。优先"来源俱乐部"CurClubId
		-- (合并俱乐部里牌桌归属创建者副俱乐部,中途加入者可能非其成员,用它查积分会报错为空)
		local savedClubId = gameData.clubId
		if globalData.CurClubId and globalData.CurClubId ~= 0 then
			savedClubId = globalData.CurClubId
		end
		if not IsPanelActive("MainPanel") then
			Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "XiaPai" , clubId = savedClubId})
		end
		Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
		-- MainPanel 已存在时上面的 ShowViewByArgs 不会触发,需手动跳回俱乐部牌桌列表(参考大结算返回)
		if savedClubId ~= nil and savedClubId ~= 0 then
			Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
		end
	end
end

function XiaPaiGamePanel.CallBack1709(msg)
	UnityEditorLog(string.format("-----s2c----1709msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		for i = #gameData.playerInfo, 1, -1 do
			if (gameData.playerInfo[i].userId == msg.userId) then
				table.remove(gameData.playerInfo, i)
			end
		end
		local player = this.GetClientPlayer(msg.userId)
		player:QuitGame()
		this.ShowRoomInfo()
	end
end

function XiaPaiGamePanel.CallBack1710(msg)
	UnityEditorLog(string.format("-----s2c----1710msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		if this.IsSelf(msg.userId) then
		    if not IsPanelActive("MainPanel") then
		        Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "XiaPai" , clubId = gameData.clubId})

		    end
		    Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
		else
			for i=#gameData.playerInfo,1,-1 do
				if (gameData.playerInfo[i].userId == msg.userId) then
					table.remove(gameData.playerInfo,i)
				end
			end
	        local player = this.GetClientPlayer(msg.userId)
	        player:QuitGame()
    	end
	end
end

function XiaPaiGamePanel.CallBack1711(msg)
	UnityEditorLog(string.format("-----s2c----1711msg---->>:%s",getTableString(msg)))

	----------------------------------------------------------------------------
	-- LuaHelper.SetActive(WeChat_Btn,false)
	-- LuaHelper.SetActive(XianLiao_Btn,false)
	-- LuaHelper.SetActive(CopyRoomInfo_Btn,false)
	gameData.roomStatus = 2 -- 游戏进行中，禁止退出
	gameData.currentBaNo = msg.currentBaNo
	this.ShowRoomInfo()
	this.RoundReset()
	----------------------------------------------------------------------------
	if nil ~= msg.banUserArr then
		for k,v in ipairs(msg.banUserArr) do
			if nil ~= v.userId then
				v.status = 3
				this.ChangePlayerInfo(v)
			end
		end
	end

	if nil ~= msg.RESULT then
		for k,v in ipairs(msg.RESULT) do
			--------------------先设置激活状态，方便后面发牌----------------------
			v.isActive = true
			this.ChangePlayerInfo(v)
			------------------------------------------
			local fun = function ()
				v.totalBetNum = v.difen
				this.ChangePlayerInfo(v)

				-- gameData.toTalBet = gameData.toTalBet + v.difen
				-- -- if this.IsSelf(v.userId) then
				-- -- 	gameData.toTalBet = gameData.bet + v.difen
				-- -- end
				-- if k == #msg.RESULT then
				-- 	this.ShowDesktopBet()
				-- end
				this.ShowDesktopBet({toTalBet = (gameData.toTalBet + v.difen)})
			end
			local player =  this.GetClientPlayer(v.userId)
			local fromPos = player:GetLocalPostion()
			local betPreList = this.GetBetPreList(v.difen,fromPos)
			-- local toPos = this.GetBetToPos(BetTf.localPosition)
			this.SendBetAnimation(betPreList,BetTf.localPosition,0.3,fun)
		end
	end
	Event.Brocast(GameEvent.PlaySFX,17004)
end

function XiaPaiGamePanel.CallBack1712(msg)
	UnityEditorLog(string.format("-----s2c----1712msg---->>:%s",getTableString(msg)))
	if nil ~= msg.handCardsInfo then 
		local cardArr = string.split(msg.handCardsInfo, ',')
		if 2 == #cardArr then
			-- gameData.handCardsInfo = cadArr
			local tab = {}
			tab.userId = userData.ID

			if nil ~= msg.userId then
				--这是回放情况
				tab.userId = msg.userId
			end

			tab.cardInfo = cardArr
			this.ChangePlayerInfo(tab)

			if nil ~= msg.userId then
				--这是回放情况
				local player = this.GetClientPlayer(msg.userId)
				if nil ~= player then
					player:ShowHideCard()
				end
			end
			--gameData.advanceDirCard = false --本局是否弃牌了
			--if not gameData.advanceDirCard then
			--	LuaHelper.SetActive(IsFold_Btn,true)
			--end
		else
			logError("发2张自己才能看得见的 暗牌 错误")
		end
	end
end

function XiaPaiGamePanel.CallBack1713(msg)
	UnityEditorLog(string.format("-----s2c----1713msg---->>:%s",getTableString(msg)))
	if nil ~= msg.faPaiID then
		--local fromPos = Vector3.zero
		local toPosPlayerList = this.GetCardToPosPlayerList(msg.faPaiID)
		if nil ~= msg.handCardsNum then
			this.SendCardAnimation(toPosPlayerList,msg.handCardsNum,1)
		end
	end 
end

function XiaPaiGamePanel.CallBack1714(msg)
	UnityEditorLog(string.format("-----s2c----1714msg---->>:%s",getTableString(msg)))
	if nil ~= msg.fapaiInfo then
		-- 新一轮明牌发完 = 新的 betting 阶段，作废所有旧的 BetPanel 定时器
		betPhaseToken = betPhaseToken + 1
		latestActorId = 0 -- 新一轮重置当前操作者,避免上一轮残留
		this.DelayDisplayBet()
		if IsPanelActive("XiaPaiBetPanel") then
			Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
		end
		if nil ~= Bet_Btn then LuaHelper.SetActive(Bet_Btn, false) end
		-- 重置所有玩家的"轮到他"圆圈，避免上一阶段的 isShowBid 残留
		for k, v in ipairs(tblClientPlayers) do
			v:IsShowBid(nil)
		end

		local isHaveMe = false
		for k,v in ipairs(msg.fapaiInfo) do
			local tab = {}
			tab.userId = v.userId
			tab.cardInfo = {[1] = v.handCardsInfo}
			tab.point = v.point
			this.ChangePlayerInfo(tab)
			if this.IsSelf(v.userId) then
				isHaveMe = true
			end
		end
		if isHaveMe then
			gameData.advanceAction = false
		else
			gameData.advanceAction = true
			LuaHelper.SetActive(IsFold_Btn,false)
			LuaHelper.SetActive(IsBet_Btn,false)
		end
	end
end

function XiaPaiGamePanel.CallBack1715(msg)
	UnityEditorLog(string.format("-----s2c----1715msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		betPhaseToken = betPhaseToken + 1
		this.DelayDisplayBet()
		LuaHelper.SetActive(Bet_Btn,false)
	end
end

-- 跑马灯单一真相源:把"轮到谁操作"集中到 latestActorId,并同步刷新所有玩家跑马灯(仅当前操作者亮,其余熄灭)。
-- 修复"两家同时跑马灯":原先点亮/熄灭散落在多个【被下注筹码动画延迟 + betPhaseToken 校验】的回调里;
-- 当本人提前弃牌→自己的 1720(弃牌确认)使 token 递增→被延迟的 1716 回调走到 token 校验直接 return,
-- 从此【再也不会熄灭叫牌人的跑马灯】,叠加 1721 点亮的下家,就出现两家跑马灯。
-- 集中、同步、与动画/token 解耦地刷新,可彻底避免(每条轮转消息一到就把跑马灯收敛成唯一)。
function XiaPaiGamePanel.RefreshActorMarquee(actorId)
	actorId = actorId or 0
	-- 结算/结束态没有“当前操作者”：即使迟到的下注轮转消息带 doUserId，也不能再点亮跑马灯。
	if (0 ~= actorId) and (nil ~= gameData) and ((3 == gameData.roomStatus) or (4 == gameData.roomStatus)) then
		actorId = 0
	end
	latestActorId = actorId
	if nil == tblClientPlayers then return end
	for _, v in ipairs(tblClientPlayers) do
		if (nil ~= v) and (nil ~= v.userId) then
			v:IsShowBid(v.userId == latestActorId)
		end
	end
end

function XiaPaiGamePanel.CallBack1716(msg)
	UnityEditorLog(string.format("-----s2c----1716msg---->>:%s",getTableString(msg)))

	-- 同步把跑马灯刷新到新操作者(doUserId):不等下注动画、不受 token 影响,避免竞态残留
	if nil ~= msg.doUserId then this.RefreshActorMarquee(msg.doUserId) end

	-- 【修复·提前跟注方看到的总投注/叫牌人分数与对家不一致】
	-- 叫牌人(callUserId)的分数/总投注、桌面总投注(toTalBet)是必须始终生效的真实数据,不能和
	-- "要不要弹叫/跟注面板"这类纯UI意图共用同一个 betPhaseToken 校验。之前这两处数据更新被塞进
	-- 下面 0.3s 下注动画延迟的 fun 闭包里,同受 token 校验:若在这 0.3s 窗口内本地又发生了"自己
	-- 提前跟注/提前弃牌被自动执行"(1719/1721 会把 token+1),下面的 capturedToken 校验直接失败、
	-- 整个闭包连同这两处数据更新一起被跳过——叫牌人的分数/总投注和桌面总投注都少了这一笔,
	-- 导致提前跟注方自己的总投注显示和对家不一致。改为在动画播放前就同步生效，与 1719/1721 里
	-- 数据更新不受动画/token 影响的写法保持一致。
	if (nil ~= msg.callUserId) and (nil ~= msg.totalBetNum) then
		this.ChangePlayerInfo({userId = msg.callUserId,score = msg.myScore,isShowBid = false,totalBetNum = msg.totalBetNum})
	end
	this.ShowDesktopBet({toTalBet = (gameData.toTalBet + msg.callCardScore), bet = msg.callCardScore})
	gameData.callBetNum = msg.callCardScore

	local capturedToken = betPhaseToken -- 捕获当前 token，动画回调触发时用于校验
	local fun = function ()
		-- 若 token 已变（新阶段开始），跳过纯UI意图更新(面板/按钮/倒计时)，避免残留
		if capturedToken ~= betPhaseToken then return end

		-- 【修复·下注动画延迟竞态】叫牌人下注动画(~0.3s)期间,若下家已"提前弃牌",
		-- 服务端会在300ms后自动替下家弃牌(1721)把回合推进到下下家。本 fun 被动画延迟、最后才跑,
		-- 若回合已被推进(doUserId 不再是当前操作者),只做与回合无关的安全更新后返回;
		-- 否则照旧给下家点亮跑马灯/关掉下下家刚弹的下注面板→"两家同时跑马灯"+"下下家只剩点击操作"。
		if msg.doUserId ~= latestActorId then
			Event.Brocast(GameEvent.PlaySFX,17001)
			return
		end

		if this.IsSelf(msg.doUserId) then
			if (nil == msg.advanceDirCard) or (0 == msg.advanceDirCard) then
				local tok = betPhaseToken
				this.DelayDisplayBet(function()
					if tok ~= betPhaseToken then return end -- 二次校验
					Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{betScore = msg.callCardScore})
				end)
				LuaHelper.SetActive(IsFold_Btn,false)
				LuaHelper.SetActive(IsBet_Btn,false)
				gameData.advanceAction = true
				betBtnFun = function()
					Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{betScore = msg.callCardScore})
				end
				LuaHelper.SetActive(Bet_Btn,true)
				betBtnFun() -- 轮到自己直接弹出跟注/弃牌面板，不用再点"操作"
			end
		else
			-- 不是我的回合：取消旧的 BetPanel 定时器，若 BetPanel 还开着则关掉
			this.DelayDisplayBet()
			if IsPanelActive("XiaPaiBetPanel") then
				Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
			end
			if not gameData.advanceAction then
				LuaHelper.SetActive(IsFold_Btn,true)
				LuaHelper.SetActive(IsBet_Btn,true)
			end
		end
		this.ChangePlayerInfo({userId = msg.doUserId,isShowBid = true})
		this.Countdown(15,nil,3)
		Event.Brocast(GameEvent.PlaySFX,17001)
	end
	local player = this.GetClientPlayer(msg.callUserId)
	local pos = player:GetLocalPostion()
	local betPreList = this.GetBetPreList(msg.callCardScore,pos)
	this.SendBetAnimation(betPreList,BetTf.localPosition,0.3,fun)
end

function XiaPaiGamePanel.CallBack1717(msg)
	UnityEditorLog(string.format("-----s2c----1717msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		if nil ~= msg.callUserId then this.RefreshActorMarquee(msg.callUserId) end -- 首叫者即当前操作者:同步点亮跑马灯
		if this.IsSelf(msg.callUserId) then
			local minBetNum = gameData.ruleInfo.minBetNum
			if gameData.callBetNum > 0 then
				minBetNum = gameData.callBetNum
			end
			-- Bug1修复：先取消旧定时器+关闭旧BetPanel（避免残留的跟注/弃牌面板），再开新的
			this.DelayDisplayBet()
			if IsPanelActive("XiaPaiBetPanel") then
				Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
			end
			LuaHelper.SetActive(IsFold_Btn,false)
			LuaHelper.SetActive(IsBet_Btn,false)
			gameData.advanceAction = true
			local tok = betPhaseToken
			this.DelayDisplayBet(function()
				if tok ~= betPhaseToken then return end
				Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{maxBetNum = gameData.ruleInfo.maxBetNum,minBetNum = minBetNum,yingCall = gameData.ruleInfo.yingCall})
			end)
			betBtnFun = function()
				Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{maxBetNum = gameData.ruleInfo.maxBetNum,minBetNum = minBetNum,yingCall = gameData.ruleInfo.yingCall})
			end
			LuaHelper.SetActive(Bet_Btn,true)
			betBtnFun() -- 轮到自己(首叫)直接弹出叫牌面板，不用再点"操作"
		else
			-- Bug3修复：轮到别人（机器人）时，取消所有旧的 BetPanel 定时器并关闭残留面板
			this.DelayDisplayBet()
			if IsPanelActive("XiaPaiBetPanel") then
				Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
			end
			if nil ~= Bet_Btn then LuaHelper.SetActive(Bet_Btn, false) end
			if not gameData.advanceAction then
				LuaHelper.SetActive(IsFold_Btn,true)
				LuaHelper.SetActive(IsBet_Btn,true)
			end
		end
		this.ChangePlayerInfo({userId = msg.callUserId,isShowBid = true,isCall = true})
		this.Countdown(15,nil,3)
		this.ShowDesktopBet({bet = 0})
	end
end

function XiaPaiGamePanel.CallBack1718(msg)
	UnityEditorLog(string.format("-----s2c----1718msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		betPhaseToken = betPhaseToken + 1
		this.DelayDisplayBet()
		LuaHelper.SetActive(Bet_Btn,false)
	end
end

function XiaPaiGamePanel.CallBack1719(msg)
	UnityEditorLog(string.format("-----s2c----1719msg---->>:%s",getTableString(msg)))
	if (nil ~= msg.isReconnection) and msg.isReconnection then
		if (nil ~= msg.betScore) then
			this.ShowDesktopBet({bet = msg.betScore})
		end
	else
		if (nil ~= msg.betUserId) and (nil ~= msg.totalBetNum) then
			this.ChangePlayerInfo({userId = msg.betUserId,score = msg.myScore,isShowBid = false,totalBetNum = msg.totalBetNum})
		end
		if (nil ~= msg.betScore) then
			if (nil ~= msg.betUserId) then
				local player = this.GetClientPlayer(msg.betUserId)
				local pos = player:GetLocalPostion()
				local betPreList = this.GetBetPreList(msg.betScore,pos)
				this.SendBetAnimation(betPreList,BetTf.localPosition,0.3)
			end
			this.ShowDesktopBet({toTalBet = (gameData.toTalBet + msg.betScore)})
		end
		Event.Brocast(GameEvent.PlaySFX,17005)

	end

	if (nil ~= msg.isBet) and (msg.isBet) then
		if nil ~= msg.doUserId then this.RefreshActorMarquee(msg.doUserId) end -- 跟注后轮到下一位:同步刷新跑马灯
		if (this.IsSelf(msg.doUserId)) and (nil ~= msg.betScore) then
			if (nil == msg.advanceDirCard) or (0 == msg.advanceDirCard) then
				local tok = betPhaseToken
				this.DelayDisplayBet(function()
					if tok ~= betPhaseToken then return end
					Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{betScore = msg.betScore})
				end)
				LuaHelper.SetActive(IsFold_Btn,false)
				LuaHelper.SetActive(IsBet_Btn,false)
				gameData.advanceAction = true
				betBtnFun = function()
					Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{betScore = msg.betScore})
				end
				LuaHelper.SetActive(Bet_Btn,true)
				betBtnFun() -- 轮到自己直接弹出跟注/弃牌面板，不用再点"操作"
			end
		else
			-- 不是我的回合：取消旧定时器，关闭残留 BetPanel
			this.DelayDisplayBet()
			if IsPanelActive("XiaPaiBetPanel") then
				Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
			end
			if not gameData.advanceAction then
				LuaHelper.SetActive(IsFold_Btn,true)
				LuaHelper.SetActive(IsBet_Btn,true)
			end
		end
		this.ChangePlayerInfo({userId = msg.doUserId,isShowBid = true})
		this.Countdown(15,nil,3)
	end
	if (nil ~= msg.betUserId) and (this.IsSelf(msg.betUserId)) then
		-- 我跟注成功：作废我自己的 BetPanel 定时器
		betPhaseToken = betPhaseToken + 1
		this.DelayDisplayBet()
		if IsPanelActive("XiaPaiBetPanel") then
			Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
		end
		LuaHelper.SetActive(Bet_Btn, false)
	end
end

function XiaPaiGamePanel.CallBack1720(msg)
	UnityEditorLog(string.format("-----s2c----1720msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		betPhaseToken = betPhaseToken + 1
		this.DelayDisplayBet()
		LuaHelper.SetActive(Bet_Btn,false)
	end
end

function XiaPaiGamePanel.CallBack1721(msg)
	UnityEditorLog(string.format("-----s2c----1721msg---->>:%s",getTableString(msg)))
	if ((nil ~= msg.isBet) and (msg.isBet)) then
		if ((nil ~= msg.doUserId) and (nil ~= msg.disUserId) and (msg.disUserId ~= msg.doUserId)) then
			this.RefreshActorMarquee(msg.doUserId) -- 有人弃牌后轮到下一位:同步刷新跑马灯(熄灭弃牌者/叫牌人,只亮当前操作者)
			if this.IsSelf(msg.doUserId) then
				if (nil == msg.advanceDirCard) or (0 == msg.advanceDirCard) then
					local tok = betPhaseToken
					this.DelayDisplayBet(function()
						if tok ~= betPhaseToken then return end
						Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel", { betScore = msg.callScore })
					end)
					LuaHelper.SetActive(IsFold_Btn, false)
					LuaHelper.SetActive(IsBet_Btn, false)
					gameData.advanceAction = true
					betBtnFun = function()
						Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel", { betScore = msg.callScore })
					end
					LuaHelper.SetActive(Bet_Btn, true)
					betBtnFun() -- 轮到自己(含上家提前弃牌后)直接弹出跟注/弃牌面板，不用再点"操作"
				end
			else
				-- 不是我的回合：取消旧定时器，关闭残留 BetPanel
				this.DelayDisplayBet()
				if IsPanelActive("XiaPaiBetPanel") then
					Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
				end
				if not gameData.advanceAction then
					LuaHelper.SetActive(IsFold_Btn, true)
					LuaHelper.SetActive(IsBet_Btn, true)
				end
			end
			this.ChangePlayerInfo({ userId = msg.doUserId, isShowBid = true })
			this.Countdown(15, nil, 3)
		end
	end
	this.ChangePlayerInfo({userId = msg.disUserId,isShowBid = false, isFold = true})
	if this.IsSelf(msg.disUserId) then
		-- 我弃牌成功：作废我的 BetPanel 定时器
		betPhaseToken = betPhaseToken + 1
		this.DelayDisplayBet()
		if IsPanelActive("XiaPaiBetPanel") then
			Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
		end
		LuaHelper.SetActive(Bet_Btn,false)
	end
	Event.Brocast(GameEvent.PlaySFX,17003)
end

function XiaPaiGamePanel.CallBack1722(msg)
	UnityEditorLog(string.format("-----s2c----1722msg---->>:%s",getTableString(msg)))
	-- Bug2修复：结算时强制清理所有下注按钮和面板，防止跟注/弃牌按钮残留到结算界面
	gameData.roomStatus = 3 -- 小结算中：后续迟到的轮转消息不得再点亮跑马灯
	betPhaseToken = betPhaseToken + 1
	this.DelayDisplayBet()
	betBtnFun = nil
	-- 小结算开始后已无当前操作者：最后一手下注可能先把 doUserId 推到下一家，随后直接结算；此时必须清掉跑马灯，不能继续亮下一家。
	this.RefreshActorMarquee(0)
	if IsPanelActive("XiaPaiBetPanel") then
		Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
	end
	if nil ~= Bet_Btn then LuaHelper.SetActive(Bet_Btn, false) end
	if nil ~= IsFold_Btn then LuaHelper.SetActive(IsFold_Btn, false) end
	if nil ~= IsBet_Btn then LuaHelper.SetActive(IsBet_Btn, false) end
	if nil ~= msg.winUserId then
		local fun = function()
			-- 不传 win：真实净胜分已由下面的 resultInfo 循环(winScore = 奖池-自己下注)显示，
			-- 这里只负责切换大赢家徽标，若再传 msg.totalScore(奖池总额，含赢家自己的下注)
			-- 会把已经显示对的净胜分覆盖成错误的总奖池数字。
			this.ChangePlayerInfo({userId = msg.winUserId, isShowBigWin = true})
			LuaHelper.SetActive(BigWinner_Img,false)
		end

		for k, v in ipairs(bigWinnerTweenr) do
			DG.Tweening.Tween.Kill(v, false)
		end
		bigWinnerTweenr = {}

		local player = this.GetClientPlayer(msg.winUserId)
		if nil ~= player then
			local time = 1
			BigWinner_Img.transform.localPosition = Vector3.zero
			LuaHelper.SetActive(BigWinner_Img,true)
			local toPos = player:GetLocalPostion()
			local tweenr = LuaHelper.DOTweenSequence();
			tweenr:Append(BigWinner_Img.transform:DOLocalMove(toPos, time));
			tweenr:AppendCallback(fun)
			table.insert(bigWinnerTweenr,tweenr)

			BigWinner_Img.transform.localScale = Vector3.New(1.5,1.5,1)
			local tweenr1 = LuaHelper.DOScale(BigWinner_Img, 1, time)
			table.insert(bigWinnerTweenr,tweenr1)
		end
	end
	if (nil ~= msg.palyerCardInfo) then
		for k, v in ipairs(msg.palyerCardInfo) do
			-- 【严重坑·勿删】绝不能就地修改 v(msg.palyerCardInfo 的元素)！
			-- 回放复用的是同一份录像数据(argTable)，实时重连也可能重复收到同一条 1722；
			-- 若把 v.cardInfo 由字符串就地 split 成数组写回 v，第二次再进来时
			-- string.split(数组) 会得到“单个垃圾元素”，被 SetCards 当成“发1张明牌”追加到牌后，
			-- 于是弃牌(少于5张)的玩家牌后凭空多一张默认占位图(520)。
			-- 这正是“回放第2/3次必现、华为机偶发(重连重收)”的根因。故每次都新建 tab，只读不写 v。
			local tab = { userId = v.userId, point = v.point }
			-- 回放：录像 calc.palyerCardInfo(实为服务端 replayCardInfo 全量) 现已带 isFold(bool)，
			-- 用它权威设置弃牌标识(ShowIsFold + IsActive=false)，不再只依赖 1721 弃牌流——
			-- 1721 流在回放重放时可能乱序/残留，导致"没弃牌却显示弃牌"或"弃牌却没显示"。
			if nil ~= v.isFold then
				tab.isFold = v.isFold
			end
			-- 自己永远能看到自己的全部牌：服务端为防弃牌底牌泄漏会把弃牌者底牌遮成牌背下发，
			-- 但对“实时的自己”不能用遮蔽值覆盖本地完整手牌；回放(IS_XIAPAI_REPLAY)时无本地手牌，
			-- 录像里本就是全量底牌，必须照录像渲染(不跳过自己)。
			local applyCards = (nil ~= IS_XIAPAI_REPLAY) or (v.userId ~= userData.ID)
			if applyCards then
				if (type(v.cardInfo) == "string") and (v.cardInfo ~= "") then
					tab.cardInfo = string.split(v.cardInfo, ',')
				elseif (type(v.cardInfo) == "table") and (nil ~= next(v.cardInfo)) then
					-- 防御：万一已是数组(被旧逻辑或重复处理过)，直接用，不再二次 split
					tab.cardInfo = v.cardInfo
				end
			else
				-- 走到这里说明是实战里的自己：本地手牌已是全量，不需要(也不能)用 v.cardInfo 覆盖。
				-- 但若自己一直没点过搓牌(isHideCard 仍为 true)、又跟到了真正比牌(能收到这条1722说明
				-- 不是对手弃牌导致的胜利)，此时只要自己没弃牌，视角上也必须亮出底牌参与比较。
				-- 弃牌的自己若没点过搓牌，保持原样不强制亮牌。
				local selfFolded = false
				for _, pinfo in ipairs(gameData.playerInfo) do
					if pinfo.userId == v.userId then
						selfFolded = pinfo.isFold == true
						break
					end
				end
				if not selfFolded then
					local selfPlayer = this.GetClientPlayer(v.userId)
					if (nil ~= selfPlayer) and selfPlayer.isHideCard then
						selfPlayer:ShowHideCard()
					end
				end
			end
			this.ChangePlayerInfo(tab)
		end
	end

	if (nil ~= msg.resultInfo) then
		for k,v in ipairs(msg.resultInfo) do
			v.win = v.winScore
			-- score 保留，用于更新玩家累计分数显示
			this.ChangePlayerInfo(v)
		end
	end

	-- 结算时按干净的 cardsInfo 强制重渲染所有人的牌(确定性、无动画时序)，
	-- 纠正发牌动画/翻牌tween在部分机型上把牌位留在牌背贴图(看着像多出一张520占位)的渲染残留。实战+回放都生效。
	for k, v in ipairs(tblClientPlayers) do
		if not v:IsVacancy() then
			v:ShowCards()
		end
	end

	local fun = function()
		LuaHelper.SetActive(Ready_Txt,false)
	end
	this.Countdown(3,fun)
	LuaHelper.SetActive(Ready_Txt,true)
	if IsPanelActive("XiaPaiRubCardPanel") then
		Event.Brocast(GameEvent.CloseUI, "XiaPaiRubCardPanel")
	end
end

function XiaPaiGamePanel.CallBack1724(msg)
	UnityEditorLog(string.format("-----s2c----1724msg---->>:%s",getTableString(msg)))
	gameData.roomStatus = 4 -- 大结算完毕，解除退出限制
	this.RefreshActorMarquee(0)
	this.Countdown()
	totalSettlementFun = function ()
		msg.clubId = gameData.clubId
		Event.Brocast(GameEvent.ShowUI, "XiaPaiResultPanel", msg)
	end
	LuaHelper.SetActive(ButtonBg_Img, true)
	LuaHelper.SetActive(TotalSettlement_Btn, true)
	------------------------------------------------------------------------
	LuaHelper.SetActive(IsFold_Btn,false)
	LuaHelper.SetActive(IsBet_Btn,false)
	-- 3秒后自动弹出结算面板
	local autoShowTimer = Timer.New(function()
		if nil ~= totalSettlementFun then
			totalSettlementFun()
		end
	end, 3, 1, false)
	autoShowTimer:Start()
end

function XiaPaiGamePanel.CallBack1725(msg)
	UnityEditorLog(string.format("-----s2c----1725msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		if not IsPanelActive("MainPanel") then
		    Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "XiaPai" , clubId = gameData.clubId})
		end
		Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
	end
end

function XiaPaiGamePanel.CallBack1726(msg)
	UnityEditorLog(string.format("-----s2c----1726msg---->>:%s",getTableString(msg)))
	print("XP_RECONN CallBack1726 code="..tostring(msg.code).." info_room="..tostring(msg.info_room ~= nil).." displayRoomId="..tostring(msg.info_room and msg.info_room.displayRoomId).." playerInfo#="..tostring(msg.info_room and msg.info_room.playerInfo and #msg.info_room.playerInfo))
	xpEndReconnect() -- 重连数据已返回，结束重连标志
	if msg.code == 0 then
		if nil ~= msg.info_room then
			this.ShowViewByArgs(msg.info_room)
		end
		this.CallBack1728(msg)
		if (nil ~= msg.advanceDirCard) and ( 1 == msg.advanceDirCard) then
			--本玩家已经提前弃牌了~
			this.ChangePlayerInfo({isFold = true})
			gameData.advanceAction = true
			LuaHelper.SetActive(IsFold_Btn,false)
			LuaHelper.SetActive(IsBet_Btn,false)
		end
	end
end

function XiaPaiGamePanel.CallBack1727(msg)
	UnityEditorLog(string.format("-----s2c----1727msg---->>:%s",getTableString(msg)))
	-- 玩家重连成功：清除其头像上的断线标志(置为在线)。1727只带userId，收到即表示该玩家已重新在线。
	if nil ~= msg.userId then
		this.ChangePlayerInfo({userId = msg.userId, onlineStatus = 0})
	end
end

function XiaPaiGamePanel.CallBack1728(msg)
	UnityEditorLog(string.format("-----s2c----1728msg---->>:%s",getTableString(msg)))
	
	if nil ~= msg.roomStauts then
		gameData.roomStatus = msg.roomStauts
	end
	this.ShowRoomInfo()
	if (nil ~= msg.callUserId) and (nil ~= msg.doUserId) and (nil ~= msg.doScore) then
		gameData.callBetNum = msg.doScore
		if msg.callUserId == msg.doUserId then
			this.CallBack1717({callUserId = msg.callUserId,code = 0})
		else
			this.CallBack1719({doUserId = msg.doUserId,betScore = msg.doScore,isBet = true,isReconnection = true})
		end
	end
	if nil ~= msg.actionEndAt and tonumber(msg.actionEndAt) and tonumber(msg.actionEndAt) > 0 then
		local endAt = tonumber(msg.actionEndAt)
		local nowMs = tonumber(msg.serverTimeMs) or tonumber(msg.currentTime) or 0
		local remain = math.floor((endAt - nowMs) / 1000 + 0.5)
		if remain < 1 then remain = 1 end
		if remain > 15 then remain = 15 end
		this.Countdown(remain, nil, 3)
	elseif nil ~= msg.countdown and tonumber(msg.countdown) and tonumber(msg.countdown) > 0 then
		local remain = tonumber(msg.countdown)
		if remain > 15 then remain = 15 end
		this.Countdown(remain, nil, 3)
	elseif nil ~= msg.lastStepTime then
		local lastStepTime = tonumber(tostring(msg.lastStepTime))
		local currentTime = tonumber(tostring(msg.currentTime))
		lastStepTime = math.floor((lastStepTime/1000) + 0.5)
		currentTime = math.floor((currentTime/1000) + 0.5)
		local remain = 15 - (currentTime - lastStepTime)
		if remain < 1 then remain = 1 end
		if remain > 15 then remain = 15 end
		this.Countdown(remain,nil,3)
	end
	if nil ~= msg.info_card then
		for k,v in ipairs(msg.info_card) do
			local cardInfo = string.split(v.mingCardInfo, ',')
			-- 防作弊：服务端对别人的 handCards 下发空串 ""(绝不泄露别人底牌)。
			-- 这里必须判非空——只有自己才有非空 handCards 看全部牌；别人只用 mingCardInfo(明牌)+520占位暗牌。
			if (nil ~= v.handCards) and ("" ~= v.handCards) then --是自己才会有的~
				cardInfo = string.split(v.handCards, ',')
			end
			if (#cardInfo == v.handCardSize) then

			else
				for i=1,(v.handCardSize - #cardInfo) do
					table.insert(cardInfo,1,"520")
				end
			end
			v.cardInfo = cardInfo
			v.isActive = true
			v.isFold = v.isDisCard
			if v.userId ~= userData.ID then
				v.revealed = true -- 别人的暗牌永远不显示"点击搓牌"按钮,该UI只属于本人
			end
			this.ChangePlayerInfo(v)
		end
	end
	if nil ~= msg.betInfoArr then
		this.ShowDesktopBet({toTalBet = 0})
		for k,v in ipairs(msg.betInfoArr) do
			this.ChangePlayerInfo(v)
			this.ShowDesktopBet({toTalBet = (gameData.toTalBet + v.totalBetNum)})
			if nil ~= v.betInfo then
				for k1,v1 in ipairs(v.betInfo) do
					if nil ~= v1.score then
						local player = this.GetClientPlayer(v.userId)
						local pos = player:GetLocalPostion()
						local betPreList = this.GetBetPreList(v1.score, pos)
						this.SendBetAnimation(betPreList,BetTf.localPosition,0.3)
					end
				end
			end
		end
	end
	if nil ~= msg.calculatedTime then
		local calculatedTime = tonumber(tostring(msg.calculatedTime))
		if (nil~=calculatedTime) and (calculatedTime > 0) then
			local currentTime = tonumber(tostring(msg.currentTime))
			local fun = function()
				LuaHelper.SetActive(Ready_Txt,false)
			end
			calculatedTime = math.floor((calculatedTime/1000) + 0.5)
			currentTime = math.floor((currentTime/1000) + 0.5)
			this.Countdown((3 - (currentTime - calculatedTime)),fun)
			LuaHelper.SetActive(Ready_Txt,true)
		end
	end
end

function XiaPaiGamePanel.CallBack1729(msg)
	UnityEditorLog(string.format("-----s2c----1729msg---->>:%s",getTableString(msg)))
	for k,v in ipairs(msg.scoreInfo) do
		this.ChangePlayerInfo(v)
	end
end

function XiaPaiGamePanel.CallBack1730(msg)
	UnityEditorLog(string.format("-----s2c----1730msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		msg.isInteractiveExpressionBlocked = isInteractiveExpressionBlocked
		Event.Brocast(GameEvent.ShowUI, "XiaPaiPlayerInfoPanel", msg)
	end
end

function XiaPaiGamePanel.CallBack1731(msg)
	UnityEditorLog(string.format("-----s2c----1731msg---->>:%s",getTableString(msg)))
	-- msg.lowScoreUsers: 本局"分数不足"(发牌限制下不发牌/只观战)的玩家userId列表
	local lowSet = {}
	if nil ~= msg.lowScoreUsers then
		for _, uid in ipairs(msg.lowScoreUsers) do
			lowSet[uid] = true
		end
	end
	-- 遍历所有座位玩家：在名单里的显示"分数不足"，不在的清除标记
	for k, v in ipairs(tblClientPlayers) do
		if nil ~= v.userId then
			v:ShowLowScore(lowSet[v.userId] == true)
		end
	end
	-- 自己分数不足时提示
	if lowSet[userData.ID] then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "积分不足，本局不发牌，可观战，结算时一起结算"})
	end
end

function XiaPaiGamePanel.CallBack1732(msg)
	UnityEditorLog(string.format("-----s2c----1732msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		 this.ChangePlayerInfo(msg)
	end
end

function XiaPaiGamePanel.CallBack1733(msg)
	UnityEditorLog(string.format("-----s2c----1733msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		ActionId.Clear(xpPendingActions, "earlyFold")
		gameData.advanceAction = true
		LuaHelper.SetActive(IsFold_Btn,false)
		LuaHelper.SetActive(IsBet_Btn,false)
	end
end

function XiaPaiGamePanel.CallBack1734(msg)
	UnityEditorLog(string.format("-----s2c----1734msg---->>:%s",getTableString(msg)))
	this.ChangePlayerInfo(msg)
end

function XiaPaiGamePanel.CallBack1735(msg)
	UnityEditorLog(string.format("-----s2c----1735msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		ActionId.Clear(xpPendingActions, "earlyFollow")
		gameData.advanceAction = true
		LuaHelper.SetActive(IsFold_Btn,false)
		LuaHelper.SetActive(IsBet_Btn,false)
	end
end

function XiaPaiGamePanel.CallBack1738(msg)
	UnityEditorLog(string.format("-----s2c----1738msg---->>:%s",getTableString(msg)))
	if nil ~= msg.userId then
		if this.IsSelf(msg.userId) then
			if not IsPanelActive("MainPanel") then
				Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "XiaPai" , clubId = gameData.clubId})
			end
			Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")

			Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "你被管理员移出了房间~"})
		else
			for i = #gameData.playerInfo, 1, -1 do
				if (gameData.playerInfo[i].userId == msg.userId) then
					table.remove(gameData.playerInfo, i)
				end
			end
			local player = this.GetClientPlayer(msg.userId)
			player:QuitGame()
			this.ShowRoomInfo()
		end
	end
end

function XiaPaiGamePanel.CallBack1799(msg)
	UnityEditorLog(string.format("-----s2c----1799msg---->>:%s",getTableString(msg)))
	if nil ~= msg.roomStatus then
		gameData.roomStatus = msg.roomStatus
	end
end

function XiaPaiGamePanel.ChangeDesktop(msg)
	if nil ~= msg then
		for k,v in ipairs(Desktops) do
			if k == msg then
				LuaHelper.SetActive(v,true)
			else
				LuaHelper.SetActive(v,false)
			end
		end
	end
end

