---
--- Created by Tool
--- DateTime: 2020-4-1
--- Des:
---

require "Common.define"
require "Logic.ObjectPool"
local Event = require "events"
local uutil = require "Util.UiUtils"
local json = require "cjson"
local userData = require "Common.UserData"
local localDataUtils = require "Util.LocalDataUtils"
local luaAppConfig = require "Common.LuaAppConfig"
local baoZiData = require "Logic.BaoZi.BaoZiData"
local shareUtils = require "Util.ShareUtils"
local cmd_login = require "Network.cmd.login"
local cmd_1037 = require "Network.cmd.1037" --聊天
local cmd_1402 = require "Network.cmd.BaoZi.1402" --刷新回合
local cmd_1403 = require "Network.cmd.BaoZi.1403" --在线离线
local cmd_1405 = require "Network.cmd.BaoZi.1405" --加入房间
local cmd_1408 = require "Network.cmd.BaoZi.1408" --离开房间
local cmd_1410 = require "Network.cmd.BaoZi.1410" --抢庄
local cmd_1411 = require "Network.cmd.BaoZi.1411" --设置有效座位
local cmd_1412 = require "Network.cmd.BaoZi.1412" --搓牌
local cmd_1413 = require "Network.cmd.BaoZi.1413" --结算
local cmd_1414 = require "Network.cmd.BaoZi.1414" --重新连接
local cmd_1415 = require "Network.cmd.BaoZi.1415" --选庄
local cmd_1416 = require "Network.cmd.BaoZi.1416" --亮牌
local cmd_1417 = require "Network.cmd.BaoZi.1417" --总结算
local cmd_1418 = require "Network.cmd.BaoZi.1418" --买牌
local cmd_1419 = require "Network.cmd.BaoZi.1419" --开始(允许)买牌
local cmd_1420 = require "Network.cmd.BaoZi.1420" --其他人重新连接
local cmd_1421 = require "Network.cmd.BaoZi.1421" --运行抢庄(开始抢庄)
local cmd_1423 = require "Network.cmd.BaoZi.1423" --玩家上分
local ReconnectGate = require "Common.ReconnectGate"
local bzGate = ReconnectGate.New({timeoutSec = 8})
local ActionId = require "Common.ActionId"
local bzPendingActions = {}
local transform
local gameObject
local luaBehaviour

BaoZiGamePanel = {}
local this = BaoZiGamePanel
local bzReconnecting = false
local function bzBeginReconnect()
    if not bzGate:TryBegin() then
        return false
    end
    bzReconnecting = true
    return true
end
local function bzEndReconnect()
    bzGate:End()
    bzReconnecting = false
    -- 延迟0.2秒关闭遮罩，解决异步加载时IsPanelActive检测不到导致遮罩关不掉的问题，且满足只显示1秒左右的需求
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2, 1, false):Start()
end
local this = BaoZiGamePanel

--房间各种控件
local croom_roomId_txt  --房间号文本
local croom_round_txt  --局数文本
local croom_playerNum_txt  --玩家数量文本
local croom_roomInfo_txt  --房间信息小字部分文本
local croom_countdown_Img  --局数图片
local croom_countdown_Txt  --局数文本
--房间各种信息
local croom_currRound  --当前局数
local croom_playerNum  --玩家数量
local croom_roomId  --房间号
local croom_maxRound  --最大局数
local croom_roomCardType  --房卡支付类型
local croom_minPlayerNum  --玩家最小数量
local croom_maxPlayerNum  --玩家最大数量
local croom_bankerMode  --庄家类型
local croom_bankerScore  --上庄分数
local croom_baseScore  --底分
local croom_minScore  --最低发牌分数
local croom_water  --扣水
local croom_isconnect  --是否已经重连
local croom_inGame  --本桌是否在牌局进行中(抢庄~结算):进行中不允许中途退出(对齐吓牌)
local croom_clubId  --俱乐部id
local croom_token  --token
local croom_roomClubId --邀请玩家的id
local seats  --发牌的座位

--入场按键
-- local WeChat_Btn  --微信
-- local XianLiao_Btn			--闲聊
local Invite_Btn  --邀请在想人员
local CopyRoomInfo_Btn  --复制房间号

local calculate_msg  --总结算信息
--界面各种控件
local players  --玩家
local buttons  --按钮
local countdownTimer  --倒计时
local replayCo  --战绩回放协程
-- 防止重连时 ShowUI 复用已存在的面板重复触发 OnEnableView 导致 Event.AddListener 叠加注册
-- (与 XiaPaiGamePanel.lua/ShengSiDuGamePanel.lua 的 listenersAdded 方案保持一致)。
local listenersAdded = false
local Desktops  --牌桌
local Chat_Btn --聊天按键
local Video_Btn  --语音聊天
local Voice  --声音
local Image_Frame  --聊天进度框
local KeepBanker_Btn  --抢庄
local NotBanker_Btn  --不当庄
local Ready_Txt  --提示按键
local Gold_Pre  --金币(做动画用,没其他用途)
local Gold_List  --金币集合(记得销毁)
local pokers_return  --牌待回归的数据(结算时庄家的牌中间展示，通过这里的数据将展示的牌进行还原)
local BuyCard1_Btn  --买1张牌
local BuyCard2_Btn  --买2张牌

-- 豹子牌节点标准布局缓存:结算/重连会移动真实牌节点，后续发牌必须回到预制体初始位置
local function bzRectOf(rect)
    if rect == nil then
        return nil
    end
    if rect.transform ~= nil then
        return rect.transform
    end
    return rect
end

local function snapshotBzRect(rect)
    local tf = bzRectOf(rect)
    if tf == nil then
        return nil
    end
    local siblingIndex = nil
    pcall(function()
        siblingIndex = tf:GetSiblingIndex()
    end)
    return {
        localPosition = Vector3.New(tf.localPosition.x, tf.localPosition.y, tf.localPosition.z),
        sizeDelta = Vector2.New(tf.sizeDelta.x, tf.sizeDelta.y),
        localScale = Vector3.New(tf.localScale.x, tf.localScale.y, tf.localScale.z),
        localEulerAngles = Vector3.New(tf.localEulerAngles.x, tf.localEulerAngles.y, tf.localEulerAngles.z),
        siblingIndex = siblingIndex
    }
end

local function restoreBzRect(rect, snapshot, active)
    local tf = bzRectOf(rect)
    if tf == nil or snapshot == nil then
        if rect ~= nil and active ~= nil then
            LuaHelper.SetActive(rect, active)
        end
        return
    end
    tf.localPosition = Vector3.New(snapshot.localPosition.x, snapshot.localPosition.y, snapshot.localPosition.z)
    tf.sizeDelta = Vector2.New(snapshot.sizeDelta.x, snapshot.sizeDelta.y)
    tf.localScale = Vector3.New(snapshot.localScale.x, snapshot.localScale.y, snapshot.localScale.z)
    tf.localEulerAngles = Vector3.New(snapshot.localEulerAngles.x, snapshot.localEulerAngles.y, snapshot.localEulerAngles.z)
    if snapshot.siblingIndex ~= nil then
        pcall(function()
            tf:SetSiblingIndex(snapshot.siblingIndex)
        end)
    end
    if active ~= nil then
        LuaHelper.SetActive(rect, active)
    end
end

local function resetBzSeatCardLayout(index, showCards, hidePoint)
    if not players or not players[index] then
        return
    end
    local p = players[index]
    local defs = p.bzCardDefaults
    if defs ~= nil then
        restoreBzRect(p.poker1_Img, defs.poker1, showCards)
        restoreBzRect(p.poker2_Img, defs.poker2, showCards)
        -- Lua 的 and/or 不能用来表达 false 参数；点数隐藏必须在下面显式 SetActive(false)。
        restoreBzRect(p.point_Img, defs.point, nil)
        restoreBzRect(p.pointBlack_Img, defs.pointBlack, nil)
    else
        if p.poker1_Img then LuaHelper.SetActive(p.poker1_Img, showCards) end
        if p.poker2_Img then LuaHelper.SetActive(p.poker2_Img, showCards) end
    end
    if hidePoint then
        if p.point_Img then LuaHelper.SetActive(p.point_Img, false) end
        if p.pointBlack_Img then LuaHelper.SetActive(p.pointBlack_Img, false) end
    end
end

local function resetBzAllSeatCardLayouts(showCards, hidePoint)
    if not players then
        return
    end
    for i = 1, #players do
        resetBzSeatCardLayout(i, showCards, hidePoint)
    end
end

local function bzSeatInList(seatList, seat)
    if not seatList then
        return false
    end
    for _, v in pairs(seatList) do
        if v == seat then
            return true
        end
    end
    return false
end

---@type table key:语音文件路径,value:位置
local tblVoice
---@type number 语音计时器
local voiceTimer

--回放用的计时器
local replayTimer = nil
--回放用的速度
local apeed = nil
-- 回放刷新函数
local replayFunction = nil
-- 是否总结算
local isAllCal
-- 播放动画的Timer
local playImgTimers
-- 播放动画的集合
local preTab = {} --预制体
local objPool = {} --预制体对象池
local Face  --表情
local chatCoolTab  --消息时间戳
local UploadLog_Btn
local emoji --是否可以互动表情

--启动事件--
function BaoZiGamePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function BaoZiGamePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    if listenersAdded then
        UnityEditorLog("BaoZiGamePanel.OnEnableView ignored duplicate listeners")
        return
    end
    listenersAdded = true
    Event.AddListener(cmd_login.cmd, this.CallBack_login)
    Event.AddListener(cmd_1037.cmd, this.CallBack_1037)
    Event.AddListener(cmd_1402.cmd, this.CallBack_1402)
    Event.AddListener(cmd_1403.cmd, this.CallBack_1403)
    Event.AddListener(cmd_1405.cmd, this.CallBack_1405)
    Event.AddListener(cmd_1408.cmd, this.CallBack_1408)
    Event.AddListener(cmd_1410.cmd, this.CallBack_1410)
    Event.AddListener(cmd_1411.cmd, this.CallBack_1411)
    Event.AddListener(cmd_1412.cmd, this.CallBack_1412)
    Event.AddListener(cmd_1413.cmd, this.CallBack_1413)
    Event.AddListener(cmd_1414.cmd, this.CallBack_1414)
    Event.AddListener(cmd_1415.cmd, this.CallBack_1415)
    Event.AddListener(cmd_1416.cmd, this.CallBack_1416)
    Event.AddListener(cmd_1417.cmd, this.CallBack_1417)
    Event.AddListener(cmd_1418.cmd, this.CallBack_1418)
    Event.AddListener(cmd_1419.cmd, this.CallBack_1419)
    Event.AddListener(cmd_1420.cmd, this.CallBack_1420)
    Event.AddListener(cmd_1421.cmd, this.CallBack_1421)
    Event.AddListener(cmd_1423.cmd, this.CallBack_1423)
    Event.AddListener("ChangeDesktop", this.ChangeDesktop)
end

function BaoZiGamePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function BaoZiGamePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    if not listenersAdded then
        return
    end
    listenersAdded = false
    Event.RemoveListener(cmd_login.cmd, this.CallBack_login)
    Event.RemoveListener(cmd_1037.cmd, this.CallBack_1037)
    Event.RemoveListener(cmd_1402.cmd, this.CallBack_1402)
    Event.RemoveListener(cmd_1403.cmd, this.CallBack_1403)
    Event.RemoveListener(cmd_1405.cmd, this.CallBack_1405)
    Event.RemoveListener(cmd_1408.cmd, this.CallBack_1408)
    Event.RemoveListener(cmd_1410.cmd, this.CallBack_1410)
    Event.RemoveListener(cmd_1411.cmd, this.CallBack_1411)
    Event.RemoveListener(cmd_1412.cmd, this.CallBack_1412)
    Event.RemoveListener(cmd_1413.cmd, this.CallBack_1413)
    Event.RemoveListener(cmd_1414.cmd, this.CallBack_1414)
    Event.RemoveListener(cmd_1415.cmd, this.CallBack_1415)
    Event.RemoveListener(cmd_1416.cmd, this.CallBack_1416)
    Event.RemoveListener(cmd_1417.cmd, this.CallBack_1417)
    Event.RemoveListener(cmd_1418.cmd, this.CallBack_1418)
    Event.RemoveListener(cmd_1419.cmd, this.CallBack_1419)
    Event.RemoveListener(cmd_1420.cmd, this.CallBack_1420)
    Event.RemoveListener(cmd_1421.cmd, this.CallBack_1421)
    Event.RemoveListener(cmd_1423.cmd, this.CallBack_1423)
    Event.RemoveListener("ChangeDesktop", this.ChangeDesktop)
end

