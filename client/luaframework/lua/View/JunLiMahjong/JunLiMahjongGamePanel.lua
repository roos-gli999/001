---
--- Created by Tool
--- DateTime: 
--- Des: Game 
---

require "Common.define"
require "Logic.JunLiMahjong.JunLiMahjongPlayer"
require "Logic.JunLiMahjong.JunLiMahjongEvent"
require "Logic.ObjectPool"
local globalData = require "Common.GlobalData"
local Event = require "events"
local userData = require "Common.UserData"
local luaAppConfig = require "Common.LuaAppConfig"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local cardData = require "Logic.JunLiMahjong.JunLiMahjongCardData"
local mahjongTool = require "Logic.JunLiMahjong.JunLiMahjongTools"
local mjUtils = require "Logic.JunLiMahjong.JunLiMahjongUtils"
local shareUtils = require "Util.ShareUtils"
local junLiMahjongData = require "Logic.JunLiMahjong.JunLiMahjongData"
local uiUtils = require "Util.UiUtils"
local json = require "cjson"
local gameInfo = require "Common.GameInfo"
local animationData = require "Logic.AnimationData"
local localDataUtils =  require "Util.LocalDataUtils"

local cmd_login = require "Network.cmd.login"

local cmd_1017 = require "Network.cmd.1017"
local cmd_1037 = require "Network.cmd.1037"

local cmd_1203 = require "Network.cmd.JunLiMahjong.1203"
local cmd_1204 = require "Network.cmd.JunLiMahjong.1204"
local cmd_1205 = require "Network.cmd.JunLiMahjong.1205"
local cmd_1206 = require "Network.cmd.JunLiMahjong.1206"
local cmd_1207 = require "Network.cmd.JunLiMahjong.1207"
local cmd_1213 = require "Network.cmd.JunLiMahjong.1213"
local cmd_1214 = require "Network.cmd.JunLiMahjong.1214"
local cmd_1215 = require "Network.cmd.JunLiMahjong.1215"
local cmd_1216 = require "Network.cmd.JunLiMahjong.1216"
local cmd_1217 = require "Network.cmd.JunLiMahjong.1217"
local cmd_1218 = require "Network.cmd.JunLiMahjong.1218"
local cmd_1219 = require "Network.cmd.JunLiMahjong.1219"
local cmd_1221 = require "Network.cmd.JunLiMahjong.1221"
local cmd_1222 = require "Network.cmd.JunLiMahjong.1222"
local cmd_1223 = require "Network.cmd.JunLiMahjong.1223"
local cmd_1224 = require "Network.cmd.JunLiMahjong.1224"
local cmd_1231 = require "Network.cmd.JunLiMahjong.1231"
local cmd_1232 = require "Network.cmd.JunLiMahjong.1232"
local cmd_1241 = require "Network.cmd.JunLiMahjong.1241"
local cmd_1243 = require "Network.cmd.JunLiMahjong.1243"
local cmd_1244 = require "Network.cmd.JunLiMahjong.1244"
local cmd_1251 = require "Network.cmd.JunLiMahjong.1251"
local cmd_1252 = require "Network.cmd.JunLiMahjong.1252"
local cmd_1253 = require "Network.cmd.JunLiMahjong.1253"
local cmd_1254 = require "Network.cmd.JunLiMahjong.1254"
local cmd_1255 = require "Network.cmd.JunLiMahjong.1255"
local cmd_1257 = require "Network.cmd.JunLiMahjong.1257"
local cmd_1258 = require "Network.cmd.JunLiMahjong.1258"
local cmd_1260 = require "Network.cmd.JunLiMahjong.1260"
local cmd_1261 = require "Network.cmd.JunLiMahjong.1261"
local cmd_1263 = require "Network.cmd.JunLiMahjong.1263"
local cmd_1264 = require "Network.cmd.JunLiMahjong.1264"
local cmd_1265 = require "Network.cmd.JunLiMahjong.1265"
local cmd_1266 = require "Network.cmd.JunLiMahjong.1266"
local cmd_1271 = require "Network.cmd.JunLiMahjong.1271"
local cmd_1281 = require "Network.cmd.JunLiMahjong.1281"
local cmd_1294 = require "Network.cmd.JunLiMahjong.1294"

local transform
local gameObject
local luaBehaviour

JunLiMahjongGamePanel = {}
local this = JunLiMahjongGamePanel

-- 防止重连时 ShowUI 复用已存在的面板重复触发 OnEnableView 导致 Event.AddListener 叠加注册
-- (与 XiaPaiGamePanel.lua/ShengSiDuGamePanel.lua 的 listenersAdded 方案保持一致)。
local listenersAdded = false

local variable = {}

local tblClientPlayers

local voiceTimer
local dragTimer

local selfSeatS
local currentRound

local selectCard
local isWaitPlay
local isFromMoPai

local currentZhuang

local actionByType = {}

local isEnding

local gameEndData = {}

local videoStartData
local videoBattleData
local videoEndData
local isVideoTime

local currentUserId

local mousePos

local tblVoice

local versionStr =  ""

------------------------------补花------------------
local buHuaTotalCoroutine; --开局补花协程
local buHuaCoroutine; --补花协程
local buHuaListTotal = {};   --有花牌的玩家等待补牌的（开局补花的情况处理）
local buHuaList = {};   --需要移除的花牌
local moPaiList = {};   --移除花后补的牌
local isBuHua = false;  --当前是否补花状态
local buHuaHandler = {};
--local isGetcmd_1263 = false;--是否收到了1263
-------------------------------------------------
local chaHuaTimer;      --插花倒计时
--------------------------------------------------------
local tingFun;          --听牌执行的操作
local isTing = false;           --开启听
local lastMoCard = nil;         --最近一次摸到的牌(报听后无胡无杠时自动打出用)
local tingTab = {};         --听牌的数组
local tingTabIndex;         --听牌的数组标

local isTrusteeship = false;           --是否托管

local countdownTimer;           --倒计时定时器

local ScrollViewItem

local objPool = {};              --预制体对象池

local chatCoolTab;
------------------------------------------------------
local isReconnect = false;              --是否重连中，或者探花
local reconnectCallFunTab = {};              --重连成功后执行的函数
local lastReconnectReqAt = 0;           --上次发起重连快照(1281)的时间戳(秒),去重用:一次重连里 CallbackLogin 与 ShowViewByArgs 会各发一次 1281，造成两次重建互相打架(闪烁/回合与倒计时卡顿)
------------------------------------------------------
local delayTimers = {};                 --所有延时定时器的集合
local coroutineTab = {};                   --所有协程的集合
-------------------------------------------------------------------------
local isInteractiveExpressionBlocked = false; --是否屏蔽互动表情
------------------------------------------------------
local chatConfig = {1,2,4};--1为是否屏蔽语音，2为是否屏蔽发表情，4为是否发文字聊天，都可以就加起来

local isDissolve = 0; --是否屏蔽解散 1屏蔽

local createdCardList = nil;--创建手牌后执行事件
local hasDealt = false;      --本局是否已执行过发牌动画(1253只开局发一次,避免每步操作后重发)

--启动事件--
function JunLiMahjongGamePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function JunLiMahjongGamePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)

    if listenersAdded then
        UnityEditorLog("JunLiMahjongGamePanel.OnEnableView ignored duplicate listeners")
        return
    end
    listenersAdded = true

    Event.AddListener(cmd_1017.cmd, this.Callback_1017)
    Event.AddListener(cmd_1037.cmd, this.Callback_1037)

    Event.AddListener(cmd_1203.cmd,this.Callback_1203)
    Event.AddListener(cmd_1204.cmd,this.Callback_1204)
    Event.AddListener(cmd_1205.cmd,this.Callback_1205)
    Event.AddListener(cmd_1206.cmd,this.Callback_1206)
    Event.AddListener(cmd_1207.cmd,this.Callback_1207)
    Event.AddListener(cmd_1213.cmd,this.Callback_1213)
    Event.AddListener(cmd_1214.cmd,this.Callback_1214)
    Event.AddListener(cmd_1215.cmd,this.Callback_1215)
    Event.AddListener(cmd_1216.cmd,this.Callback_1216)
    Event.AddListener(cmd_1217.cmd,this.Callback_1217)
    Event.AddListener(cmd_1218.cmd,this.Callback_1218)
    Event.AddListener(cmd_1219.cmd,this.Callback_1219)
    Event.AddListener(cmd_1221.cmd,this.Callback_1221)
    Event.AddListener(cmd_1222.cmd,this.Callback_1222)
    Event.AddListener(cmd_1223.cmd,this.Callback_1223)
    Event.AddListener(cmd_1224.cmd,this.Callback_1224)
    Event.AddListener(cmd_1231.cmd,this.Callback_1231)
    Event.AddListener(cmd_1232.cmd,this.Callback_1232)
    Event.AddListener(cmd_1241.cmd,this.Callback_1241)
    Event.AddListener(cmd_1243.cmd,this.Callback_1243)
    Event.AddListener(cmd_1244.cmd,this.Callback_1244)
    Event.AddListener(cmd_1251.cmd,this.Callback_1251)
    Event.AddListener(cmd_1252.cmd,this.Callback_1252)
    Event.AddListener(cmd_1253.cmd,this.Callback_1253)
    Event.AddListener(cmd_1254.cmd,this.Callback_1254)
    Event.AddListener(cmd_1255.cmd,this.Callback_1255)
    Event.AddListener(cmd_1257.cmd,this.Callback_1257)
    Event.AddListener(cmd_1258.cmd,this.Callback_1258)
    Event.AddListener(cmd_1260.cmd,this.Callback_1260)
    Event.AddListener(cmd_1261.cmd,this.Callback_1261)
    Event.AddListener(cmd_1263.cmd,this.Callback_1263)
    Event.AddListener(cmd_1264.cmd,this.Callback_1264)
    Event.AddListener(cmd_1265.cmd,this.Callback_1265)
    Event.AddListener(cmd_1266.cmd,this.Callback_1266)
    Event.AddListener(cmd_1271.cmd,this.Callback_1271)
    Event.AddListener(cmd_1281.cmd,this.Callback_1281)
    Event.AddListener(cmd_1294.cmd,this.Callback_1294)

    Event.AddListener(cmd_login.cmd, this.CallbackLogin)

    Event.AddListener(JunLiMahjongEvent.GameEnd, this.GameEnd)
    Event.AddListener(JunLiMahjongEvent.ReturnMain, this.ReturnMainPanle)

    Event.AddListener(JunLiMahjongEvent.CreatedCard, this.CreatedCard)

    Event.AddListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
    Event.AddListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
    Event.AddListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
    Event.AddListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
    Event.AddListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
end

function JunLiMahjongGamePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function JunLiMahjongGamePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)

    if not listenersAdded then
        return
    end
    listenersAdded = false

    Event.RemoveListener(cmd_1017.cmd, this.Callback_1017)
    Event.RemoveListener(cmd_1037.cmd, this.Callback_1037)

    Event.RemoveListener(cmd_1203.cmd,this.Callback_1203)
    Event.RemoveListener(cmd_1204.cmd,this.Callback_1204)
    Event.RemoveListener(cmd_1205.cmd,this.Callback_1205)
    Event.RemoveListener(cmd_1206.cmd,this.Callback_1206)
    Event.RemoveListener(cmd_1207.cmd,this.Callback_1207)
    Event.RemoveListener(cmd_1213.cmd,this.Callback_1213)
    Event.RemoveListener(cmd_1214.cmd,this.Callback_1214)
    Event.RemoveListener(cmd_1215.cmd,this.Callback_1215)
    Event.RemoveListener(cmd_1216.cmd,this.Callback_1216)
    Event.RemoveListener(cmd_1217.cmd,this.Callback_1217)
    Event.RemoveListener(cmd_1218.cmd,this.Callback_1218)
    Event.RemoveListener(cmd_1219.cmd,this.Callback_1219)
    Event.RemoveListener(cmd_1221.cmd,this.Callback_1221)
    Event.RemoveListener(cmd_1222.cmd,this.Callback_1222)
    Event.RemoveListener(cmd_1223.cmd,this.Callback_1223)
    Event.RemoveListener(cmd_1224.cmd,this.Callback_1224)
    Event.RemoveListener(cmd_1231.cmd,this.Callback_1231)
    Event.RemoveListener(cmd_1232.cmd,this.Callback_1232)
    Event.RemoveListener(cmd_1241.cmd,this.Callback_1241)
    Event.RemoveListener(cmd_1243.cmd,this.Callback_1243)
    Event.RemoveListener(cmd_1244.cmd,this.Callback_1244)
    Event.RemoveListener(cmd_1251.cmd,this.Callback_1251)
    Event.RemoveListener(cmd_1252.cmd,this.Callback_1252)
    Event.RemoveListener(cmd_1253.cmd,this.Callback_1253)
    Event.RemoveListener(cmd_1254.cmd,this.Callback_1254)
    Event.RemoveListener(cmd_1255.cmd,this.Callback_1255)
    Event.RemoveListener(cmd_1257.cmd,this.Callback_1257)
    Event.RemoveListener(cmd_1258.cmd,this.Callback_1258)
    Event.RemoveListener(cmd_1260.cmd,this.Callback_1260)
    Event.RemoveListener(cmd_1261.cmd,this.Callback_1261)
    Event.RemoveListener(cmd_1263.cmd,this.Callback_1263)
    Event.RemoveListener(cmd_1264.cmd,this.Callback_1264)
    Event.RemoveListener(cmd_1265.cmd,this.Callback_1265)
    Event.RemoveListener(cmd_1266.cmd,this.Callback_1266)
    Event.RemoveListener(cmd_1271.cmd,this.Callback_1271)
    Event.RemoveListener(cmd_1281.cmd,this.Callback_1281)
    Event.RemoveListener(cmd_1294.cmd,this.Callback_1294)

    Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)

    Event.RemoveListener(JunLiMahjongEvent.GameEnd, this.GameEnd)
    Event.RemoveListener(JunLiMahjongEvent.ReturnMain, this.ReturnMainPanle)

    Event.RemoveListener(JunLiMahjongEvent.CreatedCard, this.CreatedCard)

    Event.RemoveListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
end

function JunLiMahjongGamePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name)
    local listener = nil

    variable.clickHandCardBG = LuaHelper.FindComponent(transform, "ClickHandCardBG", "Image")
    listener = UIEventListener.Get(variable.clickHandCardBG.gameObject)
    listener.onClick = this.OnClickClickHandCardBG

    variable.textRoomID = LuaHelper.FindComponent(transform, "Text_RoomId", "Text")
    
    variable.textRound = LuaHelper.FindComponent(transform, "Text_Round", "Text")
    
    variable.textType = LuaHelper.FindComponent(transform, "Text_Type", "Text")

    variable.textSurplus = LuaHelper.FindComponent(transform, "Text_Surplus", "Text")

    variable.imageLaiZi = LuaHelper.FindComponent(transform, "Image_LaiZi", "Image")

    variable.imageDragCard = LuaHelper.FindComponent(transform, "ClickHandCard/Image_DragCard", "Image")
    
    variable.imageRule = LuaHelper.FindComponent(transform, "Image_Rule", "Image")
    listener = UIEventListener.Get(variable.imageRule.gameObject)
    listener.onClick = this.OnClickRule
    
    variable.imageMenu = LuaHelper.FindComponent(transform, "Image_Menu", "Image")
    listener = UIEventListener.Get(variable.imageMenu.gameObject)
    listener.onClick = this.OnClickMenu

    variable.UploadLog_Btn = LuaHelper.FindComponent(transform, "UploadLog_Btn", "Button")
    listener = UIEventListener.Get(variable.UploadLog_Btn.gameObject)
    listener.onClick = this.OnClickUploadLog

    variable.imageGPS = LuaHelper.FindComponent(transform, "Image_GPS", "Image")
    listener = UIEventListener.Get(variable.imageGPS.gameObject)
    listener.onClick = this.OnClickGPS
    
    variable.imageMenuBG = LuaHelper.FindComponent(transform, "Image_MenuBG", "Image")
    listener = UIEventListener.Get(variable.imageMenuBG.gameObject)
    listener.onClick = this.OnClickCloseMenu
    
    variable.imageSetting = LuaHelper.FindComponent(transform, "Image_MenuBG/Image_Setting", "Image")
    listener = UIEventListener.Get(variable.imageSetting.gameObject)
    listener.onClick = this.OnClickSetting
    
    variable.imageDissolve = LuaHelper.FindComponent(transform, "Image_MenuBG/Image_Dissolve", "Image")
    listener = UIEventListener.Get(variable.imageDissolve.gameObject)
    listener.onClick = this.OnClickDissolve

    variable.imageUnDissolve = LuaHelper.FindComponent(transform, "Image_MenuBG/Image_UnDissolve", "Image")
    -- 置灰遮罩只做视觉，不吞点击：遮罩与 Image_Dissolve/Image_Return 同级且渲染在上层，
    -- raycastTarget=true 时会把点击全部吃掉，表现为"解散/离开点不动"。
    if nil ~= variable.imageUnDissolve then
        variable.imageUnDissolve.raycastTarget = false
    end
    
    variable.imageReturn = LuaHelper.FindComponent(transform, "Image_MenuBG/Image_Return", "Image")
    listener = UIEventListener.Get(variable.imageReturn.gameObject)
    listener.onClick = this.OnClickReturn
    
    variable.imageUnReturn = LuaHelper.FindComponent(transform, "Image_MenuBG/Image_UnReturn", "Image")
    if nil ~= variable.imageUnReturn then
        variable.imageUnReturn.raycastTarget = false
    end

    variable.imageVoice = LuaHelper.FindComponent(transform, "Image_Voice", "Image")
    listener = UIEventListener.Get(variable.imageVoice.gameObject)
    listener.onDown = this.OnDownVoice
    listener.onUp = this.OnUpVoice

    variable.imageWord = LuaHelper.FindComponent(transform, "Image_Word", "Image")
    listener = UIEventListener.Get(variable.imageWord.gameObject)
    listener.onClick = this.OnClickWord

    variable.transVoice = LuaHelper.FindRectTransform(transform,"Voice")
    variable.imageVoiceFrame = LuaHelper.FindComponent(variable.transVoice,"Image_Frame","Image")

    variable.btnReady = LuaHelper.FindComponent(transform, "Button_Ready", "Button")
    listener = UIEventListener.Get(variable.btnReady.gameObject)
    listener.onClick = this.OnClickReady

    variable.btnShare = LuaHelper.FindComponent(transform, "Button_Share", "Button")
    listener = UIEventListener.Get(variable.btnShare.gameObject)
    listener.onClick = this.OnClickShare

    variable.btnHu = LuaHelper.FindComponent(transform, "btns/Button_Hu", "Button")
    listener = UIEventListener.Get(variable.btnHu.gameObject)
    listener.onClick = this.OnClickHu

    variable.btnGang = LuaHelper.FindComponent(transform, "btns/Button_Gang", "Button")
    listener = UIEventListener.Get(variable.btnGang.gameObject)
    listener.onClick = this.OnClickGang

    variable.btnPeng = LuaHelper.FindComponent(transform, "btns/Button_Peng", "Button")
    listener = UIEventListener.Get(variable.btnPeng.gameObject)
    listener.onClick = this.OnClickPeng

    variable.btnGuo = LuaHelper.FindComponent(transform, "btns/Button_Guo", "Button")
    listener = UIEventListener.Get(variable.btnGuo.gameObject)
    listener.onClick = this.OnClickGuo

    variable.btnChi = LuaHelper.FindComponent(transform, "btns/Button_Chi", "Button")
    listener = UIEventListener.Get(variable.btnChi.gameObject)
    listener.onClick = this.OnClickChi

    variable.btnTing = LuaHelper.FindComponent(transform, "btns/Button_Ting", "Button")
    listener = UIEventListener.Get(variable.btnTing.gameObject)
    listener.onClick = this.OnClickTing

    tblClientPlayers = {}
    local playersTrans = LuaHelper.FindRectTransform(transform,"players")
    for i=1,4 do
        local transPlayer = playersTrans:Find(string.format("player%s",tostring(i)))
        local player = JunLiMahjongPlayer.new()
        player:InitUi(transPlayer)
        tblClientPlayers[i] = player
    end

    --variable.cardBtns = {}
    for i = 0, 16 do
        local tmp = LuaHelper.FindComponent(transform, string.format("ClickHandCard/%s", tostring(i)), "Image")
        listener = UIEventListener.Get(tmp.gameObject)
        listener.onClick = this.OnClickSelectCard

        local tmpScroll = LuaHelper.FindComponent(transform, string.format("ClickHandCard/%s", tostring(i)), "ScrollRect")
        listener = UIEventListener.Get(tmpScroll.gameObject)
        listener.onDown = this.OnBeginDragCard
        listener.onUp = this.OnEndDragCard
        --table.insert(variable.cardBtns,tmpScroll)
    end

    variable.Limits = {}
    for i = 0, 16 do
        local tmp = LuaHelper.FindComponent(transform, string.format("Limits/%s", tostring(i)), "Image")
        --table.insert(variable.Limits, tmp)
        variable.Limits[i] = tmp
    end

    variable.Hints = {}
    for i = 0, 16 do
        local tmp = LuaHelper.FindComponent(transform, string.format("Hints/%s", tostring(i)), "Image")
        variable.Hints[i] = tmp
    end

    variable.Ting = LuaHelper.FindComponent(transform, "Ting", "RectTransform")
    variable.imagePromptBg = LuaHelper.FindComponent(transform, "Ting/Image_PromptBg", "Image")
    variable.prompts = {}
    for i = 1, 10 do
        local tab = {}
        tab.image = LuaHelper.FindComponent(transform, string.format("Ting/Image_PromptBg/Image_Prompt%s", tostring(i)), "Image")
        tab.text = LuaHelper.FindComponent(transform, string.format("Ting/Image_PromptBg/Image_Prompt%s/Text", tostring(i)), "Text")
        table.insert(variable.prompts, tab)
    end
    variable.btnCancelTing = LuaHelper.FindComponent(transform, "Ting/Button_CancelTing", "Button")
    listener = UIEventListener.Get(variable.btnCancelTing.gameObject)
    listener.onClick = this.OnClickCancelTing

    variable.imageVideo = LuaHelper.FindComponent(transform, "Image_Video", "Image")
    
    variable.videoDown = LuaHelper.FindComponent(transform, "Image_Video/Image_Down", "Image")
    listener = UIEventListener.Get(variable.videoDown.gameObject)
    listener.onClick = this.OnClickVideoDown

    variable.videoUp = LuaHelper.FindComponent(transform, "Image_Video/Image_Up", "Image")
    listener = UIEventListener.Get(variable.videoUp.gameObject)
    listener.onClick = this.OnClickVideoUp

    variable.videoPlay = LuaHelper.FindComponent(transform, "Image_Video/Image_Play", "Image")
    listener = UIEventListener.Get(variable.videoPlay.gameObject)
    listener.onClick = this.OnClickVideoPlay

    variable.videoPause = LuaHelper.FindComponent(transform, "Image_Video/Image_Pause", "Image")
    listener = UIEventListener.Get(variable.videoPause.gameObject)
    listener.onClick = this.OnClickVideoPause

    variable.videoExit = LuaHelper.FindComponent(transform, "Image_Video/Image_ExitVideo", "Image")
    listener = UIEventListener.Get(variable.videoExit.gameObject)
    listener.onClick = this.OnClickVideoExit

    variable.videoSpeed = LuaHelper.FindComponent(transform, "Image_Video/Text_Speed", "Text")
    
    variable.ShowOpt = {}
    for i=1,4 do
        variable.ShowOpt[i] = LuaHelper.FindComponent(transform, string.format("ShowOpt/Image%s",tostring(i)), "Image")
    end

    variable.ShowMa = {}
    for i=1,16 do
        local item = {}
        item.card = LuaHelper.FindComponent(transform, string.format("Image_Ma/%d",i), "Image") 
        item.mask = LuaHelper.FindComponent(transform, string.format("Image_Ma/%d/Image_Mask",i), "Image") 
        table.insert(variable.ShowMa,item)
    end

    variable.imageAnimMaBG = LuaHelper.FindComponent(transform, "Image_MaBG", "AnimTools")

    variable.imageChiBG = LuaHelper.FindComponent(transform, "Image_Chi", "Image")
    listener = UIEventListener.Get(variable.imageChiBG.gameObject)
    listener.onClick = this.OnClickChiBG

    variable.scrollViewChi = LuaHelper.FindComponent(transform, "Image_Chi/ScrollView_Chi", "ScrollRect")

    variable.imageGangBG = LuaHelper.FindComponent(transform, "Image_Gang", "Image")
    listener = UIEventListener.Get(variable.imageGangBG.gameObject)
    listener.onClick = this.OnClickGangBG

    variable.scrollViewGang = LuaHelper.FindComponent(transform, "Image_Gang/ScrollView_Gang", "ScrollRect")

    variable.BuHuas = {}
    for i = 1, 4 do
        local item = {}
        item.Tf = LuaHelper.FindComponent(transform, string.format("BuHuas/BuHua%d", i), "RectTransform")
        item.Num_Txt = LuaHelper.FindComponent(transform, string.format("BuHuas/BuHua%d/BuHua%dNum_Txt", i, i), "Text")
        item.ScrollView = LuaHelper.FindComponent(transform, string.format("BuHuas/BuHua%d/BuHua%dScrollView", i, i), "ScrollRect")
        table.insert(variable.BuHuas, item)
    end

    variable.btnInfo = LuaHelper.FindComponent(transform, "Button_Info", "Image")
    listener = UIEventListener.Get(variable.btnInfo.gameObject)
    listener.onClick = this.OnClickInfo

    variable.imageInfo = LuaHelper.FindComponent(transform, "Image_Info", "Image")
    listener = UIEventListener.Get(variable.imageInfo.gameObject)
    listener.onClick = this.OnClickImageInfo

    variable.textPayType = LuaHelper.FindComponent(transform, "Image_Info/Text_PayType", "Text")
    variable.textBaNum = LuaHelper.FindComponent(transform, "Image_Info/Text_BaNum", "Text")
    variable.textJiFeng = LuaHelper.FindComponent(transform, "Image_Info/Text_JiFeng", "Text")
    variable.textTanPai = LuaHelper.FindComponent(transform, "Image_Info/Text_TanPai", "Text")
    variable.textSxe = LuaHelper.FindComponent(transform, "Image_Info/Text_Sxe", "Text")
    variable.textChaHua = LuaHelper.FindComponent(transform, "Image_Info/Text_ChaHua", "Text")
    variable.textPlayType = LuaHelper.FindComponent(transform, "Image_Info/Text_PlayType", "Text")
    variable.textMaPaiNum = LuaHelper.FindComponent(transform, "Image_Info/Text_MaPaiNum", "Text")
    variable.textPlayerNum = LuaHelper.FindComponent(transform, "Image_Info/Text_PlayerNum", "Text")

    variable.btnTrusteeship = LuaHelper.FindComponent(transform, "Button_Trusteeship", "Button")
    listener = UIEventListener.Get(variable.btnTrusteeship.gameObject)
    listener.onClick = this.OnClickTrusteeship

    variable.btnInvite = LuaHelper.FindComponent(transform,"Button_Invite","Button")
    listener = UIEventListener.Get(variable.btnInvite.gameObject)
    listener.onClick = this.OnClickInvite

    variable.textCountdown = LuaHelper.FindComponent(transform, "Text_Countdown", "Text")

    variable.imagePromptToPlay = LuaHelper.FindComponent(transform, "Image_PromptToPlay", "Image")

    variable.AnimRoot = transform:Find("AnimRoot")
    variable.Face = transform:Find("AnimRoot/Face")

    variable.preTab = {}
    variable.preTab.FacePre = {}
    for i = 1, 5 do
        local pre = transform:Find(string.format("AnimRoot/Prefabs/FacePre%d", i))
        table.insert(variable.preTab.FacePre, pre)
    end

    objPool = {}
    objPool.FacePool = {}
    for i = 1, 5 do
        local pool = ObjectPool:New(variable.Face, variable.preTab.FacePre[i].gameObject)
        table.insert(objPool.FacePool, pool)
    end
end

function JunLiMahjongGamePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    UnityEditorLog(string.format("-----ShowViewByArgs---->>:%s",getTableString(argTable)))
    ------------------------------------------------------------------------------------------------------
    LuaHelper.SetActive(variable.imageVideo,false)
    LuaHelper.SetActive(variable.imageRule,false)
    LuaHelper.SetActive(variable.imageGPS,false) -- 隐藏 GPS 按钮

    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end

    -- 【修复】进房前必须关闭大厅 MainPanel(其 Image_Bg=home_bg.png 是不透明全屏背景,
    -- 挂在 Screen Space Overlay 画布上,叠在所有相机之上),否则会盖住 3D 牌桌相机渲染的绿毡,
    -- 表现为"进房后桌子透明、透出大厅背景"。生死赌(ShengSiDuJoin.lua)、十三水同款都显式关 MainPanel,唯独麻将漏了。
    if IsPanelActive("MainPanel") then
        Event.Brocast(GameEvent.CloseUI, "MainPanel")
    end

    if argTable.reconnectRoomId ~= nil and argTable.reconnectRoomId ~= "" then
        this.RequestReconnectSnapshot()
        --for i = 1, 4 do --2021.1.16
        --    tblClientPlayers[i]:SetNoBody()
        --end
        -- 【修复】重连分支此前直接 return,跳过了下方 621 行加载 DeskPanel(含桌布 majiangzhuo)的逻辑,
        -- 导致重连后 3D 牌桌/桌布不重建(红米重启重连显示"4人画面无桌布")。
        -- SetReConnect→ReConnectCreateCard 只重建手牌/吃碰杠牌,不重建桌布,所以这里必须补加载牌桌面板。
        if not IsPanelActive("JunLiMahjongDeskPanel") then
            Event.Brocast(GameEvent.ShowUI, "JunLiMahjongDeskPanel")
        end
        return
    elseif argTable.GAME_START ~= nil and argTable.GAME_BATTLE ~= nil and argTable.GAME_CALC ~= nil then
        UnityEditorLog("播放录像")

        for i = 1, 4 do
            tblClientPlayers[i]:SetNoBody()
        end

        LuaHelper.SetActive(variable.imageVideo,true)

        LuaHelper.SetActive(variable.videoDown,true)
        LuaHelper.SetActive(variable.videoUp,true)
        LuaHelper.SetActive(variable.videoPlay,false)
        LuaHelper.SetActive(variable.videoPause,true)
        LuaHelper.SetActive(variable.videoExit,true)
        LuaHelper.SetActive(variable.videoSpeed,true)
        variable.videoSpeed.text = "x" .. gameData.videoSpeed

        videoStartData = argTable.GAME_START
        videoBattleData = argTable.GAME_BATTLE
        videoEndData = argTable.GAME_CALC

        -- 回放数据已由 RecordPanel.Http_coroutine_OSS 从 /mjreplay 拉取并 json.decode 过，
        -- 不再走 GetRoomData(旧 PHP 7705 接口)，直接启动播放器。
        -- 先停掉上一局回放可能遗留的协程(DoingVideo 等)，避免两局回放时间线叠加导致乱牌/少牌。
        this.SaveOrDestroyCoroutine()
        this.SaveOrDestroyCoroutine(coroutine.start(this.StartVideo))
        
        UnityEditorLog("isVideo Init End")
        return
    end

    if (Application.platform == RuntimePlatform.Android) or (Application.platform == RuntimePlatform.IPhonePlayer) then
        local fun = function()
            -- canUseRecordVoice = false
            -- 【修复】GCloudVoice 未绑定到 tolua 时,访问 LuaHelper.ResetDirectory/GetGCloudVoiceManager
            -- 会被 tolua 的 __index 直接抛 "field or property ... does not exist"(不返回 nil),所以判空没用。
            -- 语音本版本未启用,用 pcall 兜底静默跳过,避免进房日志残留报错。
            pcall(function()
                LuaHelper.ResetDirectory(luaAppConfig.GCloundVoiceLocalPath)
                LuaHelper.GetGCloudVoiceManager():SetMode(gcloud_voice.GCloudVoiceMode.Messages)
                LuaHelper.GetGCloudVoiceManager():ApplyMessageKey(6000)
            end)
        end
        local timer = Timer.New(fun,0.1,1,false)
        timer:Start()
    end

    if not IsPanelActive("JunLiMahjongDeskPanel") then 
        Event.Brocast(GameEvent.ShowUI,"JunLiMahjongDeskPanel")
    end

    --获取自己的服务端位置 
    for k,v in pairs(gameData.playerInfoByUserId) do
        if k == tostring(userData.ID) then 
            selfSeatS = v.SeatId
            break
        end
    end

    for i = 2, 4 do
        tblClientPlayers[i]:SetNoBody()
    end

    local activeBtnReady = false
    --写入玩家数据和状态
    for _, v in ipairs(argTable.playerInfo) do

        local tblPlayerData = { SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status , Sex = v.sex ,Score = v.score ,OnlineStatus = v.onlineStatus,longitude = v.longitude,latitude = v.latitude,ip = v.ip,tingpai = v.tingpai,chahua = v.chahua,trusteeship = v.trusteeship,lianzhuangTimes = v.lianzhuangTimes}--, Score = v.score }
        -- gameData.playerInfoByUserId[tostring(v.userId)] = tblPlayerData
        -- gameData.playerInfoBySeatId[tostring(v.sitDownIndex)] = tblPlayerData
        local player = tblClientPlayers[this.GetSeatCBySeatS(v.sitDownIndex)] 
        player:InitData(tblPlayerData) 
        player:SetJoin()
        if selfSeatS == v.sitDownIndex then 
            if v.status == 0 then 
                activeBtnReady = true 
            end
            if v.tingpai then
                isTing = true
                this.LimitsHandCards({})
                -- 报听(探牌)不可逆：重连恢复后隐藏「听/取消听」按钮，防止误点取消听牌造成客户端/服务端状态分歧
                LuaHelper.SetActive(variable.btnCancelTing, false)
                LuaHelper.SetActive(variable.btnTing, false)
                --if nil ~= tingTabIndex then -----没有解决的
                --    this.ShowTingHuCards(tingTabIndex)
                --end
                ---------------------------------申请探牌以及听牌提示------------------------------------------------------------
                --if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (gameData.ruleInfo.tanpai) then
                --    cmd_1224.request()
                --end
                local fun  = function()
                    if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (gameData.ruleInfo.tanpai) then
                        cmd_1224.request()
                    end
                    ---------------------------------------------------------------------------------------
                    if (nil == tingTab) or (nil == next(tingTab)) or (nil == tingTabIndex) then
                        tingTab = {};
                        tingTabIndex = nil;
                        local cards = {}
                        local isRemoveCard = (#cardData.Players[1].handCard % 3 == 2) and true or false
                        if isRemoveCard then
                            for k, v in ipairs(cardData.Players[1].handCard) do
                                cards = {}
                                for k1, v1 in ipairs(cardData.Players[1].handCard) do
                                    if k ~= k1 then
                                        table.insert(cards, v1)
                                    end
                                end

                                local cardList = mahjongTool.GetTing(cards)
                                if (nil ~= cardList) and (nil ~= next(cardList)) then
                                    tingTab[v] = cardList
                                    tingTabIndex = v
                                end
                            end
                        else
                            cards = cardData.Players[1].handCard
                            local cardList = mahjongTool.GetTing(cards)
                            if (nil ~= cardList) and (nil ~= next(cardList)) then
                                tingTab[0] = cardList
                                tingTabIndex = 0
                            end
                        end
                    end
                    if nil ~= tingTabIndex then
                        this.ShowTingHuCards(tingTabIndex)
                    end
                end
                --local timer = Timer.New(fun, 1, 1, false)
                --timer:Start()
                this.DelayDisplay(fun,1)
                --------------------------------------------------------------------------------------------------------
            end
            if v.trusteeship then
                this.LimitsHandCards({})
                LuaHelper.SetActive(variable.btnTrusteeship,true)
                isTrusteeship = true
            else
                isTrusteeship = false
            end
        end
    end

    LuaHelper.SetActive(variable.btnReady,activeBtnReady)

    -- 【修复】离开/解散按钮状态不再按"房主/非房主"决定(旧逻辑：房主离开置灰→一个人进房就退不出)。
    -- 改为按"满员且全员准备"决定：满员且都点准备→解散亮起、离开置灰；否则(未满员/有人没准备)→离开亮起、解散置灰。
    -- 这样一个人进房(即使是房主)也能随时离开，符合"另一边没人或还没点准备都能离开牌桌"的规则。
    this.UpdateDissolveReturnBtn()

     -----------------------------------------------------------------------------------------------------------------------------------------
    if (nil ~= argTable) and (nil ~= argTable.ruleInfo) and (nil ~= argTable.ruleInfo.isDissolve) then
        isDissolve = argTable.ruleInfo.isDissolve
    end
    -- isDissolve = 1;
    ------------------------------------------------------------------------------------------------------------------------------------------

    currentZhuang = 0
    
    if argTable.currentBankerUid ~= nil and argTable.currentBankerUid ~= 0 then
        -- 连庄根据服务器返回：从重连快照 playerInfo 取庄家的 lianzhuangTimes(值=连庄+1)，重连不丢
        local bankerLianzhuang = 1
        if nil ~= argTable.playerInfo then
            for _, v in ipairs(argTable.playerInfo) do
                if v.userId == argTable.currentBankerUid then
                    bankerLianzhuang = v.lianzhuangTimes or 1
                    break
                end
            end
        end
        this.SetZhuang(argTable.currentBankerUid, bankerLianzhuang)
        currentZhuang = argTable.currentBankerUid
    end

    gameData.FangZhuUserId = argTable.owner
    if argTable.token then
        gameData.token = argTable.token
    end
    -- 2 人桌无需「邀请在线人员」按钮，始终隐藏
    LuaHelper.SetActive(variable.btnInvite,false)

    variable.textRoomID.text = "房号：" .. argTable.roomId 
    
    if argTable.currentBaNo ~= nil then
        currentRound = argTable.currentBaNo
        variable.textRound.text = string.format("局数：%s/%s",tostring(argTable.currentBaNo),tostring(gameData.ruleInfo.baNum))
        --LuaHelper.SetActive(variable.btnShare, false)
    else
        currentRound = 0
        variable.textRound.text = "局数：0/" .. tostring(gameData.ruleInfo.baNum)
        --LuaHelper.SetActive(variable.btnShare, true)
    end
    
    local num = tonumber(argTable.roomId)
    local b, _ = math.modf(num / 100000)  
    local des = gameInfo.startNumToDes(b)
    variable.textType.text = des
    variable.textType.text = versionStr

    isWaitPlay = false
    isFromMoPai = false
    hasDealt = false
    isEnding = false
    this.InitInfo()
    this.SetSeatIDAndBtnEvent()
    createdCardList = nil
    UnityEditorLog("-----------ShowViewByArgs-------End")
    --local fun = function()
    --    this.LimitsHandCards({}) --全部牌不能打
    --    this.LimitsHandCards({},true) --全部牌都能打
    --    --this.LimitsHandCards()
    --end
    --local timer = Timer.New(fun, 2, 1, false)
    --timer:Start()

    -----------------------------------------------------------------------------------------------------------------------------------------
    -- 【移除 GPS 弹窗】漳浦麻将 2 人桌不需要反作弊定位弹窗，去掉 sxe 触发的自动弹窗。
    --if (nil ~= gameData.ruleInfo.sxe) and (gameData.ruleInfo.sxe) then
    --    for i = 1, 4 do
    --        for j = 1, 4 do
    --            if (not tblClientPlayers[i]:IsVacancy()) and (i ~= j) and ((this.LocationIsClose(tblClientPlayers[i], tblClientPlayers[j])) or (tblClientPlayers[i].ip == tblClientPlayers[j].ip)) then
    --                Event.Brocast(GameEvent.ShowUI, "JunLiMahjongGPSPanel", tblClientPlayers)
    --                return
    --            end
    --        end
    --    end
    --end
    local fun = function()
        Event.Brocast(GameEvent.PlayBGM, 4)
    end
    local timer = Timer.New(fun,0.1,1,false)
    timer:Start()

    ------------------------------------------------------------------------------------------------------------------------------------------
    --this.SaveOrDestroyCoroutine(coroutine.start(this.AAA, 100))
    --
    --local fun = function()
    --    this.SaveOrDestroyCoroutine()
    --end
    --local timer = Timer.New(fun,10,1,false)
    --timer:Start()

    --if not this.isTest then
    --    local funTest = function()
    --        local fun = function()
    --            cmd_1281.request()
    --        end
    --        local timer1 = Timer.New(fun,0.5,10,false)
    --        timer1:Start()
    --    end
    --    local timer = Timer.New(funTest,10,1,false)
    --    timer:Start()
    --    this.isTest = true
    --end
end

-- 更新"离开/解散"按钮状态：满员且全员准备→解散亮起、离开置灰；否则→离开亮起、解散置灰。
-- 供进房(ShowViewByArgs)、他人进房(1213)、准备广播(1222)、他人退房(1215)等时机调用。
function JunLiMahjongGamePanel.UpdateDissolveReturnBtn()
    local playerNum = 4
    if (nil ~= gameData.ruleInfo) and (nil ~= gameData.ruleInfo.playerNum) then
        playerNum = gameData.ruleInfo.playerNum
    end
    local seatedCount = 0
    local allReady = true
    for i = 1, 4 do
        local p = tblClientPlayers[i]
        if (nil ~= p) and (not p:IsVacancy()) then
            seatedCount = seatedCount + 1
            if not p.readyStatus then
                allReady = false
            end
        end
    end
    if seatedCount < playerNum then
        allReady = false
    end
    this.allReadyState = allReady

    -- 只让"解散"按条件置灰；"离开"永远可用。
    -- 机器人在座时服务端一直替它准备，allReady 恒为 true，旧逻辑会把"离开"永久置灰，
    -- 玩家中途想退桌只能杀进程，再进同一房间就和服务端状态对不上。
    LuaHelper.SetActive(variable.imageUnDissolve, not allReady)
    LuaHelper.SetActive(variable.imageUnReturn, false)
end
--
--function JunLiMahjongGamePanel.AAA(msg)
--    local count = msg
--    while(true) do
--        coroutine.wait(1)
--        UnityEditorLog(count)
--        count = count - 1
--    end
--end

function JunLiMahjongGamePanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    cardData.Reset()

    variable = {}

    tblClientPlayers = nil

    voiceTimer = nil 
    dragTimer = nil
    selfSeatS = nil
    currentRound = nil 

    selectCard = nil 
    isWaitPlay = nil 
    isFromMoPai = nil 

    currentZhuang = nil 

    actionByType = {}

    isEnding = nil 

    gameData.laizi = nil 
    gameData.Destroy()
    
    gameEndData = {}

    videoStartData = nil 
    videoBattleData = nil 
    videoEndData = nil 
    isVideoTime = nil 

    currentUserId = nil 

    mousePos = nil 

    tblVoice = nil

    if nil ~= buHuaTotalCoroutine then
        coroutine.stop(buHuaTotalCoroutine)
    end
    buHuaTotalCoroutine = nil;
    if nil ~= buHuaCoroutine then
        coroutine.stop(buHuaCoroutine)
    end
    buHuaCoroutine = nil;
    buHuaListTotal = {}; --
    buHuaList = {};   --花牌
    moPaiList = {};   --补花后摸的牌
    isBuHua = false;  --当前是否补花状态
    buHuaHandler = {};
    --isGetcmd_1263 = false;
    if nil ~= chaHuaTimer then
        chaHuaTimer:Stop();
    end

    if nil ~= countdownTimer then
        countdownTimer:Stop()
        countdownTimer = nil
    end

    tingFun = nil;
    isTing = false;
    tingTab = {};
    tingTabIndex = nil;

    isTrusteeship = false;

    ScrollViewItem = nil

    for k,v in ipairs(objPool.FacePool) do
        v:DespawnAll()
    end

    chatCoolTab = {};--各聊天的冷却时间 记录时间戳

    ------------------------------------------------------------------
    isReconnect = false;              --是否重连中
    reconnectCallFunTab = {};              --重连成功后执行的函数

    isInteractiveExpressionBlocked = false; --是否屏蔽互动表情

    isDissolve = 0; --是否屏蔽解散 1屏蔽
    -------------------------------------------------------------------
    this.DelayDisplay()
    this.SaveOrDestroyCoroutine()
    ----------------------------------------------------------------------
    createdCardList = nil;
    Event.Brocast(GameEvent.PlayBGM,1)
    --logWarn("JunLiMahjongGamePanel.OnDestroy---->>>")
end

function JunLiMahjongGamePanel.InitInfo()
    if (nil ~= gameData) and (nil ~= gameData.ruleInfo) then
        UnityEditorLog("gameData.ruleInfo:"..getTableString(gameData.ruleInfo))
        local mapai = tostring(gameData.ruleInfo.mapai)
        local baNum = tostring(gameData.ruleInfo.baNum)
        --local roomFee = tostring(gameData.ruleInfo.roomFee)
        local playerNum = tostring(gameData.ruleInfo.playerNum)
        local difen = tostring(gameData.ruleInfo.difen)
        local zhangfen = tostring(gameData.ruleInfo.zhangfen)
        local payType = "房主支付"
        local tanpai = "否"
        if (nil ~= gameData.ruleInfo.tanpai) and (gameData.ruleInfo.tanpai) then
            tanpai = "是"
        end
        local sxe = "否"
        if (nil ~= gameData.ruleInfo.sxe) and (gameData.ruleInfo.sxe) then
            sxe = "是"
        end
        local chahua = tostring(gameData.ruleInfo.chahua)
        local playType = ""
        if nil ~= gameData.ruleInfo.playType then
            if "sansan" == gameData.ruleInfo.playType then
                playType = "三三制"
            elseif "siba" == gameData.ruleInfo.playType then
                playType = "四八制"
            elseif "baba" == gameData.ruleInfo.playType then
                playType = "八八制"
            end
        end
        variable.textPayType.text = payType
        variable.textBaNum.text = baNum
        variable.textJiFeng.text = difen.."涨"..zhangfen
        variable.textTanPai.text = tanpai
        variable.textSxe.text = sxe
        variable.textChaHua.text = (chahua == "2") and ("是") or ("否")
        variable.textPlayType.text = playType
        variable.textMaPaiNum.text = mapai
        variable.textPlayerNum.text = playerNum

        ----------------------------------------------------------------------------------------------------------
        UnityEditorLog("gameData.ruleInfo.canVoice :"..tostring(gameData.ruleInfo.canVoice))
        if (nil ~= gameData.ruleInfo.canVoice) then
            local configtab = this.GetConfigData(gameData.ruleInfo.canVoice,chatConfig)
            if (nil ~= configtab[1]) and (configtab[1]) then
                LuaHelper.SetActive(variable.imageVoice, false)
                -----------------------------------------------------------------------
                --LuaHelper.SetActive(Chat_Btn,false)
            else
                LuaHelper.SetActive(variable.imageVoice, true)
                -----------------------------------------------------------------------
                --LuaHelper.SetActive(Chat_Btn,true)
            end
            if (nil ~= configtab[2]) and (configtab[2]) then
                isInteractiveExpressionBlocked = true
            else
                isInteractiveExpressionBlocked = false
            end
            if (nil ~= configtab[3]) and (configtab[3]) then
                LuaHelper.SetActive(variable.imageWord,false)
            else
                LuaHelper.SetActive(variable.imageWord,true)
            end
        end
        ------------------------------------------------------------------------------------------------------------
    end
end

function JunLiMahjongGamePanel.SetSeatIDAndBtnEvent()
    for k,v in ipairs(tblClientPlayers) do
        -----------------------------------------------------------------------------
        local playerInfoFun = function()
            Event.Brocast(GameEvent.PlaySFX, 17002)
            local playerInfo = v:GetPlayerInfo()
            local userId = v:GetUserId()
            if (nil ~= userId) then
                Event.Brocast(GameEvent.ShowUI, "JunLiMahjongPlayerInfoPanel", { userId = userId, playerInfo = playerInfo, chatCoolTab = {},isInteractiveExpressionBlocked = isInteractiveExpressionBlocked })
            else
                UnityEditorLog("playerInfoFun userId为空~")
            end
        end
        v:SetPlayerInfoFun(playerInfoFun)
        ----------------------------------------------------------------------------
    end
end

function JunLiMahjongGamePanel.SetScrollViewData(go, data, fun)
    if ScrollViewItem == nil then
        ScrollViewItem = {}
    end
    local name = go.name
    if ScrollViewItem[name] == nil then
        ScrollViewItem[name] = {}
    end
    local Item = go.transform:Find("Viewport/Content/Item")
    local Content = go.transform:Find("Viewport/Content")
    if Item ~= nil then
        local count = #data
        if #ScrollViewItem[name] >= count then
            for i = #ScrollViewItem[name], 1, -1 do
                LuaHelper.SetActive(ScrollViewItem[name][i], false)
            end
        else
            for i = #ScrollViewItem[name]+1, count do
                local obj = LuaHelper.CloneRectTransform(Item,Content)
                table.insert(ScrollViewItem[name], obj)
            end
        end
        if count > 0 then
            for i = 1, count do
                fun(ScrollViewItem[name][i],data[i])
            end
        end
    else
        UnityEditorLog("SetScrollViewData Item 为空")
    end
end

function JunLiMahjongGamePanel.ScrollViewChi(go, data)
    local images = {}
    for i = 1, 3 do
        local temp = LuaHelper.FindComponent(go.transform, string.format("Image%d", i), "Image")
        table.insert(images, temp)
    end
    local button = LuaHelper.FindComponent(go.transform, "Button", "Button")

    if nil ~= data then
        --local cardArr = string.split(data, ',')
        if nil ~= data.cardArr then
            local cardArr = data.cardArr
            if (2 == #cardArr) and (nil ~= actionByType[3].CardId) then
                local cardIntArr = {}
                for k, v in ipairs(cardArr) do
                    table.insert(cardIntArr, tonumber(v))
                end
                table.insert(cardIntArr, actionByType[3].CardId)
                --UnityEditorLog("cardIntArr1:"..getTableString(cardIntArr))
                local sortFun = function(a,b)
                    if b == a then
                        return b < a
                    else
                        return b%100 > a%100
                    end
                end
                table.sort(cardIntArr, sortFun)
                --UnityEditorLog("cardIntArr2:"..getTableString(cardIntArr))
                for i = 1, 3 do
                    local id = mjUtils.ConversionValue(cardIntArr[i])
                    uiUtils.UpdatePokerSprite(id, images[i], uiUtils.MahjongCards)
                end
            end
        end

        local fun = function()
            if (nil ~= actionByType[3].ActionId) and (nil ~= data.optionsTobeCardId) then
                cmd_1231.request(actionByType[3].ActionId, data.optionsTobeCardId)
            end
        end
        local listener = UIEventListener.Get(button.gameObject)
        listener.onClick = fun
    end
    LuaHelper.SetActive(go, true)
end

function JunLiMahjongGamePanel.ScrollViewGang(go, data)
    --local images = {}
    --for i = 1, 3 do
    --    local temp = LuaHelper.FindComponent(go.transform, string.format("Image%d", i), "Image")
    --    table.insert(images, temp)
    --end
    local image1 = LuaHelper.FindComponent(go.transform, "Image1", "Image")
    local button = LuaHelper.FindComponent(go.transform, "Button", "Button")

    if nil ~= data then
        if (nil ~= data.optionsTobeCardIds) then
            local cardArr = string.split(data.optionsTobeCardIds, ',')
            if (nil ~= cardArr) and (nil ~= cardArr[1]) then
                local card = tonumber(cardArr[1])
                local id = mjUtils.ConversionValue(card)
                uiUtils.UpdatePokerSprite(id, image1, uiUtils.MahjongCards)
            end
        end
        local fun = function()
            if (nil ~= data.ActionId) and (nil ~= data.optionsTobeCardIds) then
                cmd_1231.request(data.ActionId, data.optionsTobeCardIds)
            end
        end
        local listener = UIEventListener.Get(button.gameObject)
        listener.onClick = fun
    end
    LuaHelper.SetActive(go, true)
end

function JunLiMahjongGamePanel.GetSeatCByUserId(userId)
    for i,v in ipairs(tblClientPlayers) do
        if v.userId == userId then 
            return i
        end
    end
    return nil 
end

function JunLiMahjongGamePanel.GetSeatCBySeatS(seatS)
    UnityEditorLog("playerNum-->>" .. gameData.ruleInfo.playerNum)
    local seat = seatS - selfSeatS + 1
    if seat < 1 then 
        seat = seat + gameData.ruleInfo.playerNum
    end 
    if gameData.ruleInfo.playerNum == 3 then 
        if seat == 3 then
            seat = 4 
        end
    elseif gameData.ruleInfo.playerNum == 2 then 
        if seat ~= 1 then 
            seat =3
        end
    end
    return seat
end

function JunLiMahjongGamePanel.GetPlayerByUserId(userId)
    for k,v in pairs(tblClientPlayers) do
        if v.userId == userId then 
            return v
        end
    end
    return nil 
end

function JunLiMahjongGamePanel.HideAllBtns()
    LuaHelper.SetActive(variable.btnHu, false)
    LuaHelper.SetActive(variable.btnGang, false)
    LuaHelper.SetActive(variable.btnPeng, false)
    LuaHelper.SetActive(variable.btnGuo, false)
    LuaHelper.SetActive(variable.btnChi,false)
    LuaHelper.SetActive(variable.imageChiBG,false)
    LuaHelper.SetActive(variable.imageGangBG,false)
    LuaHelper.SetActive(variable.btnTing,false)
    LuaHelper.SetActive(variable.imagePromptToPlay,false)
end

function JunLiMahjongGamePanel.OnBeginDragCard(go)
    --UnityEditorLog("go.name:"..tostring(go.name))
    local index = tonumber(go.name)
    if index == nil then 
        UnityEditorLog("-------------index is nil--------------")
        return 
    end

    local card = nil
    if index == 0 then 
        if isWaitPlay == true then 
            card = cardData.Players[1].handCard[#cardData.Players[1].handCard]
            -------------------------------------------------------------------------
            if isTing then
                this.ShowTingHuCards(card)
            else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                this.ShowTingHuCards(card)
            end
            --Event.Brocast(JunLiMahjongEvent.SelectCard,card,(#cardData.Players[1].handCard))
            Event.Brocast(JunLiMahjongEvent.SelectCard, card, (isWaitPlay == true and isFromMoPai == true) and (#cardData.Players[1].handCard) or nil)
            ------------------------------------------------------------------------------------------------------------
            Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour,card)
        end
    else
        card = this.GetCardIdFromIndex(index)
        if card == nil then 
            UnityEditorLog("-------------getClickNil--------------")
            return
        end
        -----------------------------------------------------------------------
        if isTing then
            this.ShowTingHuCards(card)
        else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
            this.ShowTingHuCards(card)
        end
        --Event.Brocast(JunLiMahjongEvent.SelectCard,card,index)
        Event.Brocast(JunLiMahjongEvent.SelectCard, card, (isWaitPlay == true and isFromMoPai == true) and index or nil)
        ------------------------------------------------------------------------------------------------------------
        Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour,card)
    end
    if card == nil then 
        return 
    end
    mousePos = Input.mousePosition
    uiUtils.UpdatePokerSprite(mjUtils.ConversionValue(card),variable.imageDragCard,uiUtils.MahjongCards)
    -- variable.imageDragCard.transform.localPosition = Input.mousePosition - Vector3.New(Screen.width/2,Screen.height/2,0)
    variable.imageDragCard.transform.localPosition = go.transform.localPosition
    LuaHelper.SetActive(variable.imageDragCard,true)
    if dragTimer == nil then
        dragTimer = UpdateBeat:CreateListener(this.DragAnim)
    end
    UpdateBeat:AddListener(dragTimer)
end

function JunLiMahjongGamePanel.DragAnim()
    if variable.imageDragCard == nil then
        if dragTimer ~= nil then
            UpdateBeat:RemoveListener(dragTimer)
        end
    else
        if mousePos == nil then 
            return 
        end

        local movePos = Input.mousePosition - mousePos
        variable.imageDragCard.transform.localPosition = variable.imageDragCard.transform.localPosition + movePos
        mousePos = Input.mousePosition
        -- variable.imageDragCard.transform.localPosition = Vector3.Lerp(variable.imageDragCard.transform.localPosition, (Input.mousePosition - Vector3.New(Screen.width/2,Screen.height/2,0)),0.3)
    end
end

function JunLiMahjongGamePanel.OnEndDragCard(go)

    if dragTimer ~= nil then
        UpdateBeat:RemoveListener(dragTimer)
    end

    LuaHelper.SetActive(variable.imageDragCard,false)

    local index = tonumber(go.name)
    if index == nil then 
        UnityEditorLog("-------------index is nil--------------")
        return 
    end

    local content = LuaHelper.FindRectTransform(go.transform,"Viewport/Content")
    if nil == content then 
        UnityEditorLog("-------------content is nil--------------")
        return 
    end

    local posY = content.transform.localPosition.y
    if nil == posY then 
        UnityEditorLog("-------------posY is nil--------------")
        return 
    end
    if posY < 100 then 
        UnityEditorLog("-------------posY is < 100--------------")
        return 
    end

    if index == 0 then 
        if isWaitPlay == true then
            --chupai
            local card = cardData.Players[1].handCard[#cardData.Players[1].handCard]
            cmd_1231.request(actionByType[2].ActionId,tostring(card))
            isWaitPlay = false -- 出牌后立即锁定，防 onUp+onClick 同帧双发被服务端拒「未轮到你出牌」

            ----------------------------------------------------------------------
            if isTing then
                this.ShowTingHuCards(card)
            else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                this.ShowTingHuCards(card)
            end

            Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)
            -------------------------------------------------------------------------------
            selectCard = index
        end
    else
        local card = this.GetCardIdFromIndex(index)
        if card == nil then 
            UnityEditorLog("-------------getClickNil--------------")
            return
        end

        if isWaitPlay == true then
            --chupai
            cmd_1231.request(actionByType[2].ActionId,tostring(card))
            isWaitPlay = false -- 出牌后立即锁定，防 onUp+onClick 同帧双发被服务端拒「未轮到你出牌」

            -----------------------------------------------------------------------
            if isTing then
                this.ShowTingHuCards(card)
            else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                this.ShowTingHuCards(card)
            end

            Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)
            -------------------------------------------------------------------------------
            selectCard = index
        end
    end
    Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)
end

function JunLiMahjongGamePanel.DelayDisplay(fun, time, count) --处理所有延时执行的定时器
    if (nil ~= fun) then
        if nil == time then
            time = 0.3
        end
        if nil == count then
            count = 1
        end
        local timer = Timer.New(fun, time, count, false)
        table.insert(delayTimers, timer)
        timer:Start()
    else
        for k, v in ipairs(delayTimers) do
            v:Stop()
        end
        delayTimers = {}
    end
end

function JunLiMahjongGamePanel.SaveOrDestroyCoroutine(coroutine1) --处理所有协程
    if (nil ~= coroutine1) then
        table.insert(coroutineTab,coroutine1)
    else
        for k, v in ipairs(coroutineTab) do
            coroutine.stop(v)
        end
        coroutineTab = {}
    end
end

function JunLiMahjongGamePanel.OnClickCancelTing(go)
    isTing = false
    this.LimitsHandCards({},true)
    LuaHelper.SetActive(variable.btnCancelTing,false)
    LuaHelper.SetActive(variable.btnTing, true)
    this.ShowTingHuCards()
end

function JunLiMahjongGamePanel.Countdown(time)
    if nil ~= time then
        if nil ~= countdownTimer then
            countdownTimer:Stop()
            countdownTimer = nil
        end
        local index = time
        variable.textCountdown.text = index .. "秒"
        local fun = function()
            if index > 0 then
                index = index - 1
                --UnityEditorLog("index:"..tostring(index))
            else
                if nil ~= countdownTimer then
                    countdownTimer:Stop()
                    countdownTimer = nil
                end
                variable.textCountdown.text = ""
            end
            variable.textCountdown.text = index .. "秒"
        end
        countdownTimer = Timer.New(fun, 1, -1, false)
        countdownTimer:Start()
    end
end

-- 【重连双 1281 去重】一次掉线重连里,GamePanel.CallbackLogin 和 MainPanel→ShowViewByArgs(reconnectRoomId)
-- 会各发一次 1281,服务端回两条重连快照 → 触发两次 Callback_1281 全量重建,彼此间 isReconnect 反复置真、
-- 把中间的 1232/转盘广播吞进缓冲队列,表现为重连后画面闪一下、回合/倒计时卡在自己这边要等倒计时走完才切。
-- 这里 3 秒窗口内只放行一次 1281 请求,把两次重建收敛成一次。真机日志实锤两次请求相隔约 2 秒。
function JunLiMahjongGamePanel.RequestReconnectSnapshot()
    local now = os.time()
    if now - lastReconnectReqAt < 3 then
        UnityEditorLog("[重连去重] 3s 内重复的 1281 请求已跳过")
        return
    end
    lastReconnectReqAt = now
    cmd_1281.request()
end

function JunLiMahjongGamePanel.OnClickSelectCard(go)
    
    local index = tonumber(go.name)
    if index == nil then 
        UnityEditorLog("-------------getClickFail--------------")
        return 
    end
    -- if index == 1 then 
    --     tblClientPlayers[1]:Effect(1)
    -- end
    -- if index == 2 then 
    --     tblClientPlayers[1]:Effect(2)
    -- end
    -- if index == 3 then 
    --     tblClientPlayers[1]:Effect(3)
    -- end
    -- selectCard = index
    if index == 0 then 
        if isWaitPlay == true then 
            if nil ~= selectCard and selectCard == index then
                --chupai
                local card = cardData.Players[1].handCard[#cardData.Players[1].handCard]
                cmd_1231.request(actionByType[2].ActionId,tostring(card))
                isWaitPlay = false
                ------------------------------------------------------------------------------
                if isTing then
                    this.ShowTingHuCards(card)
                else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                    this.ShowTingHuCards(card)
                end
                Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)
            else
                --tanqi
                selectCard = index
                local card = cardData.Players[1].handCard[#cardData.Players[1].handCard]

                --Event.Brocast(JunLiMahjongEvent.SelectCard,card,(#cardData.Players[1].handCard))
                Event.Brocast(JunLiMahjongEvent.SelectCard, card, (isWaitPlay == true and isFromMoPai == true) and (#cardData.Players[1].handCard) or nil)
                --Event.Brocast(JunLiMahjongEvent.SelectCard,0) --temp

                local card = cardData.Players[1].handCard[#cardData.Players[1].handCard]
                if isTing then
                    this.ShowTingHuCards(card)
                else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                    this.ShowTingHuCards(card)
                end
                Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour,card)
            end
        end
    else
        local card = this.GetCardIdFromIndex(index)
        if card == nil then 
            UnityEditorLog("-------------getClickNil--------------")
            return
        end

        if isWaitPlay == true then 
            if nil ~= selectCard and selectCard == index then
                --chupai
                cmd_1231.request(actionByType[2].ActionId,tostring(card))
                isWaitPlay = false
                --------------------------------------------------------------------------
                if isTing then
                    this.ShowTingHuCards(card)
                else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                    this.ShowTingHuCards(card)
                end
                Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)
            else
                --tanqi
                selectCard = index
                Event.Brocast(JunLiMahjongEvent.SelectCard, card, (isWaitPlay == true and isFromMoPai == true) and index or nil)
                --Event.Brocast(JunLiMahjongEvent.SelectCard,card,index)

                if isTing then
                    this.ShowTingHuCards(card)
                else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                    this.ShowTingHuCards(card)
                end
                Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour,card)
            end
        else
            selectCard = index
            --tanqi
            Event.Brocast(JunLiMahjongEvent.SelectCard, card, (isWaitPlay == true and isFromMoPai == true) and index or nil)
            --Event.Brocast(JunLiMahjongEvent.SelectCard,card,index)

            if isTing then
                this.ShowTingHuCards(card)
            else--if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (not gameData.ruleInfo.tanpai) then
                this.ShowTingHuCards(card)
            end
            Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour,card)
        end
    end
end

function JunLiMahjongGamePanel.ShowTingHuCards(card)
    if nil ~= card then
        UnityEditorLog("JunLiMahjongGamePanel.ShowTingHuCards(card) card:"..tostring(card).." tingTab:"..getTableString(tingTab))
        if (nil ~= tingTab) and (nil ~= tingTab[card]) then
            --local isRepeat = false
            --local tingTab1 = {}
            --for k,v in pairs(tingTab) do
            --    isRepeat = false
            --    local card = k%100
            --    for k1,v1 in pairs(tingTab1) do
            --        if (card == k1 % 100) then
            --            isRepeat =true
            --        end
            --    end
            --    if not isRepeat then
            --
            --    end
            --end
            for i = 1, #variable.prompts do
                if nil ~= tingTab[card][i] then
                    local id = mjUtils.ConversionValue(tingTab[card][i])
                    uiUtils.UpdatePokerSprite(id, variable.prompts[i].image, uiUtils.MahjongCards)
                    LuaHelper.SetActive(variable.prompts[i].image, true)
                    -----------------------------------------------------------------------------------------------
                    variable.prompts[i].text.text = ""
                    Event.Brocast(JunLiMahjongEvent.ShowRemainingCards,tingTab[card][i],variable.prompts[i].text)
                    -------------------------------------------------------------------------------------------------
                else
                    LuaHelper.SetActive(variable.prompts[i].image, false)
                end
            end
            LuaHelper.SetActive(variable.imagePromptBg, true)
        else
            LuaHelper.SetActive(variable.imagePromptBg, false)
        end
    else
        LuaHelper.SetActive(variable.imagePromptBg, false)
    end
end

function JunLiMahjongGamePanel.GetCardIdFromIndex(index)
    if isWaitPlay == true and isFromMoPai == true then 
        if index >= #cardData.Players[1].handCard then 
            return nil 
        end
        return cardData.Players[1].handCard[index]
    else
        if index > #cardData.Players[1].handCard then 
            return nil 
        end
        return cardData.Players[1].handCard[index]
    end
end

function JunLiMahjongGamePanel.OnClickGuo(go)
    cmd_1231.request(1)
end

function JunLiMahjongGamePanel.OnClickChi(go)
    --cmd_1231.request(actionByType[3].ActionId)
    if (nil ~= actionByType[3]) and (nil ~= actionByType[3].optionsTobeCardIds) then
        if 1 == #actionByType[3].optionsTobeCardIds then
            if nil ~= actionByType[3].ActionId then
                cmd_1231.request(actionByType[3].ActionId, actionByType[3].optionsTobeCardIds[1])
            end
            return
        end
        --------------------这里处理了吃牌的排序，比如吃4排序：234,345,456----------------------------
        local tab = {}
        for k,v in ipairs(actionByType[3].optionsTobeCardIds) do
            local cardArr = string.split(v, ',')
            local tab1 = {}
            tab1.optionsTobeCardId = v
            if 2 == #cardArr then
                for k1,v1 in ipairs(cardArr) do
                    v1 = tonumber(v1)
                end
                tab1.cardArr = cardArr
            end
            table.insert(tab,tab1)
        end
        local sortFunc = function(a,b)
            if b.cardArr[1]%100 == a.cardArr[1]%100 then
                return b.cardArr[1] > a.cardArr[1]
            else
                return b.cardArr[1]%100 > a.cardArr[1]%100
            end
        end
        table.sort(tab,sortFunc)
        -----------------------------------------------------------------------------------------

        this.SetScrollViewData(variable.scrollViewChi, tab, this.ScrollViewChi)
        --this.SetScrollViewData(variable.scrollViewChi, actionByType[3].optionsTobeCardIds, this.ScrollViewChi)
        LuaHelper.SetActive(variable.imageChiBG, true)
    end
end

function JunLiMahjongGamePanel.OnClickTing(go)
    --cmd_1231.request(actionByType[3].ActionId)
    if nil ~= tingFun then
        tingFun()
    end
    --tingFun = nil;
    --cmd_1265.request()

    -- 【bug修复·报听首弃由玩家选】报听瞬间该打哪张由玩家决定,不替他自动打。
    -- 当有【多种】可打牌都能进听(如 688万:打6听7、打8另听),若自动打出刚摸的 lastMoCard,
    -- 会把玩家本想留的牌打掉且无法更改(用户反馈:688万想出8听7,点听却自动出了6)。
    -- 仅当【只有唯一一张】可打牌能进听(没有可选的余地)、且它正好是刚摸的那张时,才自动打省一次点击;
    -- 其余情况一律不自动打,交由玩家从高亮的可打牌(chuCards 已被 tingFun 解锁)里手动点选。
    local tingDiscardKinds = 0
    if nil ~= tingTab then
        for _ in pairs(tingTab) do tingDiscardKinds = tingDiscardKinds + 1 end
    end
    if tingDiscardKinds <= 1 and isTing and isWaitPlay and (nil ~= actionByType[2]) and (nil ~= lastMoCard)
        and (nil ~= tingTab[lastMoCard]) then
        local autoFun = function()
            if isTing and isWaitPlay and (nil ~= actionByType[2]) and (nil ~= lastMoCard)
                and (nil ~= tingTab[lastMoCard]) then
                cmd_1231.request(actionByType[2].ActionId, tostring(lastMoCard))
                isWaitPlay = false
            end
        end
        this.DelayDisplay(autoFun, 0.3)
    end
end

function JunLiMahjongGamePanel.OnClickPeng(go)
    cmd_1231.request(actionByType[4].ActionId)
end

function JunLiMahjongGamePanel.OnClickGang(go)
    --if nil ~= actionByType[51] then
    --    cmd_1231.request(actionByType[51].ActionId,actionByType[3].optionsTobeCardIds)
    --    return
    --elseif nil ~= actionByType[52] then
    --    cmd_1231.request(actionByType[52].ActionId,actionByType[3].optionsTobeCardIds)
    --    return
    --elseif nil ~= actionByType[53] then
    --    cmd_1231.request(actionByType[53].ActionId,actionByType[3].optionsTobeCardIds)
    --    return
    --end

    if nil ~= actionByType[52] then
        cmd_1231.request(actionByType[52].ActionId)
        return
    end

    local tab = {}
    if (nil ~= actionByType[51]) and (nil ~= actionByType[51].optionsTobeCardIds) then
        for k,v in ipairs(actionByType[51].optionsTobeCardIds) do
            local tab1= {}
            tab1.ActionId = actionByType[51].ActionId
            tab1.optionsTobeCardIds = v
            table.insert(tab,tab1)
        end
    end
    if (nil ~= actionByType[53]) and (nil ~= actionByType[53].optionsTobeCardIds) then
        for k,v in ipairs(actionByType[53].optionsTobeCardIds) do
            local tab1= {}
            tab1.ActionId = actionByType[53].ActionId
            tab1.optionsTobeCardIds = v
            table.insert(tab,tab1)
        end
    end

    if 1 == #tab then
        if nil ~= tab[1].ActionId then
            cmd_1231.request(tab[1].ActionId, tab[1].optionsTobeCardIds)
        end
        return
    end

    this.SetScrollViewData(variable.scrollViewGang, tab, this.ScrollViewGang)
    LuaHelper.SetActive(variable.imageGangBG, true)
end

function JunLiMahjongGamePanel.OnClickHu(go)
    if nil == actionByType[6] or nil == actionByType[6].ActionId then
        UnityEditorLog("OnClickHu 点胡被忽略：actionByType[6] 为空(按钮残留/回合已推进)")
        return
    end
    UnityEditorLog("OnClickHu 点胡发送 actionId:"..tostring(actionByType[6].ActionId))
    cmd_1231.request(actionByType[6].ActionId)
end

function JunLiMahjongGamePanel.OnClickClickHandCardBG(go)
    Event.Brocast(JunLiMahjongEvent.SelectCard)
    Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)
end

function JunLiMahjongGamePanel.OnClickRule(go)
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRoomRulePanel")
end

function JunLiMahjongGamePanel.OnClickReady(go)
    ---send ready
    cmd_1221.request()
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickShare(go)
    --local textTitle = ""
    --local textText = ""
    --if AppConst.Zone == "zhuanzhuanmajiang" then
    --    textTitle = textTitle .."转转麻将  "
    --elseif AppConst.Zone == "hongzhongbaomajiang" then
    --    textTitle = textTitle .. "红中宝  "
    --end
    --
    --if gameData.clubId ~= nil and gameData.clubId ~= 0 then
    --    textTitle = textTitle .. "亲友圈:" .. tostring(gameData.clubId)
    --else
    --    textTitle = textTitle .. "房间号:" .. tostring(gameData.roomId)
    --end
    --
    --textText = textText .. tostring(gameData.ruleInfo.baNum) .. "局  "
    --textText = textText .. tostring(gameData.ruleInfo.playerNum) .. "人  "
    --if gameData.ruleInfo.ma == 0 then
    --    textText = textText .. "无码"
    --elseif gameData.ruleInfo.ma == -1 then
    --    textText = textText .. "一码全中"
    --else
    --    textText = textText .. tostring(gameData.ruleInfo.ma) .. "码  "
    --end
    --textText = textText .. "\n雀神喊你来打麻将啦！"
    --
    --UnityEditorLog(textTitle)
    --UnityEditorLog(textText)
    --local content = cn.sharesdk.unity3d.ShareContent.New()
    --content:SetText(textText)
    --content:SetTitle("[" .. textTitle .. "]")
    --content:SetImageUrl(luaAppConfig.LogoImageUrl)
    --content:SetUrl("https://fir.im/zzmjio")
    --content:SetShareType(cn.sharesdk.unity3d.ContentType.Webpage)
    --shareUtils.ShareWeChat(content)

    local content = cn.sharesdk.unity3d.ShareContent.New()
    content:SetText("房间号："..gameData.roomId)
    content:SetTitle("[漳浦麻将]")
    content:SetImageUrl(luaAppConfig.LogoImageUrl)
    content:SetUrl("www.baidu.com")
    content:SetShareType(cn.sharesdk.unity3d.ContentType.Webpage)
    shareUtils.ShareWeChat(content)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickGPS(go)
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGPSPanel",tblClientPlayers)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickMenu(go)
    LuaHelper.SetActive(variable.imageMenuBG, true)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickUploadLog(go)
    UnityEditorLog("JunLiMahjongGamePanel.UploadLogBtnEvent(go) 点击")
    --local index = 0;
    --local fun = function()
    --    if (Application.platform == RuntimePlatform.Android) then
    --        local outPath = LuaHelper.GetOutPath()
    --        if (nil ~= outPath) and ("" ~= outPath) then
    --            index = index + 1
    --            UnityEditorLog("--------------------------------这是第"..index.."次上传log-------------------------------------")
    --            UnityEditorLog("输出log地址：" .. tostring(outPath))
    --            local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
    --            --UnityEditorLog("#outPath:"..tostring(#outPath))
    --            --UnityEditorLog("txtName:"..tostring(txtName))
    --            local bucketName = "jinniulog"
    --            local objectName = "mahjong/" ..tostring(userData.ID).."/" ..txtName--..".txt"
    --            local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
    --            local fun = function(url)
    --                --url 为上传成功的图片地址
    --                UnityEditorLog("上传成功~url：" .. tostring(url))
    --                --if nil ~= callFun then
    --                --	callFun(url)
    --                --end
    --                if 1 == index then
    --                    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
    --                end
    --            end
    --            PutFileToOss(bucketName, objectName, bytes, fun)
    --        else
    --            UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
    --        end
    --    else
    --        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "功能未开放~"})
    --    end
    --end
    --local timer = Timer.New(fun, 3, 2, false)
    --timer:Start()
    ------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
    --local timer1 = Timer.New(fun, 60, 2, false)
    --timer1:Start()
    ----------------------------------------------------------------------------------------------------------------------------------------
    UploadLogToOss("jinniulog","mahjong/" ..tostring(userData.ID),true)
    Event.Brocast(GameEvent.PlaySFX,10)
    ----------------------------------------------------------------------------------------
    cmd_1281.request() --在上传时也重连一下，更新桌面数据~
    ----------------------------------------------------------------------------------------
end

function JunLiMahjongGamePanel.OnClickCloseMenu(go)
    LuaHelper.SetActive(variable.imageMenuBG, false)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickSetting(go)
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongSetPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickDissolve(go)
    Event.Brocast(GameEvent.PlaySFX,10)
    -- 开局后(服务端 currentBaNo 在每局 StartRound 时自增，≥1 即整场已开局)整场禁止玩家发起解散投票，
    -- 和对局中点离开一样只给提示。这是客户端唯一发 1241 的入口。
    local round = tonumber(currentRound) or 0
    if round > 0 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "对局中不能解散"})
        return
    end
    -- 未满员/有人没准备时"解散"是置灰的，点击只提示，不发 1241。
    if not this.allReadyState then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "人未满或未全部准备，不能解散"})
        return
    end
    cmd_1241.request()