function BaoZiGamePanel.InitPanel()
    players = {}
    buttons = {}
    playImgTimers = {}
    local listener
    -- 文本
    croom_roomId_txt = LuaHelper.FindComponent(transform, "RoomID_Txt", "Text")
    croom_round_txt = LuaHelper.FindComponent(transform, "Round_Txt", "Text")
    croom_playerNum_txt = LuaHelper.FindComponent(transform, "PlayerNum_Txt", "Text")
    -- 人数往右移,避免与"局数+服务器时间(月-日 时:分:秒,较长)"重叠;关Best Fit 防字体被压缩。
    -- BZ_PN_RIGHT 越大越往右;记录原始X一次(全局)防重复进房累积。
    if croom_round_txt then croom_round_txt.resizeTextForBestFit = false end
    if croom_playerNum_txt then
        croom_playerNum_txt.resizeTextForBestFit = false
        local pnRt = croom_playerNum_txt.transform
        BZ_PN_X0 = BZ_PN_X0 or pnRt.anchoredPosition.x
        pnRt.anchoredPosition = Vector2(BZ_PN_X0 + 180, pnRt.anchoredPosition.y)
    end
    croom_roomInfo_txt = LuaHelper.FindComponent(transform, "RoomInfo_Txt", "Text")
    croom_countdown_Img = LuaHelper.FindComponent(transform, "Countdown_Img", "Image")
    croom_countdown_Txt = LuaHelper.FindComponent(transform, "Countdown_Img/Countdown_Txt", "Text")
    -- 倒计时组件改用十三水/吓牌同款 Timer_Img(带倒计时图标),复用其样式
    local countdownRt = LuaHelper.FindRectTransform(transform, "Countdown_Img")
    LuaHelper.LoadAndCloneTimerImg(transform, countdownRt, function(cloneRt)
        if cloneRt ~= nil then
            LuaHelper.SetActive(croom_countdown_Img, false)
            LuaHelper.SetSizeDelta(cloneRt, 110, 120)
            croom_countdown_Img = cloneRt:GetComponent("Image")
            croom_countdown_Txt = LuaHelper.FindComponent(cloneRt, "Text", "Text")
            LuaHelper.SetActive(croom_countdown_Img, false)
        end
    end)
    Ready_Txt = LuaHelper.FindComponent(transform, "Ready_Txt", "Text")

    -- 牌桌
    Desktops = {}
    for i = 1, 3 do
        local temp = LuaHelper.FindComponent(transform, string.format("Desktops/Desktop%d_Img", i), "Image")
        table.insert(Desktops, temp)
    end
    -- 桌面铺满全屏:长屏手机桌面图盖不住会露底,把容器和每张桌面图都拉伸填满父级
    uutil.StretchFull(transform, "Desktops")
    for i = 1, 3 do
        uutil.StretchFull(transform, string.format("Desktops/Desktop%d_Img", i))
    end
    local desktop = localDataUtils.GetDesktop()
    if nil ~= desktop and desktop >= 1 and desktop <= 3 then
        this.ChangeDesktop(desktop)
    else
        this.ChangeDesktop(1)
    end

    -- 总结算
    buttons.calculate_btn = LuaHelper.FindComponent(transform, "Button/TotalSettlement_Btn", "Button")
    listener = UIEventListener.Get(buttons.calculate_btn.gameObject)
    listener.onClick = this.Calculate_BtnEvent
    -- 设置按键
    buttons.set_btn = LuaHelper.FindComponent(transform, "Set_Btn", "Button")
    listener = UIEventListener.Get(buttons.set_btn.gameObject)
    listener.onClick = this.Set_BtnEvent
    -- 聊天按键
    Chat_Btn = LuaHelper.FindComponent(transform, "Chat_Btn", "Button")
    listener = UIEventListener.Get(Chat_Btn.gameObject)
    listener.onClick = this.ChatBtnEvent
    -- 退出按键
    buttons.exit_btn = LuaHelper.FindComponent(transform, "Exit_Btn", "Button")
    listener = UIEventListener.Get(buttons.exit_btn.gameObject)
    listener.onClick = this.Exit_BtnEvent
    --战绩按键
    buttons.Round_Btn = LuaHelper.FindComponent(transform, "Round_Btn", "Button")
    listener = UIEventListener.Get(buttons.Round_Btn.gameObject)
    listener.onClick = this.Round_BtnEvent
    --定位按键
    buttons.Position_Btn = LuaHelper.FindComponent(transform, "Position_Btn", "Button")
    LuaHelper.SetActive(buttons.Position_Btn, false)

    -- 语音聊天
    Video_Btn = LuaHelper.FindComponent(transform, "Video_Btn", "Button")
    listener = UIEventListener.Get(Video_Btn.gameObject)
    listener.onDown = this.OnDownVoice
    listener.onUp = this.OnUpVoice
    Voice = LuaHelper.FindComponent(transform, "Voice", "RectTransform")
    Image_Frame = LuaHelper.FindComponent(transform, "Voice/Image_Frame", "Image")
    -- 【需求·写死屏蔽】init即隐藏语音/聊天按钮+互动表情默认不可点,避免闪烁、不受房间参数影响
    LuaHelper.SetActive(Chat_Btn, false)
    LuaHelper.SetActive(Video_Btn, false)
    emoji = false

    --微信
    -- WeChat_Btn = LuaHelper.FindComponent(transform, "Button/WeChat_Btn", "Button")
    -- listener = UIEventListener.Get(WeChat_Btn.gameObject)
    -- listener.onClick = this.WeChatBtnEvent
    --闲聊
    -- XianLiao_Btn = LuaHelper.FindComponent(transform, "Button/XianLiao_Btn", "Button")
    -- listener = UIEventListener.Get(XianLiao_Btn.gameObject)
    -- listener.onClick = this.XianLiaoBtnEvent
    --邀请在线人员
    Invite_Btn = LuaHelper.FindComponent(transform, "Button/Invite_Btn", "Button")
    listener = UIEventListener.Get(Invite_Btn.gameObject)
    listener.onClick = this.InviteBtnEvent
    LuaHelper.SetActive(Invite_Btn, false) -- 隐藏"邀请在线人员"按钮(一直不显示)
    --复制房间号
    CopyRoomInfo_Btn = LuaHelper.FindComponent(transform, "Button/CopyRoomInfo_Btn", "Button")
    listener = UIEventListener.Get(CopyRoomInfo_Btn.gameObject)
    listener.onClick = this.CopyRoomInfoBtnEvent

    --抢庄
    KeepBanker_Btn = LuaHelper.FindComponent(transform, "Button/KeepBanker_Btn", "Button")
    listener = UIEventListener.Get(KeepBanker_Btn.gameObject)
    listener.onClick = this.KeepBanker_BtnEvent
    --不抢庄
    NotBanker_Btn = LuaHelper.FindComponent(transform, "Button/NotBanker_Btn", "Button")
    listener = UIEventListener.Get(NotBanker_Btn.gameObject)
    listener.onClick = this.NotBanker_BtnEvent
    LuaHelper.SetActive(KeepBanker_Btn, false)
    LuaHelper.SetActive(NotBanker_Btn, false)

    --买牌按钮
    BuyCard1_Btn = LuaHelper.FindComponent(transform, "Button/BuyCard1_Btn", "Button")
    listener = UIEventListener.Get(BuyCard1_Btn.gameObject)
    listener.onClick = this.BuyCard1_BtnEvent
    BuyCard2_Btn = LuaHelper.FindComponent(transform, "Button/BuyCard2_Btn", "Button")
    listener = UIEventListener.Get(BuyCard2_Btn.gameObject)
    listener.onClick = this.BuyCard2_BtnEvent

    --发牌动画的牌
    Gold_Pre = LuaHelper.FindComponent(transform, "AnimRoot/Prefabs/Gold_Pre", "Image")

    for i = 1, 12 do
        local playertemp = {}
        playertemp.transf = LuaHelper.FindRectTransform(transform, "PlayerRoot/Player" .. i)
        playertemp.icon_RImg =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/HeadBg_Img/Mask/Head_RImg", "RawImage")
        local iconFun = function(go)
            this.ShowPlayerInfo(i)
        end
        listener = UIEventListener.Get(playertemp.icon_RImg.gameObject)
        listener.onClick = iconFun
        playertemp.name_Txt = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Name_Txt", "Text")
        playertemp.score_Img = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Score_Img", "Image")
        playertemp.score_Txt =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Score_Img/Score_Txt", "Text")
        playertemp.baseScore_Txt =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Bet_Img/Bet_Txt", "Text")
        playertemp.bet_Img = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Bet_Img", "Image")
        playertemp.isOnline_Img =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/IsOnLine_Img", "Image")
        playertemp.rubCard_Btn =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Info/RubCard_Btn", "Button")
        -- 增大搓牌按钮可点击区域(原太小手指点不到):高度扩大到120
        if playertemp.rubCard_Btn then
            local rt = playertemp.rubCard_Btn.gameObject:GetComponent("RectTransform")
            if rt then rt.sizeDelta = Vector2.New(rt.sizeDelta.x, 120) end
        end
        playertemp.pointBlack_Img =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Info/Cards/Black_Img", "Image")
        playertemp.point_Img =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Info/Cards/Points_Img", "Image")
        playertemp.poker1_Img =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Info/Cards/Card1_Img", "Image")
        playertemp.poker2_Img =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Info/Cards/Card2_Img", "Image")
        playertemp.bzCardDefaults = {
            poker1 = snapshotBzRect(playertemp.poker1_Img),
            poker2 = snapshotBzRect(playertemp.poker2_Img),
            point = snapshotBzRect(playertemp.point_Img),
            pointBlack = snapshotBzRect(playertemp.pointBlack_Img)
        }
        playertemp.banker_Img = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Banker_Img", "Image")
        playertemp.active_Img =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Info/Active_Img", "Image")
        playertemp.chat_Txt = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Text_ChatWords", "Text")
        playertemp.Image_Face =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Image_Face", "AnimTools")
        playertemp.result_Img = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Result_Img", "Image")
        playertemp.banker0_Img = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/banker0_Img", "Image")
        playertemp.banker1_Img = LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/banker1_Img", "Image")
        -- 记录抢庄/不抢庄指示图的原始缩放,弹出动画结束要还原到这个值(防止反复缩放跑偏)
        playertemp.banker0_Scale = playertemp.banker0_Img.transform.localScale
        playertemp.banker1_Scale = playertemp.banker1_Img.transform.localScale
        playertemp.banker_Arm =
            LuaHelper.FindRectTransform(transform, "PlayerRoot/Player" .. i .. "/HeadBg_Img/Banker_Img")
        playertemp.gold_Img = LuaHelper.FindRectTransform(transform, "PlayerRoot/Player" .. i .. "/Score_Img/Image")
        playertemp.notScore_Txt = LuaHelper.FindRectTransform(transform, "PlayerRoot/Player" .. i .. "/NotScore_Txt")
        playertemp.face_AnimTools =
            LuaHelper.FindComponent(transform, "PlayerRoot/Player" .. i .. "/Image_Face", "AnimTools")
        listener = UIEventListener.Get(playertemp.rubCard_Btn.gameObject)
        listener.onClick = this.RubCard_BtnEvent
        playertemp.info = {}
        players[i] = playertemp
        LuaHelper.SetActive(playertemp.banker0_Img, false)
        LuaHelper.SetActive(playertemp.banker1_Img, false)
        LuaHelper.SetActive(playertemp.notScore_Txt, false)
        LuaHelper.SetActive(playertemp.transf, false)
    end
    apeed = {apeed = 1}
    --表情动画
    preTab = {}
    preTab.FacePre = {}
    for i = 1, 5 do
        local pre = transform:Find(string.format("AnimRoot/Prefabs/FacePre%d", i))
        table.insert(preTab.FacePre, pre)
    end
    objPool = {}
    objPool.FacePool = {}
    Face = transform:Find("AnimRoot/Face")
    for i = 1, 5 do
        local pool = ObjectPool:New(Face, preTab.FacePre[i].gameObject)
        table.insert(objPool.FacePool, pool)
    end
    chatCoolTab = {}
    UploadLog_Btn = LuaHelper.FindComponent(transform, "UploadLog_Btn", "Button")
    listener = UIEventListener.Get(UploadLog_Btn.gameObject)
    listener.onClick = this.UploadLogBtnEvent
end

function BaoZiGamePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil then
        print("参数 >>", getTableString(argTable))
        xpcall(function ()
        croom_token = argTable.token
        UnityEditorLog("[豹子回放] ShowViewByArgs: GAME_BATTLE=" .. tostring(argTable.GAME_BATTLE ~= nil) .. " content=" .. tostring(argTable.content ~= nil) .. " replay=" .. tostring(argTable.replay) .. " GAME_START=" .. tostring(argTable.GAME_START ~= nil))
        bzEndReconnect()
        if argTable.GAME_BATTLE ~= nil then
            -- 战绩回放(参考十三水/跑得快):逐条重播录制的消息流
            this.ReplayRun(argTable)
            return
        end
        if nil ~= argTable.reconnectRoomId then
            if not bzBeginReconnect() then
                print("[BZ] 重连已在进行中,忽略重复触发")
                return
            end
            cmd_1414.request(argTable.reconnectRoomId)
            return
        end
        if argTable.content ~= nil then
            --这里是加入房间
            this.CallBack_1414(argTable.content)
        elseif argTable.replay ~= nil and argTable.replay == 1 then
            --local msg = json.decode(argTable.rule)
            local msg = argTable.rule
            --回放:房间号优先用6位 displayRoomId(长串 roomId 会和局数重叠)
            croom_roomId = msg.displayRoomId or msg.roomId
            croom_currRound = msg.currRound
            croom_maxRound = msg.maxRound
            croom_playerNum = msg.playerNum
            if croom_playerNum <= 0 then
                croom_playerNum = 1
            end
            croom_roomCardType = msg.roomCardType
            croom_minPlayerNum = msg.minPlayerNum
            croom_maxPlayerNum = msg.maxPlayerNum
            croom_bankerMode = msg.bankerMode
            croom_bankerScore = msg.bankerScore
            croom_baseScore = msg.baseScore
            croom_water = msg.water
            croom_minScore = msg.minScore
            croom_clubId = msg.clubId
            -- 设置房间内文本
            croom_roomId_txt.text = "房间号：" .. croom_roomId
            croom_round_txt.text = "局数：" .. croom_currRound .. "/" .. croom_maxRound
            croom_playerNum_txt.text = "人数：" .. croom_playerNum .. "人"
            local zffs = {"房主支付", "AA", "大赢家支付"}
            local bankerMode = {"固定庄", "随机庄", "通比庄"}
            local critext =
                croom_maxRound ..
                "局 " ..
                    zffs[croom_roomCardType] ..
                        " " ..
                            croom_minPlayerNum ..
                                "人开局 " .. "封顶" .. croom_maxPlayerNum .. "人 " .. bankerMode[croom_bankerMode]
            if croom_bankerMode == 1 or croom_bankerMode == 2 then
                critext = critext .. croom_bankerScore
            end
            critext = critext .. " 底分" .. croom_baseScore .. " 发牌限制" .. croom_minScore
            croom_roomInfo_txt.text = critext
            --local pinfo = json.decode(json.decode(argTable.GAME_CALC).resultInfo)
            local pinfo = argTable.GAME_CALC.resultInfo
            --local info = json.decode(argTable.info)
            local info = argTable.info
            -- 设置其他玩家信息
            for k, v in pairs(info.players) do
                local index = v.seat + 1
                if index <= 0 then
                    index = index + 12
                end
                -- 设置其他玩家的信息
                local onlineStatus = 1
                this.updatePlayerByIndex(
                    index,
                    v.userId,
                    v.score,
                    v.nickName,
                    v.icon,
                    onlineStatus,
                    msg.baseScore,
                    v.seat,
                    v.sex
                )
                if v.banker == 1 then
                    LuaHelper.SetActive(players[index].banker_Img, true)
                    LuaHelper.SetActive(players[index].bet_Img, false)
                    this.bankerPlayImg(index)
                end
                if v.index > 0 then
                    players[index].baseScore_Txt.text = "x" .. (v.index + 1)
                end
            end
            print("data ----- >>", getTableString(info.data))
            apeed = argTable.apeedInfo
            this.replayfun(info.data)
        end
    end,function() print(debug.traceback()) end)
    elseif nil == croom_isconnect or croom_isconnect == false then
        print("没有参数，进行重新连接~")
        cmd_1414.request()
    end
end