end

function JunLiMahjongGamePanel.OnClickReturn(go)
    -- send msg to server
    cmd_1214.request()
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnDownVoice(go)
    Event.Brocast(GameEvent.CloseBGM, {})
    Event.Brocast(GameEvent.CloseSFX,{})
    LuaHelper.GetGCloudVoiceManager():StartRecording(string.format("%s/recording1.dat",luaAppConfig.GCloundVoiceLocalPath))

    this.ShowTalking(true)
    if voiceTimer == nil then
        voiceTimer = UpdateBeat:CreateListener(this.VoiceAnim)
    end
    variable.imageVoiceFrame.fillAmount = 0
    UpdateBeat:AddListener(voiceTimer)
end

function JunLiMahjongGamePanel.VoiceAnim()
    local delta = Time.deltaTime or Time.unscaledDeltaTime
    if variable.imageVoiceFrame == nil then
        if voiceTimer ~= nil then
            UpdateBeat:RemoveListener(voiceTimer)
        end
    else
        variable.imageVoiceFrame.fillAmount = variable.imageVoiceFrame.fillAmount + (delta/10.0)
        if variable.imageVoiceFrame.fillAmount >= 1 then
            variable.imageVoiceFrame.fillAmount = 1
            if voiceTimer ~= nil then
                UpdateBeat:RemoveListener(voiceTimer)
            end
        end
    end
end

function JunLiMahjongGamePanel.ShowTalking(show)
    LuaHelper.SetActive(variable.transVoice, show)
end

function JunLiMahjongGamePanel.OnUpVoice(go)
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX,{})
    local ret = LuaHelper.GetGCloudVoiceManager():StopRecording()
    if ret == 0 then
        local recordFilePath = string.format("%s/recording1.dat",luaAppConfig.GCloundVoiceLocalPath)
        LuaHelper.GetGCloudVoiceManager():PlayRecordedFile(recordFilePath)
        LuaHelper.GetGCloudVoiceManager():UploadRecordedFile(recordFilePath, 10000)

        -- tblClientPlayers[1]:Talking(true)
        if nil == tblVoice then
            tblVoice = {}
        end
        tblVoice[recordFilePath] = userData.ID
        local player = this.GetPlayerByUserId(tblVoice[recordFilePath])
        if nil ~= player then
            -- player:Talking(true)
        end
    end
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX,{})
    this.ShowTalking(false)

end

function JunLiMahjongGamePanel.OnClickWord(go)
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongChatPanel",{chatCoolTab = chatCoolTab})
end

function JunLiMahjongGamePanel.RestUI()
    if IsPanelActive("JunLiMahjongGameEndPanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGameEndPanel")
    end
    if IsPanelActive("JunLiMahjongRoundEndPanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
    end
    if IsPanelActive("JunLiMahjongVoteDissolvePanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongVoteDissolvePanel")
    end
    if IsPanelActive("JunLiMahjongRoomRulePanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoomRulePanel")
    end
    if IsPanelActive("JunLiMahjongChatPanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongChatPanel")
    end
    if IsPanelActive("JunLiMahjongSetPanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongSetPanel")
    end
end

function JunLiMahjongGamePanel.ReturnMainPanle()
    gameData.IsOnRoom = false

    this.RestUI()

    --Event.Brocast(GameEvent.CloseUI,"JunLiMahjongDeskPanel")
    --if not IsPanelActive("MainPanel") then
    --    Event.Brocast(GameEvent.ShowUI,"MainPanel", {from = "JunLiMahjong", clubId = gameData.clubId})
    --end
    --Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGamePanel")

    local fun = function()
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongDeskPanel")
        -- 退出后返回【俱乐部牌桌列表】(不是停在大厅)。优先"来源俱乐部"CurClubId(参考吓牌/跑得快)
        local savedClubId = gameData.clubId
        if globalData.CurClubId and globalData.CurClubId ~= 0 then
            savedClubId = globalData.CurClubId
        end
        if not IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.ShowUI,"MainPanel", {from = "JunLiMahjong", clubId = savedClubId})
        end
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGamePanel")
        -- MainPanel 已存在时上面的 ShowViewByArgs 不会触发,需手动跳回俱乐部牌桌列表
        if savedClubId ~= nil and savedClubId ~= 0 then
            Event.Brocast(GameEvent.ShowUI,"ClubViewPanel", {clubId = savedClubId})
        end
    end
    if globalData.ReconnectLogin then   --如果出现重连的时候，等待重连完成再返回大厅，延迟的时间需要大于延迟设置重连完成的时间
        this.DelayDisplay(fun,1)
    else
        fun()
    end
end

function JunLiMahjongGamePanel.CreatedCard()
    this.ShowHuaPaiList()  -- 发牌动画完成，统一显示开局花牌(1260 已提前存好 huaList)
--    if isGetcmd_1263 then
--        if nil ~= buHuaTotalCoroutine then
--            coroutine.stop(buHuaTotalCoroutine)
--        end
--        buHuaTotalCoroutine = nil;
--        buHuaTotalCoroutine = coroutine.start(this.BuHuaTotalLoop);
--    end
    if nil ~= createdCardList then
        if (nil ~= buHuaListTotal) and (nil ~= next(buHuaListTotal)) then--开局补花中就等待开局补花结束后再执行

        else
            for k,v in ipairs(createdCardList) do
                v()
            end
            createdCardList = nil
        end
    end
end

function JunLiMahjongGamePanel.SetZhuang(userId, lianzhuangTimes)
    for i = 1, 4 do
        if userId == tblClientPlayers[i]:GetUserId() then
            -- 庄家：连庄次数直接采用服务器下发(值=连庄+1)，重连不再丢、也不依赖 isZhuang 增量跟踪
            tblClientPlayers[i].lianzhuangTimes = lianzhuangTimes or 1
        else
            tblClientPlayers[i].lianzhuangTimes = 0
            tblClientPlayers[i].isZhuang = false
            tblClientPlayers[i]:SetZhuang()
        end
    end
    local player = this.GetPlayerByUserId(userId)
    player.isZhuang = true
    player:SetZhuang()
end

function JunLiMahjongGamePanel.SplitString(str,reps)
    if (nil ~= str) and (nil ~= reps) then
        local resultStrList = {}
        string.gsub(str,'[^'..reps..']+',function ( w )
            table.insert(resultStrList,w)
        end)
        return resultStrList
    end
end

function JunLiMahjongGamePanel.ShowLaiZi()
    --613  473  0
    LuaHelper.SetActive(variable.imageLaiZi,false)
    coroutine.wait(1.5)
    local id = gameData.laizi[1]
    uiUtils.UpdatePokerSprite(id,variable.imageLaiZi,uiUtils.MahjongCards)
    variable.imageLaiZi.transform.localPosition = Vector3.New(0, 220, 0)
    LuaHelper.SetActive(variable.imageLaiZi,true)

    local mySequence = LuaHelper.DOTweenSequence();
    mySequence:Append(variable.imageLaiZi.transform:DOLocalMove(Vector3.New(613, 473, 0), 0.5));   --huifang

end

function JunLiMahjongGamePanel.StartAnimation(animFace,id,func)
    if animFace == nil or id == nil  then 
        return 
    end
    LuaHelper.SetActive(animFace, true)
    animFace:PlayAnim(animationData.FaceContent[id].abName, 
        animationData.FaceContent[id].fileName, 
        animationData.FaceContent[id].count, 
        -1, 
        animationData.FaceContent[id].frame, 
        function()
            if func ~= nil then 
                func()
            end
        end
    )
end

function JunLiMahjongGamePanel.GetRoomData()
    --local url = string.format("http://%s:7707/mahjong.room.GetGameInfo_createRoomSetting.shtml",luaAppConfig.HallHost)
    local url = string.format("http://%s:7705/mahjong.room.GetGameInfo_createRoomSetting.shtml",luaAppConfig.HallHost)
    local www = WWW(url)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))

        gameData.roomData = msg
        --coroutine.start(this.StartVideo)
        this.SaveOrDestroyCoroutine(coroutine.start(this.StartVideo))
    end
end