-- 战绩回放:用房间快照初始化牌桌,再按顺序逐条重播录制的消息流(发牌/抢庄/亮牌等),最后结算。
-- 录像格式(/bzreplay):{GAME_START={roomInfo=...}, GAME_BATTLE=[{CMD="1411",...},...], GAME_CALC={info,seat}}
-- 每条用 pcall 包裹,单条渲染失败也不会中断回放或崩溃。
function BaoZiGamePanel.ReplayRun(rep)
    local gs = rep.GAME_START or {}
    -- 【临时调试】豹子回放消息流概况
    do
        local battle = rep.GAME_BATTLE or {}
        local cmds = ""
        for i = 1, math.min(#battle, 40) do cmds = cmds .. tostring(battle[i] and battle[i].CMD) .. "," end
        UnityEditorLog("[豹子回放] battle数=" .. tostring(#battle) .. " GAME_CALC=" .. tostring(rep.GAME_CALC ~= nil) .. " roomInfo=" .. tostring(gs.roomInfo ~= nil) .. " CMD序列=" .. cmds)
    end
    local rInfo = gs.roomInfo
    if type(rInfo) == "string" then rInfo = json.decode(rInfo) end
    rInfo = rInfo or {}
    if type(rInfo.ruleInfo) == "string" then rInfo.ruleInfo = json.decode(rInfo.ruleInfo) end
    rInfo.code = 0
    -- 回放快照缺字段补齐:roomInfo 只有 currentBaNo(没有 currRound),bankerScore 在 ruleInfo 里。
    -- 否则 croom_updateText 拼接 nil 报错 → CallBack_1414 中断 → 牌桌全空白。
    local rule = rInfo.ruleInfo or {}
    rInfo.currRound = rInfo.currRound or rInfo.currentBaNo or 1
    rInfo.bankerScore = rInfo.bankerScore or rule.bankerScore or 0
    rInfo.roomCardType = rInfo.roomCardType or rule.roomCardType or 1
    rInfo.bankerMode = rInfo.bankerMode or rule.bankerMode or 1
    rInfo.minPlayerNum = rInfo.minPlayerNum or rule.minPlayerNum or 2
    rInfo.maxPlayerNum = rInfo.maxPlayerNum or rule.maxPlayerNum or 10
    rInfo.maxRound = rInfo.maxRound or rule.maxRound or 1
    rInfo.baseScore = rInfo.baseScore or rule.baseScore or 0
    rInfo.minScore = rInfo.minScore or rule.minScore or 0
    rInfo.water = rInfo.water or rule.water or 0
    rInfo.playerNum = rInfo.playerNum or (rInfo.playerInfo and #rInfo.playerInfo) or 1
    -- 回放视角:以第一个玩家为"自己"(只读观看),CallBack_1414 需要 seat
    if rInfo.seat == nil and rInfo.playerInfo and rInfo.playerInfo[1] then
        rInfo.seat = rInfo.playerInfo[1].seat
    end
    -- 快照是"结算后终态"(showPoker/calculate=true 但缺 winScore/poker1/poker2),直接喂给
    -- CallBack_1414 会:① v.winScore 为 nil 崩溃 ② 一进来就亮牌+显示结算分。
    -- 回放要的是"干净建桌"(只摆座位+庄家标记),牌和分数交给后续 GAME_BATTLE 逐步演。
    for _, p in ipairs(rInfo.playerInfo or {}) do
        p.havePoker = false
        p.showPoker = false
        p.calculate = false
        p.rubCard = false
        p.robBanker = 0
        p.winScore = 0
    end
    pcall(function() this.CallBack_1414(rInfo) end) -- 用快照初始化牌桌(房间/座位/玩家)
    -- 复用吓牌那套回放控制条(退出/加速/减速/速度):仅控制条模式,加减速写全局 REPLAY_SPEED_MULT
    REPLAY_SPEED_MULT = 1
    Event.Brocast(GameEvent.ShowUI, "XiaPaiReplayPanel", { ctrlOnly = 1, gamePanel = "BaoZiGamePanel" })
    if replayCo then coroutine.stop(replayCo) end
    replayCo = coroutine.start(function()
        for _, m in ipairs(rep.GAME_BATTLE or {}) do
            if m and m.CMD then
                -- 1412 是私密搓牌(只给自己挂可点击的"搓牌"按钮),回放不需要,牌由 1416 亮牌统一翻开
                if m.CMD ~= "1412" then
                    pcall(function() Event.Brocast(m.CMD, m) end)
                    coroutine.wait(0.8 / (REPLAY_SPEED_MULT or 1)) -- 倍速由吓牌控制条写入全局 REPLAY_SPEED_MULT
                end
            end
        end
        if rep.GAME_CALC then
            pcall(function() Event.Brocast("1413", rep.GAME_CALC) end) -- 结算
        end
    end)
end

function BaoZiGamePanel.OnDestroy()
    -- 停掉牌桌服务器时钟
    if BZ_CLOCK_TIMER then BZ_CLOCK_TIMER:Stop(); BZ_CLOCK_TIMER = nil end
    -- 回放时借用的控制条/入口面板一并关掉
    if IsPanelActive("XiaPaiReplayPanel") then
        Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel")
    end
    if IsPanelActive("BaoZiReplayPanel") then
        Event.Brocast(GameEvent.CloseUI, "BaoZiReplayPanel")
    end
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    buttons = nil
    calculate_msg = nil
    --房间各种控件
    croom_roomId_txt = nil
    croom_round_txt = nil
    croom_playerNum_txt = nil
    croom_roomInfo_txt = nil
    croom_countdown_Img = nil
    croom_countdown_Txt = nil
    Desktops = nil
    --房间各种信息
    croom_currRound = nil
    croom_playerNum = nil
    croom_roomId = nil
    croom_maxRound = nil
    croom_roomCardType = nil
    croom_minPlayerNum = nil
    croom_maxPlayerNum = nil
    croom_bankerMode = nil
    croom_bankerScore = nil
    croom_baseScore = nil
    croom_water = nil
    croom_minScore = nil
    croom_isconnect = nil
    croom_inGame = nil
    croom_clubId = nil
    croom_token = nil
    tblVoice = nil
    Chat_Btn = nil
    Video_Btn = nil
    Voice = nil
    voiceTimer = nil
    Image_Frame = nil
    -- WeChat_Btn = nil
    -- XianLiao_Btn = nil
    Invite_Btn = nil
    CopyRoomInfo_Btn = nil
    KeepBanker_Btn = nil
    NotBanker_Btn = nil
    Ready_Txt = nil
    seats = nil
    Gold_Pre = nil
    -- 清理金币的克隆体
    if nil ~= Gold_List then
        for k, v in pairs(Gold_List) do
            GameObject.Destroy(v)
        end
    end
    Gold_List = nil
    BuyCard1_Btn = nil
    BuyCard2_Btn = nil
    this.cal2()
    if countdownTimer then
        countdownTimer:Stop()
        countdownTimer = nil
    end
    if replayTimer then
        for k, v in pairs(replayTimer) do
            v:Stop()
        end
    end
    replayTimer = nil
    apeed = nil
    if replayFunction then
        UpdateBeat:RemoveListener(replayFunction)
        replayFunction = nil
    end
    isAllCal = nil
    if playImgTimers then
        for i = 1, 12 do
            if playImgTimers[i] then
                players[i].active_Img.gameObject:SetActive(false)
                playImgTimers[i]:Stop()
            end
        end
        playImgTimers = nil
    end
    players = nil
    preTab = nil
    objPool = nil
    Face = nil
    chatCoolTab = nil
    UploadLog_Btn = nil
end

------------------------------------↓↓↓↓↓↓↓↓------------------------------------自定义函数
-- 回放函数
function BaoZiGamePanel.replayfun(data)
    local lastTime = nil --最早的时间
    local latest = nil --最晚的时间
    local updateTime = Time.time --上一次刷新的时间
    local runTime = 0 --已经进行的时间
    for k, v in pairs(data) do
        if not (lastTime) or lastTime > v.time then
            lastTime = v.time
        end
    end
    for k, v in pairs(data) do
        v.time = v.time - lastTime
        if not (latest) or latest < v.time then
            latest = v.time
        end
    end
    replayFunction =
        UpdateBeat:CreateListener(
        function()
            local thisTime = Time.time
            if not (data) or #data == 0 then
                UpdateBeat:RemoveListener(replayFunction)
                replayFunction = nil
                return
            end
            runTime = runTime + (thisTime - updateTime) * baoZiData.apeed
            updateTime = thisTime
            local runData = {}
            for k, v in pairs(data) do
                if runTime * 1000 > v.time then
                    table.insert(runData, v)
                    Event.Brocast(v.cmd, json.decode(v.data))
                    table.remove(data, k)
                    print(getTableString(data))
                    break
                end
            end
        end
    )
    UpdateBeat:AddListener(replayFunction)
end

-- 服务器时钟(豹子):BZ_SVR_OFFSET=服务器秒-本地秒(用全局避免upvalue超限)。时间显示在"局数"和"人数"之间。
function BaoZiGamePanel.bzTimeStr()
    return os.date("%m-%d %H:%M:%S", os.time() + (BZ_SVR_OFFSET or 0))
end
-- 顶部"局数"文本(含服务器时间):时间嵌在局数后面→视觉上位于局数与人数中间
function BaoZiGamePanel.refreshRoundText()
    if croom_round_txt and croom_currRound and croom_maxRound then
        croom_round_txt.text = "局数：" .. croom_currRound .. "/" .. croom_maxRound .. "   " .. this.bzTimeStr()
    end
end
-- 启动牌桌时钟:serverTimeSec=服务器unix秒,每秒刷新局数行的时间
function BaoZiGamePanel.startBzClock(serverTimeSec)
    BZ_SVR_OFFSET = (tonumber(serverTimeSec) or os.time()) - os.time()
    if BZ_CLOCK_TIMER then BZ_CLOCK_TIMER:Stop() end
    BZ_CLOCK_TIMER = Timer.New(function() this.refreshRoundText() end, 1, -1, false)
    BZ_CLOCK_TIMER:Start()
    this.refreshRoundText()
end

-- 房间文本设置
local function croom_updateText()
    croom_roomId_txt.text = "房间号：" .. croom_roomId
    this.refreshRoundText()
    croom_playerNum_txt.text = "人数：" .. croom_playerNum .. "人"
    local zffs = {"房主支付", "AA", "大赢家支付"}
    local bankerMode = {"固定庄", "随机庄", "通比庄"}
    local critext =
        croom_maxRound ..
        "局 " ..
            zffs[croom_roomCardType] ..
                " " ..
                    croom_minPlayerNum .. "人开局 " .. "封顶" .. croom_maxPlayerNum .. "人 " .. bankerMode[croom_bankerMode]
    if croom_bankerMode == 1 or croom_bankerMode == 2 then
        critext = critext .. croom_bankerScore
    end
    critext = critext .. " 底分" .. croom_baseScore .. " 发牌限制" .. croom_minScore
    croom_roomInfo_txt.text = critext
end

-- 根据下标进行更新玩家信息
-- index:当前玩家对应的下标，自己是1
-- userId:玩家id
-- score:分数
-- nickName:昵称
-- icon:头像
-- status:状态 1-在线，2-离线，3-没有玩家
-- baseScore:底分
-- seat:服务端的座位号(0-11)
-- sex:性别
function BaoZiGamePanel.updatePlayerByIndex(index, userId, score, nickName, icon, status, baseScore, seat, sex)
    local playertemp = players[index]
    playertemp.info.userId = userId
    if score ~= nil then
        playertemp.score_Txt.text = score
    end
    if nickName ~= nil then
        playertemp.name_Txt.text = nickName
        playertemp.info.nickName = nickName
    end
    if icon ~= nil then
        uutil.UpdateRawHead(icon, playertemp.icon_RImg)
        playertemp.info.icon = icon
    end
    -- status：1-在线，2-离线,3-没有玩家（默认）
    if status ~= nil then
        if status == 1 then
            LuaHelper.SetActive(playertemp.transf, true)
            -- 在线的时候要把离线图标隐藏掉
            LuaHelper.SetActive(playertemp.isOnline_Img, false)
        elseif status == 2 then
            LuaHelper.SetActive(playertemp.transf, true)
            -- 在线的时候要把离线图标隐藏掉num
            LuaHelper.SetActive(playertemp.isOnline_Img, true)
        elseif status == 3 then
            LuaHelper.SetActive(playertemp.transf, false)
        end
        playertemp.info.status = status
    else
        status = 0
    end
    if baseScore then
        playertemp.baseScore_Txt.text = baseScore
        playertemp.info.baseScore = baseScore
    end
    if seat then
        playertemp.info.seat = seat
    end
    if sex then
        playertemp.info.sex = sex
    end
    UnityEditorLog("玩家[" .. userId .. "]信息设置成功,index=" .. index .. "status=" .. status)
end

--发牌函数第一阶段：推金币(玩家，金币数量，推金币时间，是否播放音乐)
local function deal1(players, baseScore, music)
    --发金币的GameObject集合(记得销毁)
    if nil == Gold_List then
        Gold_List = {}
    end
    --baseScore 1-500，以50为单位，最多推10次,每次0.05秒,num为次数
    local num = (baseScore - baseScore % 50) / 50
    if baseScore % 50 > 0 then
        num = num + 1
    end
    local newgoldss = {}
    for i = 1, num do
        local newgolds = {}
        for k, v in ipairs(players) do
            local newgold = LuaHelper.CloneRectTransform(Gold_Pre, v.gold_Img)
            LuaHelper.SetActive(newgold, true)
            table.insert(newgolds, newgold)
            table.insert(Gold_List, newgold.gameObject)
        end
        table.insert(newgoldss, newgolds)
    end
    local jbtimer
    local index = 0
    local function jbshow()
        if index < num then
            index = index + 1
        else
            jbtimer:Stop()
            return
        end
        local newgolds = newgoldss[index]
        for k, v in pairs(newgolds) do
            local v1 = Vector3.New(math.random(-140, 140), math.random(-100, 100), 0)
            v1 =
                Vector3.New(
                Gold_Pre.transform.position.x - v.position.x + v1.x / 100,
                Gold_Pre.transform.position.y - v.position.y + v1.y / 100,
                0
            )
            v:DOBlendableMoveBy(v1, 0.6)
        end
    end
    jbtimer = Timer.New(jbshow, 0.04 / baoZiData.apeed, -1, false)
    Event.Brocast(GameEvent.PlaySFX, 17007) --播放:投币
    jbtimer:Start()
end
--发牌函数第二阶段：发牌(玩家，牌1，牌2，发牌时间，是否播放音乐)
local function deal2(player, num1, num2, time, music)
    local function movePoker(card, pokerNum, defaultLayout)
        local ok, err = xpcall(function()
            local dots = LuaHelper.DOTweenSequence()
            local poker_img = LuaHelper.FindComponent(card, "", "Image")
            local targetLocalPos
            if not (defaultLayout and defaultLayout.localPosition) then
                UnityEditorLog("[deal2] 缺少牌位标准布局缓存，使用即时快照兜底")
                defaultLayout = snapshotBzRect(card)
            end
            if defaultLayout and defaultLayout.localPosition then
                targetLocalPos = Vector3.New(defaultLayout.localPosition.x, defaultLayout.localPosition.y, defaultLayout.localPosition.z)
                restoreBzRect(card, defaultLayout, false)
            else
                targetLocalPos = Vector3.New(0, 0, 0)
            end
            local cardBack = localDataUtils.GetCardBack()
            if nil == cardBack or "" == cardBack then
                cardBack = "521"
            end
            uutil.UpdatePokerSprite(cardBack, poker_img, uutil.Tiles)
            card.localPosition = Vector3.New(0, 0, 0)
            LuaHelper.SetActive(card, true)
            local animTime = time / baoZiData.apeed
            dots:Append(card:DOLocalMove(targetLocalPos, animTime))
            if pokerNum ~= nil then
                dots:AppendCallback(function()
                    uutil.UpdatePokerSprite(pokerNum, poker_img, uutil.Tiles)
                end)
            end
            -- 兼容兜底(华为部分机型偶现"发牌只落一张"):自研 LuaTweenEngine 的飞入动画偶发跑不完,
            -- 会让这张牌卡在原点(0,0,0)被头像/面板遮挡 → 看不见。这里在动画时长后用独立计时器
            -- 强制把牌摆到【预制体标准目标座位】并保持激活,不再沿用已被结算/重连污染的当前坐标。
            local fixTimer
            fixTimer = Timer.New(function()
                if fixTimer then fixTimer:Stop() end
                if card then
                    if defaultLayout then
                        restoreBzRect(card, defaultLayout, true)
                    else
                        card.localPosition = targetLocalPos
                        LuaHelper.SetActive(card, true)
                    end
                end
            end, 0.5, 1, false)
            fixTimer:Start()
        end, function(e) return e .. "\n" .. debug.traceback() end)
        if not ok then
            UnityEditorLog("[deal2] ERROR: " .. tostring(err))
        end
    end
    local poker1 = LuaHelper.FindRectTransform(player.transf, "Info/Cards/Card1_Img")
    local poker2 = LuaHelper.FindRectTransform(player.transf, "Info/Cards/Card2_Img")
    local defs = player.bzCardDefaults or {}
    movePoker(poker1, num1, defs.poker1)
    movePoker(poker2, num2, defs.poker2)
    if music then
        Event.Brocast(GameEvent.PlaySFX, 17008) --播放:发牌
    end
end

-- 重连/亮牌统一兜底:恢复两张牌节点到预制体标准布局并可见，避免上一状态隐藏/错位导致只剩一张牌
local function ensureBzTwoCardsVisible(index)
    resetBzSeatCardLayout(index, true, false)
end

-- 倒计时ms,第二个是开始的系统时间
function this.countdownFun(num, time)
    num = (num - num % 1000) / 1000 --以毫秒为单位转为整数秒
    --不管怎么样，先关掉计时器
    if countdownTimer then
        countdownTimer:Stop()
        countdownTimer = nil
    end
    --初步检查参数
    if nil == num or num <= 0 then
        LuaHelper.SetActive(croom_countdown_Img, false)
        LuaHelper.SetActive(Ready_Txt, false)
        return
    end
    croom_countdown_Txt.text = num
    LuaHelper.SetActive(croom_countdown_Img, true)
    LuaHelper.SetActive(Ready_Txt, true)
    local showNum = num
    local ctf = function()
        if nil ~= croom_countdown_Txt then
            local showTime = num + time - os.time()
            showTime = showNum - 1
            if showTime == showNum then
                showTime = showNum - 1
            end
            showNum = showTime
            croom_countdown_Txt.text = tostring(showTime)
            if showTime <= 0 then
                LuaHelper.SetActive(croom_countdown_Img, false)
                LuaHelper.SetActive(Ready_Txt, false)
                if countdownTimer then
                    countdownTimer:Stop()
                end
                return
            end
        elseif countdownTimer then
            countdownTimer:Stop()
        end
    end
    countdownTimer = Timer.New(ctf, 1, -1, false)
    countdownTimer:Start()
end

-- 亮牌函数(玩家对于当前玩家来说的下标，牌1，牌2，点数,多少s后播放声音)
function BaoZiGamePanel.showCard(index, poker1, poker2, sex, musictime)
    poker1 = tonumber(poker1)
    poker2 = tonumber(poker2)
    -- 防御:空牌(观战者/中途加入本局没发牌)不渲染,否则 UpdatePokerSprite(nil) 会显示默认黑桃A假牌
    if poker1 == nil or poker2 == nil then
        UnityEditorLog("[showCard] 空牌跳过 index=" .. tostring(index) .. " poker1=" .. tostring(poker1) .. " poker2=" .. tostring(poker2))
        return
    end
    ensureBzTwoCardsVisible(index)
    uutil.UpdatePokerSprite(poker1, players[index].poker1_Img, uutil.Tiles)
    uutil.UpdatePokerSprite(poker2, players[index].poker2_Img, uutil.Tiles)
    --如果超过500，则是牌的背面，不进行亮牌处理；必须清掉上一局点数，避免点数盖到下一局牌背上
    if poker1 > 500 then
        LuaHelper.SetActive(players[index].point_Img, false)
        LuaHelper.SetActive(players[index].pointBlack_Img, false)
        return
    end
    poker2 = tonumber(poker2)
    local point  --点数对应的图片名字
    local soundId = 0 --[豹子][0-普通话,1-闽南语][性别][][]
    local language = tonumber(localDataUtils.GetLanguage())
    if nil == language then
        language = 0
    end
    if nil ~= sex then
        soundId = 60000 + sex * 100 + language * 1000
    end
    if poker1 % 100 == poker2 % 100 then
        -- 豹子
        local temp = poker1 % 100 - 1
        if temp == 0 then
            temp = 14
        end
        if temp >= 10 then
            point = "baozidians-" .. temp
        else
            point = "baozidians-0" .. temp
        end
        soundId = soundId + poker1 % 100 + 10
    else
        -- 不是豹子
        local temp = (poker1 + poker2) % 10
        point = "diansa-0" .. temp
        soundId = soundId + temp
    end
    if nil ~= sex then
        if not (musictime) then
            Event.Brocast(GameEvent.PlaySFX, soundId) --播放点数声音
        else
            local timer
            timer =
                Timer.New(
                function()
                    Event.Brocast(GameEvent.PlaySFX, soundId) --播放点数声音
                    timer:Stop()
                end,
                musictime,
                1,
                false
            )
            timer:Start()
        end
    end
    LuaHelper.SetActive(players[index].rubCard_Btn, false)
    resMgr:SyncLoadSprite(
        "atlas/baozigame",
        point,
        function(args, extraData)
            players[index].point_Img.sprite = args[0]
            resMgr:UnloadAssetBundle("atlas/baozigame")
        end
    )
    -- 点数背景(Black_Img)的预制体贴图丢失会显示白底,运行时补上深色底卡 dianshudika-01
    resMgr:SyncLoadSprite(
        "atlas/baozigame",
        "dianshudika-01",
        function(args, extraData)
            if args and args[0] then
                players[index].pointBlack_Img.sprite = args[0]
            end
        end
    )
    LuaHelper.SetActive(players[index].pointBlack_Img, true)
    LuaHelper.SetActive(players[index].point_Img, true)
end

-- 结算展示
function BaoZiGamePanel.cal1(index)
    if pokers_return then
        this.cal2()
    end
    -- 防御:确保牌面图片已激活且可见,否则读到的 transform 位置可能是零点/默认值,动画飞到错误位置
    if players[index].poker1_Img then LuaHelper.SetActive(players[index].poker1_Img.gameObject, true) end
    if players[index].poker2_Img then LuaHelper.SetActive(players[index].poker2_Img.gameObject, true) end
    if players[index].point_Img then LuaHelper.SetActive(players[index].point_Img.gameObject, true) end
    -- 记录下动画前的数据
    if not (pokers_return) then
        pokers_return = {}
    end
    pokers_return.index = index
    pokers_return.poker1 = {}
    pokers_return.poker1.size = {
        x = players[index].poker1_Img.transform.sizeDelta.x,
        y = players[index].poker1_Img.transform.sizeDelta.y
    }
    pokers_return.poker1.position = {
        x = players[index].poker1_Img.transform.position.x,
        y = players[index].poker1_Img.transform.position.y,
        z = players[index].poker1_Img.transform.position.z
    }
    pokers_return.poker2 = {}
    pokers_return.poker2.size = {
        x = players[index].poker2_Img.transform.sizeDelta.x,
        y = players[index].poker2_Img.transform.sizeDelta.y
    }
    pokers_return.poker2.position = {
        x = players[index].poker2_Img.transform.position.x,
        y = players[index].poker2_Img.transform.position.y,
        z = players[index].poker2_Img.transform.position.z
    }
    pokers_return.point = {}
    pokers_return.point.size = {
        x = players[index].point_Img.transform.sizeDelta.x,
        y = players[index].point_Img.transform.sizeDelta.y
    }
    pokers_return.point.position = {
        x = players[index].point_Img.transform.position.x,
        y = players[index].point_Img.transform.position.y,
        z = players[index].point_Img.transform.position.z
    }
    -- 开始动画
    local time0 = Time.time
    -- 牌桌中心:与"发金币"动画用同一个中心参照(Gold_Pre),不再写死世界原点。
    -- 旧代码假设"屏幕中心=世界原点(0,0)"才把牌往(±2.3,0)甩,这就是当年"坐标系兼容问题"的根因——
    -- 中心不在原点时牌会飞到角落。改成以 Gold_Pre 的世界坐标为中心,目标=中心±间距,稳。
    local cx, cy = 0, 0
    if Gold_Pre then
        cx = Gold_Pre.transform.position.x
        cy = Gold_Pre.transform.position.y
    end
    if not (pokers_return.fun) then
        pokers_return.fun =
            UpdateBeat:CreateListener(
            function()
                local time1 = Time.time
                local runTime = 0.6 / baoZiData.apeed --执行的时间
                local rate = (time1 - time0) / runTime --执行率,1表示执行完成
                if rate > 1 then
                    rate = 1
                end
                local maxSize = 2 --最后放大倍数
                local rp1 = pokers_return.poker1
                local rp2 = pokers_return.poker2
                local rpt = pokers_return.point
                -- 关键修复:两张牌在座位上几乎重叠(相对偏移≈0),所以不能用"它俩的相对偏移"摊开,
                -- 否则摊不开(就是"只放大没分开"的现象)。改用【牌自身宽度 sizeDelta.x】定间距:
                -- 放大后牌宽≈ size.x*maxSize,让两张牌中心各离屏幕中心 0.6×放大后牌宽,
                -- 中心间距(1.2×牌宽)> 一张牌宽 → 两张牌完全分开、每张看得全,中间留缝给点数。
                local halfGap = rp1.size.x * maxSize * 0.6
                local p1tx, p1ty = cx - halfGap, cy   -- 牌1摊到中心左侧
                local p2tx, p2ty = cx + halfGap, cy   -- 牌2摊到中心右侧
                -- 牌1:放大 + 摊开到中心左侧
                players[index].poker1_Img.transform.sizeDelta = Vector2.New(
                    rp1.size.x + (rp1.size.x * rate * (maxSize - 1)),
                    rp1.size.y + (rp1.size.y * rate * (maxSize - 1))
                )
                players[index].poker1_Img.transform.position = Vector3.New(
                    rp1.position.x + (p1tx - rp1.position.x) * rate,
                    rp1.position.y + (p1ty - rp1.position.y) * rate,
                    rp1.position.z
                )
                -- 牌2:放大 + 摊开到中心右侧
                players[index].poker2_Img.transform.sizeDelta = Vector2.New(
                    rp2.size.x + (rp2.size.x * rate * (maxSize - 1)),
                    rp2.size.y + (rp2.size.y * rate * (maxSize - 1))
                )
                players[index].poker2_Img.transform.position = Vector3.New(
                    rp2.position.x + (p2tx - rp2.position.x) * rate,
                    rp2.position.y + (p2ty - rp2.position.y) * rate,
                    rp2.position.z
                )
                -- 点数:放大 + 飞到中心(夹在两张牌中间)
                players[index].point_Img.transform.sizeDelta = Vector2.New(
                    rpt.size.x + (rpt.size.x * rate * (maxSize - 1)),
                    rpt.size.y + (rpt.size.y * rate * (maxSize - 1))
                )
                players[index].point_Img.transform.position = Vector3.New(
                    rpt.position.x + (cx - rpt.position.x) * rate,
                    rpt.position.y + (cy - rpt.position.y) * rate,
                    rpt.position.z
                )
                if rate == 1 then
                    UpdateBeat:RemoveListener(pokers_return.fun)
                    pokers_return.fun = nil
                    if nil ~= Gold_List then
                        for k, v in pairs(Gold_List) do
                            GameObject.Destroy(v)
                        end
                    end
                end
            end
        )
    end
    UpdateBeat:AddListener(pokers_return.fun)
end

-- 结算展示取消
function BaoZiGamePanel.cal2()
    local resetIndex = nil
    if pokers_return then
        resetIndex = pokers_return.index
        if pokers_return.fun then
            UpdateBeat:RemoveListener(pokers_return.fun)
        end
        if players and players[resetIndex] then
            -- 旧快照恢复保留作兼容，但最后必须以 InitPanel 缓存的标准布局为准，避免快照本身已被污染。
            LuaHelper.SetActive(players[resetIndex].poker1_Img, false)
            LuaHelper.SetActive(players[resetIndex].poker2_Img, false)
            LuaHelper.SetActive(players[resetIndex].point_Img, false)
            players[resetIndex].poker1_Img.transform.sizeDelta = Vector2.New(pokers_return.poker1.size.x, pokers_return.poker1.size.y)
            players[resetIndex].poker1_Img.transform.position = Vector3.New(pokers_return.poker1.position.x, pokers_return.poker1.position.y, pokers_return.poker1.position.z)
            players[resetIndex].poker2_Img.transform.sizeDelta = Vector2.New(pokers_return.poker2.size.x, pokers_return.poker2.size.y)
            players[resetIndex].poker2_Img.transform.position = Vector3.New(pokers_return.poker2.position.x, pokers_return.poker2.position.y, pokers_return.poker2.position.z)
            players[resetIndex].point_Img.transform.sizeDelta = Vector2.New(pokers_return.point.size.x, pokers_return.point.size.y)
            players[resetIndex].point_Img.transform.position = Vector3.New(pokers_return.point.position.x, pokers_return.point.position.y, pokers_return.point.position.z)
        end
    end
    pokers_return = nil
    if resetIndex then
        resetBzSeatCardLayout(resetIndex, false, true)
    end
end

-- 序列帧动画播放(庄家下标,图片路径,图片集,播放间隔,播放次数：0-循环播放,播放结束是否关闭)
function BaoZiGamePanel.playImg(playerIndex, url, plist, time, count, flag)
    if not (playImgTimers) then
        playImgTimers = {}
    end
    if not (time) then
        time = 0.1
    end
    count = #plist * count --总播放次数
    local index = 1
    local pit  --播放动画的Timer
    players[playerIndex].active_Img.gameObject:SetActive(true)
    local fun = function()
        resMgr:SyncLoadSprite(
            url,
            plist[index],
            function(args, extraData)
                players[playerIndex].active_Img.sprite = args[0]
                index = index + 1
                if index > #plist then
                    index = 1
                end
                count = count - 1
                if count == 0 then
                    pit:Stop()
                    if playImgTimers and playImgTimers[playerIndex] then
                        table.remove(playImgTimers, playerIndex)
                    end
                    if not (flag) then
                        players[playerIndex].active_Img.gameObject:SetActive(false)
                    end
                end
            end
        )
    end
    if playImgTimers and playImgTimers[playerIndex] then
        playImgTimers[playerIndex]:Stop()
    end
    pit = Timer.New(fun, time, -1, false)
    playImgTimers[playerIndex] = pit
    pit:Start()
end

-- 庄家播放动画
function BaoZiGamePanel.bankerPlayImg(index)
    if not (playImgTimers) then
        playImgTimers = {}
    end
    if playImgTimers[index] then
        playImgTimers[index]:Stop()
    end
    local list = {}
    for i = 1, 9 do
        table.insert(list, "kaipaidha-00" .. i)
    end
    for i = 10, 12 do
        table.insert(list, "kaipaidha-0" .. i)
    end
    this.playImg(index, "atlas/baozigamekaipaidha", list, nil, 0, false)
end
-- 庄家停止播放动画
function BaoZiGamePanel.bankerNotPlayImg(index)
    players[index].active_Img.gameObject:SetActive(false)
    if playImgTimers and playImgTimers[index] then
        playImgTimers[index]:Stop()
    end
end
-- 显示玩家信息
function BaoZiGamePanel.ShowPlayerInfo(index)
    if players and players[index] and players[index].info and players[index].info.seat then
        local tab = {
            userId = players[index].info.userId,
            fromSeat = players[1].info.seat,
            toSeat = players[index].info.seat,
            chatCoolTab = chatCoolTab,
            emoji = emoji
        }
        Event.Brocast(GameEvent.ShowUI, "BaoZiPlayerInfoPanel", tab)
    end
end
------------------------------------↑↑↑↑↑↑↑↑------------------------------------自定义函数
------------------------------------↓↓↓↓↓↓↓↓------------------------------------按键事件
-- 设置按键
function BaoZiGamePanel.Set_BtnEvent(go)
    Event.Brocast(GameEvent.ShowUI, "BaoZiSetPanel")
end

-- 总结算按键
function BaoZiGamePanel.Calculate_BtnEvent(go)
    calculate_msg.clubId = croom_clubId
    Event.Brocast(GameEvent.ShowUI, "BaoZiResultPanel", calculate_msg)
    Event.Brocast(GameEvent.PlaySFX, 17006) --播放点数声音
end

-- 搓牌按键
function BaoZiGamePanel.RubCard_BtnEvent(go)
    -- 显示搓牌界面
    --检查是否可以搓牌
    if nil == players[1].info.poker1 or nil == players[1].info.poker2 then
        return
    end
    local tab = {}
    tab.pokerIds = {players[1].info.poker1 .. "", players[1].info.poker2 .. ""}
    tab.callFunc = function()
        -- 点击翻牌之后，显示牌和隐藏翻拍按钮
        LuaHelper.SetActive(players[1].rubCard_Btn, false)
        this.showCard(1, players[1].info.poker1, players[1].info.poker2)
        local id = ActionId.Ensure(bzPendingActions, "show", "self")
        cmd_1416.request(nil, id) --发送亮牌请求，让其他玩家能看到自己的牌
    end
    Event.Brocast(GameEvent.ShowUI, "BaoZiRubCardPanel", tab)
end

-- 聊天按键
function BaoZiGamePanel.ChatBtnEvent(go)
    if isAllCal then
        return
    end
    UnityEditorLog("BaoZiGamePanel.ChatBtnEvent(go) 点击")
    Event.Brocast(GameEvent.ShowUI, "BaoZiChatPanel", {chatCoolTab = chatCoolTab})
end

-- 退出按键
function BaoZiGamePanel.Exit_BtnEvent(go)
    UnityEditorLog("BaoZiGamePanel.Exit_BtnEvent(go) 点击")
    -- 游戏进行中(抢庄~结算)不允许中途退出,提示等本局结束(对齐吓牌)
    if croom_inGame then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "当前游戏不允许退出，请等待本局结束~"})
        return
    end
    local tab = {}
    tab.content = "是否返回俱乐部？"
    --tab.isCloseCall = true
    tab.btnData = {
        [1] = {
            fun = function()
                cmd_1408.request()
            end,
            mess = "确定"
        },
        [2] = {
            fun = function()
                UnityEditorLog("取消")
            end,
            mess = "取消"
        }
    }
    Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab)
end

-- 游戏规则按键按键
function BaoZiGamePanel.Round_BtnEvent(go)
    Event.Brocast(GameEvent.ShowUI, "BaoZiRulePanel")
end

function BaoZiGamePanel.OnDownVoice(go)
    if isAllCal then
        return
    end
    if
        (nil ~= chatCoolTab) and (nil ~= chatCoolTab[4]) and ((os.time() - chatCoolTab[4]) < 5) and
            (nil ~= chatCoolTab[1]) and
            ((os.time() - chatCoolTab[1]) < 5)
     then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    LuaHelper.SetActive(Voice, true)

    Event.Brocast(GameEvent.CloseBGM, {})
    Event.Brocast(GameEvent.CloseSFX, {})
    LuaHelper.GetGCloudVoiceManager():StartRecording(
        string.format("%s/recording1.dat", luaAppConfig.GCloundVoiceLocalPath)
    )

    if voiceTimer == nil then
        voiceTimer = UpdateBeat:CreateListener(this.VoiceAnim)
    end
    Image_Frame.fillAmount = 0
    UpdateBeat:AddListener(voiceTimer)
end

function BaoZiGamePanel.VoiceAnim()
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

function BaoZiGamePanel.OnUpVoice(go)
    if isAllCal then
        return
    end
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
        tblVoice[recordFilePath] = players[1].info.userId
    --local player = this.MoveSeaId(tblVoice[recordFilePath])
    --if nil ~= player then
    --    -- player:Talking(true)
    --end
    end
end

--微信
function BaoZiGamePanel.WeChatBtnEvent(go)
    UnityEditorLog("XiaPaiGamePanel.WeChatBtnEvent(go) 点击")
    local content = cn.sharesdk.unity3d.ShareContent.New()
    content:SetText("房间号：" .. croom_roomId)
    content:SetTitle("[欢乐豹子]")
    content:SetImageUrl(luaAppConfig.LogoImageUrl)
    content:SetUrl("www.baidu.com")
    content:SetShareType(cn.sharesdk.unity3d.ContentType.Webpage)
    shareUtils.ShareWeChat(content)
end

--闲聊
-- function BaoZiGamePanel.XianLiaoBtnEvent(go)
-- 	UnityEditorLog("XiaPaiGamePanel.XianLiaoBtnEvent(go) 点击")
-- end

-- 邀请在线人员
function BaoZiGamePanel.InviteBtnEvent(go)
    UnityEditorLog("XiaPaiGamePanel.InviteBtnEvent(go) 点击")
    if croom_roomClubId and croom_roomClubId > 0 then
        Event.Brocast(
            GameEvent.ShowUI,
            "BaoZiInvitePanel",
            {clubId = croom_roomClubId, roomId = croom_roomId, token = croom_token, roomInfo = croom_roomInfo_txt.text}
        )
    end
end

--复制房间号
function BaoZiGamePanel.CopyRoomInfoBtnEvent(go)
    UnityEditorLog("XiaPaiGamePanel.CopyRoomInfoBtnEvent(go) 点击")
    LuaHelper.OnCopy(croom_roomId)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "复制房间号成功"})
end

-- 抢庄
function BaoZiGamePanel.KeepBanker_BtnEvent(go)
    local id = ActionId.Ensure(bzPendingActions, "rob", "1")
    cmd_1410.request(1, id)
end

-- 不当庄
function BaoZiGamePanel.NotBanker_BtnEvent(go)
    local id = ActionId.Ensure(bzPendingActions, "rob", "2")
    cmd_1410.request(2, id)
end

-- 买1张牌
function BaoZiGamePanel.BuyCard1_BtnEvent(go)
    local id = ActionId.Ensure(bzPendingActions, "buy", "1")
    cmd_1418.request(1, id)
end
-- 买2张牌
function BaoZiGamePanel.BuyCard2_BtnEvent(go)
    local id = ActionId.Ensure(bzPendingActions, "buy", "2")
    cmd_1418.request(2, id)
end
-- 上传日志
function BaoZiGamePanel.UploadLogBtnEvent(go)
    UnityEditorLog("XiaPaiGamePanel.UploadLogBtnEvent(go) 点击")
    --local index = 0
    --local fun = function()
    --    if (Application.platform == RuntimePlatform.Android) then
    --        local outPath = LuaHelper.GetOutPath()
    --        if (nil ~= outPath) and ("" ~= outPath) then
    --            index = index + 1
    --            UnityEditorLog(
    --                "--------------------------------这是第" .. index .. "次上传log-------------------------------------"
    --            )
    --            UnityEditorLog("输出log地址：" .. tostring(outPath))
    --            local txtName = string.sub(outPath, string.len(outPath) - 27, string.len(outPath))
    --            --UnityEditorLog("#outPath:"..tostring(#outPath))
    --            --UnityEditorLog("txtName:"..tostring(txtName))
    --            local bucketName = "jinniulog"
    --            local objectName = "baozi/" .. tostring(userData.ID) .. "/" .. txtName
    --             --..".txt"
    --            local bytes = LuaHelper.AuthGetFileData(outPath)
    --             --rawImageHead.texture:EncodeToJPG();
    --            local fun = function(url)
    --                --url 为上传成功的图片地址
    --                UnityEditorLog("上传成功~url：" .. tostring(url))
    --                --if nil ~= callFun then
    --                --	callFun(url)
    --                --end
    --                if 1 == index then
    --                    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "上传Log成功~url：" .. tostring(url)})
    --                end
    --            end
    --            PutFileToOss(bucketName, objectName, bytes, fun)
    --        else
    --            UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
    --        end
    --    else
    --        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "功能未开放~"})
    --    end
    --end
    --local timer = Timer.New(fun, 3, 2, false)
    --timer:Start()
    ------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
    --local timer1 = Timer.New(fun, 60, 2, false)
    --timer1:Start()
    ----------------------------------------------------------------------------------------------------------------------------------------
    UploadLogToOss("jinniulog", "baozi/" .. tostring(userData.ID))
    Event.Brocast(GameEvent.PlaySFX, 10)