function JunLiMahjongGamePanel.StartVideo()
    if videoStartData == nil then 
        return 
    end

    gameData.isVideo = true
    gameData.videoSpeed = 1

    -- 回放前重置实时打牌的残留状态，防止 Callback_1232/1257 走 isReconnect 队列(动画不播放)、
    -- 或补花队列 isBuHua/buHuaList/moPaiList 残留导致回放首步就卡在 BuHuaLoop 干等。
    isReconnect = false
    reconnectCallFunTab = {}
    isBuHua = false
    buHuaListTotal = {}
    buHuaList = {}
    moPaiList = {}
    gameData.huaList = {}

    variable.videoSpeed.text = "x" .. gameData.videoSpeed

    local roomInfo = videoStartData.roomInfo
    if type(roomInfo) == "string" then roomInfo = json.decode(roomInfo) end
    local ruleInfo = roomInfo.ruleInfo
    if type(ruleInfo) == "string" then ruleInfo = json.decode(ruleInfo) end
    UnityEditorLog(string.format("-----ruleInfo---->>:%s",getTableString(ruleInfo)))
    gameData.roomId = roomInfo.roomId
    gameData.SetRuleInfo(ruleInfo)
    this.InitInfo()

    -- 从 GAME_BATTLE 提取定庄(1251)/发牌(1252)/起始时间，替代旧 START_dingzhuang/START_fapai 格式
    local bankerUserId = nil
    local currentBaNo = roomInfo.roundStage or 0
    local fapaiList = {}
    local firstTime = nil
    for _, m in ipairs(videoBattleData or {}) do
        if m.CMD == "1251" then
            bankerUserId = m.currBankerUid
            if m.currentBaNo ~= nil then currentBaNo = m.currentBaNo end
        elseif m.CMD == "1252" then
            table.insert(fapaiList, {userId = m.userId, handCards = m.handCards})
        end
        if firstTime == nil and m.currentTime ~= nil then firstTime = m.currentTime end
    end

    variable.textRound.text = string.format("局数：%s/%s",tostring(currentBaNo),tostring(ruleInfo.baNum))
    variable.textRoomID.text = "房号：" .. roomInfo.roomId
    
    if not IsPanelActive("JunLiMahjongDeskPanel") then 
        Event.Brocast(GameEvent.ShowUI,"JunLiMahjongDeskPanel")
    end
    
    for key,v in ipairs(roomInfo.playerInfo) do
        local player = {SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status , Sex = v.sex ,Score = v.score ,OnlineStatus = v.onlineStatus,longitude = v.longitude,latitude = v.latitude,ip = v.ip,tingpai = v.tingpai,chahua = v.chahua,trusteeship = v.trusteeship,lianzhuangTimes = v.lianzhuangTimes}
        gameData.playerInfoByUserId[tostring(v.userId)] = player 
        gameData.playerInfoBySeatId[tostring(v.sitDownIndex)] = player 
    end
    
    --获取自己的服务端位置 
    for k,v in pairs(gameData.playerInfoByUserId) do
        if k == tostring(userData.ID) then 
            selfSeatS = v.SeatId
            break
        end
    end

    if nil == selfSeatS then
        --自己没有参与时
        for k,v in pairs(gameData.playerInfoByUserId) do
            selfSeatS = v.SeatId
            break
        end
    end
    
    for key,v in ipairs(roomInfo.playerInfo) do
        -- 【回放Bug·开局头像显示听】回放 roomInfo 不带 tingpai(=nil)，而 tblClientPlayers 是跨局复用的对象，
        -- 上一局回放的 1266(听)只把 tingpai 置 true、从不复位；若这里传 nil，SetActive(imageTing,nil) 在 tolua
        -- 里对听徽标是空操作，残留上一局的「听」。故每局回放开始显式复位 tingpai=false，由本局 1266 再按时点亮。
        local tblPlayerData = {SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status , Sex = v.sex ,Score = v.score ,OnlineStatus = v.onlineStatus,longitude = v.longitude,latitude = v.latitude,ip = v.ip,tingpai = v.tingpai or false,chahua = v.chahua,trusteeship = v.trusteeship,lianzhuangTimes = v.lianzhuangTimes}

        local player = tblClientPlayers[this.GetSeatCBySeatS(v.sitDownIndex)]
        player:InitData(tblPlayerData)
        player:SetJoin()
        player:ShowTing(false)  -- 强制复位听徽标(防跨局复用残留)，本局 1266 会在正确时点重新点亮
    end
    
    LuaHelper.SetActive(variable.btnReady,false)
    
    -- 漳浦麻将无鬼牌(laizi)。复用 Callback_1251 做完整定庄初始化(SetZhuang/cardData.Reset/currentZhuang/牌桌旋转)。
    this.Callback_1251({currBankerUid = bankerUserId, currentBaNo = currentBaNo})
    
    
    local msg1253 = {}
    msg1253.fapaiInfo = {}

    for _, fp in ipairs(fapaiList) do
        local seat = this.GetSeatCByUserId(fp.userId)
        local tbl = this.SplitString(fp.handCards, ",")

        for _, v in ipairs(tbl) do
            this.AddACardToHand(seat,tonumber(v))
        end

        local sortFunc = function(a,b)
            if b%100 == a%100 then 
                return b < a
            else
                return b%100 < a%100
            end
        end
        table.sort(cardData.Players[seat].handCard,sortFunc)

        local tabl = {}
        for i,v in ipairs(cardData.Players[seat].handCard) do
            local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
            if tmp == false then 
                table.insert(tabl,v)
            end
        end
        for i,v in ipairs(cardData.Players[seat].handCard) do
            local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
            if tmp == true then 
                table.insert(tabl,v)
            end
        end
        cardData.Players[seat].handCard = tabl

        local item = {}
        item.userId = fp.userId
        item.handCardsNum = #tabl
        table.insert(msg1253.fapaiInfo,item)
    end
    
    this.Callback_1253(msg1253)
    coroutine.wait(3)

    isVideoTime = firstTime or 0

    -- 开局补花(1260)/补牌(1255)已在 GAME_BATTLE 里由 DoingVideo 逐条重放，无需在此单独处理。

    --coroutine.start(this.DoingVideo, videoBattleData)
    this.SaveOrDestroyCoroutine(coroutine.start(this.DoingVideo, videoBattleData))
end

function JunLiMahjongGamePanel.DoingVideo(msg)
    local isSatrt1 = false
    local count = #msg
    -- 首个真实回合(1257)之前的都是开局 setup(定庄/发牌/补花/房卡扣费)，这些在 StartVideo 已即时建好、
    -- 在本函数里是跳过不处理的；绝不能按服务端真实时间空等它们，否则开局「定庄(1251)→发牌(1223/1252)」
    -- 之间会死等约 10s(真机实测 1134→1223 间隔 ~10s)画面完全不动，看着像卡死。以首个回合为计时基准即可跳过。
    local seenFirstTurn = false
    for k,v in ipairs(msg) do
        -- 退出回放(OnClickVideoExit)已置 isVideo=false 并停协程；万一协程未立即中止，这里也立刻收尾，
        -- 防止退出后仍继续派发、或与下一局回放的 DoingVideo 叠加导致乱牌/少牌。
        if not gameData.isVideo then return end
        -- 【回放Bug】原判据 `nil == v.currentTime` 错：GAME_BATTLE 项已是 table(RecordPanel 已 json.decode)，
        -- 若某条消息恰好缺 currentTime，这里会对 table 再 json.decode → cjson 报"string expected, got table"崩。
        -- 应判「是否为字符串(双重编码)」而非「字段是否缺失」，只在确实还是 JSON 串时才 decode。
        if type(v) == "string" then
            v = json.decode(v)
        end
        --------------------------------------------------------------------------------------
        if not seenFirstTurn then
            -- 开局 setup 阶段：不空等(StartVideo 已即时建好牌桌)。遇到首个转盘(1257=轮到谁出牌)起开始按真实时间回放。
            if v.CMD == "1257" then
                seenFirstTurn = true
                isVideoTime = v.currentTime or isVideoTime
            end
        elseif nil ~= v.currentTime then
            -- 真人当时想多久就等多久(不压缩真实用时)；等待期间把该回合倒计时也放出来("xx秒"在倒)，
            -- 否则纯等待时画面静止，用户会误以为卡住(需求:有倒计时在倒就不会觉得一卡一卡)。
            -- 【加速 Bug 修复】原先 coroutine.wait(gap/speed) 是按点击前的速度一次性排好的，回放中途点"加速"
            -- 要等下一条消息才生效(表现为"刚点加速没反应，暂停再继续才加速")。改为按小步循环、每步用【当前】
            -- videoSpeed 折算剩余"对局时间"，这样加速/减速立即生效；倒计时也按当前速度折算的剩余秒显示，保持同步。
            local remainMs = v.currentTime - isVideoTime   -- 剩余“对局时间”(ms)，与速度无关
            isVideoTime = v.currentTime
            local lastShown = -1
            while remainMs > 0 do
                if not gameData.isVideo then return end  -- 等待中途退出回放，立即收尾
                while gameData.isVideoPause do coroutine.wait(0.1) end
                local step = 0.1
                coroutine.wait(step)
                remainMs = remainMs - step * 1000 * gameData.videoSpeed
                local remainSec = math.ceil(remainMs / 1000 / gameData.videoSpeed)
                if remainSec < 0 then remainSec = 0 end
                if remainSec ~= lastShown and remainSec >= 1 then
                    if nil ~= variable.textCountdown then variable.textCountdown.text = remainSec .. "秒" end
                    lastShown = remainSec
                end
            end
            if nil ~= variable.textCountdown then variable.textCountdown.text = "" end
        end
        while gameData.isVideoPause do
            coroutine.wait(0.5)
        end
        if isSatrt1 == false then
        --     LuaHelper.SetActive(tblClientPlayers[1].IsVideo, true)
        --     this.IsShowVideoSpeed()
        --     this.IsShowVideoPause()
            isSatrt1 = true
        end
        ---------------------------------------------------------------------------------------
        UnityEditorLog("第"..k.."/"..count.."条 战绩回放数据："..getTableString(v))

        -- 按服务端 CMD 字符串分发(旧 PHP 的 type 字段已废弃)。回放数据由 BuildReplayJSONFor 直接透传
        -- 广播的原始字段(未经过 cmd listener 的字段改名)，故逐条对齐 listener 的映射再调 Callback。
        if v.CMD == "1232" then
            -- 行为(摸/出/吃/碰/杠)。摸牌(actionType=1)是【私密、按收牌人各发一条】并逐条录进回放:
            -- 摸牌人收真实 cardId,旁观者通常收 999(牌背)。但【对手报听(摊牌)时服务端会把真实牌也发给对手】,
            -- 于是「双方都报听」后,每次摸牌会录到两条都是真实 cardId 的 1232(playerUserId 同、userId 不同)。
            -- 原判据仅 cardId~=999 去重,挡不住「两条都真实」→ 同一张摸牌被 AddACardToHand 两次,摸牌区残留一张、
            -- 手牌多牌/乱牌/少牌(真机实测第3局双方听牌后必现)。改为【只重放发给摸牌人本人那条】(userId==playerUserId):
            -- 每次摸牌唯一命中一条且必是真实牌,双方听牌与否都正确;userId 缺失时退回旧 999 判据兜底。
            local skip = false
            if v.actionType == 1 then
                if v.userId ~= nil and v.playerUserId ~= nil then
                    skip = (v.userId ~= v.playerUserId)
                else
                    skip = (v.cardId == 999)
                end
            end
            if not skip then
                this.Callback_1232(v)
            end
        elseif v.CMD == "1257" then
            -- 转盘(轮到谁出牌)：listener 把 chupaiUserId 改名 userId
            v.userId = v.chupaiUserId
            this.Callback_1257(v)
        elseif v.CMD == "1266" then
            this.Callback_1266(v)
        elseif v.CMD == "1260" then
            -- 开局补花
            this.Callback_1260(v)
        elseif v.CMD == "1254" then
            -- 杠后补牌(私密)：复刻 Callback_1254 逻辑但按 userId 归位(不硬编码座位1)。
            -- 关键：杠后补到花时，服务端先发 1232 actionType==9(补花，进 buHuaList 并启动 BuHuaLoop)，
            -- 再发本 1254(补到非花)。此时 isBuHua==true，补牌必须进 moPaiList 由 BuHuaLoop 消费，
            -- 若直接 AddACardToHand 会致 BuHuaLoop 干等 moPaiList 超时(卡顿)且花牌/补牌时序错乱。
            if v.bupai ~= nil and v.bupai ~= "" then
                local seat = this.GetSeatCByUserId(v.userId)
                if seat ~= nil then
                    local tbl = this.SplitString(v.bupai, ",")
                    if isBuHua == false then
                        -- 无补花进行中：直接摸进补牌人手牌(明牌)
                        for _, s in ipairs(tbl) do
                            local c = tonumber(s)
                            this.AddACardToHand(seat, c)
                            Event.Brocast(JunLiMahjongEvent.GetCard, seat, c)
                        end
                    else
                        -- 补花进行中：补牌进 moPaiList，由 BuHuaLoop 消费(与实时一致)
                        for _, s in ipairs(tbl) do
                            table.insert(moPaiList, { seat = seat, card = tonumber(s) })
                        end
                    end
                end
            end
        end
        -- 1258(出牌选项)：actions 是 JSON 串，且回放无需出牌按钮，跳过。
        -- 1255(补牌通知)：已由 1254 补牌归位处理，跳过。
        -- 1251(定庄)/1252(发牌)/1253(发牌手数)：已在 StartVideo 处理，跳过。
    end
    if isSatrt1 then
        this.IsVideoEnd()
    end
end

function JunLiMahjongGamePanel.IsVideoEnd()
    if videoEndData == nil then 
        return 
    end
    local msg = {}
    msg.code = 0
    msg.roomId = videoEndData.roomId
    msg.huangzhuang = videoEndData.huangzhuang
    msg.playType = videoEndData.playType
    msg.winnerUserIds = videoEndData.winnerUserIds or {}
    msg.mapais = videoEndData.mapais or {}
    msg.zhongma = videoEndData.zhongma or {}
    msg.zhongmaCount = videoEndData.zhongmaCount
    msg.baopaiUserId = videoEndData.baopaiUserId
    msg.loserUserIds = videoEndData.loserUserIds or {}
    msg.isZimo = videoEndData.isZimo
    if videoEndData.huDetail ~= nil then
        msg.huDetail = json.decode(videoEndData.huDetail)
    else
        msg.huDetail = {} -- 荒庄结算无 huDetail，设空表防 Callback_1261 的 pairs(nil) 崩溃
    end
    if videoEndData.zonghua ~= nil then
        msg.zonghua = json.decode(videoEndData.zonghua)
    end
    if videoEndData.positionInfo ~= nil then
        msg.positionInfo = json.decode(videoEndData.positionInfo)
    end
    if videoEndData.showdown ~= nil then
        msg.showdown = json.decode(videoEndData.showdown)
    else
        msg.showdown = {} -- 荒庄结算无 showdown，设空表防 pairs(nil) 崩溃
    end
    msg.isEnding = videoEndData.isEnding
    msg.huWhatCard = videoEndData.huWhatCard
    this.Callback_1261(msg)

end

function JunLiMahjongGamePanel.OnClickVideoDown(go)
    if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[4]) and ((os.time() - chatCoolTab[4]) < 5) and (nil ~= chatCoolTab[1]) and ((os.time() - chatCoolTab[1]) < 5) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
        return
    end
    gameData.videoSpeed = gameData.videoSpeed/2
    if gameData.videoSpeed < 1 then 
        gameData.videoSpeed = 1 
    end
    variable.videoSpeed.text = "x" .. gameData.videoSpeed
end

function JunLiMahjongGamePanel.OnClickVideoUp(go)
    gameData.videoSpeed = gameData.videoSpeed * 2
    if gameData.videoSpeed > 4 then 
        gameData.videoSpeed = 4 
    end
    variable.videoSpeed.text = "x" .. gameData.videoSpeed
end

function JunLiMahjongGamePanel.OnClickVideoPlay(go)
    gameData.isVideoPause = false
    LuaHelper.SetActive(variable.videoPlay,false)
    LuaHelper.SetActive(variable.videoPause,true)
end

function JunLiMahjongGamePanel.OnClickVideoPause(go)
    gameData.isVideoPause = true
    LuaHelper.SetActive(variable.videoPlay,true)
    LuaHelper.SetActive(variable.videoPause,false)
end

function JunLiMahjongGamePanel.OnClickVideoExit(go)
    gameData.videoSpeed = 1
    -- 【回放Bug·关闭要点多次 + 再开回放乱牌/少牌】必须先停掉 DoingVideo 协程！原来只置 isVideo=false，
    -- 但 DoingVideo 持有 msg 局部变量仍在后台逐条派发渲染：点 X 关不干净(要点好几次)，更严重的是再开下
    -- 一局回放时上一个 DoingVideo 还在跑，两条时间线同时往牌桌加/删牌 → 乱牌、少牌、听牌徽标与手牌错位。
    gameData.isVideo = false
    this.SaveOrDestroyCoroutine()  -- 传 nil = 停掉本面板所有协程(含 DoingVideo/倒计时步进)
    cardData.Reset()
    videoStartData = nil
    videoBattleData = nil
    videoEndData = nil
    isVideoTime = nil
    -- 停掉回放期间 DoingVideo 驱动的回合倒计时，避免退出后定时器继续空跑
    if nil ~= countdownTimer then
        countdownTimer:Stop()
        countdownTimer = nil
    end
    this.ReturnMainPanle()
    -- 回放是从【个人战绩详情列表】点进来的：退出后先由 ReturnMainPanle 还原背景(俱乐部/大厅)，
    -- 再在其上重新打开该详情列表，回到进回放前的界面(而不是停在大厅)。
    if nil ~= globalData.RecordReturnCtx then
        Event.Brocast(GameEvent.ShowUI, "RecordPanel", globalData.RecordReturnCtx)
    end
end

function JunLiMahjongGamePanel.OnClickChiBG(go)
    LuaHelper.SetActive(variable.imageChiBG,false)
end

function JunLiMahjongGamePanel.OnClickGangBG(go)
    LuaHelper.SetActive(variable.imageGangBG,false)
end

function JunLiMahjongGamePanel.OnClickInfo(go)
    LuaHelper.SetActive(variable.imageInfo,true)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.OnClickImageInfo(go)
    LuaHelper.SetActive(variable.imageInfo,false)
end

function JunLiMahjongGamePanel.OnClickTrusteeship(go)
    cmd_1205.request()
end