end

------------------------------------↑↑↑↑↑↑↑↑------------------------------------按键事件
------------------------------------↓↓↓↓↓↓↓↓------------------------------------服务器响应事件

function BaoZiGamePanel.CallBack_login(msg)
    cmd_1414.request()
end

function BaoZiGamePanel.CallBack_1037(msg)
    UnityEditorLog("BaoZiGamePanel.Callback1037(msg) msg:" .. getTableString(msg))
    local player
    for k, v in ipairs(players) do
        if v.info.userId == msg.userId then
            player = v
            break
        end
    end
    if nil == player then
        return
    end
    if nil == chatCoolTab then
        chatCoolTab = {}
    end
    chatCoolTab[msg.msgType] = os.time() --记录对应的时间戳
    if msg.msgType == 1 then
        --固定聊天内容
        local index = tonumber(msg.content) % 10
        local str = baoZiData.WordContent[index]
        if nil ~= str then
            player.chat_Txt.text = tostring(str)
            LuaHelper.SetActive(player.chat_Txt, true)
            if nil ~= player.chat_Timer then
                player.chat_Timer:Stop()
                player.chat_Timer = nil
            end
            player.chat_Timer =
                Timer.New(
                function()
                    LuaHelper.SetActive(player.chat_Txt, false)
                end,
                2,
                1,
                false
            )
            player.chat_Timer:Start()
            Event.Brocast(GameEvent.PlaySFX, 17020 + index) --聊天
        end
    elseif msg.msgType == 2 then
        --自定义聊天内容
        player.chat_Txt.text = tostring(msg.content)
        LuaHelper.SetActive(player.chat_Txt, true)
        if nil ~= player.chat_Timer then
            player.chat_Timer:Stop()
            player.chat_Timer = nil
        end
        player.chat_Timer =
            Timer.New(
            function()
                LuaHelper.SetActive(player.chat_Txt, false)
            end,
            2,
            1,
            false
        )
        player.chat_Timer:Start()
    elseif msg.msgType == 3 then
        --表情
        local index = tonumber(msg.content)
        local tab = {}
        tab.abName = baoZiData.FaceContent[index].abName
        tab.fileName = baoZiData.FaceContent[index].fileName
        tab.count = baoZiData.FaceContent[index].count
        tab.frame = baoZiData.FaceContent[index].frame
        if (nil ~= tab) and nil ~= next(tab) then
            LuaHelper.SetActive(player.Image_Face, true)
            player.Image_Face:PlayAnim(
                tab.abName,
                tab.fileName,
                tab.count,
                2,
                tab.frame,
                function()
                    LuaHelper.SetActive(player.Image_Face, false)
                end
            )
        end
    elseif msg.msgType == 4 then --
        local recordFilePath = string.format("%s/%s1.dat", luaAppConfig.GCloundVoiceLocalPath, msg.content)
        if nil == tblVoice then
            tblVoice = {}
        end
        tblVoice[recordFilePath] = msg.userId
        LuaHelper.GetGCloudVoiceManager():DownloadRecordedFile(msg.content, recordFilePath, 10000)

        Event.Brocast(GameEvent.CloseBGM, {})
        Event.Brocast(GameEvent.CloseSFX, {})
    elseif msg.msgType == 5 then --5网址，
    elseif msg.msgType == 6 then --6固定消息
    elseif msg.msgType == 7 then
        --7互动表情
        local strArr = string.split(msg.content, ",")
        if 3 == #strArr then
            local index = tonumber(strArr[1])
            local toSeat = tonumber(strArr[2])
            local fromSeat = tonumber(strArr[3])
            if (nil ~= index) and (nil ~= toSeat) and (nil ~= fromSeat) then
                local toPlayer
                local fromPlayer
                for k, v in ipairs(players) do
                    if v.info.seat == toSeat then
                        toPlayer = v
                    end
                    if v.info.seat == fromSeat then
                        fromPlayer = v
                    end
                end
                if nil == toPlayer or nil == fromPlayer then
                    return
                end
                local fromPos = fromPlayer.transf.localPosition
                local toPos = toPlayer.transf.localPosition
                local pre = objPool.FacePool[index]:Spawn(true)
                pre.localPosition = fromPos
                local fun = function()
                    objPool.FacePool[index]:Despawn(pre.gameObject)
                    local tab = {}
                    tab.abName = baoZiData.InteractiveEmoticons[index].abName
                    tab.fileName = baoZiData.InteractiveEmoticons[index].fileName
                    tab.count = baoZiData.InteractiveEmoticons[index].count
                    tab.frame = baoZiData.InteractiveEmoticons[index].frame
                    LuaHelper.SetActive(toPlayer.face_AnimTools, true)
                    toPlayer.face_AnimTools:PlayAnim(
                        tab.abName,
                        tab.fileName,
                        tab.count,
                        2,
                        tab.frame,
                        function()
                            LuaHelper.SetActive(toPlayer.face_AnimTools, false)
                        end
                    )
                    Event.Brocast(GameEvent.PlaySFX, 17030 + index)
                end
                local mySequence = LuaHelper.DOTweenSequence()
                mySequence:Append(pre:DOLocalMove(toPos, 0.5))
                mySequence:AppendCallback(fun)
            end
        end
    end
    UnityEditorLog("BaoZiGamePanel.Callback1037(msg) 完整~")
end
-- 刷新回合 >>1402
function BaoZiGamePanel.CallBack_1402(msg)
    if bzReconnecting then return end
    croom_currRound = msg.currRound
    this.refreshRoundText() -- 局数+服务器时间
    -- 进入任意活动阶段(抢庄1~准备7)即标记"牌局进行中",中途退出会被拦截;总结算(1417)清除
    if msg.roundStage and msg.roundStage >= 1 then croom_inGame = true end
    -- 后续局沿用首局的庄,不再抢庄/选庄:这两个阶段(1抢庄/2选庄)不显示倒计时图标和"抢庄/选庄"文案
    local skipRob = (croom_currRound and croom_currRound > 1) and (msg.roundStage == 1 or msg.roundStage == 2)
    if skipRob then
        this.countdownFun(0, os.time()) --关掉倒计时+隐藏文案
    else
        this.countdownFun(msg.countdown, os.time()) --回合倒计时效果
    end
    -- 重连时服务端 countdown 固定为 0,countdownFun(0) 会隐藏倒计时图标和 Ready_Txt。
    -- 重连进入任意活动阶段(>=1)都要强制激活,否则庄家/闲家都看不到状态文字。
    if croom_isconnect and msg.roundStage and msg.roundStage >= 1 then
        LuaHelper.SetActive(Ready_Txt, true)
        LuaHelper.SetActive(croom_countdown_Img, true)
    end
    if msg.roundStage == 0 then
        --默认
        this.cal2()
        for k, v in ipairs(players) do
            resetBzSeatCardLayout(k, false, true)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(v.transf, "Result_Img"), false)
        end
    elseif msg.roundStage == 1 then
        --抢庄
        if not skipRob then Ready_Txt.text = "抢庄" end
        -- LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/WeChat_Btn"), false)
        -- LuaHelper.SetActive(LuaHelper.FindRectTransform(transform,"Button/XianLiao_Btn"),false)
        LuaHelper.SetActive(Invite_Btn, false)
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/CopyRoomInfo_Btn"), false)
        this.cal2()
        for k, v in ipairs(players) do
            resetBzSeatCardLayout(k, false, true)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(v.transf, "Result_Img"), false)
        end
    elseif msg.roundStage == 2 then
        --选庄
        if not skipRob then Ready_Txt.text = "选庄" end
        LuaHelper.SetActive(KeepBanker_Btn, false)
        LuaHelper.SetActive(NotBanker_Btn, false)
    elseif msg.roundStage == 3 then
        --买牌
        Ready_Txt.text = "买牌"
        -- LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/WeChat_Btn"), false)
        -- LuaHelper.SetActive(LuaHelper.FindRectTransform(transform,"Button/XianLiao_Btn"),false)
        LuaHelper.SetActive(Invite_Btn, false)
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/CopyRoomInfo_Btn"), false)
        for k, v in ipairs(players) do
            LuaHelper.SetActive(v.banker_Arm, false)
            LuaHelper.SetActive(v.banker0_Img, false)
            LuaHelper.SetActive(v.banker1_Img, false)
        end
    elseif msg.roundStage == 4 then
        LuaHelper.SetActive(BuyCard1_Btn, false)
        LuaHelper.SetActive(BuyCard2_Btn, false)
        --发牌
        Ready_Txt.text = "发牌"
        -- 1414 重连包不带 seats；重连落在发牌阶段时用已恢复的 havePoker 推导，避免沿用旧 seats/nil seats。
        local dealSeats = seats or {}
        if (#dealSeats == 0) and croom_isconnect then
            dealSeats = {}
            for _, p in ipairs(players) do
                if p.info and p.info.havePoker and p.info.seat ~= nil then
                    table.insert(dealSeats, p.info.seat)
                end
            end
        end
        --前0.6秒先将金币推到中间
        local music = true
        local playersTemp = {}
        for k, v in ipairs(players) do
            if bzSeatInList(dealSeats, v.info.seat) then
                resetBzSeatCardLayout(k, false, true)
                LuaHelper.SetActive(LuaHelper.FindRectTransform(v.transf, "Result_Img"), false)
                table.insert(playersTemp, v)
            end
            LuaHelper.SetActive(v.banker0_Img, false)
            LuaHelper.SetActive(v.banker1_Img, false)
        end
        if #playersTemp <= 0 then
            UnityEditorLog("[1402] stage4无有效发牌座位，跳过本地发牌动画")
            return
        end
        deal1(playersTemp, playersTemp[1].info.baseScore, music)
        --后0.4秒进行发牌
        local showcardtimer
        local function showcard()
            showcardtimer:Stop()
            for k, v in ipairs(players) do
                if bzSeatInList(dealSeats, v.info.seat) then
                    deal2(v, nil, nil, 0.3, music)
                    music = false
                end
            end
        end
        showcardtimer = Timer.New(showcard, 0.6, -1, false)
        showcardtimer:Start()
    elseif msg.roundStage == 5 then
        --搓牌
        Ready_Txt.text = "搓牌"
    elseif msg.roundStage == 6 then
        --结算：比牌动画(cal1)把庄家牌放大飞到中心后，显示2秒倒计时
        BaoZiRubCardPanel.BgBtnEvent(nil)
        for k, v in ipairs(players) do
            LuaHelper.SetActive(v.rubCard_Btn, false)
        end
        Ready_Txt.text = "结算"
        LuaHelper.SetActive(Ready_Txt, true)
        -- 结算阶段服务端 countdown=0，启动本地2秒倒计时(2→1)
        this.countdownFun(2000, os.time())
        if croom_isconnect then
            LuaHelper.SetActive(croom_countdown_Img, true)
        end
    elseif msg.roundStage == 7 then
        --准备：庄家牌保留在中心位置(不调 cal2 归位)，3-2-1倒计时期间牌面和分数持续可见，
        -- 倒计时结束后由下一局发牌(roundStage 4)或抢庄(roundStage 1)统一清空。
        Ready_Txt.text = "准备"
        if croom_isconnect then
            LuaHelper.SetActive(Ready_Txt, true)
            LuaHelper.SetActive(croom_countdown_Img, true)
        end
        -- 不调 cal2：让 cal1 动画的结果(牌在中心放大)保持到准备倒计时结束
        for k, v in ipairs(players) do
            LuaHelper.SetActive(v.notScore_Txt, false)
            if croom_bankerMode and (croom_bankerMode == 2 or croom_bankerMode == 3) then
                LuaHelper.SetActive(v.banker_Img, false)
                LuaHelper.SetActive(v.bet_Img, true)
                this.bankerNotPlayImg(k)
            end
        end
    elseif msg.roundStage == 0 then
        --等待
        return
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1402(msg) 完整~")
end

-- 在线离线 >> 1403
function BaoZiGamePanel.CallBack_1403(msg)
    for k, v in ipairs(players) do
        if v.info.userId == msg.userId then
            if msg.onlineStatus == 0 then
                -- 在线，隐藏离线图标
                LuaHelper.SetActive(v.isOnline_Img, false)
                LuaHelper.SetActive(v.transf, true)
            else
                -- 离线，显示离线图标
                LuaHelper.SetActive(v.isOnline_Img, true)
            end
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1403(msg) 完整~")
end

-- 加入房间 >> 1405
function BaoZiGamePanel.CallBack_1405(msg)
    if -1 ~= msg.code then
        return
    end
    -- 防御:只有带座位/userId 的"加入广播"才渲染;失败广播(无座位)直接忽略,避免 nil 运算崩溃
    if msg.seat == nil or msg.userId == nil then
        return
    end
    --新玩家相对于当前玩家的下标，当前玩家下标默认为1
    local index = msg.seat - players[1].info.seat + 1
    print(msg.seat, players[1].info.seat)
    if index <= 0 then
        index = index + 12
    end
    this.updatePlayerByIndex(
        index,
        msg.userId,
        msg.score,
        msg.nickName,
        msg.icon,
        1,
        croom_baseScore,
        msg.seat,
        msg.sex
    )
    croom_playerNum = msg.playerNum
    croom_updateText()
    UnityEditorLog("BaoZiGamePanel.CallBack_1405(msg) 完整~")
end
-- 离开房间 >> 1408
function BaoZiGamePanel.CallBack_1408(msg)
    if msg.flag then
        -- 退出后返回【俱乐部牌桌列表】(不是停在大厅)。优先"来源俱乐部"CurClubId(参考吓牌/跑得快)
        local savedClubId = croom_clubId
        local globalData = require "Common.GlobalData"
        if globalData.CurClubId and globalData.CurClubId ~= 0 then
            savedClubId = globalData.CurClubId
        end
        if not IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi", clubId = savedClubId})
        end
        Event.Brocast(GameEvent.CloseUI, "BaoZiGamePanel")
        -- MainPanel 已存在时上面的 ShowViewByArgs 不会触发,需手动跳回俱乐部牌桌列表
        if savedClubId ~= nil and savedClubId ~= 0 then
            Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
        end
        return
    end
    croom_playerNum = msg.playerNum
    croom_playerNum_txt.text = "人数：" .. croom_playerNum .. "人"
    if nil ~= msg.userId then
        for k, v in ipairs(players) do
            if v.info.userId == msg.userId then
                LuaHelper.SetActive(v.bet_Img, true)
                LuaHelper.SetActive(v.transf, false)
                LuaHelper.SetActive(v.banker_Img, false)
                this.bankerNotPlayImg(k)
            end
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1408(msg) 完整~")
end

--抢庄 >> 1410
-- 抢庄/不抢庄 指示图弹出动画:从小弹到原始大小(origScale),让"抢庄"有明显的出现动效
function BaoZiGamePanel.popShow(img, origScale)
    if not img then
        return
    end
    LuaHelper.SetActive(img, true)
    local tf = img.transform
    if not origScale then
        origScale = Vector3.New(1, 1, 1)
    end
    tf.localScale = Vector3.New(origScale.x * 0.3, origScale.y * 0.3, origScale.z)
    tf:DOScale(origScale, 0.25 / baoZiData.apeed)
end

function BaoZiGamePanel.CallBack_1410(msg)
    if bzReconnecting then return end
    if msg.code ~= 0 then
        -- 上庄要求不足等被拒:弹提示,不隐藏按钮,玩家可改点"不抢"
        if msg.error and msg.error ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = msg.error})
        end
        return
    end
    ActionId.Clear(bzPendingActions, "rob")
    if msg.banker ~= 0 then
        for k, v in ipairs(players) do
            if v.info.userId == msg.userId then
                if k == 1 then
                    --如果是自己，则关闭按键
                    LuaHelper.SetActive(KeepBanker_Btn, false)
                    LuaHelper.SetActive(NotBanker_Btn, false)
                end
                if msg.banker == 1 then
                    this.popShow(v.banker1_Img, v.banker1_Scale) -- 抢庄:弹出
                elseif msg.banker == 2 then
                    this.popShow(v.banker0_Img, v.banker0_Scale) -- 不抢庄:弹出
                end
            end
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1410(msg) 完整~")
end

--设置有效座位(发牌) >> 1411
function BaoZiGamePanel.CallBack_1411(msg)
    if bzReconnecting then return end
    if msg.code == 307 then
        this.countdownFun(msg.countdown, os.time())
        Ready_Txt.text = "庄家积分不足"
        return
    elseif msg.code ~= 0 then
        return
    end
    -- LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/WeChat_Btn"), false)
    -- LuaHelper.SetActive(LuaHelper.FindRectTransform(transform,"Button/XianLiao_Btn"),false)
    LuaHelper.SetActive(Invite_Btn, false)
    LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/CopyRoomInfo_Btn"), false)
    -- 发牌即买牌阶段结束:隐藏买牌按钮。服务端 setStage(4) 不广播 1402(stage4),
    -- 故不能靠 1402 隐藏,必须在发牌(1411)这里隐藏,否则发牌后按钮还在、点了会报错。
    LuaHelper.SetActive(BuyCard1_Btn, false)
    LuaHelper.SetActive(BuyCard2_Btn, false)
    this.cal2()
    seats = msg.seats or {}
    msg.notScore = msg.notScore or {}
    local music = true
    for k, v in ipairs(players) do
        -- 每局发牌前强制恢复两张牌的预制体标准布局，避免重连/结算动画污染下一局发牌目标坐标。
        resetBzSeatCardLayout(k, false, true)
        LuaHelper.SetActive(v.result_Img, false)
        v.info.havePoker = false
        v.info.showPoker = false
        v.info.poker1 = nil
        v.info.poker2 = nil
        -- 每局发牌先清掉上一局的"分数不足"标记:本局仍不足会在下面重新标。
        -- 这样分数赢回到对应倍数后,这一家自动恢复发牌且标记消失(赢回去恢复)。
        if v.notScore_Txt then
            LuaHelper.SetActive(v.notScore_Txt, false)
        end
    end
    for k, v in ipairs(players) do
        --有效位置，进行发牌，只有第一次发牌播放音乐
        if bzSeatInList(seats, v.info.seat) then
            v.info.havePoker = true
            deal2(v, nil, nil, 0.3, music)
            music = false
        end
        for nk, nv in ipairs(msg.notScore) do
            if nv == v.info.seat then
                LuaHelper.SetActive(v.notScore_Txt, true)
            end
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1411(msg) 完整~")
end