function JunLiMahjongGamePanel.OnClickInvite(go)
    local roomInfo = ""
    if (nil ~= gameData) and (nil ~= gameData.ruleInfo) then
        UnityEditorLog("gameData.ruleInfo:"..getTableString(gameData.ruleInfo))
        local mapai = tostring(gameData.ruleInfo.mapai)
        local baNum = tostring(gameData.ruleInfo.baNum)
        --local roomFee = tostring(gameData.ruleInfo.roomFee)
        local playerNum = tostring(gameData.ruleInfo.playerNum)
        local difen = tostring(gameData.ruleInfo.difen)
        local zhangfen = tostring(gameData.ruleInfo.zhangfen)
        local payType = "房主支付"
        local tanpai = "否"
        if (nil ~= gameData.ruleInfo.tanpai) and (gameData.ruleInfo.tanpai) then
            tanpai = "是"
        end
        local sxe = "否"
        if (nil ~= gameData.ruleInfo.sxe) and (gameData.ruleInfo.sxe) then
            sxe = "是"
        end
        local chahua = tostring(gameData.ruleInfo.chahua)
        local playType = ""
        if nil ~= gameData.ruleInfo.playType then
            if "sansan" == gameData.ruleInfo.playType then
                playType = "三三制"
            elseif "siba" == gameData.ruleInfo.playType then
                playType = "四八制"
            elseif "baba" == gameData.ruleInfo.playType then
                playType = "八八制"
            end
        end
        roomInfo = string.format("抓花:%s,局数:%s,人数:%s,计分:%s涨%s,付费:%s,探牌:%s,防作弊:%s,插花:%s,分制:%s",
                mapai,
                baNum,
                playerNum,
                difen,
                zhangfen,
                payType,
                tanpai,
                sxe,
                chahua,
                playType
        )
    end
    local sxe = nil
    if (nil ~= gameData.ruleInfo) and (nil ~= gameData.ruleInfo.sxe) then
        sxe = gameData.ruleInfo.sxe
    end
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongInvitePanel",{clubId = gameData.roomClubId, roomId = gameData.roomId, token = gameData.token,roomInfo = roomInfo,sxe = sxe})
    Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongGamePanel.LimitsHandCards(tab, state)
    --tab 限制的手牌，为空为全部手牌，state为空为false：只能出tab里面的牌，为true：tab里面的牌不能出
    --UnityEditorLog("JunLiMahjongGamePanel.LimitsHandCards(tab, state) tab:"..getTableString(tab).." state:"..tostring(state))
    local isShow = (nil == state) and false or (state)
    if nil == tab then
        tab = {}
    end
    for i = 0, 17 do
        local isSpecial = false
        for k1, v1 in ipairs(tab) do
            if (nil ~= cardData.Players[1].handCard[i]) and (v1 == cardData.Players[1].handCard[i]) then
                if (#cardData.Players[1].handCard == i) then
                    LuaHelper.SetActive(variable.Limits[0], (isShow))
                --else
                --    isSpecial = true
                end
                isSpecial = true
                break
            end
        end
        if (i ~= 17) then
            if isSpecial then
                LuaHelper.SetActive(variable.Limits[i], (isShow))
            else
                LuaHelper.SetActive(variable.Limits[i], (not isShow))
            end
        end
    end
end

function JunLiMahjongGamePanel.GetConfigData(value, config)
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

function JunLiMahjongGamePanel.HintsHandCards(tab, state)
    local isShow = (nil == state) and false or (state)
    if nil == tab then
        tab = {}
    end
    for i = 0, 17 do
        local isSpecial = false
        for k1, v1 in ipairs(tab) do
            if (nil ~= cardData.Players[1].handCard[i]) and (v1 == cardData.Players[1].handCard[i]) then
                if (#cardData.Players[1].handCard == i) then
                    LuaHelper.SetActive(variable.Hints[0], (isShow))
                    --else
                    --    isSpecial = true
                end
                isSpecial = true
                break
            end
        end
        if (i ~= 17) and (#cardData.Players[1].handCard ~= i) then
            if isSpecial then
                if (nil ~= variable.Hints) and (nil ~= variable.Hints[i]) then
                    LuaHelper.SetActive(variable.Hints[i], (isShow))
                end
            else
                if (nil ~= variable.Hints) and (nil ~= variable.Hints[i]) then
                    LuaHelper.SetActive(variable.Hints[i], (not isShow))
                end
            end
        end
    end
end

function JunLiMahjongGamePanel.Callback_1017(msg)
    UnityEditorLog(string.format("----s2c---->  1017msg:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
end

---@param msg table 广播数据
function JunLiMahjongGamePanel.Callback_1037(msg)
    UnityEditorLog(string.format("----s2c---->  1037msg:%s",getTableString(msg)))
    local player = this.GetPlayerByUserId(msg.userId)
    if nil == player then
        return -- 玩家已退房(SetNoBody 置 nil)，迟到的聊天/表情广播丢弃，避免 nil 崩溃
    end
    if nil == chatCoolTab then
        chatCoolTab = {}
    end
    chatCoolTab[msg.msgType] = os.time() --记录对应的时间戳
    player.ChatType = msg.msgType
    if player.ChatType == 1 then
        --固定聊天内容
        -- UnityEditorLog("1")
        local t = tonumber(msg.content)%10
        -- UnityEditorLog(tostring(t))
        player.textChatWords.text = junLiMahjongData.WordContent[t]

        local sfx = tonumber(msg.content)
        local languageVal = localDataUtils.GetJunLiMahjongLanguage()
        if languageVal == 1 then
            sfx = sfx + 2000
        end
        Event.Brocast(GameEvent.PlaySFX, sfx)
    elseif player.ChatType == 2 then
        --自定义聊天内容
        player.textChatWords.text = tostring(msg.content)
    elseif player.ChatType == 3 then
        --表情
        -- UnityEditorLog(junLiMahjongData.FaceContent[tonumber(msg.content)].abName)
        -- UnityEditorLog(getTableString(junLiMahjongData.FaceContent[tonumber(msg.content)]))
        LuaHelper.SetActive(player.animFace, true)
        player.animFace:PlayAnim(junLiMahjongData.FaceContent[tonumber(msg.content)].abName, 
            junLiMahjongData.FaceContent[tonumber(msg.content)].fileName, 
            junLiMahjongData.FaceContent[tonumber(msg.content)].count, 
            2, 
            junLiMahjongData.FaceContent[tonumber(msg.content)].frame, 
            function()
                LuaHelper.SetActive(player.animFace, false)
            end
        )
    elseif player.ChatType == 4 then
        --语音
        local recordFilePath = string.format("%s/%s1.dat",luaAppConfig.GCloundVoiceLocalPath,msg.content)
        if nil == tblVoice then
            tblVoice = {}
        end
        tblVoice[recordFilePath] = msg.userId
        LuaHelper.GetGCloudVoiceManager():DownloadRecordedFile(msg.content,recordFilePath,10000)
        --UnityEditorLog("player.ChatType == 4 End")
        Event.Brocast(GameEvent.CloseBGM, {})
        Event.Brocast(GameEvent.CloseSFX,{})
    elseif msg.msgType == 7 then
        --7互动表情
        --luaEditor-> ----s2c---->  1037msg:
        --{
        --    content = '1,450'
        --    userId = 450
        --    msgType = 7
        --}

        local strArr = string.split(msg.content, ',')
        if 2 == #strArr then
            local index = tonumber(strArr[1])
            local toUserId = tonumber(strArr[2])
            if (nil ~= index) and (nil ~= toUserId) then
                local toPlayer = this.GetPlayerByUserId(toUserId)
                local fromPos = player:GetLocalPostion()
                local toPos = toPlayer:GetLocalPostion()
                local pre = objPool.FacePool[index]:Spawn(true)
                pre.localPosition = fromPos
                local fun = function()
                    objPool.FacePool[index]:Despawn(pre.gameObject)
                    LuaHelper.SetActive(toPlayer.animFace, true)
                    toPlayer.animFace:PlayAnim(junLiMahjongData.InteractiveEmoticons[index].abName,
                            junLiMahjongData.InteractiveEmoticons[index].fileName,
                            junLiMahjongData.InteractiveEmoticons[index].count,
                            2,
                            junLiMahjongData.InteractiveEmoticons[index].frame,
                            function()
                                LuaHelper.SetActive(toPlayer.animFace, false)
                            end
                    )
                    Event.Brocast(GameEvent.PlaySFX,17030 + index)
                end
                local mySequence = LuaHelper.DOTweenSequence();
                mySequence:Append(pre:DOLocalMove(toPos, 0.5));
                mySequence:AppendCallback(fun)
            end
        end
    end
    player:ShowChatWord()
end


function JunLiMahjongGamePanel.Callback_1203(msg)
    UnityEditorLog(string.format("-----s2c----1203msg---->>:%s",getTableString(msg)))
    local player = this.GetPlayerByUserId(msg.userId)
    player.onlineStatus = msg.onlineStatus
    if msg.onlineStatus == 0 then 
        --onLine
        player:ReConnect()
    elseif msg.onlineStatus == 1 then 
        --outLine
        player:LostConnect()
    end
end

function JunLiMahjongGamePanel.Callback_1204(msg)
    UnityEditorLog(string.format("-----s2c----1204msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    for k,v in pairs(msg.scoreInfo) do
        local player = this.GetPlayerByUserId(v.userId)
        player.score = v.score
        player:UpDateScore()
    end
end

function JunLiMahjongGamePanel.Callback_1205(msg)
    UnityEditorLog(string.format("-----s2c----1205msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end

    this.LimitsHandCards({},true)
    LuaHelper.SetActive(variable.btnTrusteeship,false)
    isTrusteeship = false
end

function JunLiMahjongGamePanel.Callback_1206(msg)
    UnityEditorLog(string.format("-----s2c----1206msg---->>:%s",getTableString(msg)))
    if nil ~= msg.userId then
        local seat = this.GetSeatCByUserId(msg.userId)
        if (1 == seat) and (not isTing) and isTrusteeship then
            this.LimitsHandCards({},true)
            LuaHelper.SetActive(variable.btnTrusteeship,false)
            isTrusteeship = false
        else

        end
        tblClientPlayers[seat]:ShowTrusteeship(false)
    end
end

function JunLiMahjongGamePanel.Callback_1207(msg)
    UnityEditorLog(string.format("-----s2c----1207msg---->>:%s",getTableString(msg)))
    local fun = function()
        if nil ~= msg.userId then
            local seat = this.GetSeatCByUserId(msg.userId)
            if (1 == seat) and (not isTing) then
                this.LimitsHandCards({})
                LuaHelper.SetActive(variable.btnTrusteeship,true)
                isTrusteeship = true
            else

            end
            tblClientPlayers[seat]:ShowTrusteeship(true)
        end
    end

    if isReconnect then
        table.insert(reconnectCallFunTab, fun)
    else
        fun()
    end
end

function JunLiMahjongGamePanel.Callback_1213(msg)
    UnityEditorLog(string.format("-----s2c----1213msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    local tblPlayerData = { SeatId = msg.sitDownIndex, NickName = msg.nickName, UserId = msg.userId, Icon = msg.icon, Status = msg.status , Sex = msg.sex ,Score = msg.score ,OnlineStatus = msg.onlineStatus,longitude = msg.longitude,latitude = msg.latitude,ip = msg.ip,tingpai = msg.tingpai,chahua = msg.chahua,trusteeship = msg.trusteeship,lianzhuangTimes = msg.lianzhuangTimes }
    gameData.playerInfoByUserId[tostring(msg.userId)] = tblPlayerData
    gameData.playerInfoBySeatId[tostring(msg.sitDownIndex)] = tblPlayerData
    local seatC = this.GetSeatCBySeatS(msg.sitDownIndex)
    local player = tblClientPlayers[seatC]
    player:InitData(tblPlayerData)
    player:SetJoin()
    this.UpdateDissolveReturnBtn()

    ---------------------------------------------------------------------------------------------------
    -- 【移除 GPS 弹窗】玩家进桌时的反作弊定位弹窗一并去掉。
    --if (nil ~= gameData.ruleInfo.sxe) and (gameData.ruleInfo.sxe) then
    --    for i = 1, 4 do
    --        if (not tblClientPlayers[i]:IsVacancy()) and (i ~= seatC) and ((this.LocationIsClose(tblClientPlayers[i], tblClientPlayers[seatC])) or (tblClientPlayers[i].ip == tblClientPlayers[seatC].ip)) then
    --            Event.Brocast(GameEvent.ShowUI, "JunLiMahjongGPSPanel", tblClientPlayers)
    --        end
    --    end
    --end
end

function JunLiMahjongGamePanel.CalculationDistance(start, tail)
    local d1 = 0.01745329251994329;
    local d2 = start.longitude;
    local d3 = start.latitude;
    local d4 = tail.longitude;
    local d5 = tail.latitude;
    d2 = d2*d1;
    d3 = d3*d1;
    d4 = d4*d1;
    d5 = d5*d1;
    local d6 = math.sin(d2);
    local d7 = math.sin(d3);
    local d8 = math.cos(d2);
    local d9 = math.cos(d3);
    local d10 = math.sin(d4);
    local d11 = math.sin(d5);
    local d12 = math.cos(d4);
    local d13 = math.cos(d5);
    local arrayOfDouble1 = {};
    local arrayOfDouble2 = {};
    arrayOfDouble1[0]=(d9 * d8);
    arrayOfDouble1[1]=(d9 * d6);
    arrayOfDouble1[2]=(d7);

    arrayOfDouble2[0]=(d13 * d12);
    arrayOfDouble2[1]=(d13 * d10);
    arrayOfDouble2[2]=(d11);
    local d14 = math.sqrt((arrayOfDouble1[0] - arrayOfDouble2[0]) * (arrayOfDouble1[0] - arrayOfDouble2[0]) +
            (arrayOfDouble1[1] - arrayOfDouble2[1]) * (arrayOfDouble1[1] - arrayOfDouble2[1]) +
            (arrayOfDouble1[2] - arrayOfDouble2[2]) * (arrayOfDouble1[2] - arrayOfDouble2[2]));
    return(math.asin(d14 / 2.0) * 12742001.579854401);
end

function JunLiMahjongGamePanel.LocationIsClose(playerA,playerB)
    local isClose = false
    if (nil ~= playerA.longitude) and (nil ~= playerA.latitude) and (nil ~= playerB.longitude) and (nil ~= playerB.latitude) then
        local tblA = {}
        local tblB = {}
        tblA.longitude = tonumber(playerA.longitude)
        tblA.latitude = tonumber(playerA.latitude)
        tblB.longitude = tonumber(playerB.longitude)
        tblB.latitude = tonumber(playerB.latitude)
        -- 【修复】tonumber 遇空串/非数字串返回 nil(服务端 longitude/latitude 可能为空字符串),
        -- 传进 CalculationDistance 会报 "attempt to perform arithmetic on local 'd2' (a nil value)"。
        -- 这里四值都转成功才计算距离,否则视为"不近"(isClose=false)。
        if (nil ~= tblA.longitude) and (nil ~= tblA.latitude) and (nil ~= tblB.longitude) and (nil ~= tblB.latitude) then
            local distance = this.CalculationDistance(tblA,tblB)
            local num,_a = math.modf(distance*10/10)
            if num < 100 then
                -- A92A2AFF
                isClose = true
            else
                -- 259000FF   千
            end
        end
    end
    return isClose
end

function JunLiMahjongGamePanel.Callback_1214(msg)
    UnityEditorLog(string.format("-----s2c----1214msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    this.ReturnMainPanle()
end

-- 进桌后超时未准备被请出房间(1219):弹单按钮确认框,点"确定"返回俱乐部牌桌列表。
function JunLiMahjongGamePanel.Callback_1219(msg)
    UnityEditorLog(string.format("-----s2c----1219msg---->>:%s",getTableString(msg)))
    local content = msg and msg.msg
    if content == nil or content == "" then
        content = "由于长时间未准备，您已被请出房间"
    end
    content = content .. "，点击确定回到牌桌列表"
    -- 只传 funcCommit(不传 funcCancel)→ DialogPanel 自动隐藏取消键,仅显示"确定"。
    Event.Brocast(GameEvent.ShowUI, "DialogPanel", {
        content = content,
        funcCommit = function()
            this.ReturnMainPanle()
        end,
    })
end

function JunLiMahjongGamePanel.Callback_1215(msg)
    UnityEditorLog(string.format("-----s2c----1215msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "有玩家退出房间！！！"})
    local player = this.GetPlayerByUserId(msg.userId)
    player:SetNoBody()
    this.UpdateDissolveReturnBtn()
end

function JunLiMahjongGamePanel.Callback_1216(msg)
    UnityEditorLog(string.format("-----s2c----1216msg---->>:%s",getTableString(msg)))

end

function JunLiMahjongGamePanel.Callback_1217(msg)
    UnityEditorLog(string.format("-----s2c----1216msg---->>:%s",getTableString(msg)))
    if (nil ~= msg.userId) and (nil ~= msg.chahua) then
        local seat = this.GetSeatCByUserId(msg.userId)
        if 1 == seat then
            if nil ~= chaHuaTimer then
                chaHuaTimer:Stop()
            end
            chaHuaTimer = nil
            if IsPanelActive("CommonDisposePanel") then
                Event.Brocast(GameEvent.CloseUI, "CommonDisposePanel");
            end
        end

        tblClientPlayers[seat]:ShowChaHua(msg.chahua)
    end
end

function JunLiMahjongGamePanel.Callback_1218(msg)
    UnityEditorLog(string.format("-----s2c----1218msg---->>:%s",getTableString(msg)))
    --默认15秒后，不插花
    local time = gameData.chahuaTimeout/1000
    if (nil == time) or (0 == time) then
        logWarn("注意了~ gameData.chahuaTimeout："..tostring(gameData.chahuaTimeout))
        time = 5
    end
    local fun = function()
        if IsPanelActive("CommonDisposePanel") then
            Event.Brocast(GameEvent.CloseUI, "CommonDisposePanel");
        end
    end
    if nil ~= chaHuaTimer then
        chaHuaTimer:Stop()
    end
    chaHuaTimer = nil
    chaHuaTimer = Timer.New(fun, time, 1, false)
    chaHuaTimer:Start()
    --------------------------------------------------------------------------------------
    local tab = {}
    if (nil~= gameData) and (nil~= gameData.ruleInfo) and (nil~=gameData.ruleInfo.zhangfen) then
        tab.content = "是否选择插花+"..tostring(gameData.ruleInfo.zhangfen).."？";
    else
        tab.content = "是否选择插花？";
    end

    --tab.isCloseCall = true
    tab.countdown = tonumber(tostring(time))
    tab.btnData = {
        [1] = { fun = function()
            cmd_1216.request(2)
        end, mess = "确定" },
        [2] = { fun = function()
            cmd_1216.request(0) -- 不插花也要回0:服务端据此知道已响应,全员响应后立即发牌(不必死等10s超时)
        end, mess = "取消" }
    };
    Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);
    ---------------------------------------------------------------------------------------
end

function JunLiMahjongGamePanel.Callback_1221(msg)
    UnityEditorLog(string.format("-----s2c----1221msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    if IsPanelActive("JunLiMahjongRoundEndPanel") then 
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
    end
    LuaHelper.SetActive(variable.btnReady, false)

    -----------------------------------------------------------------------------------------
    this.LimitsHandCards({},true)
    LuaHelper.SetActive(variable.btnTrusteeship,false)
    isTrusteeship = false
    for k, v in ipairs(tblClientPlayers) do
        v:ShowTrusteeship(false)
    end
end

function JunLiMahjongGamePanel.Callback_1222(msg)
    UnityEditorLog(string.format("-----s2c----1222msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    for k,v in pairs(msg.readyInfo) do
        local player = this.GetPlayerByUserId(v.userId)
        if v.status == 1 then 
            player.readyStatus = true
        else
            player.readyStatus = false
        end
        if v.onlineStatus == 0 then 
            player:ReConnect()
        else
            player:LostConnect()
        end
        player:UpDateReadyInfo()
        --player:ShowChaHua(1)
        player:ShowTing(false)
    end
    this.UpdateDissolveReturnBtn()
end

function JunLiMahjongGamePanel.Callback_1223(msg)
    UnityEditorLog(string.format("-----s2c----1223msg---->>:%s",getTableString(msg)))
    if IsPanelActive("JunLiMahjongRoundEndPanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
    end

    LuaHelper.SetActive(variable.btnInvite,false)
    buHuaListTotal = {};--有花牌的玩家等待补牌的（开局补花的情况处理）
    buHuaList = {};   --需要移除的花牌
    moPaiList = {};   --移除花后补的牌
    isBuHua = false;  --当前是否补花状态
    ----------------------------------------------------------------
    gameData.huaList = {}
    this.ShowHuaPaiList()
    --UnityEditorLog("isTing :"..tostring(isTing).."gameData.isTing:"..tostring(gameData.isTing))
    --------------------------------------------------------------------------------------------
    if isTing or gameData.isTing then
        Event.Brocast(JunLiMahjongEvent.ShowAllCards);
    end
    gameData.isTing = false
    isTing = false
    tingFun = nil
    ------------------------------------------------------------------------------------------
    this.LimitsHandCards({},true)
    -- 【水滴指示遗留下一局】清掉上局残留的出牌推荐指示(水滴)：自摸胡牌没出牌、或报了听没走到出牌清
    -- 指示的路径时，Hints 会带进下一局。这里与 LimitsHandCards 一起在每局开头统一清空。
    this.HintsHandCards({},true)
    this.ShowTingHuCards()

    for k, v in ipairs(tblClientPlayers) do
        v:HideHuType()
        -- 报听标记只在当前局有效，开局清掉，否则上一局的「听」标志遗留到下一局
        v:ShowTing(false)
    end
    if isTrusteeship then
        this.LimitsHandCards({},true)
        LuaHelper.SetActive(variable.btnTrusteeship,false)
        isTrusteeship = false
    end

    local time = 20
    if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (nil ~= gameData.ruleInfo.trusteeshipTimeout) then
        time = gameData.ruleInfo.trusteeshipTimeout/1000
    end
    if not gameData.isVideo then this.Countdown(time) end  -- 回放里托管超时倒计时是假的，由 DoingVideo 统一驱动回合倒计时
    ----------------------------------------------------------------------------------------
    Event.Brocast(GameEvent.PlaySFX,24501)
end

function JunLiMahjongGamePanel.Callback_1224(msg)
    UnityEditorLog(string.format("-----s2c----1224msg---->>:%s",getTableString(msg)))
    if 0 == msg.code then
        local fun = function()
            local tab = {}--牌
            local anGangTab = {}--暗杠
            for k,v in pairs(msg.RESULT) do
                local seat = this.GetSeatCByUserId(v.userId)
                local tbl = v.handCardIds--this.SplitString(v.handCardIds, ",")

                cardData.Players[seat].handCard = {}
                for _, v in ipairs(tbl) do
                    this.AddACardToHand(seat,tonumber(v))
                end

                local sortFunc = function(a,b)
                    if b%100 == a%100 then
                        return b < a
                    else
                        return b%100 < a%100
                    end
                end
                table.sort(cardData.Players[seat].handCard,sortFunc)

                local tabl = {}
                for i,v in ipairs(cardData.Players[seat].handCard) do
                    local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
                    if tmp == false then
                        table.insert(tabl,v)
                    end
                end
                for i,v in ipairs(cardData.Players[seat].handCard) do
                    local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
                    if tmp == true then
                        table.insert(tabl,v)
                    end
                end
                cardData.Players[seat].handCard = tabl

                tab[seat] = tabl
                ---------------------------------------------------------------------------------------
                if nil ~= v.penggangCards then
                    local anGangTab1 = {}
                    for k1,v1 in ipairs(v.penggangCards) do
                        if 53 == v1.gType then
                            local card = {}
                            if (nil ~= v1.cardsList) and (nil ~= next(v1.cardsList)) then
                                --table.insert(card, tonumber(v1))
                                for k2,v2 in ipairs(v1.cardsList) do
                                    if nil ~= v2.id then
                                        table.insert(card, tonumber(v2.id))
                                    end
                                end
                            end
                            table.insert(anGangTab1,card)
                        end
                    end
                    anGangTab[seat] = anGangTab1
                end
            end
            gameData.isTing = true
            Event.Brocast(JunLiMahjongEvent.ShowAllCards, tab)
            ---------------------------------------------------------------------------------------------------------
            Event.Brocast(JunLiMahjongEvent.ShowAnGang, anGangTab)
        end
        --local timer = Timer.New(fun, 1 / gameData.videoSpeed, 1, false) --注意时间，服务器大概在0.3秒后就发出牌协议
        --timer:Start()
        this.DelayDisplay(fun,0.5 / gameData.videoSpeed)
        ----------------------------------------------------------------------------------
        isReconnect = true;
        local fun1 = function()
            isReconnect = false
            for k,v in ipairs(reconnectCallFunTab) do
                v()
            end
            reconnectCallFunTab = {}
        end
        this.DelayDisplay(fun1,0.8 / gameData.videoSpeed)
        -------------------------------------------------------------------------------------
        --this.Callback_1253(msg1253)
    end
end

function JunLiMahjongGamePanel.Callback_1231(msg)
    UnityEditorLog(string.format("-----s2c----1231msg---->>:%s",getTableString(msg)))
    if 1 == msg.code then 
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content ="手牌纠错中"});
        cmd_1294.request()
    end
    if msg.code ~= 0 then
        -- 拖牌/点牌发出 1231 时已经把 isWaitPlay 关掉，用来挡住同帧双发。
        -- 报听后打出非刚摸到的牌会被拒绝，且这个拒绝不是手牌不同步，不会拉 1294。
        -- 不把出牌权还回去的话，玩家要干等托管倒计时。code 1 交给快照重建，这里不抢先打开。
        if 1 ~= msg.code then
            isWaitPlay = true
        end
        return
    end
    this.HideAllBtns()
end

function JunLiMahjongGamePanel.HideAllOpt()
    coroutine.wait(1/gameData.videoSpeed)
    for i=1,4 do
        LuaHelper.SetActive(variable.ShowOpt[i],false)
    end
end

function JunLiMahjongGamePanel.Callback_1232(msg)
    UnityEditorLog(string.format("-----s2c----1232msg---->>:%s",getTableString(msg)))
    local fun = function()
        -- cardNo
        -- fromUserId
        -- actionType
        -- playerUserId
        -- tobeCardIds
        isWaitPlay = false
        isFromMoPai = false
        -- 任何行为广播(1232)都意味着回合已推进，隐藏胡/碰/杠/吃/过等动作按钮，
        -- 避免残留按钮的旧 actionId 在服务端已作废后被点击触发「本局已结束/无效行为」。
        this.HideAllBtns()
        -- coroutine.start(this.HideAllOpt)

        if msg.actionType == 2 or msg.actionType == 3 or msg.actionType == 4 or msg.actionType == 51 or msg.actionType == 52 or msg.actionType == 53 then
            for i = 1, 4 do
                LuaHelper.SetActive(variable.ShowOpt[i], false)
            end
        end

        local card = {}
        if msg.tobeCardIds ~= nil and msg.tobeCardIds ~= "" then
            local tbl = this.SplitString(msg.tobeCardIds,",")
            for _, v in ipairs(tbl) do
                table.insert(card, tonumber(v))
            end
        end
        local seat = this.GetSeatCByUserId(msg.playerUserId)

        if msg.actionType == 1 then
            --mo pai

            --local starttime = os.clock();                           --> os.clock()用法
            --print(string.format("摸牌start time : %.4f", starttime));

            --if (#buHuaList > 0) then
            if (#buHuaList > #moPaiList) then
                table.insert(moPaiList, { seat = seat, card = card[1] });
                return
            end
            if seat == 1 then
                isWaitPlay = true
                isFromMoPai = true
                lastMoCard = card[1]
                Event.Brocast(JunLiMahjongEvent.GetCard,seat,card[1])
                this.AddACardToHand(seat,card[1])
                -- 报听(探牌)后只能打刚摸的这张：服务端只认 lastDrawnKind，其余全锁，否则整手锁死卡住
                if isTing then
                    this.LimitsHandCards({card[1]}, false)
                end

                ---------------------------------------------------------------------------------
                --local chuCards = {}
                --local cards = {}
                --for k, v in ipairs(cardData.Players[seat].handCard) do
                --    cards = {}
                --    for k1, v1 in ipairs(cardData.Players[seat].handCard) do
                --        if k ~= k1 then
                --            table.insert(cards,v1)
                --        end
                --    end
                --    if mahjongTool.CheckTing(cards) then
                --        table.insert(chuCards,v)
                --    end
                --end
                --UnityEditorLog("chuCards:"..getTableString(chuCards))
                --if (nil ~= chuCards) and (nil ~= next(chuCards)) then
                --    tingFun = function()
                --        cmd_1231.request(actionByType[2].ActionId, tostring(chuCards[1]))
                --    end
                --    local fun = function()
                --        LuaHelper.SetActive(variable.btnTing, true)
                --    end
                --
                --    local timer = Timer.New(fun, 0.5, 1, false)
                --    timer:Start()
                --end
                --
                --------------------------------------------------------------------------------------
            else
                if (gameData.isVideo == true) or (gameData.isTing) then
                    Event.Brocast(JunLiMahjongEvent.GetCard,seat,card[1])
                    this.AddACardToHand(seat,card[1])
                else
                    Event.Brocast(JunLiMahjongEvent.GetCard,seat)
                end
            end

        elseif msg.actionType == 2 then
            --chu pai
            if seat == 1 then
                selectCard = nil
                this.RemoveACardFromHand(seat,card[1])

                --------------------------------------------------------------------------------------
                if isTing and (nil ~= tingFun) then
                    tingFun = nil
                    --this.LimitsHandCards({},true)
                    LuaHelper.SetActive(variable.btnCancelTing, false)
                    cmd_1265.request()

                    if (nil == tingTabIndex) then
                        --自动代打了，没有选胡牌的情况
                        tingTabIndex = card[1]
                        this.ShowTingHuCards(tingTabIndex)
                    end
                else
                    if (not gameData.isTing) then --非已经探拍的情况
                        tingTab = {};
                        tingTabIndex = nil;
                        this.ShowTingHuCards(tingTabIndex)
                    end
                end
                if (not isTing) and (not isTrusteeship) then
                    --有禁止出的牌时取消
                    this.LimitsHandCards({},true)
                end
                this.HintsHandCards({},true)
                --------------------------------------------------------------------------------------
            else
                if gameData.isVideo == true  or (gameData.isTing) then
                    this.RemoveACardFromHand(seat,card[1])
                end
            end

            if (nil ~= variable.ShowOpt) and (nil ~= variable.ShowOpt[seat]) then
                local id = mjUtils.ConversionValue(card[1])
                uiUtils.UpdatePokerSprite(id, variable.ShowOpt[seat], uiUtils.MahjongCards)
                LuaHelper.SetActive(variable.ShowOpt[seat], true)
            end
            -----------------------------------------------------------------------------
            local fun = function()
                LuaHelper.SetActive(variable.ShowOpt[seat],false)
            end
            --local timer = Timer.New(fun, 0.5, 1, false)
            --timer:Start()
            this.DelayDisplay(fun,0.5)
            -----------------------------------------------------------------------------

            Event.Brocast(JunLiMahjongEvent.Discard,seat,card[1])
            tblClientPlayers[seat]:PlaySound(card[1])

            -- 【摸牌区残留修复】摊牌(探牌)态下，摸到的牌是分离显示的；若摸到关键牌不自动打、改打别的牌，或
            -- "摸/打"跨越了报听瞬间导致加删分支不一致，那张分离的摸牌会卡在手牌右侧不消失(自己看是一张明牌，
            -- 对手看是一张背面补牌)。摊牌后 cardData(由 1224 从服务端权威重建、之后每摸打都维护)对所有座位都
            -- 权威，故每次出牌后用 cardData 复用 ShowAllCards 把全部手牌重排归位，彻底清掉这张残留分离牌。
            if gameData.isTing then
                local tab = {}
                for i = 1, 4 do
                    if (nil ~= cardData.Players[i]) and (nil ~= cardData.Players[i].handCard) and (#cardData.Players[i].handCard > 0) then
                        tab[i] = cardData.Players[i].handCard
                    end
                end
                -- 【bug3兜底·自己手牌一瞬错位】报听后轮到自己、刚摸的牌还没打出(isWaitPlay)时,那张摸牌是
                -- 分离显示在摸牌区的。此刻若【别家】出牌(seat~=1)触发整表重排,会把这张分离摸牌瞬间并进自己
                -- 手牌行,造成"三四五万→三三五万"类一瞬错位(随后自己自动打出即恢复)。报听后自己手牌已锁死,
                -- 别家出牌根本不改变自己的手牌,故此时【不重排自己(座位1)】,只重排别家,保持自己手牌稳定;
                -- 自己真正出牌时(seat==1)仍照常重排归位,清理摸牌区残留。
                if seat ~= 1 and isWaitPlay and (nil ~= lastMoCard) then
                    tab[1] = nil
                end
                Event.Brocast(JunLiMahjongEvent.ShowAllCards, tab)
            end

        elseif msg.actionType == 3 then
            --chi pai
            local fromSeat = this.GetSeatCByUserId(msg.fromUserId)
            if seat == 1 then
                selectCard = nil
                isWaitPlay = true
                for k,v in pairs(card) do
                    this.RemoveACardFromHand(seat,v)
                end
                UnityEditorLog(string.format("-----handCard---->>:%s",getTableString(cardData.Players[seat].handCard)))
            else
                if gameData.isVideo == true or (gameData.isTing) then
                    for k,v in pairs(card) do
                        this.RemoveACardFromHand(seat,v)
                    end
                end
            end
            local sortFun = function(a, b)
                if b == a then
                    return b < a
                else
                    return b % 100 > a % 100
                end
            end
            table.sort(card, sortFun)
            Event.Brocast(JunLiMahjongEvent.ChiCard, seat, fromSeat, card, msg.cardId)
            tblClientPlayers[seat]:PlaySound(5)

        elseif msg.actionType == 4 then
            --luaEditor-> -----s2c----1232msg---->>:
            --        {
            --            playerUserId = 444
            --            tobeCardIds = '223,123'
            --            cardNo = 23
            --            fromUserId = 450
            --            cardId = 323
            --            tobeCards = '23,23'
            --            actionType = 4
            --            [autoRun] = false
            --            actionId = 103
            --        }
            --peng pai  -- 1-->xia  2-->dui   3-->shang
            local fromSeat = this.GetSeatCByUserId(msg.fromUserId)
            if seat == 1 then
                selectCard = nil
                isWaitPlay = true
                for k,v in pairs(card) do
                    this.RemoveACardFromHand(seat,v)
                end
                UnityEditorLog(string.format("-----handCard---->>:%s",getTableString(cardData.Players[seat].handCard)))
            else
                if gameData.isVideo == true or (gameData.isTing) then
                    for k,v in pairs(card) do
                        this.RemoveACardFromHand(seat,v)
                    end
                end
            end
            Event.Brocast(JunLiMahjongEvent.PengCard,seat,fromSeat,card,msg.cardId)
            tblClientPlayers[seat]:PlaySound(3)

        elseif msg.actionType == 51 then
            -- bu gang  -- 1-->xia  2-->dui   3-->shang
            if seat == 1 then
                selectCard = nil
                isWaitPlay = true
                this.RemoveACardFromHand(seat,card[1])
            else
                if gameData.isVideo == true or (gameData.isTing) then
                    this.RemoveACardFromHand(seat,card[1])
                end
            end
            Event.Brocast(JunLiMahjongEvent.BuGang,seat,card)
            tblClientPlayers[seat]:PlaySound(1)

        elseif msg.actionType == 52 then
            --ming gang   -- 1-->xia  2-->dui   3-->shang
            local fromSeat = this.GetSeatCByUserId(msg.fromUserId)
            if seat == 1 then
                selectCard = nil
                isWaitPlay = true
                for k,v in pairs(card) do
                    this.RemoveACardFromHand(seat,v)
                end
            else
                if gameData.isVideo == true or (gameData.isTing) then
                    for k,v in pairs(card) do
                        this.RemoveACardFromHand(seat,v)
                    end
                end
            end
            Event.Brocast(JunLiMahjongEvent.MingGang,seat,fromSeat,card,msg.cardId)
            tblClientPlayers[seat]:PlaySound(1)

        elseif msg.actionType == 53 then
            --an gang   -- 1-->xia  2-->dui   3-->shang
            if seat == 1 then
                selectCard = nil
                isWaitPlay = true
                for k,v in pairs(card) do
                    this.RemoveACardFromHand(seat,v)
                end
            else
                if gameData.isVideo == true or (gameData.isTing) then
                    for k,v in pairs(card) do
                        this.RemoveACardFromHand(seat,v)
                    end
                end
            end
            Event.Brocast(JunLiMahjongEvent.AnGang,seat,card)
            tblClientPlayers[seat]:PlaySound(1)

        elseif msg.actionType == 6 then
            --hu
            if (nil ~= msg.isZimo) and (msg.isZimo) then
                tblClientPlayers[seat]:PlaySound(6)
            else
                if nil ~= msg.fromUserId and 0 ~= msg.fromUserId then
                    --点炮的情况
                    local seat1 = this.GetSeatCByUserId(msg.fromUserId)
                    if nil ~= seat1 then
                        tblClientPlayers[seat1]:PlaySound(7)
                    end
                end
                tblClientPlayers[seat]:PlaySound(2)
            end
            -- 杠上开花/花上开花/海底捞月：弹出番种提示，让场上都能看见（结算面板再点亮牌型明细）
            if msg.gangKaiHua then
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "杠上开花！", time = 2})
            elseif msg.huaShangKaiHua then
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "花上开花！", time = 2})
            elseif msg.haiDiLaoYue then
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "海底捞月！", time = 2})
            end
        elseif msg.actionType == 8 then
            --guo
        elseif msg.actionType == 9 then
            --补花
            if gameData.isVideo then
                -- 【回放补花·乱牌/少牌根因修复】回放里补花改为同步处理，不启 BuHuaLoop 协程。
                -- 根因:BuHuaLoop 以独立协程 + 按 videoSpeed 缩放的等待(interval/videoSpeed)轮询 moPaiList,
                -- 而 moPaiList 只有「杠后补牌(1254)」才会填;占大多数的「正常摸牌补花」其补牌由服务端 sendDraw
                -- 以 1232 actionType=1 下发,走的是直接 AddACardToHand 分支、永不进 moPaiList。于是 BuHuaLoop
                -- 空转满 50 次轮询才退出,期间 isBuHua 卡 true 长达数秒(x1≈5s / x4≈1.25s),主 DoingVideo 顺序循环
                -- 在这段窗口里继续处理后续摸/打/杠,与补花协程竞态 → 手牌错乱或丢牌(仅在有补花的那局复现)。
                -- 回放消息流本就严格时序(花 act=9 在前、补牌 act=1/1254 在后),直接把花牌放进花区即可:
                --   · 正常摸牌补花:随后的 1232 act=1 走直接入手牌;
                --   · 杠后补花:随后的 1254 因 isBuHua 恒为 false,走 DoingVideo 1254 的直接入手牌分支。
                -- 两条路都确定性正确,且与播放速度无关。实时对局(非 isVideo)仍用原 BuHuaLoop,不受影响。
                if nil == gameData.huaList then gameData.huaList = {} end
                if nil == gameData.huaList[seat] then gameData.huaList[seat] = {} end
                table.insert(gameData.huaList[seat], card[1])
                this.ShowHuaPaiList()
                tblClientPlayers[seat]:PlaySound(4)
            else
                if isBuHua == false then
                    --开始补花
                    buHuaList = {};
                    moPaiList = {};
                end

                table.insert(buHuaList,{ seat = seat, card = card[1] });--插进补花列表
                if isBuHua == false then
                    buHuaHandler = {} --补花完执行的函数--重置一下
                    isBuHua = true
                    if nil ~= buHuaCoroutine then
                        coroutine.stop(buHuaCoroutine)
                    end
                    buHuaCoroutine = nil;
                    buHuaCoroutine = coroutine.start(this.BuHuaLoop);
                end
            end
        end

        local time = 20
        if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (nil ~= gameData.ruleInfo.trusteeshipTimeout) then
            time = gameData.ruleInfo.trusteeshipTimeout/1000
        end
        if not gameData.isVideo then this.Countdown(time) end  -- 回放里托管超时倒计时是假的，由 DoingVideo 统一驱动回合倒计时
    end

    if isReconnect then
        table.insert(reconnectCallFunTab, fun)
    else
        fun()
    end

end

--function JunLiMahjongGamePanel.BuHuaLoop(callFun)
--    UnityEditorLog("进入补花  moPaiList:"..getTableString(moPaiList).." buHuaList:"..getTableString(buHuaList))
--    while (#buHuaList > 0) do
--        UnityEditorLog("#buHuaList:"..tostring(#buHuaList))
--        --------------------------------------------------------------------
--        if (#moPaiList ~= #buHuaList) then --当最后的牌不是花牌的时候
--            local count = 0--while (#moPaiList <= 0) do
--            while (#moPaiList ~= #buHuaList) do --当最后的牌不是花牌的时候
--                coroutine.wait(0.1 / gameData.videoSpeed);
--                count = count + 1
--                if count > 50 then
--                    logError("补牌失败 count:" .. count)
--                    break
--                end
--            end
--        else
--            coroutine.wait(0.5 / gameData.videoSpeed);
--        end
--        ---------------------------------------------------------------------
--        --Event.Brocast(NanJingMJEvent.HandcardRemoveChupaiCard, { index = buHuaList[1].seat,i = buHuaList[1].card});--移除最后一张牌
--
--        if buHuaList[1].seat == 1 then
--            this.RemoveACardFromHand(buHuaList[1].seat,buHuaList[1].card)
--        else
--            if gameData.isVideo == true or (gameData.isTing) then
--                this.RemoveACardFromHand(buHuaList[1].seat,buHuaList[1].card)
--            end
--        end
--        if nil == gameData.huaList then
--            gameData.huaList = {}
--        end
--        if nil == gameData.huaList[buHuaList[1].seat] then
--            gameData.huaList[buHuaList[1].seat] = {}
--        end
--        table.insert(gameData.huaList[buHuaList[1].seat],buHuaList[1].card)
--        this.ShowHuaPaiList()
--        Event.Brocast(JunLiMahjongEvent.Discard, buHuaList[1].seat, buHuaList[1].card, -1, true)
--
--        --------------------------------------------------------------------------------------------------
--        tblClientPlayers[buHuaList[1].seat]:PlaySound(4)
--        --------------------------------------------------------------------------------------------------
--        --playerUI.BuHuaPlayer:AddBuhua(CurPlayerIndex,buHuaList[1] % 100);
--        --tblClientPlayers[CurPlayerIndex]:UpdateHuaNum(1);
--        --tblClientPlayers[CurPlayerIndex]:ShowBuHua(0.2 / gameData.videoSpeed);
--        coroutine.wait(0.6 / gameData.videoSpeed); --注意这里的时间，有移牌动作，要等移牌动作结束了，才能加入补得牌 要大于0.5
--        --    if IsHuaGang then
--        --        if buHuaList[1] == IsHuaGangIndex then
--        --            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "花杠！！！",time = 0.2});
--        --            coroutine.wait(0.2 / gameData.videoSpeed);
--        --        end
--        --    end
--
--        if moPaiList[1].seat == 1 then
--            isWaitPlay = true
--            isFromMoPai = true
--            Event.Brocast(JunLiMahjongEvent.GetCard,moPaiList[1].seat,moPaiList[1].card)
--            this.AddACardToHand(moPaiList[1].seat,moPaiList[1].card)
--        else
--            if gameData.isVideo == true or (gameData.isTing) then
--                Event.Brocast(JunLiMahjongEvent.GetCard,moPaiList[1].seat,moPaiList[1].card)
--                this.AddACardToHand(moPaiList[1].seat,moPaiList[1].card)
--            else
--                Event.Brocast(JunLiMahjongEvent.GetCard,moPaiList[1].seat)
--            end
--        end
--
--        --Event.Brocast(NanJingMJEvent.HandcardLastCard, {num = moPaiList[1],index = CurPlayerIndex });
--        --Event.Brocast(NanJingMJEvent.PaidunRemoveCardList, { index = -1, leng = 1 });
--        coroutine.wait(0.5 / gameData.videoSpeed);--注意这里的时间，有移牌动作，要等移牌动作结束了，才能加入补得牌
--        UnityEditorLog("moPaiList:"..getTableString(moPaiList))
--        UnityEditorLog("buHuaList:"..getTableString(buHuaList))
--        table.remove(buHuaList,1)
--        table.remove(moPaiList,1)
--    end
--    --local userId = tblClientPlayers[CurPlayerIndex]:GetUserId();
--    --if userId ~= nil then
--    --    userData.curOperator = tonumber(userId);
--    --end
--    --Ison = false
--    isBuHua = false;
--    buHuaList = {};
--    --if (#moPaiList > 0) then
--    --    if moPaiList[1].seat == 1 then
--    --        isWaitPlay = true
--    --        isFromMoPai = true
--    --        Event.Brocast(JunLiMahjongEvent.GetCard,moPaiList[1].seat,moPaiList[1].card)
--    --        this.AddACardToHand(moPaiList[1].seat,moPaiList[1].card)
--    --    else
--    --        if gameData.isVideo == true or (gameData.isTing) then
--    --            Event.Brocast(JunLiMahjongEvent.GetCard,moPaiList[1].seat,moPaiList[1].card)
--    --            this.AddACardToHand(moPaiList[1].seat,moPaiList[1].card)
--    --        else
--    --            Event.Brocast(JunLiMahjongEvent.GetCard,moPaiList[1].seat)
--    --        end
--    --    end
--    --end
--    moPaiList = {};
--    --IsBuhua = false;
--    --IsHuaGang = false;
--    --CurPlayerIndex = nil;
--    --IsHuaGangIndex = nil;
--    --tblClientPlayers[1]:CountDown(true)--重置倒计时
--    --if #buHuaHandler > 0 then
--    --    for i = 1, #buHuaHandler do
--    --        buHuaHandler[i]()
--    --    end
--    --end
--    --buHuaHandler = {}
--    UnityEditorLog("补花结束")
--    if nil ~= callFun then
--        callFun()
--    end
--end

function JunLiMahjongGamePanel.BuHuaLoop(callFun)
    UnityEditorLog("进入补花  moPaiList:"..getTableString(moPaiList).." buHuaList:"..getTableString(buHuaList))
    local interval = 0.5 --补花动画提速:须快于服务端 botThinkDelay(800ms)自动出牌,否则报听玩家补花补出的牌会残留在手牌(界面上多一张西风等)
    -- 中盘补花：花牌(ActBuHua actionType=9)直接进花区，补牌(最终非花)进手牌。二者没有 1:1 对应——
    -- 服务端 drawForAndAwaitDiscard/drawReplacement 一次摸牌连续摸到 N 张花时，只会下 N 张 ActBuHua +
    -- 1 张最终非花(ActDraw 或 CmdBuPai)。花牌从来不在手牌里(服务端 AddFlower 进的是 Flowers 花区)，
    -- 所以这里绝不能用 ReplaceACardFromHand(找花牌替换)——花牌不在手牌会导致补牌被静默丢弃，少一张牌(小相公)。
    while (#buHuaList > 0) do
        UnityEditorLog("#buHuaList:"..tostring(#buHuaList))
        -- 等补牌(非花)到位再继续，否则手牌会比服务端少
        local count = 0
        local intervalTemp = 0.1 --检测间隔
        while (#moPaiList <= 0) do
            coroutine.wait(intervalTemp / gameData.videoSpeed);
            count = count + 1
            if count > 50 then
                logError("补牌失败 count:" .. count)
                break
            end
        end
        -- 花牌进花区
        local flower = buHuaList[1]
        if nil == gameData.huaList then
            gameData.huaList = {}
        end
        if nil == gameData.huaList[flower.seat] then
            gameData.huaList[flower.seat] = {}
        end
        table.insert(gameData.huaList[flower.seat], flower.card)
        this.ShowHuaPaiList()
        tblClientPlayers[flower.seat]:PlaySound(4)
        coroutine.wait(interval / gameData.videoSpeed);
        table.remove(buHuaList, 1)
    end
    -- 补牌(最终非花)进手牌
    while (#moPaiList > 0) do
        local m = moPaiList[1]
        if m.seat == 1 then
            isWaitPlay = true
            isFromMoPai = true
            Event.Brocast(JunLiMahjongEvent.GetCard, m.seat, m.card)
            this.AddACardToHand(m.seat, m.card)
        else
            if gameData.isVideo == true or (gameData.isTing) then
                Event.Brocast(JunLiMahjongEvent.GetCard, m.seat, m.card)
                this.AddACardToHand(m.seat, m.card)
            else
                Event.Brocast(JunLiMahjongEvent.GetCard, m.seat)
            end
        end
        table.remove(moPaiList, 1)
    end
    isBuHua = false;
    buHuaList = {};
    moPaiList = {};

    if #buHuaHandler > 0 then
        for i = 1, #buHuaHandler do
            buHuaHandler[i]()
        end
    end
    buHuaHandler = {}
    UnityEditorLog("补花结束")
    if nil ~= callFun then
        callFun()
    end
end

function JunLiMahjongGamePanel.ShowHuaPaiList()
    if nil == gameData.huaList then
        gameData.huaList = {}
    end
    for i = 1, 4 do
        if (nil ~= gameData.huaList[i]) and (nil ~= next(gameData.huaList[i])) then
            variable.BuHuas[i].Num_Txt.text = #gameData.huaList[i]
            this.SetScrollViewData(variable.BuHuas[i].ScrollView,gameData.huaList[i],this.HuaPaiScrollView)
            LuaHelper.SetActive(variable.BuHuas[i].Tf,true)
        else
            LuaHelper.SetActive(variable.BuHuas[i].Tf,false)
        end
    end
end

function JunLiMahjongGamePanel.HuaPaiScrollView(go, data)
    local BuHua_Img = LuaHelper.FindComponent(go.transform, "BuHua_Img", "Image")
    if nil ~= data then
        local num = math.fmod(data, 100)
        uiUtils.UpdatePokerSprite(num, BuHua_Img, uiUtils.MahjongBuHuaTiles)
    end
    LuaHelper.SetActive(go, true)
end

function JunLiMahjongGamePanel.Callback_1241(msg)
    UnityEditorLog(string.format("-----s2c----1241msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    
end

function JunLiMahjongGamePanel.Callback_1243(msg,currentTime)
    UnityEditorLog(string.format("-----s2c----1243msg---->>:%s",getTableString(msg)))
    Event.RemoveListener(cmd_1243.cmd, this.Callback_1243)
    local tbl = {}
    if currentTime then 
        tbl.currentTime = currentTime
    else
        tbl.currentTime = nil 
    end
    tbl.voteInfo = {}
    tbl.sponsor = msg.sponsor
    for i,v in ipairs(msg.voteInfo) do
        tbl.voteInfo[i] = {}
        tbl.voteInfo[i].userId = v.userId
        tbl.voteInfo[i].vote = v.vote
        local player = this.GetPlayerByUserId(v.userId)
        tbl.voteInfo[i].nickName = player.nickName
        tbl.voteInfo[i].head = player.headIcon
        if msg.sponsor == v.userId then 
            tbl.sponsorName = player.nickName
        end
    end
    tbl.applyVoteTime = msg.applyVoteTime
    tbl.disbandReason = msg.disbandReason
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongVoteDissolvePanel",tbl)
end

function JunLiMahjongGamePanel.Callback_1244(msg)
    UnityEditorLog(string.format("-----s2c----1244msg---->>:%s",getTableString(msg)))
    if msg.disband == 1 then
        -- 解散成功(双方同意)：首局无分可结直接回大厅；第2局起等 1264 总结算面板(服务端随后广播)
        if (currentRound == nil) or (currentRound < 2) then
            this.ReturnMainPanle()
        end
    else
        -- 解散失败(disband=0 有人不同意，服务端只发 0/1 不发 -1)：关弹窗 + 重新挂 1243 监听 + 提示
        Event.AddListener(cmd_1243.cmd, this.Callback_1243)
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongVoteDissolvePanel")
        Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="解散失败，有人不同意"})
    end
end

function JunLiMahjongGamePanel.Callback_1251(msg)
    UnityEditorLog(string.format("-----s2c----1251msg---->>:%s",getTableString(msg)))
    -- 【bug修复·新局对家残留1筒】开新局必须先清掉上一局的报听/探牌标志,再发牌(下方 StartGame)。
    -- 否则:上一局若有人报听(gameData.isTing=true),而本客户端停留在结算界面没点"继续/回放/列表"
    --(isTing 的复位在 Callback_1221/1222/1223 里,那是点继续或关结算面板才走的),
    -- 本局 StartGame 会因 gameData.isTing 仍为 true 把对家手牌翻到正面,露出未赋真实值的牌面 → 全变 1筒。
    -- 在发牌前统一复位,保证每一新局都从"对家牌背朝上"开始,与是否点继续、是否有人中途进来无关。
    gameData.isTing = false
    isTing = false
    tingFun = nil
    gameData.laizi = nil
    LuaHelper.SetActive(variable.imageUnDissolve, false) 
    LuaHelper.SetActive(variable.imageUnReturn,false)
    LuaHelper.SetActive(variable.btnShare,false)
    currentRound = msg.currentBaNo
    variable.textRound.text = string.format("局数：%s/%s",tostring(msg.currentBaNo),tostring(gameData.ruleInfo.baNum))
    currentZhuang = msg.currBankerUid
    this.SetZhuang(msg.currBankerUid, msg.lianzhuangTimes)
    cardData.Reset()
    hasDealt = false
    for i=1,4 do
        LuaHelper.SetActive(variable.ShowOpt[i],false)
    end
    for i=1,16 do
        LuaHelper.SetActive(variable.ShowMa[i].card,false)
        LuaHelper.SetActive(variable.ShowMa[i].mask,true)
    end
    LuaHelper.SetActive(variable.imageAnimMaBG,false)
    
    for i=1,4 do
        tblClientPlayers[i]:UpDateReadyInfo(false)
    end
    local zhuangSeatC = this.GetSeatCByUserId(msg.currBankerUid)
    if (nil~=msg.laizi) and (nil ~= next(msg.laizi)) then
        gameData.laizi = {}
        for k,v in pairs(msg.laizi) do
            table.insert(gameData.laizi,mjUtils.ConversionValue(v))
        end
        this.SaveOrDestroyCoroutine(coroutine.start(this.ShowLaiZi))
    end
    gameData.ruleInfo.cardNum = 144
    Event.Brocast(JunLiMahjongEvent.StartGame,gameData.ruleInfo.cardNum,zhuangSeatC)

    --------------------------------------------------------------------------------
    if 1 == isDissolve then
        LuaHelper.SetActive(variable.imageUnDissolve, true) 
        LuaHelper.SetActive(variable.imageUnReturn,false)
    end
end


function JunLiMahjongGamePanel.Callback_1252(msg)
    UnityEditorLog(string.format("-----s2c----1252msg---->>:%s",getTableString(msg)))
    -- 【重连Bug·6个一筒】handCards 是「完整手牌」而非增量，必须清空再重建，否则
    -- 重连重建(1281)+后续某条 1252 发牌消息先后到达时，AddACardToHand 会在旧手牌上累加
    -- → 同一种牌翻倍(手牌出现6个一筒)。清空后每次都是整手替换，天然幂等。
    cardData.Players[1].handCard = {}
    local tbl = this.SplitString(msg.handCards, ",")
    for _, v in ipairs(tbl) do
        this.AddACardToHand(1,tonumber(v))
    end
    local sortFunc = function(a,b)
        if b%100 == a%100 then
            return b < a
        else
            return b%100 < a%100
        end
    end
    table.sort(cardData.Players[1].handCard,sortFunc)

    local tbl = {}
    for i,v in ipairs(cardData.Players[1].handCard) do
        local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
        if tmp == false then 
            table.insert(tbl,v)
        end
    end
    for i,v in ipairs(cardData.Players[1].handCard) do
        local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
        if tmp == true then 
            table.insert(tbl,v)
        end
    end
    cardData.Players[1].handCard = tbl

    UnityEditorLog(string.format("-----handCrads---->>:%s",getTableString(cardData.Players[1].handCard)))
    -- Event.Brocast(JunLiMahjongEvent.SendCard)
end

function JunLiMahjongGamePanel.CheckIsGui(titleID)
    if nil == gameData.laizi then 
        return false
    end
    for k,v in pairs(gameData.laizi) do
        if v == titleID then 
            return true
        end
    end
    return false
end
function JunLiMahjongGamePanel.AddACardToHand(seat,card)
    table.insert(cardData.Players[seat].handCard, card)
    -- local sortFunc = function(a, b) return b%100 < a%100 end
    -- table.sort(cardData.Players[seat].handCard,sortFunc)
end

function JunLiMahjongGamePanel.RemoveACardFromHand(seat,card)
    for k,v in pairs(cardData.Players[seat].handCard) do
        if v == card then 
            table.remove(cardData.Players[seat].handCard,k)
            break
        end
    end
    local sortFunc = function(a, b)
        if b % 100 == a % 100 then
            return b < a
        else
            return b % 100 < a % 100
        end
    end
    table.sort(cardData.Players[seat].handCard,sortFunc)

    local tbl = {}
    for i,v in ipairs(cardData.Players[seat].handCard) do
        local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
        if tmp == false then 
            table.insert(tbl,v)
        end
    end
    for i,v in ipairs(cardData.Players[seat].handCard) do
        local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
        if tmp == true then 
            table.insert(tbl,v)
        end
    end
    cardData.Players[seat].handCard = tbl
end

function JunLiMahjongGamePanel.ReplaceACardFromHand(seat,card,newCard)
    --UnityEditorLog("JunLiMahjongGamePanel.ReplaceACardFromHand(seat,card,newCard)1"..getTableString(cardData.Players[seat].handCard))
    for i = 1, #cardData.Players[seat].handCard do
        if (cardData.Players[seat].handCard[i] == card) then
            cardData.Players[seat].handCard[i] = newCard
            break
        end
    end
    --UnityEditorLog("JunLiMahjongGamePanel.ReplaceACardFromHand(seat,card,newCard)2"..getTableString(cardData.Players[seat].handCard))
    --local sortFunc = function(a,b)
    --    if b%100 == a%100 then
    --        return b < a
    --    else
    --        return b%100 < a%100
    --    end
    --end
    --table.sort(cardData.Players[seat].handCard,sortFunc)

    local tbl = {}
    for i,v in ipairs(cardData.Players[seat].handCard) do
        local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
        if tmp == false then
            table.insert(tbl,v)
        end
    end
    for i,v in ipairs(cardData.Players[seat].handCard) do
        local tmp = this.CheckIsGui(mjUtils.ConversionValue(v))
        if tmp == true then
            table.insert(tbl,v)
        end
    end
    cardData.Players[seat].handCard = tbl
end

function JunLiMahjongGamePanel.Callback_1253(msg)
    UnityEditorLog(string.format("-----s2c----1253msg---->>:%s",getTableString(msg)))
    -- 1253(各家手牌数量)在开局发牌后广播一次,之后每次摸牌/出牌/碰/杠/吃都会再广播。
    -- 这里只应在开局发牌时执行一次发牌动画;后续广播仅用于手牌数量,不能重发牌。
    if hasDealt then
        return
    end
    hasDealt = true

    local index = 1
    for k,v in pairs(msg.fapaiInfo) do
        if v.handCardsNum == 17 then
            index = this.GetSeatCByUserId(v.userId)
            break
        end
    end
    if index == 1 then 
        isWaitPlay = true
    end
    local tbl = {}
    if gameData.ruleInfo.playerNum == 4 then 
        for i=1,4 do
            local a = (index + i - 1) > 4 and ((index + i - 1)-4) or (index + i - 1)
            table.insert(tbl,a)
        end
    elseif gameData.ruleInfo.playerNum == 3 then 
        if index == 1 then 
            tbl = {1,2,4}
        elseif index == 2 then 
            tbl = {2,4,1}
        else
            tbl = {4,1,2}
        end
    else
        if index == 1 then 
            tbl = {1,3}
        else
            tbl = {3,1}
        end
    end
    createdCardList = {}
    this.SaveOrDestroyCoroutine(coroutine.start(this.SendMsg2SendCard,tbl))
end

function JunLiMahjongGamePanel.Callback_1254(msg)
    UnityEditorLog(string.format("-----s2c----1254msg---->>:%s",getTableString(msg)))
    if msg.bupai ~= nil and msg.bupai ~= "" then
        local tbl = this.SplitString(msg.bupai,",")
        if isBuHua == false then
            -- 杠后补牌(无补花进行中)：直接摸进自己手牌。
            -- 旧逻辑把牌塞进 buHuaListTotal(开局补花队列)，但服务端已不发送 1263(CmdMJBuHuaEnd)，
            -- 该队列在正常打牌中永不消费，导致杠后补牌丢失 → 少一张牌(小相公)。
            for _, v in ipairs(tbl) do
                local c = tonumber(v)
                isWaitPlay = true
                isFromMoPai = true
                Event.Brocast(JunLiMahjongEvent.GetCard, 1, c)
                this.AddACardToHand(1, c)
                -- 报听(探牌)后杠后补牌同理，只能打刚补的这张
                if isTing then
                    this.LimitsHandCards({c}, false)
                end
            end
        else
            -- 补花进行中：杠后补牌作为花的补牌，进 moPaiList 由 BuHuaLoop 消费
            for _, v in ipairs(tbl) do
                table.insert(moPaiList, {seat = 1,card = tonumber(v)})
            end
        end
    end
end

function JunLiMahjongGamePanel.Callback_1255(msg)
    UnityEditorLog(string.format("-----s2c----1255msg---->>:%s", getTableString(msg)))
    if (nil ~= msg.bupaiNum) and (nil ~= msg.userId) then
        local seat = this.GetSeatCByUserId(msg.userId)
        if isBuHua == false and nil == msg.bupai then
            -- 正常打牌中的杠后补牌广播(无具体牌)：自己已由 1254 摸进手牌，对手摸一张背面。
            -- 旧逻辑把它塞进 buHuaListTotal(开局补花队列)，该队列在正常打牌中永不消费(服务端不发 1263)，
            -- 导致杠后补牌丢失。对手手牌虽不可见，但少了这张会一直错位。
            if seat ~= 1 then
                Event.Brocast(JunLiMahjongEvent.GetCard, seat)
            end
        else
            -- 录像回放(带 msg.bupai) 或 补花进行中：走原队列
            if #moPaiList == msg.bupaiNum then
                -- 已够
            else
                local bupai = {}
                if nil ~= msg.bupai then
                    bupai = msg.bupai
                end
                for i = 1, msg.bupaiNum do
                    table.insert(moPaiList, { seat = seat, card = bupai[i] })
                end
            end
            if isBuHua == false then
                -- 仅录像回放走到这里：开局补花队列(1263 回放手动触发)
                table.insert(buHuaListTotal, { moPaiList = moPaiList, buHuaList = buHuaList })
                buHuaList = {};
                moPaiList = {};
            end
        end
    end
end

function JunLiMahjongGamePanel.SendMsg2SendCard(tbl)
    coroutine.wait(0.5/gameData.videoSpeed)    --huifang
    Event.Brocast(JunLiMahjongEvent.SendCard,tbl)
end

function JunLiMahjongGamePanel.Callback_1257(msg)
    UnityEditorLog(string.format("-----s2c----1257msg---->>:%s",getTableString(msg)))
    local fun = function()
        UnityEditorLog("JunLiMahjongGamePanel.Callback_1257(msg) msg"..getTableString(msg))
        currentUserId = msg.userId
        local seatC = this.GetSeatCByUserId(msg.userId)
        variable.textSurplus.text = tostring(msg.cardPoolSize) .. "张"
        Event.Brocast(JunLiMahjongEvent.ZhuanPan,seatC)
        local player = this.GetPlayerByUserId(msg.userId)
        player:StartCountDown(this.CallBack_CountDown)
    end
    if isReconnect then
        table.insert(reconnectCallFunTab, fun)
    else
        fun()
    end
end

function JunLiMahjongGamePanel.CallBack_CountDown(imageA,lastUserId)
    if imageA == nil then
        return 
    end
    this.SaveOrDestroyCoroutine(coroutine.start(this.CountDowm,imageA,lastUserId))
end

function JunLiMahjongGamePanel.CountDowm(imageA,lastUserId)
    local tmpId = lastUserId
    local index = 30.0
    while index > 0 do
        if (imageA == nil) or (nil == transform) then
            break
        end
        if tmpId ~= currentUserId then
            LuaHelper.SetActive(imageA, false)
            break
        end
        index = index - 0.04
        imageA.fillAmount = (30.0 - index)/30.0
        if index > 4.98 and index < 5.02 then 
            Event.Brocast(GameEvent.PlaySFX,20301)
        end
        if index > 2.98 and index < 3.02 then 
            Event.Brocast(GameEvent.PlaySFX,20301)
        end
        coroutine.wait(0.02/gameData.videoSpeed)
    end
end

function JunLiMahjongGamePanel.Callback_1258(msg)
    UnityEditorLog(string.format("-----s2c----1258msg---->>:%s",getTableString(msg)))
    this.HideAllBtns()

    local fun = function()
        actionByType = {}
        for k,v in pairs(msg.actions) do
            if v.playerUserId ~= userData.ID then 
                return 
            end
            
            local action = {}
            action.ActionId = v.actionId   
            action.ActionType = v.actionType   
            action.CardId = v.cardId   
            action.CardNum = v.cardNo   
            action.FromUserId = v.fromUserId   
            action.TobeCardIds = v.tobeCardIds   
            action.TobeCards = v.tobeCards   
            action.PlayerUserId = v.playerUserId   
            action.Priority = v.priority   
            action.CanPass = v.canPass   
            action.AutoRun = v.autoRun
            action.optionsTobeCardIds = v.optionsTobeCardIds

            actionByType[v.actionType] = action

            if v.canPass == true then 
                LuaHelper.SetActive(variable.btnGuo,true)
            end
            if v.actionType == 4 then
                LuaHelper.SetActive(variable.btnPeng,true)
            elseif v.actionType == 6 then
                LuaHelper.SetActive(variable.btnHu,true)
            elseif v.actionType == 51 or v.actionType == 52 or v.actionType == 53 then
                LuaHelper.SetActive(variable.btnGang,true)
            elseif v.actionType == 3 then
                LuaHelper.SetActive(variable.btnChi,true)
            elseif v.actionType == 2 then
                isWaitPlay = true
                LuaHelper.SetActive(variable.imagePromptToPlay,true)
                if (nil ~= v.prohibitedCards)and (nil ~= next(v.prohibitedCards)) then
                    --限制出牌
                    local fun = function()
                        local tab = {}
                        if (nil ~= cardData.Players[1].handCard) then
                            for k2, v2 in ipairs(cardData.Players[1].handCard) do
                                for k3, v3 in ipairs(v.prohibitedCards) do
                                    if (v2 % 100 == v3) then
                                        table.insert(tab, v2)
                                    end
                                end
                            end
                        end
                        this.LimitsHandCards(tab,true)
                    end
                    --local timer = Timer.New(fun, 0.5, 1, false) --重连时可能手牌还没有初始化，等待一下
                    --timer:Start()
                    this.DelayDisplay(fun,0.5)
                end
                ---------------------------------检测听牌----------------------------------------------
                this.CheckTing()
            end
        end

        -- 【胡牌必胡·按钮互斥】别人打出你能胡的牌时，只保留「胡」按钮，隐藏 吃/碰/杠/过。
        -- 漳浦麻将为见胡必胡规则：同时显示 胡/吃/过 会让玩家误点吃/过放弃必胡(还可能引发过水/牌数错乱)。
        -- 服务端已校验该胡合法(下发了 actionType==6)，故直接硬胡安全。参考多数福建/广东商业麻将的处理。
        if nil ~= actionByType[6] then
            LuaHelper.SetActive(variable.btnChi, false)
            LuaHelper.SetActive(variable.btnPeng, false)
            LuaHelper.SetActive(variable.btnGang, false)
            LuaHelper.SetActive(variable.btnGuo, false)
            LuaHelper.SetActive(variable.btnHu, true)
            -- 自摸(能胡)时：服务端可能同时下发「出牌(actionType==2)」选项，前面循环已点亮出牌推荐水滴并解锁手牌。
            -- 见胡必胡：隐藏全部出牌水滴 + 锁死全部手牌，玩家只能点胡，不能再把牌打出去(你自摸就是要胡了)。
            this.HintsHandCards({}, true)      -- 隐藏全部出牌推荐水滴
            this.LimitsHandCards({}, false)    -- 锁死全部手牌(空 tab + false = 一张都不能出)
        end

        -- 报听(探牌)后的自动出牌/自动胡已改由服务端接管(服务端 maybeAutoBot 带 botThinkDelay 延时控节奏)：
        -- 客户端不再自动打，避免「客户端 0.5s 快打 vs 服务端 800ms」竞态导致两人都报听时打太快卡顿，
        -- 也避免客户端条件漏判时干等 20 秒被托管超时兜底代打。
    end

    if nil ~= createdCardList then
        table.insert(createdCardList,fun)
    else
        fun()
    end
    
    local time = 20
    if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (nil ~= gameData.ruleInfo.trusteeshipTimeout) then
        time = gameData.ruleInfo.trusteeshipTimeout/1000
    end
    if not gameData.isVideo then this.Countdown(time) end  -- 回放里托管超时倒计时是假的，由 DoingVideo 统一驱动回合倒计时
end

function JunLiMahjongGamePanel.CheckTing()
    if (not isTing) then
        local fun = function()
            tingTab = {};
            tingTabIndex = nil;
            local chuCards = {}
            local cards = {}
            local isRemoveCard = (#cardData.Players[1].handCard % 3 == 2) and true or false
            if isRemoveCard then
                for k, v in ipairs(cardData.Players[1].handCard) do
                    cards = {}
                    for k1, v1 in ipairs(cardData.Players[1].handCard) do
                        if k ~= k1 then
                            table.insert(cards,v1)
                        end
                    end

                    --if mahjongTool.CheckTing(cards) then
                    --    table.insert(chuCards,v)
                    --end

                    local cardList = mahjongTool.GetTing(cards)
                    if (nil ~= cardList) and (nil ~= next(cardList)) then
                        table.insert(chuCards,v)
                        tingTab[v] = cardList
                    end
                end
            end
            UnityEditorLog("chuCards:"..getTableString(chuCards))
            UnityEditorLog("tingTab:"..getTableString(tingTab))
            -- 【听牌vs胡牌互斥】能胡(自摸 actionType=6)时不再显示「听牌」按钮：自摸时点听会把本来能胡的牌
            -- 打掉，反而要继续听。胡优先，只留胡牌按钮。水滴推荐指示(HintsHandCards)按需求保留，仅下一局开头清。
            local canHu = (nil ~= actionByType[6])
            if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (gameData.ruleInfo.tanpai) and (not canHu) then
                if (nil ~= chuCards) and (nil ~= next(chuCards)) then
                    tingFun = function()
                        isTing = true
                        this.LimitsHandCards(chuCards,false)
                        LuaHelper.SetActive(variable.btnCancelTing,true)
                        LuaHelper.SetActive(variable.btnTing, false)
                    end
                    LuaHelper.SetActive(variable.btnTing, true)
                end
            end
            -- 能胡(自摸)时不显示出牌推荐水滴：见胡必胡，玩家只应点胡，不该再被引导打牌(与 Callback_1258 的胡牌锁牌一致)。
            if canHu then
                this.HintsHandCards({}, true)
            else
                this.HintsHandCards(chuCards,true)
            end
        end
        if isBuHua then --如果是补花的情况
            table.insert(buHuaHandler,fun)
        else
            --local timer = Timer.New(fun, 0.5, 1, false) --重连时可能手牌还没有初始化，等待一下
            --timer:Start()
            this.DelayDisplay(fun,0.5)
        end
    end
end


function JunLiMahjongGamePanel.Callback_1260(msg)
    UnityEditorLog(string.format("-----s2c----1260msg---->>:%s",getTableString(msg)))
    -- 开局补花：服务器发牌时已补好花(1252 下发的手牌已含补牌)，1260 只是把初始花牌
    -- 显示到补花区。绝不能填 buHuaList —— buHuaList 是"中盘摸到花待补"的队列，
    -- 一旦被开局花牌污染，后续 1232 actionType==1 摸牌的 `#buHuaList > #moPaiList`
    -- 判断就会把前几张摸牌吞进 moPaiList 直接 return，导致第一轮双方各少一张牌。
    local card = {}
    if msg.buhua ~= nil and msg.buhua ~= "" then
        local tbl = this.SplitString(msg.buhua,",")
        for _, v in ipairs(tbl) do
            table.insert(card, tonumber(v))
        end
    end
    local seat = this.GetSeatCByUserId(msg.userId)

    if nil == gameData.huaList then
        gameData.huaList = {}
    end
    if nil == gameData.huaList[seat] then
        gameData.huaList[seat] = {}
    end
    for k,v in ipairs(card) do
        table.insert(gameData.huaList[seat], v)
    end
    -- 开局补花：1260 比 1253(触发发牌动画)先到，此时 hasDealt 尚为 false，先只存 huaList 不渲染，
    -- 等发牌动画末尾的 CreatedCard 统一 ShowHuaPaiList，避免花牌先于发牌蹦到左右花区。中盘不走 1260。
    if hasDealt then
        this.ShowHuaPaiList()
    end
end

function JunLiMahjongGamePanel.Callback_1261(msg, immediateSettle)
    -- immediateSettle=true：重连落在「小结算展示窗口」(1281 roomStatus==3)时直接重建结算面板，
    -- 跳过为直播准备的 4s 亮牌等待——否则重连方会先看一遍胡牌亮牌动画再干等 4s 才弹面板，
    -- 期间牌桌停在亮牌态(像卡住)，正是用户反馈的「重连到已胡牌/小结算时体验不好」。
    UnityEditorLog(string.format("-----s2c----1261msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    -- 本局已结算，隐藏所有出牌/胡/杠/碰/吃按钮，避免玩家点残留按钮触发「本局已结束」
    this.HideAllBtns()

    --if isTing then
    --    gameData.isVideo = false
    --end

    isEnding = msg.isEnding
    local tbl = {}
    tbl.huangzhuang = msg.huangzhuang
    tbl.isEnding = msg.isEnding
    tbl.roomId = msg.roomId
    -----------------------------------------------------------------
    tbl.playType = msg.playType
    tbl.baopaiUserId = msg.baopaiUserId
    tbl.loserUserIds = msg.loserUserIds
    tbl.isZimo = msg.isZimo
    tbl.huDetail = msg.huDetail
    ------------------------------------------------------------------
    tbl.mapai = {}
    tbl.zhongma = {}
    if nil ~= msg.mapais then
        for k,v in pairs(msg.mapais) do
            table.insert(tbl.mapai,v)
        end
    end

    if nil ~= msg.zhongma then
        for k,v in pairs(msg.zhongma) do
            table.insert(tbl.zhongma,v)
        end
    end
    -- if msg.huangzhuang ~= true then
    --     for k,v in pairs(msg.huDetail[1].mapai) do
    --         table.insert(tbl.mapai,v)
    --     end
    --     for k,v in pairs(msg.huDetail) do
    --         for t,p in pairs(v.zhongma) do
    --             table.insert(tbl.zhongma,p)
    --         end
    --     end
    -- end
    tbl.playerData = {}

    for k,v in pairs(msg.winnerUserIds) do
        local index = this.GetSeatCByUserId(v)
        tbl.playerData[index] = {}
        tbl.playerData[index].isZimo = false
        if (nil ~= msg.isZimo) and (msg.isZimo) then
            tbl.playerData[index].isZimo = true
        end
        --if (nil ~= msg.huWhatCard) and (nil ~= msg.showdown) then
        --    for k1, v1 in ipairs(msg.showdown) do
        --        if v == v1.userId then
        --            for k2, v2 in ipairs(v1.handCardIds) do
        --                if v2 == msg.huWhatCard then
        --                    tbl.playerData[index].isZimo = true
        --                end
        --            end
        --        end
        --    end
        --end
        tbl.playerData[index].isHu = true
        --tbl.playerData[index].isZiMo = msg.isZimo
        --tbl.playerData[index].mapaiNum = msg.zhongmaCount
    end
    for k,v in pairs(msg.huDetail) do
        if nil ~= v and nil ~= v.userId then
            local index = this.GetSeatCByUserId(v.userId)
            if nil == tbl.playerData[index] then
                tbl.playerData[index] = {}
            end
            if nil == tbl.playerData[index].isHu then
                tbl.playerData[index].isHu = false
            end
            if currentZhuang == v.userId then 
                tbl.playerData[index].isZhuang = true
            else
                tbl.playerData[index].isZhuang = false
            end
            tbl.playerData[index].score = 0
            if nil == tbl.playerData[index].isZiMo then
                tbl.playerData[index].isZiMo = false
            end
            tbl.playerData[index].wuguifanbei = false
            tbl.playerData[index].qiangganghu = false
            tbl.playerData[index].paixinghua = nil
            tbl.playerData[index].mapaiScore = 0
            if nil == tbl.playerData[index].mapaiNum then
                tbl.playerData[index].mapaiNum = 0
            end
            tbl.playerData[index].userId = v.userId
            tbl.playerData[index].nickName = this.GetPlayerByUserId(v.userId).nickName
            tbl.playerData[index].headIcon = this.GetPlayerByUserId(v.userId).headIcon
            tbl.playerData[index].card = {}
            tbl.playerData[index].card.angangCard = {}
            tbl.playerData[index].card.minggangCard = {}
            tbl.playerData[index].card.bugangCard = {}
            tbl.playerData[index].card.pengCard = {}
            tbl.playerData[index].card.chiCard = {}
            tbl.playerData[index].card.handCard = {}
            tbl.playerData[index].angang = 0
            tbl.playerData[index].shougang = 0
            tbl.playerData[index].fanggang = 0
            tbl.playerData[index].jianshougang = 0
            tbl.playerData[index].jianfanggang = 0
            tbl.playerData[index].bugang = 0
            tbl.playerData[index].jian = ""
            if tbl.playerData[index].isHu and (nil ~= v.zhongma) then
                for k, v in pairs(v.zhongma) do
                    table.insert(tbl.zhongma, v)
                end
            end
            if (nil ~= v.scoreDetail) and (nil ~= v.zhongma) then
                v.scoreDetail.zhongmaTai = (#v.zhongma)
            end
            tbl.playerData[index].scoreDetail = v.scoreDetail
        end
    end
    --for k,v in pairs(msg.winnerUserIds) do
    --    local index = this.GetSeatCByUserId(v)
    --    tbl.playerData[index].isHu = true
    --    tbl.playerData[index].isZiMo = msg.isZimo
    --    tbl.playerData[index].mapaiNum = msg.zhongmaCount
    --end
    -- for k,v in pairs(msg.zonghua) do
    --     local index = this.GetSeatCByUserId(v.userId)
    --     tbl.playerData[index].score = v.zonghua
    -- end

    -- totalScore = 0
    -- paixinghua = '{}'
    -- userId = 430
    -- dihua = 1
    -- gangScore = 0

    for k,v in pairs(msg.huDetail) do
        local index = this.GetSeatCByUserId(v.userId)
        -- tbl.playerData[index].mapaiScore = v.mapaiScore
        tbl.playerData[index].paixinghua = v.paixinghua
        tbl.playerData[index].score = v.totalScore
        tbl.playerData[index].gangScore = v.gangScore
        tbl.playerData[index].wuguifanbei = v.wuguifanbeiFlag
        tbl.playerData[index].qiangganghu = v.qiangganghuFlag
        -- if v.zhongma ~= nil then 
        --     local bo = false
        --     for t,p in pairs(msg.winnerUserIds) do
        --         if p == v.userId then 
        --             bo = true
        --         end
        --     end
        --     if bo == true then 
        --         for t,p in pairs(v.zhongma) do
        --             table.insert(tbl.zhongma,p)
        --         end
        --     end
        --     tbl.playerData[index].mapaiNum = #v.zhongma
        -- end
    end
    if (tbl.huangzhuang == true) then
        ------------------------------huanzhuang 这些是之前没有初始化的数据-----------------------------
        for k, v in pairs(msg.showdown) do
            local index = this.GetSeatCByUserId(v.userId)
            tbl.playerData[index] = {}
            tbl.playerData[index].angang = 0
            tbl.playerData[index].shougang = 0
            tbl.playerData[index].fanggang = 0
            tbl.playerData[index].jianshougang = 0
            tbl.playerData[index].jianfanggang = 0
            tbl.playerData[index].bugang = 0
            tbl.playerData[index].jian = ""
            tbl.playerData[index].card = {}
            tbl.playerData[index].card.angangCard = {}
            tbl.playerData[index].card.minggangCard = {}
            tbl.playerData[index].card.bugangCard = {}
            tbl.playerData[index].card.pengCard = {}
            tbl.playerData[index].card.chiCard = {}
            tbl.playerData[index].card.handCard = {}

            tbl.playerData[index].nickName = v.nickName
            tbl.playerData[index].userId = v.userId
            tbl.playerData[index].score = 0
            tbl.playerData[index].headIcon = this.GetPlayerByUserId(v.userId).headIcon
        end
    end
    for k,v in pairs(msg.showdown) do
        local index = this.GetSeatCByUserId(v.userId)
        -- showdown 含全部玩家(2人)，而 huDetail 只含赢家，输家的 playerData[index] 可能尚未初始化。
        -- 若不先补字段，输家有副露时 tbl.playerData[index].angang + 1 会因 nil.angang 报错，
        -- 使整个 Callback_1261 中断，跳过下方「胡牌亮牌/抓花」动画(第1/3局等输家有副露的局异常)。
        if nil == tbl.playerData[index] then
            tbl.playerData[index] = {}
        end
        if nil == tbl.playerData[index].angang then
            tbl.playerData[index].angang = 0
            tbl.playerData[index].shougang = 0
            tbl.playerData[index].fanggang = 0
            tbl.playerData[index].jianshougang = 0
            tbl.playerData[index].jianfanggang = 0
            tbl.playerData[index].bugang = 0
            tbl.playerData[index].jian = ""
        end
        -- 补输家身份/积分字段：huDetail 只含赢家，输家的 userId/nickName/headIcon/score 尚未初始化。
        -- 缺了 SetPlayerData 里 textName/textID/textScore 会显示 nil 且在 v.score>0 处报错，导致输家牌面整个不显示。
        if nil == tbl.playerData[index].userId then
            tbl.playerData[index].userId = v.userId
            tbl.playerData[index].nickName = v.nickName
            tbl.playerData[index].headIcon = this.GetPlayerByUserId(v.userId).headIcon
            tbl.playerData[index].score = v.score
            tbl.playerData[index].isHu = false
            tbl.playerData[index].isZimo = false
            if currentZhuang == v.userId then
                tbl.playerData[index].isZhuang = true
            else
                tbl.playerData[index].isZhuang = false
            end
        end
        for a,b in pairs(v.penggangCards) do
            --UnityEditorLog("for a,b in pairs(v.penggangCards) do index"..tostring(index))
            if b.gType == 53 and b.scoringFlag == true then 
                tbl.playerData[index].angang = tbl.playerData[index].angang + 1 
            elseif b.gType == 51 and b.scoringFlag == true then 
                tbl.playerData[index].bugang = tbl.playerData[index].bugang + 1 
            elseif b.gType == 54 and b.scoringFlag == true then 
                tbl.playerData[index].jianshougang = tbl.playerData[index].jianshougang + 1 
                if b.targetId ~= nil and b.targetId ~= 0 then 
                    local fangGangID = this.GetSeatCByUserId(b.targetId)
                    if fangGangID ~= nil then 
                        tbl.playerData[fangGangID].jianfanggang = tbl.playerData[fangGangID].jianfanggang + 1 
                    end
                end
            elseif b.gType == 52 and b.scoringFlag == true then
                tbl.playerData[index].shougang = tbl.playerData[index].shougang + 1
                local fangGangID = this.GetSeatCByUserId(b.targetId)
                if fangGangID ~= nil and tbl.playerData[fangGangID] ~= nil then
                    tbl.playerData[fangGangID].fanggang = tbl.playerData[fangGangID].fanggang + 1
                end
            end
            if b.jianpaiUserId ~= nil and b.jianpaiUserId ~= 0 and msg.positionInfo ~= nil then 
                for p,t in pairs(msg.positionInfo) do
                    if t.userId == b.jianpaiUserId then 
                        -- 1 dong   2 nan  3 xi    0 bei
                        if t.position == 0 then 
                            tbl.playerData[index].jian = "尖北  "
                        elseif t.position == 1 then 
                            tbl.playerData[index].jian = "尖东  "
                        elseif t.position == 2 then 
                            tbl.playerData[index].jian = "尖南  "
                        elseif t.position == 3 then 
                            tbl.playerData[index].jian = "尖西  "
                        end
                    end
                end
            end
        end
    end
    ---------------------------------------------------------------------------------------------------
    local anGangTab = {}--暗杠
    --------------------------------------------------------------------------------------------------
    for k,v in pairs(msg.showdown) do
        local index = this.GetSeatCByUserId(v.userId)
        -- showdown 含全部玩家(2人)，而 huDetail 只有赢家，对手的 playerData[index] 可能尚未初始化。
        -- 若 nil 则先补 card 子表，否则对局对家(输家)在 table.insert(.card.angangCard/handCard) 处崩溃，
        -- 导致后续「抓花动画」「推牌翻牌」整段跳过。
        if nil == tbl.playerData[index] then
            tbl.playerData[index] = {}
        end
        if nil == tbl.playerData[index].card then
            tbl.playerData[index].card = {}
            tbl.playerData[index].card.angangCard = {}
            tbl.playerData[index].card.minggangCard = {}
            tbl.playerData[index].card.bugangCard = {}
            tbl.playerData[index].card.pengCard = {}
            tbl.playerData[index].card.chiCard = {}
            tbl.playerData[index].card.handCard = {}
        end
        ----------------------------------------------------------------
        local anGangTab1 = {}
        ----------------------------------------------------------------
        for a,b in pairs(v.penggangCards) do
            if b.gType == 53 and b.scoringFlag == true then  -- an gang 
                local id = mjUtils.ConversionValue(b.cardsList[1].id)
                table.insert(tbl.playerData[index].card.angangCard,id)
                ---------------------------------------------------------------------------------------
                local card = {}
                if (nil ~= b.cardsList) and (nil ~= next(b.cardsList)) then
                    for k1, v1 in ipairs(b.cardsList) do
                        if nil ~= v1.id then
                            table.insert(card, tonumber(v1.id))
                        end
                    end
                end
                table.insert(anGangTab1,card)
            elseif b.gType == 52 and b.scoringFlag == true then -- ming gang // shou gang 
                local id = mjUtils.ConversionValue(b.cardsList[1].id)
                table.insert(tbl.playerData[index].card.minggangCard,id)
            elseif b.gType == 51 and b.scoringFlag == true then  -- bu gang 
                local id = mjUtils.ConversionValue(b.cardsList[1].id)
                table.insert(tbl.playerData[index].card.bugangCard,id)
            elseif b.gType == 54 and b.scoringFlag == true then  -- bu gang 
                local id = mjUtils.ConversionValue(b.cardsList[1].id)
                table.insert(tbl.playerData[index].card.bugangCard,id)
            elseif b.gType == 4 and b.scoringFlag == true then  -- peng 
                local id = mjUtils.ConversionValue(b.cardsList[1].id)
                table.insert(tbl.playerData[index].card.pengCard,id)
            elseif b.gType == 3 and b.scoringFlag == true then  -- chi
                -- 被吃牌放三张中间：targetCardId 是被吃牌 kind，cardsList 含被吃牌+两张手牌。
                -- 拆出被吃牌与两张手牌，两张手牌按 kind 升序分列两侧、中间放被吃牌(如 34万吃5万 → 3万 5万 4万)。
                -- 旧实现用 targetCardId+cardsList[1]+cardsList[2] 拼，会重复被吃牌、丢一张手牌(如吃1万显示成 1万 1万 3万)。
                local eaten = nil
                local hands = {}
                for _, v1 in ipairs(b.cardsList) do
                    if (v1.id % 100) == b.targetCardId then
                        eaten = mjUtils.ConversionValue(v1.id)
                    else
                        table.insert(hands, { kind = v1.id % 100, title = mjUtils.ConversionValue(v1.id) })
                    end
                end
                table.sort(hands, function(x, y) return x.kind < y.kind end)
                table.insert(tbl.playerData[index].card.chiCard, { hands[1].title, eaten, hands[2].title })
            end
        end
        ----------------------------------------------------------------
        anGangTab[index] = anGangTab1
        ----------------------------------------------------------------
        local handTbl = {}
        if nil ~= v.handCardIds then
            for a,b in pairs(v.handCardIds) do
                -- 直接展示手牌全部牌：自摸胡的那张已在手中；点炮胡的那张由下方对赢家补入。
                -- 之前按 huWhatCard 排除会把刻子/对子里多张同 kind 的胡牌(如 888筒)误删成 1 张 → 少牌。
                table.insert(handTbl,b)
            end
        end

        local sortFunc = function(a,b)
            if b%100 == a%100 then 
                return b > a
            else
                return b%100 > a%100
            end
        end
        table.sort(handTbl,sortFunc)

        for a,b in pairs(handTbl) do
            local id = mjUtils.ConversionValue(b)
            table.insert(tbl.playerData[index].card.handCard,id)
        end
        -- if haveHuCard == true then 
        --     local id = mjUtils.ConversionValue(msg.huWhatCard)
        --     table.insert(tbl.playerData[index].card.handCard,0)
        --     table.insert(tbl.playerData[index].card.handCard,id)
        -- end
    end

    -- 胡牌那张单独放最后，前面用 0 空位做视觉分隔，方便看出哪张胡：
    --   自摸：胡的那张已在手牌中，先移除一张再放到末尾；点炮/抢杠：手牌本就不含胡的那张，直接补到末尾。
    for k,v in pairs(msg.winnerUserIds) do
        local index = this.GetSeatCByUserId(v)
        local id = mjUtils.ConversionValue(msg.huWhatCard)
        if msg.isZimo then
            for i, card in ipairs(tbl.playerData[index].card.handCard) do
                if card == id then
                    table.remove(tbl.playerData[index].card.handCard, i)
                    break
                end
            end
        end
        table.insert(tbl.playerData[index].card.handCard,0)
        table.insert(tbl.playerData[index].card.handCard,id)
    end
    -- for k,v in pairs(msg.showdown) do
    --     local index = this.GetSeatCByUserId(v.userId)
    --     for a,b in pairs(v.penggangCards) do
    --         if b.gType == 53 then 
    --             table.insert(tbl.playerData[index].card,999)
    --             table.insert(tbl.playerData[index].card,999)
    --             table.insert(tbl.playerData[index].card,999)
    --             table.insert(tbl.playerData[index].card,b.cardsList[1].id)
    --         elseif b.gType == 51 then 
    --             for i,j in ipairs(tbl.playerData[index].card) do
    --                 if b.cardsList[1].id%100 == j%100 then 
    --                     table.insert(tbl.playerData[index].card,i,j)
    --                     break
    --                 end
    --             end
    --         elseif b.gType == 52 then 
    --             for p,t in pairs(b.cardsList) do
    --                 table.insert(tbl.playerData[index].card,t.id)
    --             end
    --             table.insert(tbl.playerData[index].card,999)
    --         else
    --             for p,t in pairs(b.cardsList) do
    --                 table.insert(tbl.playerData[index].card,t.id)
    --             end
    --             table.insert(tbl.playerData[index].card,b.targetCardId)
    --         end
    --         table.insert(tbl.playerData[index].card,0)
    --     end
    --     local haveHuCard = false

    --     local sortFunc = function(a,b)
    --         if b%100 == a%100 then 
    --             return b > a
    --         else
    --             return b%100 > a%100
    --         end
    --     end
    --     table.sort(v.handCardIds,sortFunc)

    --     for a,b in pairs(v.handCardIds) do
    --         if msg.huWhatCard ~= b then 
    --             table.insert(tbl.playerData[index].card,b)
    --         else
    --             haveHuCard = true
    --         end
    --     end
    --     table.insert(tbl.playerData[index].card,0)
    --     if haveHuCard == true then 
    --         table.insert(tbl.playerData[index].card,msg.huWhatCard)
    --     end
    -- end
    if tbl.huangzhuang == true then
        this.StartAnimation(variable.imageAnimMaBG,7)
    else
        if nil ~= tbl.mapai and #tbl.mapai >= 1 then
            for i,v in ipairs(tbl.mapai) do
                if nil ~= variable.ShowMa[i] then
                    local id = mjUtils.ConversionValue(v)
                    uiUtils.UpdatePokerSprite(id, variable.ShowMa[i].card, uiUtils.MahjongCards)
                    if this.CheckValueInTable(v, tbl.zhongma) then
                        LuaHelper.SetActive(variable.ShowMa[i].mask, false)
                    end
                end
            end
        end
        this.StartAnimation(variable.imageAnimMaBG,6)
    end
    --this.StartAnimation(variable.imageAnimMaBG,6) --2020.7.19

    local fun = function()
        Event.Brocast(JunLiMahjongEvent.ShowEndCard,tbl.playerData)
        ---------------------------------------------------------------------------------------------------------
        Event.Brocast(JunLiMahjongEvent.ShowAnGang, anGangTab)
    end
    if isReconnect then
        table.insert(reconnectCallFunTab, fun)
    else
        fun()
    end

    --Event.Brocast(JunLiMahjongEvent.ShowEndCard,tbl.playerData)
    UnityEditorLog(string.format("--------->>:%s",getTableString(tbl)))
    ------------------------------------------------------------------------------------------------------------
    --local fun = function()
    --    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRoundEndPanel",tbl)
    --end
    --if gameData.isVideo == false then
    --    this.DelayDisplay(fun,4)
    --else
    --    fun()
    --end
    -------------------------------------------------------------------------------------------------------------
    -- 每小局都弹「本轮战绩」小结算面板：非末局点「继续游戏」发 1221 关面板，服务端 6s 自动兜底开下一局；
    -- 末局 isEnding 仍走同一个小结算，点击进入大结算(1264 总结算面板)。
    this.SaveOrDestroyCoroutine(coroutine.start(this.OpenRoundEnd,tbl,immediateSettle))
end

function JunLiMahjongGamePanel.OpenRoundEnd(tbl, immediateSettle)
    -- 正常对局结算等 4s 让玩家看亮牌/马牌动画；回放(isVideo)和重连小结算(immediateSettle)不等，立即弹面板。
    if gameData.isVideo == false and not immediateSettle then
        coroutine.wait(4)
    end
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRoundEndPanel",tbl)
end

function JunLiMahjongGamePanel.CheckValueInTable(index,tab)
    for k,v in pairs(tab) do
        if v == index then 
            return true 
        end
    end
    return false
end

function JunLiMahjongGamePanel.Callback_1263(msg)
    UnityEditorLog(string.format("-----s2c----1263msg---->>:%s",getTableString(msg)))
    if 0 == msg.code then
        if nil ~= buHuaTotalCoroutine then
            coroutine.stop(buHuaTotalCoroutine)
        end
        buHuaTotalCoroutine = nil;
        buHuaTotalCoroutine = coroutine.start(this.BuHuaTotalLoop);
        --isGetcmd_1263 = true
    end
end

--function JunLiMahjongGamePanel.BuHuaTotalLoop()
--    UnityEditorLog("进入开局补花  buHuaListTotal:"..getTableString(buHuaListTotal))
--    if (nil ~= buHuaListTotal) and (nil ~= next(buHuaListTotal)) then
--        coroutine.wait(5.5 / gameData.videoSpeed); --4人要5.5秒后才能创建完手牌，所以等等吧~
--        for k,v in ipairs(buHuaListTotal) do
--            if (nil ~= v.moPaiList) and (nil ~= v.buHuaList) and (#v.buHuaList == #v.moPaiList)  then
--                buHuaList = v.buHuaList;
--                moPaiList = v.moPaiList;
--                if isBuHua == false then
--                    buHuaHandler = {} --补花完执行的函数--重置一下
--                    isBuHua = true
--                    if nil ~= buHuaCoroutine then
--                        coroutine.stop(buHuaCoroutine)
--                    end
--                    buHuaCoroutine = nil;
--                    buHuaCoroutine = coroutine.start(this.BuHuaLoop);
--                end
--                ----------------------------------------------------------------
--                local count = 0
--                while (isBuHua) do
--                    coroutine.wait(0.1 / gameData.videoSpeed);
--                    count = count + 1
--                    if count > 500 then
--                        logError("开局补牌失败 count:" .. count)
--                        break
--                    end
--                end
--                coroutine.wait(0.3/gameData.videoSpeed) --有个动作，需要出牌时，抽一张牌到右边，这里等他完成
--            end
--        end
--        UnityEditorLog("开局补花完成~")
--        buHuaListTotal = {}; --
--        coroutine.wait(1 / gameData.videoSpeed); --要5秒后才能创建完手牌，所以等等吧~
--
--        ------------------------------------重新排列一下牌-----------------
--        local sortFunc = function(a,b)
--            if b%100 == a%100 then
--                return b < a
--            else
--                return b%100 < a%100
--            end
--        end
--        table.sort(cardData.Players[1].handCard,sortFunc)
--        -------------------------------------------------------------------
--        Event.Brocast(JunLiMahjongEvent.ResetAllHandCardsPos,cardData.Players[1].handCard) --重新排列一下牌
--    end
--end

function JunLiMahjongGamePanel.BuHuaTotalLoop()
    UnityEditorLog("进入开局补花  buHuaListTotal:"..getTableString(buHuaListTotal))
    if (nil ~= buHuaListTotal) and (nil ~= next(buHuaListTotal)) then
        this.LimitsHandCards({})
        coroutine.wait(3.5 / gameData.videoSpeed); --4人要3.5秒后才能创建完手牌，所以等等吧~
        for k,v in ipairs(buHuaListTotal) do
            if (nil ~= v.moPaiList) and (nil ~= v.buHuaList) and (#v.buHuaList == #v.moPaiList)  then
                buHuaList = v.buHuaList;
                moPaiList = v.moPaiList;
                if isBuHua == false then
                    buHuaHandler = {} --补花完执行的函数--重置一下
                    isBuHua = true
                    if nil ~= buHuaCoroutine then
                        coroutine.stop(buHuaCoroutine)
                    end
                    buHuaCoroutine = nil;
                    buHuaCoroutine = coroutine.start(this.BuHuaLoop);
                end
                ----------------------------------------------------------------
                local count = 0
                while (isBuHua) do
                    coroutine.wait(0.1 / gameData.videoSpeed);
                    count = count + 1
                    if count > 500 then
                        logError("开局补牌失败 count:" .. count)
                        break
                    end
                end
                --coroutine.wait(0.3/gameData.videoSpeed) --有个动作，需要出牌时，抽一张牌到右边，这里等他完成
            end
        end
        UnityEditorLog("开局补花完成~")
        buHuaListTotal = {}; --
        coroutine.wait(0.5 / gameData.videoSpeed); --要
        ------------------------------------重新排列一下牌-----------------
        local sortFunc = function(a,b)
            if b%100 == a%100 then
                return b < a
            else
                return b%100 < a%100
            end
        end
        table.sort(cardData.Players[1].handCard,sortFunc)
        UnityEditorLog("cardData.Players[1].handCard:"..getTableString(cardData.Players[1].handCard))
        -------------------------------------------------------------------
        Event.Brocast(JunLiMahjongEvent.ResetAllHandCardsPos,cardData.Players[1].handCard) --重新排列一下牌
        this.LimitsHandCards({},true)
    else
        this.LimitsHandCards({})
        coroutine.wait(3 / gameData.videoSpeed); --4人要5.5秒后才能创建完手牌，所以等等吧~
        ------------------------------------重新排列一下牌-----------------
        local sortFunc = function(a,b)
            if b%100 == a%100 then
                return b < a
            else
                return b%100 < a%100
            end
        end
        table.sort(cardData.Players[1].handCard,sortFunc)
        UnityEditorLog("cardData.Players[1].handCard:"..getTableString(cardData.Players[1].handCard))
        -------------------------------------------------------------------
        Event.Brocast(JunLiMahjongEvent.ResetAllHandCardsPos,cardData.Players[1].handCard) --重新排列一下牌
        this.LimitsHandCards({},true)
    end

    if nil ~= createdCardList then--开局杠操作
        for k,v in ipairs(createdCardList) do
            v()
        end
        createdCardList = nil
    end
end

function JunLiMahjongGamePanel.Callback_1264(msg)
    UnityEditorLog(string.format("-----s2c----1264msg---->>:%s",getTableString(msg)))

    msg.round = variable.textRound.text
    --local tbl = {}
    --tbl.round = variable.textRound.text
    --tbl.roomId = variable.textRoomID.text
    --tbl.playerData = {}
    --for k,v in pairs(msg.totalCalculate) do
    --    local index = this.GetSeatCByUserId(v.userId)
    --    tbl.playerData[index] = {}
    --    tbl.playerData[index].userId = v.userId
    --    tbl.playerData[index].score = v.score
    --
    --    tbl.playerData[index].nickName = this.GetPlayerByUserId(v.userId).nickName
    --    tbl.playerData[index].headIcon = this.GetPlayerByUserId(v.userId).headIcon
    --
    --    tbl.playerData[index].zimoNum = v.zimoTimes
    --    tbl.playerData[index].dianpaohuNum = v.dianganghuTimes
    --    tbl.playerData[index].zhongmaNum = 0
    --    tbl.playerData[index].gangNum = 0
    --    if msg.give ~= nil then
    --        local tmp = this.SplitString(msg.give,",")
    --        tbl.playerData[index].maquan = tonumber(tmp[2])
    --    else
    --        tbl.playerData[index].maquan = 0
    --    end
    --end
    if nil ~= isEnding and isEnding == true then 
        --gameEndData = tbl
        gameEndData = msg
    else
        gameEndData = {}
        Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGameEndPanel",msg)
    end
end

function JunLiMahjongGamePanel.Callback_1265(msg)
    UnityEditorLog(string.format("-----s2c----1265msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        LuaHelper.SetActive(variable.btnTing, false)
    else
        isTing = false
        this.LimitsHandCards({},true)
        this.ShowTingHuCards()
    end
end

function JunLiMahjongGamePanel.Callback_1266(msg)
    UnityEditorLog(string.format("-----s2c----1266msg---->>:%s",getTableString(msg)))
    if nil ~= msg.userId then
        local seatC = this.GetSeatCByUserId(msg.userId)
        if 1 == seatC then
            this.LimitsHandCards({})
            if (nil ~= gameData) and (nil ~= gameData.ruleInfo) and (gameData.ruleInfo.tanpai) then
                if (gameData.isVideo == false) then
                    cmd_1224.request()
                end
            else
                UnityEditorLog("JunLiMahjongGamePanel.Callback_1266(msg) gameData:"..getTableString(gameData))
                UnityEditorLog("JunLiMahjongGamePanel.Callback_1266(msg) ruleInfo:"..getTableString(gameData.ruleInfo))
            end
        else

        end
        local player = this.GetPlayerByUserId(msg.userId)
        player:ShowTing(true)
    end
end

function JunLiMahjongGamePanel.Callback_1271(msg)
    UnityEditorLog(string.format("-----s2c----1271msg---->>:%s",getTableString(msg)))
    if msg.code ~= 0 then 
        return 
    end
    this.ReturnMainPanle()
end


function JunLiMahjongGamePanel.Callback_1281(msg)
    UnityEditorLog(string.format("-----s2c----1281msg---->>:%s",getTableString(msg)))
    gameData.laizi = nil 
    if msg.code == 119 then 
        -- Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="房间不存在或者已解散", time = 3})
        this.ReturnMainPanle()
        return
    end

    if msg.code ~= 0 then 
        return 
    end
    -----------------------------------------关闭所有的定时器和协程---------------------------------------------
    this.DelayDisplay()
    this.SaveOrDestroyCoroutine()
    ------------------------------------------------------------------------------------------------------------
    this.RestUI() --把所有界面关闭了~

    for i = 1, 4 do
        tblClientPlayers[i]:SetNoBody()
    end
    ------------------------------------补花停止------------------------------------------------------
    if nil ~= buHuaTotalCoroutine then
        coroutine.stop(buHuaTotalCoroutine)
    end
    buHuaTotalCoroutine = nil;
    if nil ~= buHuaCoroutine then
        coroutine.stop(buHuaCoroutine)
    end
    buHuaCoroutine = nil;

    buHuaListTotal = {};   --有花牌的玩家等待补牌的（开局补花的情况处理）
    buHuaList = {};   --需要移除的花牌
    moPaiList = {};   --移除花后补的牌
    isBuHua = false;  --当前是否补花状态
    buHuaHandler = {};
    ----------------------------------------显示马牌的隐藏-------------------------------------------------
    for i=1,16 do
        LuaHelper.SetActive(variable.ShowMa[i].card,false)
        LuaHelper.SetActive(variable.ShowMa[i].mask,true)
    end
    LuaHelper.SetActive(variable.imageAnimMaBG,false)
    -----------------------------------------听牌内容的关闭---------------------------------------------------
    isTing = false
    gameData.isTing = false
    tingFun = nil
    this.LimitsHandCards({},true)
    this.HintsHandCards({},true)
    LuaHelper.SetActive(variable.btnCancelTing, false)
    LuaHelper.SetActive(variable.btnTing, false)
    this.ShowTingHuCards()
    Event.Brocast(JunLiMahjongEvent.ShowAllCards);
    -----------------------------------------------------------------------------------------------------------
    isReconnect = true
    reconnectCallFunTab = {}
    -----------------------------------------------------------------------------------------------------------
    cardData.Reset()
    Event.Brocast(JunLiMahjongEvent.ClearDesk)
    -----------------------------------------------------------------------------------------------------------
    -- 【重连Bug】清空出牌门禁，防旧局的 isWaitPlay/isFromMoPai 残留：若重连前自己正轮到出牌(isWaitPlay=true)，
    -- 而重连后已轮到对手，旧 true 会残留导致自己还能拖牌打出(服务端拒「未轮到你出牌」)。这里先归零，
    -- 后续 SetReConnect 仅在 chupaiUserId==自己时才重新置 true。
    isWaitPlay = false
    isFromMoPai = false
    currentUserId = nil
    this.SaveOrDestroyCoroutine(coroutine.start(this.RequestRoomInfo,msg))
end

function JunLiMahjongGamePanel.Callback_1294(msg)
    UnityEditorLog(string.format("-----s2c----1294msg---->>:%s",getTableString(msg)))
    gameData.laizi = nil 
    if msg.code == 119 then 
        -- Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="房间不存在或者已解散", time = 3})
        this.ReturnMainPanle()
        return
    end

    if msg.code ~= 0 then 
        return 
    end
    -----------------------------------------关闭所有的定时器和协程---------------------------------------------
    this.DelayDisplay()
    this.SaveOrDestroyCoroutine()
    ------------------------------------------------------------------------------------------------------------
    this.RestUI() --把所有界面关闭了~

    for i = 1, 4 do
        tblClientPlayers[i]:SetNoBody()
    end
    ------------------------------------补花停止------------------------------------------------------
    if nil ~= buHuaTotalCoroutine then
        coroutine.stop(buHuaTotalCoroutine)
    end
    buHuaTotalCoroutine = nil;
    if nil ~= buHuaCoroutine then
        coroutine.stop(buHuaCoroutine)
    end
    buHuaCoroutine = nil;

    buHuaListTotal = {};   --有花牌的玩家等待补牌的（开局补花的情况处理）
    buHuaList = {};   --需要移除的花牌
    moPaiList = {};   --移除花后补的牌
    isBuHua = false;  --当前是否补花状态
    buHuaHandler = {};
    ----------------------------------------显示马牌的隐藏-------------------------------------------------
    for i=1,16 do
        LuaHelper.SetActive(variable.ShowMa[i].card,false)
        LuaHelper.SetActive(variable.ShowMa[i].mask,true)
    end
    LuaHelper.SetActive(variable.imageAnimMaBG,false)
    -----------------------------------------听牌内容的关闭---------------------------------------------------
    isTing = false
    gameData.isTing = false
    tingFun = nil
    this.LimitsHandCards({},true)
    this.HintsHandCards({},true)
    LuaHelper.SetActive(variable.btnCancelTing, false)
    LuaHelper.SetActive(variable.btnTing, false)
    this.ShowTingHuCards()
    Event.Brocast(JunLiMahjongEvent.ShowAllCards);
    -----------------------------------------------------------------------------------------------------------
    isReconnect = true
    reconnectCallFunTab = {}
    -----------------------------------------------------------------------------------------------------------
    cardData.Reset()
    Event.Brocast(JunLiMahjongEvent.ClearDesk)
    -----------------------------------------------------------------------------------------------------------
    -- 【重连Bug】清空出牌门禁，防旧局的 isWaitPlay/isFromMoPai 残留：若重连前自己正轮到出牌(isWaitPlay=true)，
    -- 而重连后已轮到对手，旧 true 会残留导致自己还能拖牌打出(服务端拒「未轮到你出牌」)。这里先归零，
    -- 后续 SetReConnect 仅在 chupaiUserId==自己时才重新置 true。
    isWaitPlay = false
    isFromMoPai = false
    currentUserId = nil
    this.SaveOrDestroyCoroutine(coroutine.start(this.RequestRoomInfo,msg))
end

function JunLiMahjongGamePanel.SetReConnect(msg)
    if msg.RoomInfo ~= nil then
        gameData.clubId = msg.RoomInfo.clubId
        gameData.roomId = msg.RoomInfo.roomId 
        gameData.timeout = msg.RoomInfo.timeout 
        gameData.SetRuleInfo(msg.RoomInfo.ruleInfo)
        gameData.ruleInfo = msg.RoomInfo.ruleInfo
        gameData.chahuaTimeout = msg.chahuaTimeout		--插花的时间
        gameData.roomType = msg.RoomInfo.roomType
        for key,v in ipairs(msg.RoomInfo.playerInfo) do
            local player = {SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status , Sex = v.sex ,Score = v.score ,OnlineStatus = v.onlineStatus,longitude = v.longitude,latitude = v.latitude,ip = v.ip,tingpai = v.tingpai,chahua = v.chahua,trusteeship = v.trusteeship,lianzhuangTimes = v.lianzhuangTimes}
            gameData.playerInfoByUserId[tostring(v.userId)] = player 
            gameData.playerInfoBySeatId[tostring(v.sitDownIndex)] = player 
        end
        gameData.IsOnRoom = true
        -- if IsPanelActive("JunLiMahjongDeskPanel") then 
        --     Event.Brocast(GameEvent.CloseUI, "JunLiMahjongDeskPanel")
        -- end
        this.ShowViewByArgs(msg.RoomInfo)
    end
    if msg.roomStatus == 0 then 
        --LuaHelper.SetActive(variable.btnShare,true)
    end

    if msg.roomStatus > 1 then 
        LuaHelper.SetActive(variable.imageUnDissolve, false) 
        LuaHelper.SetActive(variable.imageUnReturn,false)
    end

    LuaHelper.SetActive(variable.imageLaiZi,false)
    if nil ~= next(msg.laizi) then 
        gameData.laizi = {}
        for k,v in pairs(msg.laizi) do
            table.insert(gameData.laizi,mjUtils.ConversionValue(v))
        end
        local id = gameData.laizi[1]
        uiUtils.UpdatePokerSprite(id,variable.imageLaiZi,uiUtils.MahjongCards)
        variable.imageLaiZi.transform.localPosition = Vector3.New(613, 473, 0)
        LuaHelper.SetActive(variable.imageLaiZi,true)
    end

    if msg.roomStatus == 2 then 
        -- msg.CardInfo.others  msg.CardInfo.chupaiUserId    msg.CardInfo.cardPoolSize
        LuaHelper.SetActive(variable.imageUnDissolve, false) 
        LuaHelper.SetActive(variable.imageUnReturn,false)
        gameData.IsStartGame = true
        
        if msg.CardInfo.cardPoolSize ~= nil and msg.CardInfo.cardPoolSize ~= 0 then 
            variable.textSurplus.text = tostring(msg.CardInfo.cardPoolSize) .. "张"
        end

        local zhuangSeatC = this.GetSeatCByUserId(msg.RoomInfo.currentBankerUid)
        currentUserId = msg.CardInfo.chupaiUserId
        local seatCOp = this.GetSeatCByUserId(msg.CardInfo.chupaiUserId)

        Event.Brocast(JunLiMahjongEvent.Initialization,zhuangSeatC)
        -- 【重连Bug·吃碰牌与手牌重叠】此处原用 coroutine.start 延迟一帧执行 ReConnectCreateCard，
        -- 与上面的 Initialization(ClearDesk 清桌)之间留出一帧窗口：期间若有 1232 摸牌/出牌/吃/碰广播插入，
        -- 会往 handCardsTbl/groupCardsTbl 追加残留牌，ReConnectCreateCard 再 append 重建就翻倍 → 重叠。
        -- 现在 ReConnectCreateCard 已无 coroutine.wait(纯同步)，直接同步调用，清桌与重建在同一帧原子完成，
        -- 不给任何广播插进来覆盖的机会(与「杀app冷启动」一致，冷启动重连反而正常)。
        this.ReConnectCreateCard(msg,seatCOp)

        Event.Brocast(JunLiMahjongEvent.ZhuanPan,seatCOp,0)
        
        -- for i=1,4 do
        --     tblClientPlayers[i]:StopCountDown()
        -- end
        local player = this.GetPlayerByUserId(msg.CardInfo.chupaiUserId)
        player:StartCountDown(this.CallBack_CountDown)

        if seatCOp == 1 then 
            isWaitPlay = true
            isFromMoPai = true
        end

        if nil ~= msg.CardInfo.actions then
            this.Callback_1258(msg.CardInfo)
        end

        -- 【重连OK标志残留修复】对局中(roomStatus==2)重连后,所有玩家头像旁的"准备(OK)"标志必须隐藏——
        -- 它只在开局前点准备时显示,发牌后就该消失。重连重建玩家时若服务端 status 残留或本地遗留会错误显示两家都带 OK。
        for _, pl in ipairs(tblClientPlayers) do
            pcall(function() pl:UpDateReadyInfo(false) end)
        end

        -- 【重连倒计时同步】用服务端下发的本回合真实剩余秒数接着倒数,避免重连方从头满 20s、而对家只剩 10s,
        -- 两端倒计时打架(重连方等自己走完才打,对家被迫干等)。必须放在 Callback_1258 之后——1258 内部会把
        -- 倒计时重置为满 20s,这里用剩余秒数最后覆盖掉,才是本回合真实剩余时间。
        if msg.CardInfo.turnRemainSec ~= nil and msg.CardInfo.turnRemainSec > 0 then
            this.Countdown(msg.CardInfo.turnRemainSec)
        end
    else
        --------------------------------------------重连应该这里是最后执行的了----------------------
        isReconnect = false
        for k,v in ipairs(reconnectCallFunTab) do
            v()
        end
        reconnectCallFunTab = {}
        ---------------------------------------------------------------------------------------------
    end

    if nil ~= msg.CalculateInfo and msg.status ~= nil and msg.status ~= 1 then
        -- 重连落在小结算窗口：传 immediateSettle=true，直接弹「本轮战绩」面板，不走 4s 亮牌等待。
        this.Callback_1261(msg.CalculateInfo, true)
    end
    if nil ~= msg.info_vote then 
        this.Callback_1243(msg.info_vote)
    end

    --------------------------------------------------------------------------------
    if msg.RoomInfo and msg.RoomInfo.currentBaNo > 0 and 1 == isDissolve then
        LuaHelper.SetActive(variable.imageUnDissolve, true) 
        LuaHelper.SetActive(variable.imageUnReturn,false)
    end
end


function JunLiMahjongGamePanel.RequestRoomInfo(ReConnectMsg)
    -- 【修复】原逻辑先发 HTTP 7705(mahjong.room.GetGameInfo_createRoomSetting.shtml) 拉 roomData，
    -- 成功才 SetReConnect 重建牌桌。该 HTTP 是旧麻将后端遗留接口，Go 服务器(大阪/深圳)无 7705 端口，
    -- www.error 恒真 → SetReConnect 永不执行 → 重连后 3D 牌桌/桌布不重建("桌布资源消失")。
    -- 现在 1281 WS 快照(info_room/info_card)已含重建所需全部数据(1281.lua 已映射为 RoomInfo/CardInfo)，直接重建。
    this.SetReConnect(ReConnectMsg)
end

function JunLiMahjongGamePanel.ReConnectCreateCard(msg,indexSeat)
    -- 重连直接重建手牌,不走开局发牌动画;置 hasDealt 防止后续1253触发重发牌
    hasDealt = true
    -- UnityEditorLog("JunLiMahjongGamePanel.ReConnectCreateCard++++++++++++++++++++++++++++++")
    -- UnityEditorLog(getTableString(gameData))
    -- UnityEditorLog("+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++")
    -- UnityEditorLog(msg.CardInfo.cardPoolSize)
    gameData.ruleInfo.cardNum = 144
    --Event.Brocast(JunLiMahjongEvent.ReconnectStackCard,gameData.ruleInfo.cardNum,msg.CardInfo.cardPoolSize) --屏蔽牌墙 --2020.12.15
    -- 【重连Bug·手牌数据没更新】此处 coroutine.wait(0.1) 会让重建协程挂起 0.1s，期间主线可能处理
    -- 第二条 1281 重连快照(客户端多条入口都会发 1281)或后续 1232 摸牌广播，导致 cardData 被二次 Reset /
    -- 旧协程被 SaveOrDestroyCoroutine 中止，最终手牌停留在「吃牌前」的旧快照(16 张而非吃牌后的 13 张)。
    -- 去掉挂起，让整段手牌+副露重建在同一帧同步完成(原子化)，不给别的重连/广播插进来覆盖的机会。
    gameData.huaList = {}
    -- 【防御性修复·重连局部出错不拖垮全局/isReconnect 不再死锁】此前任何一家的手牌/副露重建中途
    -- 报 Lua 运行时错误(如 GetSeatCByUserId 查不到座位返回 nil 再用于索引)，整个 for 循环会直接
    -- 中断退出本函数——① 排在后面还没处理到的玩家(可能正是自己的手牌，或对手公共区的弃牌堆)就再
    -- 也不会被重建("自己手牌没更新到最新"/"托管打的牌公共区域没显示")；② 更严重的是函数末尾
    -- "isReconnect=false + 清空 reconnectCallFunTab"也执行不到——isReconnect 永久卡在 true，
    -- 之后整局的 Callback_1232/1257/1207/1261(摸打/转盘/托管/小结算广播)全部被吞进这个永不会再被
    -- 清空的队列，表现为"这次重连之后，后面全程持续少牌/乱牌"。
    -- 现在按"每个玩家一个 pcall"隔离：某一家重建出错只影响这一家，不影响其他玩家，也保证 for 循环
    -- 一定能走完、函数末尾的收尾逻辑一定会执行到。外层再包一个 pais 内部 pcall：同一家内某一条副露
    -- (吃/碰/杠)数据有问题，也不该连累同一家后面的副露或"弃牌堆(gType==2)"重建不出来。
    for k,v in pairs(msg.CardInfo.others) do
        local ok, err = pcall(function()
            local seatC = this.GetSeatCByUserId(v.userId)

            -----------------------------------------------------------------------------------------------------
            gameData.huaList[seatC] = {}
            if nil ~= v.huaCards then
                local tbl = this.SplitString(v.huaCards,",")
                -- 【重连Bug】内层 for 变量 v 遮蔽了外层 for k,v(玩家信息)，导致后面 Callback_1252(v)/v.pais/
                -- v.handCardSize 拿到的是「最后一朵花牌的字符串」而非玩家对象 → 手牌不重建(打不了牌)/副露不重建/
                -- 对手手牌数为 nil(数据乱)。改局部变量 huaCard 避免遮蔽。
                for _, huaCard in ipairs(tbl) do
                    table.insert(gameData.huaList[seatC], tonumber(huaCard))
                end
            end
            -------------------------------------------------------------------------------------------------------

            --tblClientPlayers[seatC].score = v.score
            --tblClientPlayers[seatC]:UpDateScore()
            if seatC == 1 then
                this.Callback_1252(v)
                UnityEditorLog("-----------------------------------")
                UnityEditorLog(indexSeat)
                Event.Brocast(JunLiMahjongEvent.ReconnectHandCard,seatC,0,indexSeat)
            else
                Event.Brocast(JunLiMahjongEvent.ReconnectHandCard,seatC,v.handCardSize)
            end
            -- 【重连Bug·手牌数据没更新】同上，去掉这条 coroutine.wait(0.1)：它把「重建手牌(Callback_1252)」和
            -- 「重建副露(pais 循环)」拆成两段，中间窗口若插进第二条 1281 或 1232，副露/手牌会重建到旧快照上。
            for p,t in pairs(v.pais) do
                local okMeld, errMeld = pcall(function()
                    local card = {}
                    if t.listIds ~= nil and t.listIds ~= "" then
                        local tbl = this.SplitString(t.listIds,",")
                        for _, meldCard in ipairs(tbl) do
                            table.insert(card, tonumber(meldCard))
                        end
                    end

                    local cardId = 0
                    if t.targetCardId ~= nil and t.targetCardId ~= "" then
                        local tbl = this.SplitString(t.targetCardId,",")
                        cardId = tonumber(tbl[1])
                    end

                    if t.gType == 4 then
                        --peng
                        local fromSeat = this.GetSeatCByUserId(t.targetId)
                        Event.Brocast(JunLiMahjongEvent.PengCard,seatC,fromSeat,card,cardId,0)
                    elseif t.gType == 3 then
                        local fromSeat = this.GetSeatCByUserId(t.targetId)
                        Event.Brocast(JunLiMahjongEvent.ChiCard,seatC,fromSeat,card,cardId,0)
                    elseif t.gType == 51 then
                        --bugang
                        Event.Brocast(JunLiMahjongEvent.BuGang,seatC,card,0)
                    elseif t.gType == 52 then
                        --minggang
                        local fromSeat = this.GetSeatCByUserId(t.targetId)
                        Event.Brocast(JunLiMahjongEvent.MingGang,seatC,fromSeat,card,cardId,0)
                    elseif t.gType == 53 then
                        --angang
                        Event.Brocast(JunLiMahjongEvent.AnGang,seatC,card,0)
                    elseif t.gType == 2 then
                        for i,j in pairs(card) do
                            local tmp = this.CheckCardIsOperation(j,msg.CardInfo.others)
                            if tmp == false then
                                Event.Brocast(JunLiMahjongEvent.Discard,seatC,j,0)
                            end
                        end
                    end
                    -- coroutine.wait(0.1)
                end)
                if not okMeld then
                    UnityEditorLog(string.format("[重连Bug·副露重建出错,已跳过] userId=%s gType=%s err=%s",
                        tostring(v.userId), tostring(t and t.gType), tostring(errMeld)))
                end
            end
        end)
        if not ok then
            UnityEditorLog(string.format("[重连Bug·单家重建出错,已跳过] userId=%s err=%s", tostring(v and v.userId), tostring(err)))
        end
    end
    -- 同样 pcall 保护：ShowHuaPaiList/报听解锁出错不该让下面"isReconnect=false + 清空死锁队列"
    -- 执行不到(那才是最致命的——后面整局广播全部被吞)。
    local okTail, errTail = pcall(function()
        this.ShowHuaPaiList()
        -- 【报听重连解锁】报听后 ShowViewByArgs 会 LimitsHandCards({}) 整手锁死；若重连时正好轮到自己
        -- 出牌(刚摸牌未打)，服务端只允许打刚摸到的那张(lastDrawnCardId，完整牌ID)，这里只解锁该张。
        -- 否则整手点不动，只能干等 ~20s 被系统托管代打——即用户反馈的「重连后卡住/牌数据乱」。
        if isTing and msg.CardInfo.currentActor == userData.ID
            and msg.CardInfo.lastDrawnCardId ~= nil and msg.CardInfo.lastDrawnCardId ~= 0 then
            this.LimitsHandCards({msg.CardInfo.lastDrawnCardId}, false)
        end
    end)
    if not okTail then
        UnityEditorLog(string.format("[重连Bug·收尾出错,已跳过] err=%s", tostring(errTail)))
    end
    --------------------------------------------重连应该这里是最后执行的了-------------------------------------------------
    isReconnect = false
    for k,v in ipairs(reconnectCallFunTab) do
        v()
    end
    reconnectCallFunTab = {}
    ---------------------------------------------------------------------------------------------
end

function JunLiMahjongGamePanel.CheckCardIsOperation(card,tbl)
    -- 【重连Bug·弃牌堆多牌】判断该弃牌的「整牌ID」是否已落入某家副露(吃/碰/明杠)，落入=已被拿走,不渲染进弃牌堆。
    -- 服务端 playerMelds 把「被拿走的牌」拆到 targetCardId(完整牌ID)，手牌放 listIds；暗杠/补杠无被拿牌，
    -- targetCardId 是 kind(会误判 copy0 的弃牌)，故只对吃(3)/碰(4)/明杠(52)检查 targetCardId。
    -- 须跳过 gType==2(弃牌堆自身那条 listIds 含所有弃牌,会误判全为已操作)。
    for k,v in pairs(tbl) do
        for p,t in pairs(v.pais) do
            if t.gType ~= 2 then
                if t.listIds ~= nil and t.listIds ~= "" then
                    local ids = this.SplitString(t.listIds,",")
                    for _, id in ipairs(ids) do
                        if tonumber(id) == tonumber(card) then
                            return true
                        end
                    end
                end
                if (t.gType == 3 or t.gType == 4 or t.gType == 52)
                    and t.targetCardId ~= nil and t.targetCardId ~= "" then
                    if tonumber(t.targetCardId) == tonumber(card) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

function JunLiMahjongGamePanel.CallbackLogin(msg)
    UnityEditorLog(string.format("-----JunLiMahjongGamePanel.CallbackLogin---->>:%s",getTableString(msg)))
    if msg.roomId ~= nil and msg.roomId ~= "" then
        this.RequestReconnectSnapshot()
        ----------------------------------------下面重置数据放回返回1281后-------------------------------------------------------
        --this.RestUI()
        --for i = 1, 4 do
        --    tblClientPlayers[i]:SetNoBody()
        --end
        --if nil ~= buHuaTotalCoroutine then
        --    coroutine.stop(buHuaTotalCoroutine)
        --end
        --buHuaTotalCoroutine = nil;
        --if nil ~= buHuaCoroutine then
        --    coroutine.stop(buHuaCoroutine)
        --end
        --buHuaCoroutine = nil;
        --
        --buHuaListTotal = {};   --有花牌的玩家等待补牌的（开局补花的情况处理）
        --buHuaList = {};   --需要移除的花牌
        --moPaiList = {};   --移除花后补的牌
        --isBuHua = false;  --当前是否补花状态
        --buHuaHandler = {};
        --
        --for i=1,16 do
        --    LuaHelper.SetActive(variable.ShowMa[i].card,false)
        --    LuaHelper.SetActive(variable.ShowMa[i].mask,true)
        --end
        ----------------------------------------------------------------------------------------------
        --isTing = false
        --tingFun = nil
        --this.LimitsHandCards({},true)
        --this.HintsHandCards({},true)
        --LuaHelper.SetActive(variable.btnCancelTing, false)
        --LuaHelper.SetActive(variable.btnTing, false)
        --this.ShowTingHuCards()
        --Event.Brocast(JunLiMahjongEvent.ShowAllCards);
        -----------------------------------------------------------------------------------------------
        --LuaHelper.SetActive(variable.imageAnimMaBG,false)
        -----------------------------------------------------------------------------------------------
        --this.DelayDisplay()
        --this.SaveOrDestroyCoroutine()
        ------------------------------------------------------------------------------------------------
    else
        --local fun = function()
        --    this.ReturnMainPanle()
        --end
        --if globalData.ReconnectLogin then   --如果出现重连的时候，等待重连完成再返回大厅，延迟的时间需要大于延迟设置重连完成的时间
        --    --local timer = Timer.New(fun, 1, 1, false)
        --    --timer:Start()
        --    this.DelayDisplay(fun,1)
        --else
        --    fun()
        --end

        this.ReturnMainPanle()
    end
end

function JunLiMahjongGamePanel.GameEnd()
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGameEndPanel",gameEndData) 
end

function JunLiMahjongGamePanel.GCVoiceOnJoinRoomComplete(msg)
    LuaHelper.GetGCloudVoiceManager():ApplyMessageKey(5000)
end

function JunLiMahjongGamePanel.GCVoiceOnApplyMessageKeyComplete(msg)
    -- canUseRecordVoice = true
    LuaHelper.GetGCloudVoiceManager():SetMaxMessageLength(10000)
end

function JunLiMahjongGamePanel.GCVoiceOnUploadReccordFileComplete(msg)
    cmd_1017.request(4,msg.fileid)
    --LuaHelper.GetGCloudVoiceManager():DownloadRecordedFile(msg.fileid,Util.DataPath.."download.dat",60000)
end

function JunLiMahjongGamePanel.GCVoiceOnDownloadRecordFileComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local player = this.GetPlayerByUserId(tblVoice[msg.filepath])
        if nil ~= player then
            -- player:Talking(true)
        end
    end
    LuaHelper.GetGCloudVoiceManager():PlayRecordedFile(msg.filepath)
end

function JunLiMahjongGamePanel.GCVoiceOnPlayRecordFilComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local player = this.GetPlayerByUserId(tblVoice[msg.filepath])
        if nil ~= player then
            -- player:Talking(false)
        end
        tblVoice[msg.filepath] = nil
    end
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX,{})
    for i = 1,4 do
        LuaHelper.SetActive(tblClientPlayers[i].imageTalking, false) 
    end
end