-- 搓牌阶段 >> 1412（私发：服务端只把某座位的牌发给该座位的主人，所以本消息一定是"本人某个座位"的牌）
function BaoZiGamePanel.CallBack_1412(msg)
    --【按座位精确匹配】定位显示槽位：原来用相对座位算术 index=msg.seat-自己座位+1，
    -- 在"中途加入 / 买牌生成分身"时，自己座位基准会过期、算术会把牌和搓牌按钮【错位/碰撞到别家槽位】，
    -- 导致看起来"所有人都能搓牌"。改为按 info.seat 精确找槽位。
    local localUid = players[1] and players[1].info and players[1].info.userId
    local index
    for i, p in ipairs(players) do
        if p and p.info and p.info.seat == msg.seat then
            index = i
            break
        end
    end
    -- 【安全护栏】只有该槽位确属本人(userId==自己，分身与本体同 userId)时才显示本人底牌+搓牌按钮，
    -- 绝不把搓牌按钮/底牌显示到别家槽位（即便座位映射异常也不会泄漏/误显示到别人）。
    if not index or not players[index].info or localUid == nil or players[index].info.userId ~= localUid then
        UnityEditorLog("[1412] 未匹配到本人座位槽位, msg.seat=" .. tostring(msg.seat))
        return
    end
    players[index].info.poker1 = msg.pokers[1]
    players[index].info.poker2 = msg.pokers[2]
    ensureBzTwoCardsVisible(index)
    LuaHelper.SetActive(players[index].rubCard_Btn, true)
    local function rubCardEvent(go)
        local tab = {}
        tab.pokerIds = {players[index].info.poker1 .. "", players[index].info.poker2 .. ""}
        tab.callFunc = function()
            -- 点击翻牌之后，显示牌和隐藏翻拍按钮
            LuaHelper.SetActive(players[index].rubCard_Btn, false)
            this.showCard(index, players[index].info.poker1, players[index].info.poker2)
            local id = ActionId.Ensure(bzPendingActions, "show", tostring(players[index].info.seat or "self"))
            cmd_1416.request(players[index].info.seat, id) --发送亮牌请求，让其他玩家能看到自己的牌
        end
        Event.Brocast(GameEvent.ShowUI, "BaoZiRubCardPanel", tab)
    end
    local listener = UIEventListener.Get(players[index].rubCard_Btn.gameObject)
    listener.onClick = rubCardEvent
    UnityEditorLog("BaoZiGamePanel.CallBack_1412(msg) 完整~")
end

-- 结算,播放庄家的声音
function BaoZiGamePanel.CallBack_1413(msg)
    if bzReconnecting then return end
    Ready_Txt.text = "结算"
    for mk, mv in pairs(msg.info) do
        for k, v in ipairs(players) do
            if mv.seat == v.info.seat then
                if mv.seat == msg.seat then
                    -- 只报庄家的点数(闲家不报)。服务端"sex"字段塞的是【点数】不是性别,
                    -- 语音性别固定男声(0);"X点/豹X"由 showCard 用同一副牌算出,必与展示一致。
                    local gender = 0
                    Event.Brocast(GameEvent.PlaySFX, 62003 + 10 * gender) --庄家(男)
                    this.showCard(k, mv.pokers[1], mv.pokers[2], gender, 0.7)
                else
                    this.showCard(k, mv.pokers[1], mv.pokers[2]) --闲家:只亮牌,不报点数
                end
                if mv.seat == msg.seat then
                    -- 确保庄家牌面已激活(兜底:防止 cal1 读到零点位置)
                    if v.poker1_Img then LuaHelper.SetActive(v.poker1_Img.gameObject, true) end
                    if v.poker2_Img then LuaHelper.SetActive(v.poker2_Img.gameObject, true) end
                    if v.point_Img then LuaHelper.SetActive(v.point_Img.gameObject, true) end
                    LuaHelper.SetActive(v.pointBlack_Img, false)
                    -- 结算:把庄家(对比家)的两张牌+点数放大移动到牌桌中心展示
                    this.cal1(k)
                end
                local point = LuaHelper.FindComponent(v.transf, "Result_Img/Result_Txt", "Text")
                if mv.winScore > 0 then
                    mv.winScore = "+" .. mv.winScore
                end
                point.text = mv.winScore
                v.score_Txt.text = mv.score
                LuaHelper.SetActive(LuaHelper.FindRectTransform(v.transf, "Result_Img"), true)
            end
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1413(msg) 完整~")
end

-- 重新连接 >> 1414
function BaoZiGamePanel.CallBack_1414(msg)
    local now = os.time()
    if msg.code == 0 then
        -- === 快照重连:深度清理+牌面重置 ===
        this.cal2()
        if countdownTimer then countdownTimer:Stop(); countdownTimer = nil end
        if playImgTimers then for _,t in pairs(playImgTimers) do t:Stop(); t = nil end end
        if replayCo then coroutine.stop(replayCo); replayCo = nil end
        if players then for i = 1, #players do resetBzSeatCardLayout(i, false, true) end end
        -- 关闭断线前遗留的搓牌/结算弹窗,避免和快照重建的新UI叠在一起
        if IsPanelActive("BaoZiRubCardPanel") then
            Event.Brocast(GameEvent.CloseUI, "BaoZiRubCardPanel")
        end
        if IsPanelActive("BaoZiResultPanel") then
            Event.Brocast(GameEvent.CloseUI, "BaoZiResultPanel")
        end
        -- 重置所有座位显示
        for k, v in ipairs(players) do
            LuaHelper.SetActive(v.pointBlack_Img, false)
            LuaHelper.SetActive(v.point_Img, false)
            LuaHelper.SetActive(v.result_Img, false)
            LuaHelper.SetActive(v.transf, false)
            LuaHelper.SetActive(v.rubCard_Btn, false)
        end
        -- 获取房间基本信息(roomId 才是服务端真实房间标识,displayRoomId 仅用于展示文本)
        croom_roomId = msg.roomId
        -- 显示用房间号:优先取 displayRoomId(6位),没有则用 roomId
        local displayRoomId = msg.displayRoomId or msg.roomId
        croom_currRound = msg.currRound
        croom_maxRound = msg.maxRound
        croom_inGame = (msg.roomStatus and msg.roomStatus ~= 0 and msg.roomStatus ~= 4) or false
        -- 服务器时钟:serverTime 为毫秒(GetReconnectData),换算成秒启动时钟
        if msg.serverTime and tonumber(msg.serverTime) then
            this.startBzClock(tonumber(msg.serverTime) / 1000)
        end
        croom_playerNum = msg.playerNum
        if croom_playerNum <= 0 then
            croom_playerNum = 1
        end
        croom_roomCardType = msg.roomCardType
        croom_minPlayerNum = msg.minPlayerNum
        croom_maxPlayerNum = msg.maxPlayerNum
        croom_bankerMode = msg.bankerMode
        croom_bankerScore = msg.bankerScore
        croom_baseScore = msg.baseScore
        croom_water = msg.water
        croom_minScore = msg.minScore
        croom_token = msg.token
        croom_roomClubId = msg.gameClubId
        if not(croom_roomClubId) or croom_roomClubId == 0 then
            croom_roomClubId = msg.roomClubId
        end
        croom_clubId = msg.clubId
        -- 重连回来时房间已结束
        if msg.roomStatus == 4 or msg.roundStage == -1 then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "房间已结束", time = 2})
            local savedClubId = croom_clubId
            local globalData = require "Common.GlobalData"
            if globalData.CurClubId and globalData.CurClubId ~= 0 then
                savedClubId = globalData.CurClubId
            end
            if not IsPanelActive("MainPanel") then
                Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi", clubId = savedClubId})
            end
            if IsPanelActive("BaoZiGamePanel") then
                Event.Brocast(GameEvent.CloseUI, "BaoZiGamePanel")
            end
            if savedClubId ~= nil and savedClubId ~= 0 then
                Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
            end
            return
        end
        -- 设置房间内文本(用 displayRoomId 展示)
        croom_roomId_txt.text = "房间号：" .. displayRoomId
        croom_round_txt.text = "局数：" .. croom_currRound .. "/" .. croom_maxRound
        croom_playerNum_txt.text = "人数：" .. croom_playerNum .. "人"
        -- 判断房间是否开始，显示部分按钮
        if nil ~= msg.roomStatus and msg.roomStatus == 0 then
            LuaHelper.SetActive(Invite_Btn, false)
            if nil == msg.clubId or msg.clubId == 0 then
                LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/CopyRoomInfo_Btn"), true)
            end
        else
            LuaHelper.SetActive(Invite_Btn, false)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Button/CopyRoomInfo_Btn"), false)
        end
        -- 判断是否可以抢庄
        if msg.robBanker == 1 then
            LuaHelper.SetActive(KeepBanker_Btn, true)
            LuaHelper.SetActive(NotBanker_Btn, true)
        end

        -- 设置当前玩家的座位
        players[1].info.seat = msg.seat
        -- 单次遍历恢复所有玩家状态(参考旧版:不先清空再重建,直接覆盖)
        local settleIndex = nil
        local isSettleSnapshot = (tonumber(msg.roundStage) or 0) >= 6
        for k, v in pairs(msg.playerInfo or {}) do
            local index = v.seat - players[1].info.seat + 1
            if index <= 0 then
                index = index + 12
            end
            -- 设置玩家基本信息
            local onlineStatus = (v.onlineStatus or 0) + 1
            this.updatePlayerByIndex(
                index,
                v.userId,
                v.score or "",
                v.nickName,
                v.icon,
                onlineStatus,
                msg.baseScore,
                v.seat,
                v.sex
            )
            -- 保存牌面数据到玩家info
            players[index].info.havePoker = v.havePoker or false
            players[index].info.showPoker = v.showPoker or false
            players[index].info.poker1 = v.poker1
            players[index].info.poker2 = v.poker2
            players[index].info.calculate = v.calculate or false
            -- 显示是不是庄家
            if v.banker == 1 then
                LuaHelper.SetActive(players[index].banker_Img, true)
                LuaHelper.SetActive(players[index].bet_Img, false)
                this.bankerPlayImg(index)
            else
                LuaHelper.SetActive(players[index].banker_Img, false)
                LuaHelper.SetActive(players[index].bet_Img, true)
                this.bankerNotPlayImg(index)
            end
            -- 显示抢庄闲
            LuaHelper.SetActive(players[index].banker0_Img, false)
            LuaHelper.SetActive(players[index].banker1_Img, false)
            if v.robBanker == 2 then
                LuaHelper.SetActive(players[index].banker0_Img, true)
            elseif v.robBanker == 1 or v.robBanker == 3 then
                LuaHelper.SetActive(players[index].banker1_Img, true)
            end
            -- 显示牌面(与旧版 CallBack_1414 一致:showPoker 决定牌面/牌背,roundStage==6 结算全体亮牌)
            LuaHelper.SetActive(players[index].rubCard_Btn, false)
            if v.havePoker then
                -- 确保牌面图片激活(兜底:避免占位牌不显示)
                if players[index].poker1_Img then LuaHelper.SetActive(players[index].poker1_Img.gameObject, true) end
                if players[index].poker2_Img then LuaHelper.SetActive(players[index].poker2_Img.gameObject, true) end
                if v.showPoker or v.calculate or isSettleSnapshot then
                    this.showCard(index, v.poker1, v.poker2)
                else
                    local cardBack = localDataUtils.GetCardBack()
                    if nil == cardBack or "" == cardBack then
                        cardBack = "521"
                    end
                    this.showCard(index, cardBack, cardBack)
                    -- 未亮牌且非结算/计算阶段:显示搓牌按钮
                    if not v.calculate and not isSettleSnapshot then
                        if players[1].info.userId and players[1].info.userId == v.userId then
                            LuaHelper.SetActive(players[index].rubCard_Btn, true)
                        end
                    end
                end
                -- 恢复私牌/搓牌(仅在非结算/未计算时,已亮牌不需要搓)
                if v.rubCard and not v.calculate and not isSettleSnapshot then
                    local msgTemp = {}
                    msgTemp.seat = v.seat
                    msgTemp.pokers = {v.poker1, v.poker2}
                    this.CallBack_1412(msgTemp)
                end
            end
            -- 显示结算分数
            if v.calculate then
                local point = LuaHelper.FindComponent(players[index].transf, "Result_Img/Result_Txt", "Text")
                local winScore = v.winScore or 0
                if winScore > 0 then
                    winScore = "+" .. winScore
                end
                point.text = winScore
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[index].transf, "Result_Img"), true)
            else
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[index].transf, "Result_Img"), false)
            end
            -- 标识买牌下标
            if v.index and v.index > 0 then
                players[index].baseScore_Txt.text = "x" .. (v.index + 1)
            end
            -- 记录结算/准备展示阶段的结算座位(用于按 Snapshot 恢复牌桌中心放大状态)
            if isSettleSnapshot then
                if msg.settleSeat ~= nil and msg.settleSeat >= 0 and v.seat == msg.settleSeat then
                    settleIndex = index
                elseif settleIndex == nil and v.banker == 1 then
                    settleIndex = index
                end
            end
        end
        -- 兜底:如果 settleIndex 仍为空(服务端未下发 settleSeat 且无庄家标记),取第一个已结算的玩家
        if isSettleSnapshot and settleIndex == nil then
            for _, v in pairs(msg.playerInfo or {}) do
                if v.calculate then
                    local idx = v.seat - players[1].info.seat + 1
                    if idx <= 0 then idx = idx + 12 end
                    settleIndex = idx
                    break
                end
            end
        end
        -- 结算牌已亮(roundStage>=6):隐藏搓牌按钮,防roundStage=7时bzReconnecting跳过1402导致残留。
        -- 注意:必须只在结算阶段才这样一刀切隐藏——之前漏了 isSettleSnapshot 判断,
        -- 导致重连落在"搓牌期间"(还没点搓牌)时,上面循环里刚为自己座位显示出来的
        -- rubCard_Btn(line 2327)又被这里无条件隐藏,搓牌按钮直接消失。
        if isSettleSnapshot then
            for _, pl in ipairs(players) do
                LuaHelper.SetActive(pl.rubCard_Btn, false)
            end
        end
        -- 回合倒计时:优先 actionEndAt 墙钟,其次服务端 remaining countdown(毫秒)
        croom_isconnect = true
        local msg2 = {}
        local remainMs = tonumber(msg.countdown) or 0
        if msg.actionEndAt and tonumber(msg.actionEndAt) and tonumber(msg.actionEndAt) > 0 then
            local nowMs = tonumber(msg.serverTimeMs) or (os.time() * 1000)
            remainMs = tonumber(msg.actionEndAt) - nowMs
            if remainMs < 0 then remainMs = 0 end
        end
        msg2.countdown = remainMs
        msg2.currRound = msg.currRound
        msg2.roundStage = msg.roundStage
        -- 快照重建已在上面完成,此处提前解除守卫,否则内部调用 CallBack_1402 会被
        -- bzReconnecting 自身短路掉,导致回合/倒计时文本刷新不出来
        bzEndReconnect()
        this.CallBack_1402(msg2)
        -- 重连落在结算/结算后准备展示阶段:结算座位的牌直接停在牌桌中心，完全由 Snapshot 恢复，不依赖错过的1413动画。
        if isSettleSnapshot and settleIndex ~= nil and players[settleIndex] then
            local p = players[settleIndex]
            if not pokers_return then
                pokers_return = {}
            end
            pokers_return.index = settleIndex
            pokers_return.poker1 = {size = {x = p.poker1_Img.transform.sizeDelta.x, y = p.poker1_Img.transform.sizeDelta.y}, position = {x = p.poker1_Img.transform.position.x, y = p.poker1_Img.transform.position.y, z = p.poker1_Img.transform.position.z}}
            pokers_return.poker2 = {size = {x = p.poker2_Img.transform.sizeDelta.x, y = p.poker2_Img.transform.sizeDelta.y}, position = {x = p.poker2_Img.transform.position.x, y = p.poker2_Img.transform.position.y, z = p.poker2_Img.transform.position.z}}
            pokers_return.point = {size = {x = p.point_Img.transform.sizeDelta.x, y = p.point_Img.transform.sizeDelta.y}, position = {x = p.point_Img.transform.position.x, y = p.point_Img.transform.position.y, z = p.point_Img.transform.position.z}}
            local cx, cy = 0, 0
            if Gold_Pre then cx = Gold_Pre.transform.position.x; cy = Gold_Pre.transform.position.y end
            local maxSize = 2
            local halfGap = (p.poker1_Img.transform.sizeDelta.x) * maxSize * 0.6
            if halfGap <= 0 then halfGap = 120 end
            p.poker1_Img.transform.position = Vector3.New(cx - halfGap, cy, p.poker1_Img.transform.position.z)
            p.poker1_Img.transform.sizeDelta = Vector2.New(p.poker1_Img.transform.sizeDelta.x * maxSize, p.poker1_Img.transform.sizeDelta.y * maxSize)
            LuaHelper.SetActive(p.poker1_Img.gameObject, true)
            p.poker2_Img.transform.position = Vector3.New(cx + halfGap, cy, p.poker2_Img.transform.position.z)
            p.poker2_Img.transform.sizeDelta = Vector2.New(p.poker2_Img.transform.sizeDelta.x * maxSize, p.poker2_Img.transform.sizeDelta.y * maxSize)
            LuaHelper.SetActive(p.poker2_Img.gameObject, true)
            p.point_Img.transform.position = Vector3.New(cx, cy, p.point_Img.transform.position.z)
            LuaHelper.SetActive(p.point_Img.gameObject, true)
            LuaHelper.SetActive(p.pointBlack_Img, false)
            Event.Brocast(GameEvent.PlaySFX, 62003)
            UnityEditorLog("[BZ重连] 结算直达高潮 settleIndex=" .. tostring(settleIndex))
        end
        -- 语音/聊天/互动表情一律屏蔽
        LuaHelper.SetActive(Video_Btn,false)
        LuaHelper.SetActive(Chat_Btn,false)
        emoji = false
        UnityEditorLog("重新连接成功 >> 1414")
    elseif msg.code == 105 then
        local function toMain()
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "房间已结束", time = 2})
            local savedClubId = croom_clubId
            local globalData = require "Common.GlobalData"
            if globalData.CurClubId and globalData.CurClubId ~= 0 then
                savedClubId = globalData.CurClubId
            end
            if not IsPanelActive("MainPanel") then
                Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi", clubId = savedClubId})
            end
            if IsPanelActive("BaoZiGamePanel") then
                Event.Brocast(GameEvent.CloseUI, "BaoZiGamePanel")
            end
            if IsPanelActive("BaoZiResultPanel") then
                Event.Brocast(GameEvent.CloseUI, "BaoZiResultPanel")
            end
            if savedClubId ~= nil and savedClubId ~= 0 then
                Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
            end
        end
        local toTime = Timer.New(toMain,1,1,false)
        toTime:Start()
    else
        UnityEditorLog("重新连接失败 >> 1414")
    end
    bzEndReconnect()
    UnityEditorLog("BaoZiGamePanel.CallBack_1414(msg) 完整~")
end

-- 选庄 >> 1415
function BaoZiGamePanel.CallBack_1415(msg)
    if bzReconnecting then return end
    local bankerImg = nil
    local betImg = nil
    local bankerIndex = nil
    local active_Img
    for k, v in ipairs(players) do
        --关掉显示的文字
        if v.info.seat == msg.seat then
            bankerImg = v.banker_Img
            betImg = v.bet_Img
            bankerIndex = k
            active_Img = v.active_Img
        end
        LuaHelper.SetActive(v.banker_Img, false)
        LuaHelper.SetActive(v.bet_Img, true)
        this.bankerNotPlayImg(k)
    end
    LuaHelper.SetActive(KeepBanker_Btn, false)
    LuaHelper.SetActive(NotBanker_Btn, false)
    -- 只有首局抢庄/选庄才转盘;后续局沿用首局的庄(服务端只下发庄家一个座位 #seats<=1),
    -- 直接亮庄,不播放转盘动画/选庄声音/倒计时——抢到就一直坐庄。
    if not msg.seats or #msg.seats <= 1 then
        for k, v in ipairs(players) do
            LuaHelper.SetActive(v.banker0_Img, false)
            LuaHelper.SetActive(v.banker1_Img, false)
        end
        LuaHelper.SetActive(bankerImg, true)
        LuaHelper.SetActive(betImg, false)
        if bankerIndex then this.bankerPlayImg(bankerIndex) end
        LuaHelper.SetActive(active_Img, true)
        UnityEditorLog("BaoZiGamePanel.CallBack_1415(msg) 后续局沿用庄家,直接亮庄~")
        return
    end
    local playersTemp = {} --转圈的玩家
    for k, v in pairs(msg.seats) do
        for pk, pv in ipairs(players) do
            if pv.info and pv.info.seat == v then
                table.insert(playersTemp, pv)
                break
            end
        end
    end
    -- 兜底:候选座位能在本机匹配到的玩家不足2个时(如对家未渲染),转盘转不起来,
    -- 改用本机所有"已就座"(info.seat 非空)的玩家来转,保证至少在在场玩家间形成转盘。
    if #playersTemp < 2 then
        playersTemp = {}
        for pk, pv in ipairs(players) do
            if pv.info and pv.info.seat ~= nil then
                table.insert(playersTemp, pv)
            end
        end
    end
    local num = 12 / math.max(#playersTemp, 1) --转的圈数
    -- 转盘高亮:banker_Arm(HeadBg_Img/Banker_Img)在本预制体没有指定图,亮了也看不见。
    -- 改用可见的"庄"标 banker_Img 在玩家间跳动形成转盘效果(同时兼容亮 banker_Arm)。
    local function armOn(p)
        LuaHelper.SetActive(p.banker_Arm, true)
        LuaHelper.SetActive(p.banker_Img, true)
        LuaHelper.SetActive(p.bet_Img, false)
    end
    local function armOff(p)
        LuaHelper.SetActive(p.banker_Arm, false)
        LuaHelper.SetActive(p.banker_Img, false)
        LuaHelper.SetActive(p.bet_Img, true)
    end
    local showtime
    local index = 0
    local showtime2
    local function show2()
        armOff(playersTemp[index])
        if nil ~= showtime2 then
            showtime2:Stop()
            for k, v in ipairs(players) do
                --关掉显示的文字
                LuaHelper.SetActive(v.banker0_Img, false)
                LuaHelper.SetActive(v.banker1_Img, false)
            end
            LuaHelper.SetActive(bankerImg, true)
            LuaHelper.SetActive(betImg, false)
            this.bankerPlayImg(bankerIndex)
            LuaHelper.SetActive(active_Img, true)
        end
    end
    local function show()
        if index ~= 0 then
            armOff(playersTemp[index])
        end
        index = index + 1
        if index > #playersTemp then
            num = num - 1
            index = 1
        end
        armOn(playersTemp[index])
        if num <= 0 then
            -- 命中庄家座位则停;若庄家不在转圈列表(本机未渲染该座),转完一整圈也强制停,避免空转不停
            local landed = (msg.seat == playersTemp[index].info.seat)
            if nil ~= showtime and (landed or index == #playersTemp) then
                showtime:Stop()
                showtime2 = Timer.New(show2, 1, -1, false)
                showtime2:Start()
                Event.Brocast(GameEvent.PlaySFX, 62001) --播放:选庄
            else
                Event.Brocast(GameEvent.PlaySFX, 62002) --播放:选庄
            end
        else
            Event.Brocast(GameEvent.PlaySFX, 62002) --播放:选庄
        end
    end
    showtime = Timer.New(show, 0.1, -1, false)
    if #playersTemp > 0 then
        showtime:Start()
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1415(msg) 完整~")
end

-- 亮牌 >> 1416
function BaoZiGamePanel.CallBack_1416(msg)
    if bzReconnecting then return end
    ActionId.Clear(bzPendingActions, "show")
    for k, v in ipairs(players) do
        if v.info.seat == msg.seat then
            this.showCard(k, msg.pokers[1], msg.pokers[2], v.info.sex)
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1416(msg) 完整~")
end

-- 总结算 >> 1417
function BaoZiGamePanel.CallBack_1417(msg)
    if bzReconnecting then return end
    calculate_msg = msg
    calculate_msg.clubId = croom_clubId
    LuaHelper.SetActive(buttons.calculate_btn, true)
    isAllCal = true
    croom_inGame = false -- 总结算:整桌结束,允许退出返回俱乐部
    UnityEditorLog("BaoZiGamePanel.CallBack_1417(msg) 完整~")
end

-- 买牌 >> 1418
function BaoZiGamePanel.CallBack_1418(msg)
    if bzReconnecting then return end
    if msg.code ~= 0 then
        if msg.code == 301 then
            -- 积分不足:买这么多家分数不够(买1家需2倍发牌限制,买2家需3倍)。提示但【不隐藏按钮】,
            -- 让玩家还能改买少一点(买1家)或不买。
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "积分不足，买不了这么多家"})
            return
        end
        LuaHelper.SetActive(BuyCard1_Btn, false)
        LuaHelper.SetActive(BuyCard2_Btn, false)
        return
    end
    if msg.userId == players[1].info.userId then
        ActionId.Clear(bzPendingActions, "buy")
        LuaHelper.SetActive(BuyCard1_Btn, false)
        LuaHelper.SetActive(BuyCard2_Btn, false)
    end
    --买牌之后座位一般都会有变化，重新排座位
    croom_playerNum = msg.playerNum
    croom_playerNum_txt.text = "人数：" .. croom_playerNum .. "人"
    for k, v in pairs(msg.info) do
        if v.userId == players[1].info.userId and v.index == 0 then
            players[1].info.seat = v.seat
        end
    end
    for k, v in pairs(msg.info) do
        local index = v.seat - players[1].info.seat + 1
        if index <= 0 then
            index = index + 12
        end
        players[index].seat = v.seat
        players[index].baseScore_Txt.text = croom_baseScore
        this.updatePlayerByIndex(
            index,
            v.userId,
            v.score,
            v.nickName,
            v.icon,
            v.status + 1,
            croom_baseScore,
            v.seat,
            v.sex
        )
        players[index].info.index = v.index
        LuaHelper.SetActive(players[index].transf, true)
        if v.banker == 0 then
            LuaHelper.SetActive(players[index].banker_Img, false)
            LuaHelper.SetActive(players[index].bet_Img, true)
            this.bankerNotPlayImg(index)
        elseif v.banker == 1 then
            LuaHelper.SetActive(players[index].banker_Img, true)
            LuaHelper.SetActive(players[index].bet_Img, false)
            this.bankerPlayImg(index)
        end
        if v.index > 0 then
            players[index].baseScore_Txt.text = "x" .. (v.index + 1)
            players[index].score_Txt.text = ""
        end
    end
    print("买牌成功,userId=" .. msg.userId)
    UnityEditorLog("BaoZiGamePanel.CallBack_1418(msg) 完整~")
end

-- 开始买牌 >> 1419
function BaoZiGamePanel.CallBack_1419(msg)
    if bzReconnecting then return end
    --将按键显示，让玩家进行买牌
    if msg.num >= 1 then
        LuaHelper.SetActive(BuyCard1_Btn, true)
    end
    if msg.num >= 2 then
        LuaHelper.SetActive(BuyCard2_Btn, true)
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1419(msg) 完整~")
end

-- 其他人重新连接 >> 1420
function BaoZiGamePanel.CallBack_1420(msg)
    -- 新服务端只广播 userId/onlineStatus，收到即清除该玩家离线标志。
    if msg.info == nil and msg.userId ~= nil then
        this.CallBack_1403({userId = msg.userId, onlineStatus = 0})
        UnityEditorLog("BaoZiGamePanel.CallBack_1420(msg) 简单上线广播完整~")
        return
    end
    for k, v in pairs(msg.info or {}) do
        local index = v.seat - players[1].info.seat + 1
        if index < 1 then
            index = index + 12
        end
        this.updatePlayerByIndex(index, v.userId, v.score, v.nickName, v.icon, 1, croom_baseScore, v.seat, v.sex)
        if v.index > 0 then
            players[index].baseScore_Txt.text = "x" .. (v.index + 1)
            players[index].info.index = v.index
        end
        if v.banker == 0 then
            LuaHelper.SetActive(players[index].banker_Img, false)
            LuaHelper.SetActive(players[index].bet_Img, true)
            this.bankerNotPlayImg(index)
        elseif v.banker == 1 then
            LuaHelper.SetActive(players[index].banker_Img, true)
            LuaHelper.SetActive(players[index].bet_Img, false)
            this.bankerPlayImg(index)
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1420(msg) 完整~")
end

-- 允许抢庄(开始抢庄) >> 1421
function BaoZiGamePanel.CallBack_1421(msg)
    if bzReconnecting then return end
    LuaHelper.SetActive(KeepBanker_Btn, true)
    LuaHelper.SetActive(NotBanker_Btn, true)
    UnityEditorLog("BaoZiGamePanel.CallBack_1421(msg) 完整~")
end

--玩家上分
function BaoZiGamePanel.CallBack_1423(msg)
    for k, v in ipairs(players) do
        if v.info.seat == msg.seat then
            v.score_Txt.text = tostring(msg.score)
        end
    end
    UnityEditorLog("BaoZiGamePanel.CallBack_1423(msg) 完整~")
end
------------------------------------↑↑↑↑↑↑↑↑------------------------------------服务器响应事件

function BaoZiGamePanel.ChangeDesktop(index)
    if nil ~= index then
        for k, v in ipairs(Desktops) do
            if k == index then
                LuaHelper.SetActive(v, true)
            else
                LuaHelper.SetActive(v, false)
            end
        end
    end
end
