---
--- Created by Tool
--- DateTime:
--- Des: 游戏界面
---
---单文件局部变量达到上限是100个(不包含函数内)，目前一共72个

-- 比牌亮牌动画切换(对比用):"flip"=翻牌横向翻开 / "breath"=呼吸放大缩回 / "none"=无动画
REVEAL_ANIM = "flip"

-- 牌型整数 -> 名称(用于推荐牌型面板显示),与服务端 hand_type.go 一致
SSS_TYPE_NAME = {
    [1] = "乌龙", [2] = "对子", [3] = "两对", [4] = "三条", [5] = "顺子",
    [6] = "同花", [7] = "葫芦", [8] = "铁支", [9] = "同花顺",
    [10] = "双王", [11] = "三王", [12] = "五同",
}

-- 推荐牌型方案项的垂直中心(面板pivot顶,y=0在顶线);标签与方案项共用,保证上下居中对齐
-- 面板高 360,中心= -180,放在中心实现"相对面板上下居中"
REC_ITEM_CY = -180
-- 方案项整组水平偏移(右移,给左侧"推荐牌型"标签让位)
REC_GROUP_SHIFT = 150

require "Common.define"
require "Logic.ObjectPool"
local Event = require "events"
local uiutil = require "Util.UiUtils"
local userData = require "Common.UserData"
local chatData = require "Logic.ShiSanShui.ChatData" --固定快捷语
local luaAppConfig = require "Common.LuaAppConfig"
local cmd_login = require "Network.cmd.login" --登录
local json = require "cjson"
local cmds = {
    cmd_1017 = require "Network.cmd.1017", --聊天
    cmd_1037 = require "Network.cmd.1037", --聊天
    cmd_1099 = require "Network.cmd.ShiSanShui.1099", --踢下线
    cmd_1703 = require "Network.cmd.ShiSanShui.3703", --离线、上线
    cmd_1706 = require "Network.cmd.ShiSanShui.3706", --加入房间
    cmd_1707 = require "Network.cmd.ShiSanShui.3707", --其他玩家加入房间
    cmd_1708 = require "Network.cmd.ShiSanShui.3708", --离开房间
    cmd_1709 = require "Network.cmd.ShiSanShui.3709", --其他玩家离开房间
    cmd_1710 = require "Network.cmd.ShiSanShui.3710", --移除玩家
    cmd_1711 = require "Network.cmd.ShiSanShui.3711", --当前第几局
    cmd_1712 = require "Network.cmd.ShiSanShui.3712", --手牌信息
    cmd_1713 = require "Network.cmd.ShiSanShui.3713", --发牌
    cmd_1714 = require "Network.cmd.ShiSanShui.3714", --坐下
    cmd_1715 = require "Network.cmd.ShiSanShui.3715", --其他玩家坐下
    cmd_1716 = require "Network.cmd.ShiSanShui.3716", --准备
    cmd_1717 = require "Network.cmd.ShiSanShui.3717", --其他玩家准备
    cmd_1718 = require "Network.cmd.ShiSanShui.3718", --开牌信息
    cmd_1719 = require "Network.cmd.ShiSanShui.3719", --提交比牌
    cmd_1720 = require "Network.cmd.ShiSanShui.3720", --某玩家已提交比牌
    cmd_1721 = require "Network.cmd.ShiSanShui.3721", --阶段信息
    cmd_1722 = require "Network.cmd.ShiSanShui.3722", --小结算
    cmd_1724 = require "Network.cmd.ShiSanShui.3724", --总结算
    cmd_1725 = require "Network.cmd.ShiSanShui.3725", --自动销毁房间
    cmd_1726 = require "Network.cmd.ShiSanShui.3726", --重新连接
    cmd_1727 = require "Network.cmd.ShiSanShui.3727", --其他玩家重新连接
    cmd_1728 = require "Network.cmd.ShiSanShui.3728", --中途加入房间
    cmd_1729 = require "Network.cmd.ShiSanShui.3729", --玩家游戏分数
    cmd_1730 = require "Network.cmd.ShiSanShui.3730", --通过类型获取点击的牌
    cmd_1731 = require "Network.cmd.ShiSanShui.3731", --通过牌获取点击的类型
    cmd_1732 = require "Network.cmd.ShiSanShui.3732", --洗牌
    cmd_1733 = require "Network.cmd.ShiSanShui.3733", --推荐摆法
    cmd_1735 = require "Network.cmd.ShiSanShui.3735", --分数不足名单(发牌限制)
    cmd_1900 = require "Network.cmd.1900" --[临时诊断]重连卡死排查用日志上报
}

local transform
local gameObject
local luaBehaviour

ShiSanShuiGamePanel = {}
local this = ShiSanShuiGamePanel

-- 【关键修复】顶层 require 若失败(新增文件真机加载异常),整个面板文件 DoFile 中断,
-- 后续所有函数(含 Init)都挂不上 → CallMethod("Init") 调不到 → 预制体裸奔10座位+探针不显示。
-- 用 pcall 保护并提供降级 stub,保证文件一定完整加载、Init 一定挂得上。
local ReconnectGate
local ok_rg = pcall(function() ReconnectGate = require "Common.ReconnectGate" end)
local sssGate
if ok_rg and ReconnectGate then
    sssGate = ReconnectGate.New({timeoutSec = 8})
else
    print("[SSS][FATAL] require Common.ReconnectGate 失败,用降级stub")
    sssGate = { TryBegin=function() return true end, End=function() return nil end,
                QueueLatest=function() return false end, IsActive=function() return false end,
                ForceBegin=function() return true end, Reset=function() end }
end
local ActionId
local ok_ai = pcall(function() ActionId = require "Common.ActionId" end)
if not ok_ai or not ActionId then
    print("[SSS][FATAL] require Common.ActionId 失败,用降级stub")
    local seq = 0
    ActionId = { Gen=function() seq=seq+1; return "a-"..seq end,
                 Put=function() end,
                 Ensure=function() seq=seq+1; return "a-"..seq end,
                 Get=function() return nil,nil end,
                 Clear=function() end }
end
local sssPendingActions = {}
local sssReconnecting = false
local function sssBeginReconnect()
    if not sssGate:TryBegin() then
        return false
    end
    sssReconnecting = true
    return true
end
local function sssEndReconnect()
    sssGate:End()
    sssReconnecting = false
end

-- 防止重连时 ShowUI 复用已存在的面板重复触发 OnEnableView 导致 Event.AddListener 叠加注册
-- (与 XiaPaiGamePanel.lua/ShengSiDuGamePanel.lua 的 listenersAdded 方案保持一致)。
local listenersAdded = false

--启动登录重连
local logintoconnect
--上面的字
local txt_toptext
--右边的一排（按键）
local btn_setting
local btn_player
local btn_rule
local btn_chat
local btn_voice
local btn_music
local btn_quit
local img_setting
local setting_show
local btn_dissovle
--玩家(UI)
local players
local btn_setDown
local img_timer
--摆牌
local play_view  --摆牌界面
local pv_pokersy  --摆牌界面y轴的初始位置和弹起的位置(y)
local btn_pv_ok  --提交比牌按键
local btn_pv_clean  --清理比牌按键
local pv_dao  --左边牌型显示
local pv_defCardType  --最基本的牌型
--牌的信息
--{
----index:-1-下,-2-上,1-13-摆上去
----num:数值
----image：牌的图片
----seat：空位
--}
local pv_cardInfo  --牌的信息
local pv_cardType  --牌型
local pv_cardTypeClick  --点击的牌型
local pv_cardTypeCanClick  --可以点击的牌型
local pv_cardTypeIndex  --类型的下标
-- 注意:以下摆牌互换/自动理牌的状态故意用【全局变量】(不加local),
-- 因为本文件 OnDestroy 引用了大量 local,Lua5.1 单函数 upvalue 上限60,再加local会超限。
-- 全局不计入 upvalue。涉及: pv_swapSel / pv_autoMode / pv_autoBtn / pv_recPanel / pv_recArranges / pv_recItems / pv_submitted / pv_recSel / pv_gameOverMsg / pv_inSettle / pv_peek / pv_selfTf / pv_myArrange / pv_cdRoot / pv_cdRing / pv_cdNum

--推荐摆法状态（合并为一个table，避免超出Lua 60 upvalue限制）
local pv_best = {}  -- pv_best.arranges=列表, pv_best.idx=当前索引

--马牌
local horseCard

--玩家(信息)
local playerInfos
--旁观者
local standPlayerInfos
--规则
local ruleInfo
local info
--传来的函数
local callbackJoin
--聊天
local chat
local btn_chatBlact
local btn_chatkuaijieyu
local btn_chatface
local btn_chatOK
--打枪
local obj_bullets
local img_bulletItems
local img_guns
local bullectList

--文件
local fileImage
--待清理分数
local waitToDestroyScore
--需要清理的计时器
local timers
--中间的计时器
local centertimer
local settleSent  --本局结算后是否已发过3716(防重复开下一局)
local settleTimer --小局结算后的静默3秒计时器(不显示倒计时图标,到点自动关小结算+开下一局)
local arrangeTips = {}  --[playerIndex]={go=,txt=} 牌上方"理牌中..."提示
local lowScoreTips = {} --[playerIndex]={go=,txt=} 头像上"分数不足"标志(发牌限制)
local lowScoreSet = {}  --[userId]=true 本局分数不足名单
local offlineTips = {}  --[playerIndex]={go=,txt=} 头像上"已掉线"标志(复用分数不足样式)
local arrangeDotsTimer  --呼吸点动画计时器
local arrangeDots = 0
--牌的滑动监听
local pokers_listener
--开始动画
local armatureName
--游戏是否已经结算
local isGameOver
--特殊牌型
local speType
--语音消息时间戳
local chatCoolTab
--语音计时器
local voiceTimer
--上次聊天的时间
local lastChatTime
--语言图标
local img_voice
--语音文件路径
local tblVoice
local img_quanleida
local showCardFun
--位置偏移
local moveSeat
--互动表情
local FacePool
--协议数据
local serverMsg
--俱乐部id
local clubId

--启动事件--
function ShiSanShuiGamePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    -- 打开瞬间先清预制体默认态(888888/昵称昵称/9999/持枪/坐下),再走完整 InitPanel
    -- 避免 InitPanel 中途异常被 PanelMgr 吞掉后整桌裸奔默认 UI
    pcall(function()
        this.forceClearPrefabDefaults()
    end)
    local ok, err = pcall(this.InitPanel)
    if not ok then
        print("[SSS] InitPanel 异常: " .. tostring(err))
        pcall(this.forceClearPrefabDefaults)
    end
end

-- 不依赖 Player1~10 命名:遍历 Players 下所有子节点强制隐藏,并关掉坐下/聊天等占位控件
function ShiSanShuiGamePanel.forceClearPrefabDefaults()
    if not transform then return end
    local playersRoot = transform:Find("Players")
    if playersRoot then
        local n = playersRoot.childCount
        for i = 0, n - 1 do
            local child = playersRoot:GetChild(i)
            if child then
                LuaHelper.SetActive(child.gameObject, false)
            end
        end
    else
        -- 兼容旧路径命名
        for i = 1, 10 do
            local tf = transform:Find("Players/Player" .. i)
            if tf then LuaHelper.SetActive(tf.gameObject, false) end
        end
    end
    local function hidePath(path)
        local t = transform:Find(path)
        if t then LuaHelper.SetActive(t.gameObject, false) end
    end
    hidePath("SetDown_Btn")
    hidePath("Timer_Img")
    hidePath("Right_View/Chat_Btn")
    hidePath("Right_View/Voice_Btn")
    hidePath("Invite_Btn")
    -- 顶部占位文案(房间号888888 局数12/12)
    local top = transform:Find("Top_View/Text")
    if top then
        local txt = top:GetComponent("Text")
        if txt then txt.text = "" end
    end
end

function ShiSanShuiGamePanel.OnEnableView()
    if listenersAdded then
        UnityEditorLog("ShiSanShuiGamePanel.OnEnableView ignored duplicate listeners")
        return
    end
    listenersAdded = true
    Event.AddListener(cmd_login.cmd, this.CallbackLogin)
    Event.AddListener(cmds.cmd_1017.cmd, this.Callback1017)
    Event.AddListener(cmds.cmd_1037.cmd, this.Callback1037)
    Event.AddListener(cmds.cmd_1099.cmd, this.Callback1099)
    Event.AddListener(cmds.cmd_1703.cmd, this.Callback1703)
    Event.AddListener(cmds.cmd_1706.cmd, this.Callback1706)
    Event.AddListener(cmds.cmd_1707.cmd, this.Callback1707)
    Event.AddListener(cmds.cmd_1708.cmd, this.Callback1708)
    Event.AddListener(cmds.cmd_1709.cmd, this.Callback1709)
    Event.AddListener(cmds.cmd_1710.cmd, this.Callback1710)
    Event.AddListener(cmds.cmd_1711.cmd, this.Callback1711)
    Event.AddListener(cmds.cmd_1712.cmd, this.Callback1712)
    Event.AddListener(cmds.cmd_1713.cmd, this.Callback1713)
    Event.AddListener(cmds.cmd_1714.cmd, this.Callback1714)
    Event.AddListener(cmds.cmd_1715.cmd, this.Callback1715)
    Event.AddListener(cmds.cmd_1716.cmd, this.Callback1716)
    Event.AddListener(cmds.cmd_1717.cmd, this.Callback1717)
    Event.AddListener(cmds.cmd_1718.cmd, this.Callback1718)
    Event.AddListener(cmds.cmd_1719.cmd, this.Callback1719)
    Event.AddListener(cmds.cmd_1720.cmd, this.Callback1720)
    Event.AddListener(cmds.cmd_1721.cmd, this.Callback1721)
    Event.AddListener(cmds.cmd_1722.cmd, this.Callback1722)
    Event.AddListener(cmds.cmd_1724.cmd, this.Callback1724)
    Event.AddListener(cmds.cmd_1725.cmd, this.Callback1725)
    Event.AddListener(cmds.cmd_1726.cmd, this.Callback1726)
    Event.AddListener(cmds.cmd_1727.cmd, this.Callback1727)
    Event.AddListener(cmds.cmd_1728.cmd, this.Callback1728)
    Event.AddListener(cmds.cmd_1729.cmd, this.Callback1729)
    Event.AddListener(cmds.cmd_1730.cmd, this.Callback1730)
    Event.AddListener(cmds.cmd_1731.cmd, this.Callback1731)
    Event.AddListener(cmds.cmd_1732.cmd, this.Callback1732)
    Event.AddListener(cmds.cmd_1733.cmd, this.Callback1733)
    Event.AddListener(cmds.cmd_1735.cmd, this.Callback1735)
    Event.AddListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
    Event.AddListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
    Event.AddListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
    Event.AddListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
    Event.AddListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
end

function ShiSanShuiGamePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiGamePanel.OnDisableView()
    -- 退出/隐藏面板:确保重连等待遮罩不残留到大厅或下一个房间
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    -- 兜底清空遮罩文案覆盖:防止Callback1724没走到就离开房间(比如房间被销毁/强退)，
    -- 覆盖残留到大厅或下一个房间导致大厅重连时也显示十三水的等待文案。
    local globalDataDisable = require "Common.GlobalData"
    globalDataDisable.ReconnectMaskContent = nil
    if not listenersAdded then
        return
    end
    listenersAdded = false
    Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)
    Event.RemoveListener(cmds.cmd_1017.cmd, this.Callback1017)
    Event.RemoveListener(cmds.cmd_1037.cmd, this.Callback1037)
    Event.RemoveListener(cmds.cmd_1099.cmd, this.Callback1099)
    Event.RemoveListener(cmds.cmd_1703.cmd, this.Callback1703)
    Event.RemoveListener(cmds.cmd_1706.cmd, this.Callback1706)
    Event.RemoveListener(cmds.cmd_1707.cmd, this.Callback1707)
    Event.RemoveListener(cmds.cmd_1708.cmd, this.Callback1708)
    Event.RemoveListener(cmds.cmd_1709.cmd, this.Callback1709)
    Event.RemoveListener(cmds.cmd_1710.cmd, this.Callback1710)
    Event.RemoveListener(cmds.cmd_1711.cmd, this.Callback1711)
    Event.RemoveListener(cmds.cmd_1712.cmd, this.Callback1712)
    Event.RemoveListener(cmds.cmd_1713.cmd, this.Callback1713)
    Event.RemoveListener(cmds.cmd_1714.cmd, this.Callback1714)
    Event.RemoveListener(cmds.cmd_1715.cmd, this.Callback1715)
    Event.RemoveListener(cmds.cmd_1716.cmd, this.Callback1716)
    Event.RemoveListener(cmds.cmd_1717.cmd, this.Callback1717)
    Event.RemoveListener(cmds.cmd_1718.cmd, this.Callback1718)
    Event.RemoveListener(cmds.cmd_1719.cmd, this.Callback1719)
    Event.RemoveListener(cmds.cmd_1720.cmd, this.Callback1720)
    Event.RemoveListener(cmds.cmd_1721.cmd, this.Callback1721)
    Event.RemoveListener(cmds.cmd_1722.cmd, this.Callback1722)
    Event.RemoveListener(cmds.cmd_1724.cmd, this.Callback1724)
    Event.RemoveListener(cmds.cmd_1725.cmd, this.Callback1725)
    Event.RemoveListener(cmds.cmd_1726.cmd, this.Callback1726)
    Event.RemoveListener(cmds.cmd_1727.cmd, this.Callback1727)
    Event.RemoveListener(cmds.cmd_1728.cmd, this.Callback1728)
    Event.RemoveListener(cmds.cmd_1729.cmd, this.Callback1729)
    Event.RemoveListener(cmds.cmd_1730.cmd, this.Callback1730)
    Event.RemoveListener(cmds.cmd_1731.cmd, this.Callback1731)
    Event.RemoveListener(cmds.cmd_1732.cmd, this.Callback1732)
    Event.RemoveListener(cmds.cmd_1733.cmd, this.Callback1733)
    Event.RemoveListener(cmds.cmd_1735.cmd, this.Callback1735)
    Event.RemoveListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
end

function ShiSanShuiGamePanel.InitPanel()
    info = {}
    playerInfos = {}
    --玩家信息
    players = {}
    this._sszReconnectRequested = false
    this._sszReconnectRoomId = nil
    pv_reconnectSelfSubmitted = false
    sssJustReconnected = false -- 缺陷A:刚重连恢复标志,让紧随的补发3722走静默(跳过比牌/打枪动画)
    pv_commitUsers = {}
    -- 【bug4修复·清残留】进新房/复用面板时重置上一房残留状态,否则:
    -- ① pv_currRound 残留旧房≥2 → 新房点退出被拦"不允许中途退出"(要等25秒旧房广播才刷)
    -- ② isGameOver/pv_gameOverMsg 残留 → 上一房总结算画面/拦截带入新房
    pv_currRound = 0
    isGameOver = false
    pv_gameOverMsg = nil
    --玩家
    standPlayerInfos = {}
    --观战玩家信息
    -- ★最先清预制体默认态(截图:10座/昵称昵称/9999/持枪/坐下/888888),后面绑事件抛错也不再整屏露馅
    this.forceClearPrefabDefaults()
    --上面一排的字
    txt_toptext = LuaHelper.FindComponent(transform, "Top_View/Text", "Text")
    if txt_toptext then txt_toptext.fontSize = 20 end -- 顶部信息字体调小,与吓牌一致(可调)
    --玩家
    -- 【进桌幽灵座位】预制体 Player1~10 默认常亮,分数文案常为 9999、Gun_Img/Face 也可能默认显示。
    -- 必须先整座隐藏,再绑事件;否则 Init 中途任一步抛错(PanelMgr 吞掉)会导致 10 个默认座位全露出来。
    for i = 1, 10 do
        local player = {}
        player.tf = LuaHelper.FindRectTransform(transform, "Players/Player" .. i)
        if player.tf then
            LuaHelper.SetActive(player.tf, false) -- 先藏,防预制体默认态外泄
        end
        player.rimg = player.tf and LuaHelper.FindComponent(player.tf, "Head_Img/Mask_Img/RawImage", "RawImage") or nil
        -- 与吓牌/豹子统一:优先使用玩家节点上的 IsOnLine_Img 离线标志；资源缺失时仅跳过,不再把头像当离线标志。
        player.isOnline_Img = nil
        pcall(function()
            player.isOnline_Img = LuaHelper.FindComponent(player.tf, "IsOnLine_Img", "Image")
        end)
        if player.isOnline_Img then
            LuaHelper.SetActive(player.isOnline_Img, false)
        end
        player.nickName = player.tf and LuaHelper.FindComponent(player.tf, "NickName_Txt", "Text") or nil
        player.T1_Img = player.tf and LuaHelper.FindComponent(player.tf, "T1/T1_Img", "Image") or nil
        player.T2_Img = player.tf and LuaHelper.FindComponent(player.tf, "T2/T1_Img", "Image") or nil
        player.T3_Img = player.tf and LuaHelper.FindComponent(player.tf, "T3/T1_Img", "Image") or nil
        player.score_Txt = player.tf and LuaHelper.FindComponent(player.tf, "Score_Img/Score_Txt", "Text") or nil
        player.Image_Face = player.tf and LuaHelper.FindComponent(player.tf, "Face_Img", "AnimTools") or nil
        player.Image_Face2 = player.tf and LuaHelper.FindComponent(player.tf, "Face2_Img", "AnimTools") or nil
        if player.Image_Face then LuaHelper.SetActive(player.Image_Face, false) end
        if player.Image_Face2 then LuaHelper.SetActive(player.Image_Face2, false) end
        player.info_Btn = player.tf and LuaHelper.FindComponent(player.tf, "Info_Btn", "Button") or nil
        if player.info_Btn then
            UIEventListener.Get(player.info_Btn.gameObject).onClick = function()
                this.OnClickPlayerInfo(i)
            end
        end
        local btn_Ready = player.tf and LuaHelper.FindComponent(player.tf, "Ready_Btn", "Button") or nil
        local img_shuffle = player.tf and LuaHelper.FindComponent(player.tf, "Shuffle_Img", "Image") or nil
        if btn_Ready then
            UIEventListener.Get(btn_Ready.gameObject).onClick = this.onClickReady
        end
        if img_shuffle then
            LuaHelper.SetActive(img_shuffle, false)
        end
        -- 座位下默认手牌堆/枪也关掉(父节点已藏时冗余,父节点 Find 失败时兜底)
        if player.tf then
            for pi = 1, 3 do
                local pk = LuaHelper.FindRectTransform(player.tf, "Pokers" .. pi)
                if pk then LuaHelper.SetActive(pk, false) end
            end
        end
        table.insert(players, player)
    end
    --坐下按键(去掉:进房自动入座+自动准备,参考吓牌。一律隐藏,不再让玩家手动坐下)
    btn_setDown = LuaHelper.FindComponent(transform, "SetDown_Btn", "Button")
    if btn_setDown then
        UIEventListener.Get(btn_setDown.gameObject).onClick = this.onClickSetDown
        LuaHelper.SetActive(btn_setDown, false)
    end
    --中间的钟
    img_timer = LuaHelper.FindComponent(transform, "Timer_Img", "Image")
    if img_timer then LuaHelper.SetActive(img_timer, false) end
    --右边的一排按键
    btn_setting = LuaHelper.FindComponent(transform, "Right_View/Setting_Btn", "Button")
    if btn_setting then
        UIEventListener.Get(btn_setting.gameObject).onClick = this.onClickSetting
    end
    btn_player = LuaHelper.FindComponent(transform, "Right_View/Player_Btn", "Button")
    if btn_player then
        UIEventListener.Get(btn_player.gameObject).onClick = this.onClickPlayer
    end
    -- 【调试】仅编辑器(DebugMode)下:加一个炸弹图标按钮,点一下直接播放全垒打动画,方便测试
    pcall(function()
        local isDev = false
        pcall(function() isDev = LuaFramework.AppConst.DebugMode end)
        if false and isDev and btn_player then -- 暂时隐藏火箭测试按钮
            local dbg = LuaHelper.CloneRectTransform(btn_player.transform, btn_player.transform.parent)
            if dbg then
                local dp = btn_player.transform.localPosition
                dbg.localPosition = Vector3.New(dp.x, dp.y - 360, dp.z) -- 右侧按钮列下方(位置可调)
                dbg.sizeDelta = Vector2(96, 96)
                local dimg = LuaHelper.FindComponent(dbg, "", "Image")
                if dimg then
                    uiutil.SetCustomImage(dimg, "qld2_bomb.png")
                    dimg.preserveAspect = true
                end
                UIEventListener.Get(dbg.gameObject).onClick = function()
                    this.QuanLeiDa(0, nil) -- 只播动画(无结算计时)
                end
            end
        end
    end)
    btn_rule = LuaHelper.FindComponent(transform, "Right_View/Rule_Btn", "Button")
    if btn_rule then
        UIEventListener.Get(btn_rule.gameObject).onClick = this.onClickRule
    end
    btn_chat = LuaHelper.FindComponent(transform, "Right_View/Chat_Btn", "Button")
    if btn_chat then
        UIEventListener.Get(btn_chat.gameObject).onClick = this.onClickChat
    end
    btn_voice = LuaHelper.FindComponent(transform, "Right_View/Voice_Btn", "Button")
    if btn_voice then
        local listener = UIEventListener.Get(btn_voice.gameObject)
        listener.onDown = this.OnDownVoice
        listener.onUp = this.OnUpVoice
    end
    -- 【需求·写死屏蔽】init即隐藏语音/聊天按钮,避免"先显示再消失"闪烁
    if btn_chat then LuaHelper.SetActive(btn_chat, false) end
    if btn_voice then LuaHelper.SetActive(btn_voice, false) end
    btn_music = LuaHelper.FindComponent(transform, "Right_View/Music_Btn", "Button")
    if btn_music then
        UIEventListener.Get(btn_music.gameObject).onClick = this.onClickMusic
    end
    btn_quit = LuaHelper.FindComponent(transform, "Right_View/Quit_Btn", "Button")
    if btn_quit then
        UIEventListener.Get(btn_quit.gameObject).onClick = this.onClickQuit
    end
    img_setting = LuaHelper.FindComponent(transform, "Right_View/Setting_New", "Image")
    btn_dissovle = LuaHelper.FindComponent(transform, "Right_View/Dissolve_Btn", "Button")
    if btn_dissovle then
        UIEventListener.Get(btn_dissovle.gameObject).onClick = this.onClickDissovle
    end
    play_view = LuaHelper.FindRectTransform(transform, "Play_View")
    --牌型快速点击事件
    for i = 1, 11 do
        local sBtn = LuaHelper.FindComponent(transform, "Play_View/S" .. i .. "_Btn", "Button")
        if sBtn then
            UIEventListener.Get(sBtn.gameObject).onClick = this.onClickCardType
        end
    end
    if play_view then LuaHelper.SetActive(play_view, false) end
    pv_pokersy = {0, 50}
    pv_cardInfo = {}
    for i = 1, 13 do
        local pv_poker = LuaHelper.FindComponent(transform, "Play_View/Poker/PK" .. i .. "_Btn", "Image")
        local tp_btn = LuaHelper.FindRectTransform(transform, "Play_View/Poker/Tp" .. i .. "_Btn")
        table.insert(pv_cardInfo, {num = 0, image = pv_poker, index = -1, seat = tp_btn})
        if pv_poker then
            local poker_listener = UIEventListener.Get(LuaHelper.FindComponent(pv_poker.transform, "", "Button").gameObject)
            --poker_listener.onDown = this.onDownkPv_Poker
            --poker_listener.onUp = this.onUpPv_Poker
            --暂时先这样子看看能否实现手机上的效果
            poker_listener.onEnter = this.onEnterPv_Poker
            poker_listener.onClick = this.onClickPv_Poker
        end
    end
    for i = 1, 13 do
        local pv_emp = LuaHelper.FindRectTransform(transform, "Play_View/Poker/Tp" .. i .. "_Btn")
        if pv_emp then
            local empBtn = LuaHelper.FindComponent(pv_emp, "", "Button")
            if empBtn then
                UIEventListener.Get(empBtn.gameObject).onClick = this.onClickTp_empty
            end
        end
    end
    btn_pv_ok = LuaHelper.FindComponent(transform, "Play_View/OK_Btn", "Button")
    if btn_pv_ok then
        UIEventListener.Get(btn_pv_ok.gameObject).onClick = this.onClickPv_Ok
    end
    btn_pv_clean = LuaHelper.FindComponent(transform, "Play_View/Clean_Btn", "Button")
    if btn_pv_clean then
        UIEventListener.Get(btn_pv_clean.gameObject).onClick = this.onClickPv_Clean
    end
    this.createAutoBtn() -- 自动/手动理牌切换按钮(运行时创建)
    if btn_player then
        local newImg = LuaHelper.FindComponent(btn_player.transform, "New_Img", "Image")
        if newImg then LuaHelper.SetActive(newImg, false) end
    end
    if btn_music then LuaHelper.SetActive(btn_music, false) end
    if btn_quit then LuaHelper.SetActive(btn_quit, false) end
    if img_setting then LuaHelper.SetActive(img_setting, false) end
    setting_show = false
    --初始化一些文件,牌型文件
    fileImage = {}
    fileImage.pt = {
        "sssyouxpzgna-36", --乌龙
        "sssyouxpzgna-39", --一对
        "sssyouxpzgna-40", --两对
        "sssyouxpzgna-37", --三条
        "sssyouxpzgna-43", --顺子
        "sssyouxpzgna-38", --同花
        "sssyouxpzgna-42", --葫芦
        "sssyouxpzgna-41", --铁支
        "sssyouxpzgna-44", --同花顺
        "paixinga-22", --双王
        "paixinga-23", --三王
        "paixinga-24" --五同
    }
    fileImage.ts = {
        "paixinga-16", --三同花
        "paixinga-15", --三顺子
        "paixinga-14", --六对半
        "paixinga-13", --六对半含炸弹
        "paixinga-11", --三顺子含同花
        "paixinga-12", --三同花含同花顺
        "paixinga-10", --六对半带五同
        "paixinga-19", --凑一色
        "paixinga-18", --全小
        "paixinga-17", --全大
        "paixinga-09", --四套三条
        "paixinga-08", --六同
        "paixinga-07", --七同
        "paixinga-06", --八
        "paixinga-05", --三分天下
        "paixinga-04", --三同花顺
        "paixinga-03", --三分天下带五同
        "paixinga-20", --三皇五帝
        "paixinga-02", --是否一条龙
        "paixinga-21" --至尊一条龙
    }
    --聊天组件
    chat = LuaHelper.FindRectTransform(transform, "Chat")
    LuaHelper.SetActive(chat, false)
    btn_chatBlact = LuaHelper.FindComponent(chat, "Black_Btn", "Button")
    UIEventListener.Get(btn_chatBlact.gameObject).onClick = this.onClickChatBlcak
    btn_chatkuaijieyu = LuaHelper.FindComponent(chat, "KuaiJieYu_Btn", "Button")
    UIEventListener.Get(btn_chatkuaijieyu.gameObject).onClick = this.onClickChatKuaijieyu
    btn_chatface = LuaHelper.FindComponent(chat, "Face_Btn", "Button")
    UIEventListener.Get(btn_chatface.gameObject).onClick = this.onClickChatFace
    btn_chatOK = LuaHelper.FindComponent(chat, "KuaiJieYu/OK_Btn", "Button")
    UIEventListener.Get(btn_chatOK.gameObject).onClick = this.onClickChatOK
    img_guns = {}
    obj_bullets = {}
    img_bulletItems = {}
    for i = 1, 10 do
        local img_gun = LuaHelper.FindComponent(transform, "Players/Player" .. i .. "/Gun_Img", "Image")
        table.insert(img_guns, img_gun)
        LuaHelper.SetActive(img_gun, false)
        local obj_bullet = LuaHelper.FindTransform(transform, "Players/Player" .. i .. "/Bullets")
        table.insert(obj_bullets, obj_bullet)
        local img_bulletItem = LuaHelper.FindComponent(obj_bullet, "Item", "Image")
        table.insert(img_bulletItems, img_bulletItem)
    end
    timers = {}
    armatureName = LuaHelper.FindTransform(transform, "armatureName")
    chatCoolTab = {}
    img_voice = LuaHelper.FindComponent(transform, "Voice_Img", "Image")
    img_quanleida = LuaHelper.FindComponent(transform, "QuanLeiDa_Img", "Image")
    this.btnInvite = LuaHelper.FindComponent(transform, "Invite_Btn", "Button")
    UIEventListener.Get(this.btnInvite.gameObject).onClick = this.OnClickInvite
    moveSeat = -1
end

function ShiSanShuiGamePanel.RequestReconnectOnce(roomId, source)
    local rid = roomId or this._sszReconnectRoomId
    if rid ~= nil and tostring(rid) ~= "" then
        rid = tostring(rid)
        this._sszReconnectRoomId = rid
    end
    if this._sszReconnectRequested and (this._sszReconnectRoomId == rid or rid == nil) then
        print("[SSS] 1726 已请求,忽略重复来源=" .. tostring(source) .. " roomId=" .. tostring(rid))
        return
    end
    this._sszReconnectRequested = true
    if not sssBeginReconnect() then
        print("[SSS] 1726 门禁拦截重复重连 来源=" .. tostring(source))
        this._sszReconnectRequested = false
        return
    end
    print("[SSS] 请求断线重连1726 来源=" .. tostring(source) .. " roomId=" .. tostring(rid))
    cmds.cmd_1900.request("SSS", string.format("RequestReconnectOnce 发起重连 uid=%s roomId=%s source=%s", tostring(userData.ID), tostring(rid), tostring(source)))
    cmds.cmd_1726.request(rid)
    -- 超时由 sssGate 统一解除;此处仅放开去重锁
    local timeoutTimer = Timer.New(function()
        this._sszReconnectRequested = false
        if sssReconnecting then
            sssEndReconnect()
            print("[SSS] 1726重连响应超时,强制解除广播拦截")
        end
    end, 8, 1, false)
    timeoutTimer:Start()
end

function ShiSanShuiGamePanel.parseReconnectCards(str)
    local result = {}
    if str and tostring(str) ~= "" then
        for s in string.gmatch(tostring(str), "[^,]+") do
            table.insert(result, tonumber(s))
        end
    end
    return result
end

function ShiSanShuiGamePanel.cardCount(str)
    return #this.parseReconnectCards(str)
end

function ShiSanShuiGamePanel.renderSubmittedCards(userId, cardIdStr1, cardIdStr2, cardIdStr3)
    if not playerInfos then return end
    for _, v in pairs(playerInfos) do
        if v.userId == userId then
            local seat = players[v.sitDownIndex + 1]
            local player = seat and seat.tf
            if not player then return end
            local ps = {
                this.parseReconnectCards(cardIdStr1),
                this.parseReconnectCards(cardIdStr2),
                this.parseReconnectCards(cardIdStr3)
            }
            for i = 1, 3 do
                local cnt = (i == 1) and 3 or 5
                for j = 1, cnt do
                    local img = LuaHelper.FindComponent(player, "Pokers2/Ps" .. i .. "/Image" .. j, "Image")
                    if img then
                        -- 【bugA修复】自己摆好的牌一律亮出真牌,绝不 fallback 521 牌背。
                        -- 原 `ps[i][j] or 521`:某格无牌(nil)时画成521盖牌背景→重连后自己摆好的牌里混盖牌。
                        -- 改为:有真牌才画+可点偷看,无牌则隐藏该格(不画背)。
                        local cardId = ps[i] and ps[i][j]
                        if cardId then
                            LuaHelper.SetActive(img.gameObject, true)
                            uiutil.UpdateSprite(tostring(cardId), img, uiutil.Tiles)
                            UIEventListener.Get(img.gameObject).onClick = this.onClickSelfPeek
                        else
                            LuaHelper.SetActive(img.gameObject, false)
                        end
                    end
                end
            end
            LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers1"), false)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers2"), true)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers3"), false)
            this.showArrangeTip(v.sitDownIndex + 1, false)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Ready_Img"), not pv_inSettle)
            if userId == userData.ID then
                pv_submitted = true
                pv_reconnectSelfSubmitted = true
                pv_selfTf = player
                pv_myArrange = ps
                pv_peek = true
            end
            break
        end
    end
end

function ShiSanShuiGamePanel.ShowViewByArgs(argTable)
    argTable = argTable or {}
    if argTable then
        this.token = argTable.token
    end
    -- 面板复用/二次打开时不一定再走 Init:进桌前强制清掉预制体默认 10 座(9999/持枪图)
    pcall(this.forceClearPrefabDefaults)
    this.hideAllSeatPlaceholders()
    -- 【bug4修复·清残留】面板复用(OpenPanel"已存在"分支只走ShowViewByArgs不走Init)时,
    -- 清上一房残留的退出判定/总结算状态,否则快进新房点退出被拦"不允许中途退出"要等25秒。
    pv_currRound = 0
    isGameOver = false
    pv_gameOverMsg = nil
    if IsPanelActive("ShiSanShuiResultPanel") then Event.Brocast(GameEvent.CloseUI, "ShiSanShuiResultPanel") end
    -- 遮罩只在【非重连】进入(新房/大厅进桌)时关闭:重连时不关,避免与底层"网络重连中"及随后的
    -- "请等待所有人比牌结束"反复关开→界面闪烁。重连的遮罩由 Callback1726(切文案)/1713(下一局)管理。
    if not (argTable and argTable.reconnectRoomId) then
        Timer.New(function()
            Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
        end, 0.2 , 1, false):Start()
    end
    -- 【回放】在游戏面板内回放(不发1706加入,用录像数据本地重播)。延迟0.2s等面板UI初始化完成。
    -- 不 return:让下面的BGM/表情池等UI初始化照常执行(回放不会触发1706,因为没有msg/join/reconnectRoomId)。
    if argTable and argTable.replay then
        IS_SSS_REPLAY = 1
        pv_replayData = argTable.replay
        local t = Timer.New(function() this.StartReplay(pv_replayData) end, 0.2, 1, false)
        t:Start()
    end
    --从大厅重连进来的
    if argTable.reconnectRoomId then
        -- 如果有重新连接的房间号则进行重新连接；统一走防重复入口，避免和登录回调重复发 1726。
        print("大厅直接进来")
        -- sssReconnecting 改由 RequestReconnectOnce 内部统一设置(只在真正发出新1726请求时才设),
        -- 避免这里的重复触发被去重锁吞掉请求后,标志位却仍被错误置为true。
        cmds.cmd_1900.request("SSS", string.format("ShowViewByArgs 发起重连 roomId=%s uid=%s", tostring(argTable.reconnectRoomId), tostring(userData.ID)))
        this.RequestReconnectOnce(argTable.reconnectRoomId, "ShowViewByArgs")
    end
    --从创建界面进来的 / 俱乐部进桌带来的完整3706
    if argTable.msg then
        sssReconnecting = false
        -- 仅当已是完整进房包(含 playerInfo)才直接灌桌;创建房1705只有 roomId,仍要再发3706
        if argTable.msg.playerInfo then
            local m = argTable.msg
            if not m.code then m.code = 0 end
            this.Callback1706(m)
        else
            cmds.cmd_1706.request(argTable.msg.roomId, argTable.msg.token)
        end
    end
    --从大厅加入界面进来
    if argTable.joined then
        -- JoinPanel 已经拿到了 3706 成功回包，直接初始化，避免重复发送 3706 导致重连/入桌状态被覆盖
        this.Callback1706(argTable)
    elseif argTable.join then
        cmds.cmd_1706.request(argTable.roomId, argTable.token)
    end
    if argTable.callbackJoin then
        callbackJoin = argTable.callbackJoin
    end
    --语音（编辑器下跳过，仅移动端初始化）
    if Application and RuntimePlatform then
        if (Application.platform == RuntimePlatform.Android) or (Application.platform == RuntimePlatform.IPhonePlayer) then
            local fun = function()
                -- GCloudVoice 未绑定到 tolua 时,访问 LuaHelper.ResetDirectory/GetGCloudVoiceManager
                -- 会被 __index 直接抛 "field or property ... does not exist"(不返回 nil),判空没用,只能 pcall 兜底。
                pcall(function()
                    LuaHelper.ResetDirectory(luaAppConfig.GCloundVoiceLocalPath)
                    LuaHelper.GetGCloudVoiceManager():SetMode(gcloud_voice.GCloudVoiceMode.Messages)
                    LuaHelper.GetGCloudVoiceManager():ApplyMessageKey(6000)
                end)
            end
            local timer = Timer.New(fun, 0.1, 1, false)
            timer:Start()
        end
    end
    Event.Brocast(GameEvent.PlayBGM, 70044)
    local preTab = {}
    preTab.FacePre = {}
    for i = 1, 5 do
        local pre = transform:Find(string.format("Faces/Face%d_Img", i))
        table.insert(preTab.FacePre, pre)
    end
    FacePool = {}
    local face = transform:Find("Faces")
    for i = 1, 5 do
        local pool = ObjectPool:New(face, preTab.FacePre[i].gameObject)
        table.insert(FacePool, pool)
    end
end

-- 顶部信息条:房间号/局数/【服务器时间】/人数/底分。时间嵌在"局数"和"人数"之间,字体与本条完全一致;
-- 人数/底分自动顺延右移。pv_svrOffset/pv_clockTimer 用全局(避免OnDestroy超60 upvalue)。
function ShiSanShuiGamePanel.updateTopText()
    if not txt_toptext or not info or not info.roomId then return end
    local jokers = {[0] = "无王", [2] = "双王", [4] = "四王", [8] = "八王"}
    local jokerstr = ""
    if jokers[info.wangPai] then jokerstr = "  " .. jokers[info.wangPai] end
    local jinChang = ""
    if info.sitDownScore and info.sitDownScore > 0 then jinChang = "  进场:" .. info.sitDownScore end
    local timeStr = os.date("%m-%d %H:%M:%S", os.time() + (pv_svrOffset or 0))
    -- 顺序:房间号 局数 时间 人数 底分 八王 进场(不显示发牌)
    txt_toptext.text = string.format(
        "  房间号:%s  局数:%d/%d  %s  人数:%d/%d  底分:%d分%s%s",
        tostring(info.roomId), info.thisBaNum or 0, info.baNum or 0, timeStr,
        info.thisPlayerNum or 0, info.playerNum or 0, info.baseScore or 0, jokerstr, jinChang)
end

-- 牌桌时钟:每秒用【服务器时间】刷新顶部信息条。serverTime=服务器unix秒,本地按偏移显示,不依赖本机时间。
function ShiSanShuiGamePanel.startClock(serverTime)
    pv_svrOffset = (tonumber(serverTime) or os.time()) - os.time()
    if pv_clockTimer then pv_clockTimer:Stop() end
    local function tick()
        this.updateTopText()
    end
    tick()
    pv_clockTimer = Timer.New(tick, 1, -1, false)
    pv_clockTimer:Start()
end

-- ========== 战绩回放(在游戏面板内本地重播录像) ==========
-- 用录像房间快照初始化牌桌,再按时间戳逐条重播 GAME_BATTLE 消息,最后发 3722 小结算。
function ShiSanShuiGamePanel.StartReplay(rep)
    if not rep then return end
    if rep.GAME_START and rep.GAME_START.roomInfo then
        local ri = rep.GAME_START.roomInfo
        ri.code = 0 -- Callback1706 要求 code==0
        -- 回放快照可能缺这些字段,补默认值防 Callback1706/1721 取 nil 崩溃
        ri.currRound = ri.currRound or 0
        ri.countdown = ri.countdown or 0
        ri.standPlayerInfo = ri.standPlayerInfo or {}
        ri.playerInfo = ri.playerInfo or {}
        ri.roundStage = ri.roundStage or 0
        this.Callback1706(ri)
    end
    pv_replaySpeed = 1
    this.ensureReplayControls()
    if pv_replayCo then coroutine.stop(pv_replayCo) end
    pv_replayCo = coroutine.start(this.ReplayRun, rep)
end

function ShiSanShuiGamePanel.ReplayRun(rep)
    local battle = rep.GAME_BATTLE or {}
    -- 回放【去掉摆牌阶段】:直接进比牌(开牌3718) + 小结算(3722),不重放发牌/摆牌过程。
    -- 找开牌(3718)消息(含各家头/中/尾牌面)。
    local openMsg = nil
    for _, m in ipairs(battle) do
        if m and m.CMD == "3718" then openMsg = m break end
    end
    -- 先进开牌阶段(currRound=4),再渲染比牌牌面,停留看清,最后小结算
    Event.Brocast("3721", { currRound = 4, countdown = 0 })
    coroutine.wait(0.2)
    if openMsg then
        Event.Brocast("3718", openMsg) -- 比牌:展示各家头/中/尾牌面
        -- 停留看清。十三水回放是"一次性展示",只有这一段停留;为了让倍速按钮【实时生效】,
        -- 每 0.1s 轮询一次全局倍速,目标时长=4/倍速,中途点 2x/4x 会立刻缩短这段停留。
        local elapsed = 0
        while elapsed < (4.0 / (REPLAY_SPEED_MULT or 1)) do
            coroutine.wait(0.1)
            elapsed = elapsed + 0.1
        end
    end
    if rep.GAME_CALC then
        Event.Brocast("3722", rep.GAME_CALC) -- 小结算
    end
end

-- 回放控制:复用吓牌那套漂亮的控制条(退出/加速/减速/速度)。
-- 工程里没有可编辑预制体,XiaPaiReplayPanel 来自打好的 bundle;用"仅控制条"模式(ctrlOnly)借它的UI。
-- 它的加速/减速会写全局 REPLAY_SPEED_MULT,本面板回放协程读它调快慢;退出会关掉 ShiSanShuiGamePanel。
function ShiSanShuiGamePanel.ensureReplayControls()
    if pv_replayCtrlOpened then return end
    pv_replayCtrlOpened = true
    REPLAY_SPEED_MULT = 1
    Event.Brocast(GameEvent.ShowUI, "XiaPaiReplayPanel", { ctrlOnly = 1, gamePanel = "ShiSanShuiGamePanel" })
end

function ShiSanShuiGamePanel.OnDestroy()
    if pv_replayCo then coroutine.stop(pv_replayCo) end
    pv_replayCo = nil
    pv_replayData = nil
    pv_replayExitBtn = nil
    pv_replaySpeedTxt = nil
    pv_replaySpeed = nil
    -- 关掉复用的吓牌回放控制条
    if pv_replayCtrlOpened then
        if IsPanelActive("XiaPaiReplayPanel") then
            Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel")
        end
        pv_replayCtrlOpened = nil
    end
    IS_SSS_REPLAY = nil
    sssReconnecting = false
    if pv_clockTimer then pv_clockTimer:Stop() end
    pv_clockTimer = nil
    pv_clockTxt = nil
    pv_svrOffset = nil
    logintoconnect = nil
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShiSanShuiGamePanel.OnDestroy---->>>");
    txt_toptext = nil
    btn_setting = nil
    btn_player = nil
    btn_rule = nil
    btn_chat = nil
    btn_voice = nil
    btn_music = nil
    btn_quit = nil
    img_setting = nil
    setting_show = nil
    btn_dissovle = nil
    players = nil
    btn_setDown = nil
    img_timer = nil
    playerInfos = nil
    ruleInfo = nil
    callbackJoin = nil
    play_view = nil
    pv_pokersy = nil
    pv_swapSel = nil
    pv_autoMode = nil
    pv_autoBtn = nil
    pv_recPanel = nil
    pv_recArranges = nil
    pv_recItems = nil
    pv_dao = nil
    pv_cardType = nil
    pv_cardTypeClick = nil
    pv_cardTypeCanClick = nil
    pv_defCardType = nil
    pv_cardTypeIndex = nil
    btn_pv_ok = nil
    btn_pv_clean = nil
    horseCard = nil
    if waitToDestroyScore then
        for k, v in pairs(waitToDestroyScore) do
            GameObject.Destroy(v.gameObject)
        end
    end
    waitToDestroyScore = nil
    -- 【Lua5.1 upvalue上限修复】OnDestroy 引用的顶层local过多(>60),真机tolua(5.1)
    -- 会报 "function has more than 60 upvalues" 导致【整个面板文件编译失败】→所有函数(含Init)
    -- 挂不上→进桌预制体裸奔10座位+探针不显示。拆成两个函数,各自 upvalue 数降到60以下。
    this.OnDestroyPart2()
end

function ShiSanShuiGamePanel.OnDestroyPart2()
    fileImage = nil
    chat = nil
    btn_chatBlact = nil
    btn_chatkuaijieyu = nil
    btn_chatface = nil
    btn_chatOK = nil
    obj_bullets = nil
    img_guns = nil
    if bullectList then
        for k, v in pairs(bullectList) do
            GameObject.Destroy(v.gameObject)
        end
    end
    bullectList = nil
    info = nil
    if centertimer then
        centertimer:Stop()
        centertimer = nil
    end
    if settleTimer then
        settleTimer:Stop()
        settleTimer = nil
    end
    if timers then
        for k, v in pairs(timers) do
            if v then
                v:Stop()
                v = nil
            end
        end
    end
    timers = nil
    pokers_listener = nil
    armatureName = nil
    pv_cdRoot = nil -- 开始比牌倒计时覆盖层(面板销毁后置空,下次重建)
    pv_cdRing = nil
    pv_cdNum = nil
    isGameOver = nil
    chatCoolTab = nil
    voiceTimer = nil
    tblVoice = nil
    img_voice = nil
    lastChatTime = nil
    showCardFun = nil
    img_quanleida = nil
    moveSeat = nil
    FacePool = nil
    speType = nil
    ShiSanShuiGamePanel.token = nil
    Event.Brocast(GameEvent.PlayBGM, 1)
end
------------------------------------ 其他函数 ------------------------------------
--游戏开始
function ShiSanShuiGamePanel.gameStart()
    local name = "paizuokaisdh-1"
    local fun = function()
        LuaHelper.StopDragonBones(armatureName.gameObject)
        LuaHelper.SetActive(armatureName, false)
    end
    local timer = Timer.New(fun, 1.2, 1, false)
    timer:Start()
    LuaHelper.SetActive(armatureName, true)
    LuaHelper.StartDragonBones(armatureName.gameObject, name, 1)
end

-- 通用倒计时动画:发光环 + 中心切图逐帧。纯代码播放(本工程 DragonBones 是空实现)。
-- ringFile=环切图; frames={ {切图,宽,高}, ... } 逐帧;每帧 0.8s;播完回调 onDone。
function ShiSanShuiGamePanel.playCountdown(ringFile, frames, onDone)
    -- 懒创建居中覆盖层:环 + 中心图
    if not pv_cdRoot then
        local ring = LuaHelper.CreateChildImage(transform, 300, 300)
        ring.preserveAspect = true
        ring.raycastTarget = false
        local rt = ring.transform
        rt.anchorMin = Vector2(0.5, 0.5); rt.anchorMax = Vector2(0.5, 0.5); rt.pivot = Vector2(0.5, 0.5)
        rt.sizeDelta = Vector2(300, 300); rt.anchoredPosition = Vector2(0, 0)
        local num = LuaHelper.CreateChildImage(ring.transform, 160, 160)
        num.preserveAspect = true
        num.raycastTarget = false
        local nrt = num.transform
        nrt.anchorMin = Vector2(0.5, 0.5); nrt.anchorMax = Vector2(0.5, 0.5); nrt.pivot = Vector2(0.5, 0.5)
        nrt.anchoredPosition = Vector2(0, 0)
        pv_cdRoot = ring.gameObject
        pv_cdRing = ring
        pv_cdNum = num
    end
    -- ringFile 为空时隐藏环 Image(去掉园区圈),只显示中心切图(中心图是环的子节点,环隐藏不影响它显示)
    if ringFile and ringFile ~= "" then
        pv_cdRing.enabled = true
        uiutil.SetCustomImage(pv_cdRing, ringFile) -- 每次按需换环切图
    else
        pv_cdRing.enabled = false
    end
    pv_cdRoot.transform.anchoredPosition = Vector2(0, CD_POS_Y) -- 显示在牌的上方(可调)
    LuaHelper.SetActive(pv_cdRoot, true)
    pv_cdRoot.transform:SetAsLastSibling() -- 置顶

    local i = 0
    local stepT
    local function step()
        i = i + 1
        if i > #frames then
            if stepT then stepT:Stop() end
            LuaHelper.SetActive(pv_cdRoot, false)
            if onDone then pcall(onDone) end
            return
        end
        local f = frames[i]
        uiutil.SetCustomImage(pv_cdNum, f[1])
        pv_cdNum.preserveAspect = true
        pv_cdNum.transform.sizeDelta = Vector2(f[2], f[3])
        -- 环:从大缩回(收缩感);中心图:弹出
        pv_cdRing.transform.localScale = Vector3.New(1.5, 1.5, 1)
        LuaHelper.DOScale(pv_cdRing.transform, 1.0, 0.5)
        pv_cdNum.transform.localScale = Vector3.New(0.4, 0.4, 1)
        LuaHelper.DOScale(pv_cdNum.transform, 1.0, 0.25)
    end
    step() -- 立即第一帧
    stepT = Timer.New(step, 1.2, #frames, false) -- 每帧停留1.2s,整段播完(消失)后才回调翻牌比牌
    table.insert(timers, stepT)
    stepT:Start()
end

-- 开始比牌提示:只显示"开始比牌"文字图片(去掉园区圈,ringFile 传 nil)
function ShiSanShuiGamePanel.playCompareCountdown(onDone)
    this.playCountdown(nil, {
        { "bp2_start.png", 340, 111 }, -- 开始比牌
    }, onDone)
end

-- 备用:发牌"开始"倒计时(paizhuokaishidonghua 切图):开始 → 3 → 2 → 1(暂未使用,保留)
function ShiSanShuiGamePanel.playStartCountdown(onDone)
    this.playCountdown("bp_ring.png", {
        { "bp_start.png", 300, 186 },
        { "bp_3.png", 130, 194 },
        { "bp_2.png", 127, 192 },
        { "bp_1.png", 102, 192 },
    }, onDone)
end
--初始化座位上的玩家(下标，userId，头像，昵称，分数,准备状态,是否有牌，第几阶段)
-- 隐藏全部座位占位(预制体默认 9999/持枪图),进桌/复用面板时调用
function ShiSanShuiGamePanel.hideAllSeatPlaceholders()
    if not players then return end
    for i = 1, 10 do
        local p = players[i]
        if p and p.tf then
            LuaHelper.SetActive(p.tf, false)
            if p.Image_Face then LuaHelper.SetActive(p.Image_Face, false) end
            if p.Image_Face2 then LuaHelper.SetActive(p.Image_Face2, false) end
        end
        if img_guns and img_guns[i] then
            LuaHelper.SetActive(img_guns[i], false)
        end
    end
end

function ShiSanShuiGamePanel.initPlayer(index, userId, icon, nickName, score, status, sizeDelta, currRound)
    if not players or not players[index] or not players[index].tf then
        return
    end
    --设置头像
    if icon then
        uiutil.UpdateRawHead(icon, LuaHelper.FindComponent(players[index].tf, "Head_Img/Mask_Img/RawImage", "RawImage"))
    end
    --设置昵称
    if nickName then
        LuaHelper.FindComponent(players[index].tf, "NickName_Txt", "Text").text = nickName
    end
    --设置分数(含 0;勿用 if score,否则 0 分仍会残留预制体 9999)
    if score ~= nil then
        LuaHelper.FindComponent(players[index].tf, "Score_Img/Score_Txt", "Text").text = tostring(score)
    end
    -- 进座时关掉表情/持枪残留
    if players[index].Image_Face then LuaHelper.SetActive(players[index].Image_Face, false) end
    if players[index].Image_Face2 then LuaHelper.SetActive(players[index].Image_Face2, false) end
    if img_guns and img_guns[index] then LuaHelper.SetActive(img_guns[index], false) end
    --隐藏掉牌
    for i = 1, 3 do
        LuaHelper.SetActive(LuaHelper.FindRectTransform(players[index].tf, "Pokers" .. i), false)
    end
    --准备：0-初始化，1-准备，2-战斗中
    --设置准备按钮
    LuaHelper.SetActive(
        LuaHelper.FindComponent(players[index].tf, "Ready_Btn", "Button"),
        status == 0 and userId == userData.ID
    )
    --status == 1 时，才会显示图片(但比牌/结算阶段禁止,避免打枪时误亮)
    LuaHelper.SetActive(LuaHelper.FindComponent(players[index].tf, "Ready_Img", "Image"), status == 1 and not pv_inSettle)
    --显示角色
    LuaHelper.SetActive(players[index].tf, true)
    if userId == userData.ID then
        LuaHelper.SetActive(btn_setDown, false)
    end
    if sizeDelta and currRound then
        -- 分数不足者本局没发牌:发牌/摆牌阶段都不显示牌堆(Pokers1)
        local low = lowScoreSet and lowScoreSet[userId] == true
        if (currRound == 2 or currRound == 3) and not low then
            LuaHelper.SetActive(LuaHelper.FindComponent(players[index].tf, "Pokers1"), true)
        elseif currRound == 4 then
            LuaHelper.SetActive(LuaHelper.FindComponent(players[index].tf, "Pokers2"), true)
        end
    end
    if playerInfos then
        for _, info in pairs(playerInfos) do
            if info.userId == userId and info.onlineStatus ~= nil then
                this.setPlayerOnlineVisual(userId, (tonumber(info.onlineStatus) or 1) == 0)
                break
            end
        end
    end
end
--中间的钟进行倒计时
function ShiSanShuiGamePanel.countdown(second, onEnd)
    local txt_Timer = LuaHelper.FindComponent(img_timer.transform, "Text", "Text")
    local txt_Timer2 = LuaHelper.FindComponent(transform, "Play_View/Timer_Img/Text", "Text")
    txt_Timer.text = second
    LuaHelper.SetActive(img_timer, true)
    -- 倒计时图标显示在"牌的上方",且必须提到面板根节点并置顶,否则会被发出来的牌盖住
    pcall(function()
        local tt = img_timer.transform
        tt:SetParent(transform, false) -- 提到面板根节点(脱离会被牌盖住的层)
        tt.anchorMin = Vector2(0.5, 0.5); tt.anchorMax = Vector2(0.5, 0.5); tt.pivot = Vector2(0.5, 0.5)
        tt.anchoredPosition = Vector2(TIMER_POS_X, TIMER_POS_Y)
        tt:SetAsLastSibling() -- 置顶:显示在所有牌之上
    end)
    local function updateTimer()
        second = second - 1
        if second <= 0 then
            if centertimer then
                centertimer:Stop()
                centertimer = nil
                LuaHelper.SetActive(img_timer, false)
            end
            if onEnd then pcall(onEnd) end -- 倒计时结束回调(摆牌超时/结算后开下一局)
            return
        end
        txt_Timer.text = second
        txt_Timer2.text = second
    end
    if centertimer then
        centertimer:Stop()
        centertimer = nil
    end
    centertimer = Timer.New(updateTimer, 1, -1, false)
    table.insert(timers, centertimer)
    centertimer:Start()
end

-- 结算后:静默3秒(不显示倒计时图标),到点统一关小结算+通知服务端开下一局。
-- 用纯计时器而非 this.countdown(后者会显示倒计时图标);手动关小结算弹窗不影响本计时器(独立运行)。
-- 下一局"发牌前的3秒"才显示倒计时图标(由服务端 3721 currRound=1 触发 this.countdown,见 Callback1721)。
function ShiSanShuiGamePanel.startSettleCountdown()
    settleSent = false
    if settleTimer then settleTimer:Stop(); settleTimer = nil end
    local fn = function()
        settleTimer = nil
        -- 最后一局:动画+小结算+3秒都结束了,这时才弹大结算(而不是开下一局)
        if pv_gameOverMsg then
            this.showFinalResult()
            return
        end
        if IsPanelActive("ShiSanShuiSmallCalculatePanel") then
            Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel")
        end
        -- 观战者(旁观席)不能发准备:此刻还没被服务端 StartRound 提升入座,发 3716 会回 code=-1 弹"未知错误"。
        -- 下一局开始时服务端会自动把旁观者入座发牌,无需自己准备。
        if not settleSent and not IS_SSS_REPLAY and not this.isSelfSpectating() then -- 回放中不向服务器发准备
            settleSent = true
            cmds.cmd_1716.request() -- 准备:服务端(机器人自动准备)开下一局→发牌→摆牌
        end
    end
    -- 如果是断线重连进来的，判断是否为最后一局。最后一局预留3秒看清牌再弹大结算，其他局不额外等待
    local waitTime = 2
    local isLastRound = (info and info.thisBaNum and info.baNum and info.thisBaNum == info.baNum)
    if pv_isReconnectedGame and isLastRound then
        waitTime = 3
    end
    settleTimer = Timer.New(fn, waitTime, 1, false) -- 小结算弹窗显示后(或重连等几秒后)再发3716开下一局/弹大结算
    if timers then table.insert(timers, settleTimer) end
    settleTimer:Start()
end

-- "理牌中..."提示:黑透明底+绿字,后面三个点呼吸式陆续出现再消失。
-- 复用每个玩家的 Score_Img(带底图+文字)克隆出来,摆到牌上方。
local function refreshArrangeDots()
    arrangeDots = (arrangeDots + 1) % 4
    local s = "理牌中" .. string.rep(".", arrangeDots)
    for k, v in pairs(arrangeTips) do
        if v.go and v.go.activeSelf and v.txt then
            v.txt.text = s
        end
    end
end

function ShiSanShuiGamePanel.showArrangeTip(index, show)
    pcall(function()
        if not show then
            if arrangeTips[index] and arrangeTips[index].go then
                LuaHelper.SetActive(arrangeTips[index].go, false)
            end
            return
        end
        local t = arrangeTips[index]
        if not t then
            local src = LuaHelper.FindRectTransform(players[index].tf, "Score_Img")
            if not src then return end
            local tf = LuaHelper.CloneRectTransform(src, players[index].tf)
            -- 盖在牌(Pokers1牌堆)上面:位置取牌堆中心,渲染层级置顶
            local p1 = LuaHelper.FindRectTransform(players[index].tf, "Pokers1")
            if p1 then
                tf.localPosition = Vector3.New(p1.localPosition.x, p1.localPosition.y, 0)
            else
                tf.localPosition = Vector3.New(0, 0, 0)
            end
            tf.sizeDelta = { x = 160, y = 54 } -- 黑底尺寸
            tf:SetAsLastSibling()              -- 盖在牌的上面(最上层)
            -- 隐藏克隆里多余的子图(如"分"图标),只留黑底+文字
            pcall(function()
                for ci = 0, tf.childCount - 1 do
                    local child = tf:GetChild(ci)
                    if child:GetComponent("Image") and not child:GetComponent("Text") then
                        LuaHelper.SetActive(child.gameObject, false)
                    end
                end
            end)
            local img = tf:GetComponent("Image")
            local txt = LuaHelper.FindComponent(tf, "Score_Txt", "Text")
            if img then img.color = Color.New(0, 0, 0, 0.6) end -- 黑色透明底
            if txt then
                txt.color = Color.New(0.15, 0.95, 0.25, 1) -- 绿色文字
                pcall(function()
                    txt.transform.anchorMin = Vector2(0.5, 0.5)   -- 文字区域锚到黑底中心
                    txt.transform.anchorMax = Vector2(0.5, 0.5)
                    txt.transform.pivot = Vector2(0.5, 0.5)
                    txt.transform.sizeDelta = { x = 160, y = 54 } -- 撑满黑底
                    txt.transform.localPosition = Vector3.New(0, 0, 0)
                    LuaHelper.SetTextCenter(txt)                  -- 文字水平垂直居中(C#辅助,TextAnchor未绑Lua)
                end)
            end
            t = { go = tf.gameObject, txt = txt }
            arrangeTips[index] = t
        end
        if t.txt then t.txt.text = "理牌中" end
        LuaHelper.SetActive(t.go, true)
    end)
    -- 有任何一个在显示就启动呼吸点,全没了就停
    local any = false
    for k, v in pairs(arrangeTips) do
        if v.go and v.go.activeSelf then any = true break end
    end
    if any and not arrangeDotsTimer then
        arrangeDotsTimer = Timer.New(refreshArrangeDots, 0.4, -1, false)
        table.insert(timers, arrangeDotsTimer)
        arrangeDotsTimer:Start()
    elseif (not any) and arrangeDotsTimer then
        arrangeDotsTimer:Stop()
        arrangeDotsTimer = nil
    end
end

function ShiSanShuiGamePanel.hideAllArrangeTips()
    for k, v in pairs(arrangeTips) do
        if v.go then
            LuaHelper.SetActive(v.go, false)
        end
    end
    if arrangeDotsTimer then
        arrangeDotsTimer:Stop()
        arrangeDotsTimer = nil
    end
end

-- 在某座位显示/隐藏"分数不足"标志(克隆 Score_Img 黑底+黄字,复用"理牌中"那套已验证能显示中文的做法)
function ShiSanShuiGamePanel.showLowScoreTip(index, show)
    pcall(function()
        if not show then
            if lowScoreTips[index] and lowScoreTips[index].go then
                LuaHelper.SetActive(lowScoreTips[index].go, false)
            end
            return
        end
        if not (players[index] and players[index].tf) then return end
        local t = lowScoreTips[index]
        if not t then
            local src = LuaHelper.FindRectTransform(players[index].tf, "Score_Img")
            if not src then return end
            local tf = LuaHelper.CloneRectTransform(src, players[index].tf)
            tf.localPosition = Vector3.New(0, 0, 0) -- 盖在头像中心
            tf.sizeDelta = { x = 160, y = 54 }
            tf:SetAsLastSibling()
            pcall(function()
                for ci = 0, tf.childCount - 1 do
                    local child = tf:GetChild(ci)
                    if child:GetComponent("Image") and not child:GetComponent("Text") then
                        LuaHelper.SetActive(child.gameObject, false)
                    end
                end
            end)
            local img = tf:GetComponent("Image")
            local txt = LuaHelper.FindComponent(tf, "Score_Txt", "Text")
            if img then img.color = Color.New(0, 0, 0, 0.6) end
            if txt then
                txt.color = Color.New(1, 0.84, 0, 1) -- 黄色"分数不足"
                pcall(function()
                    txt.transform.anchorMin = Vector2(0.5, 0.5)
                    txt.transform.anchorMax = Vector2(0.5, 0.5)
                    txt.transform.pivot = Vector2(0.5, 0.5)
                    txt.transform.sizeDelta = { x = 160, y = 54 }
                    txt.transform.localPosition = Vector3.New(0, 0, 0)
                    LuaHelper.SetTextCenter(txt)
                end)
            end
            t = { go = tf.gameObject, txt = txt }
            lowScoreTips[index] = t
        end
        if t.txt then t.txt.text = "分数不足" end
        LuaHelper.SetActive(t.go, true)
    end)
end

-- 在某座位显示/隐藏"已掉线"标志(复用"分数不足"那套克隆 Score_Img 黑底黄字的样式)。
function ShiSanShuiGamePanel.showOfflineTip(index, show)
    pcall(function()
        if not show then
            if offlineTips[index] and offlineTips[index].go then
                LuaHelper.SetActive(offlineTips[index].go, false)
            end
            return
        end
        if not (players[index] and players[index].tf) then return end
        local t = offlineTips[index]
        if not t then
            local src = LuaHelper.FindRectTransform(players[index].tf, "Score_Img")
            if not src then return end
            local tf = LuaHelper.CloneRectTransform(src, players[index].tf)
            tf.localPosition = Vector3.New(0, 0, 0)
            tf.sizeDelta = { x = 160, y = 54 }
            tf:SetAsLastSibling()
            pcall(function()
                for ci = 0, tf.childCount - 1 do
                    local child = tf:GetChild(ci)
                    if child:GetComponent("Image") and not child:GetComponent("Text") then
                        LuaHelper.SetActive(child.gameObject, false)
                    end
                end
            end)
            local img = tf:GetComponent("Image")
            local txt = LuaHelper.FindComponent(tf, "Score_Txt", "Text")
            if img then img.color = Color.New(0, 0, 0, 0.6) end
            if txt then
                txt.color = Color.New(1, 0.84, 0, 1) -- 黄色"已掉线"
                pcall(function()
                    txt.transform.anchorMin = Vector2(0.5, 0.5)
                    txt.transform.anchorMax = Vector2(0.5, 0.5)
                    txt.transform.pivot = Vector2(0.5, 0.5)
                    txt.transform.sizeDelta = { x = 160, y = 54 }
                    txt.transform.localPosition = Vector3.New(0, 0, 0)
                    LuaHelper.SetTextCenter(txt)
                end)
            end
            t = { go = tf.gameObject, txt = txt }
            offlineTips[index] = t
        end
        if t.txt then t.txt.text = "离线" end
        LuaHelper.SetActive(t.go, true)
    end)
end

-- 分数不足名单(发牌限制):名单里的座位→头像置灰+显示"分数不足";不在名单的→还原。自己在名单里则弹提示。
function ShiSanShuiGamePanel.Callback1735(msg)
    lowScoreSet = {}
    if nil ~= msg.lowScoreUsers then
        for _, uid in ipairs(msg.lowScoreUsers) do
            lowScoreSet[uid] = true
        end
    end
    if not playerInfos then return end
    local selfLow = false
    for _, v in pairs(playerInfos) do
        local index = (v.sitDownIndex or 0) + 1
        local isLow = lowScoreSet[v.userId] == true
        this.showLowScoreTip(index, isLow)
        if players[index] and players[index].rimg then
            if isLow then
                players[index].rimg.color = Color.New(0.45, 0.45, 0.45, 1) -- 置灰
            elseif (tonumber(v.onlineStatus) or 1) == 0 then
                players[index].rimg.color = Color.New(1, 1, 1, 1) -- 还原(在线时)
            end
        end
        if isLow and v.userId == userData.ID then
            selfLow = true
        end
    end
    if selfLow then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "分数不足，本局不再发牌，请充值后下一局继续", time = 2.5})
    end
    log("分数不足名单 3735 完整~")
end
--洗牌动画
function ShiSanShuiGamePanel.shuffle(index)
    local img_shuffle = LuaHelper.FindComponent(players[index].tf, "Shuffle_Img", "Image")
    LuaHelper.SetActive(img_shuffle, true)
    local fun
    local time0 = Time.time
    local lastRunIndex = 1
    fun =
        UpdateBeat:CreateListener(
        function()
            local runTime = Time.time - time0
            local runIndex = runTime / 0.1
            runIndex = runIndex - runIndex % 1
            local imgStr = ""
            if runIndex < 10 and runIndex >= 1 then
                imgStr = "pai-0" .. runIndex
            elseif runIndex >= 10 then
                imgStr = "pai-" .. runIndex
            end
            if runIndex >= 19 then
                UpdateBeat:RemoveListener(fun)
                LuaHelper.SetActive(img_shuffle, false)
                return
            end
            if runIndex > lastRunIndex then
                uiutil.UpdateSprite(imgStr, img_shuffle, "atlas/shisanshuigame")
                lastRunIndex = runIndex
            end
        end
    )
    UpdateBeat:AddListener(fun)
end
--发牌动画
function ShiSanShuiGamePanel.putpokers()
    this.gameStart()
end
--获取打枪角度(打枪者，中弹者)
function ShiSanShuiGamePanel.getRotateZ(index1, index2)
    local sittoind = {[1] = 1, [2] = 6, [3] = 3, [4] = 8, [5] = 5, [6] = 10, [7] = 2, [8] = 7, [9] = 4, [10] = 9}
    if index1 == index2 then
        --自己打自己，这不应该出现的情况
        return nil
    elseif (sittoind[index1] <= 5 and sittoind[index2] <= 5) or (sittoind[index1] >= 6 and sittoind[index2] >= 6) then
        --打自己这排的
        if sittoind[index1] > sittoind[index2] then
            return -1, 1, 0
        else
            return 1, 1, 0
        end
    else
        local du = {0, 26, 43, 55, 62}
        --打对方那排的
        local indexsub = sittoind[index1] - sittoind[index2]
        local lr
        local td
        local angle = 0
        if indexsub < -5 then
            angle = 90 - du[-indexsub - 5]
            lr = 1
            td = 1
        elseif indexsub <= -1 then
            angle = -du[6 + indexsub]
            lr = -1
            td = 1
        elseif indexsub <= 5 then
            angle = du[6 - indexsub] - 90
            lr = 1
            td = -1
        else
            angle = 90 - du[indexsub - 4]
            lr = -1
            td = -1
        end
        return lr, td, angle
    end
end
--获取子弹的弹孔和位置
function ShiSanShuiGamePanel.getBulletPosition()
    return math.random(1, 5), Vector2(math.random(-50, 50), math.random(-50, 50))
end
--进行打枪
function ShiSanShuiGamePanel.shoot(guns, smallCalculateDate, allGunIndex, showCardData)
    --将userId转成下标
    local timer
    timer =
        Timer.New(
        function()
            timer:Stop()
            Event.Brocast(
                GameEvent.ShowUI,
                "ShiSanShuiSmallCalculatePanel",
                {
                    smallCalculateDate = smallCalculateDate,
                    horseCard = horseCard,
                    baNum = info.thisBaNum,
                    shuffle = ruleInfo.shuffle
                }
            )
            this.startSettleCountdown() -- 小结算弹出同时,桌面开始5秒倒计时,到点统一开下一局
        end,
        1.5,
        1,
        false
    )
    table.insert(timers, timer)
    local function showSmallfun()
        this.Callback1729(serverMsg, true)
        if allGunIndex then
            this.QuanLeiDa(allGunIndex, timer)
        else
            timer:Start()
        end
    end
    if guns and #guns >= 1 then
        for k, v in pairs(guns) do
            v.indexs = {}
            for k2, v2 in pairs(playerInfos) do
                if v.userId == v2.userId then
                    v.index = v2.sitDownIndex + 1
                end
            end
            for k2, v2 in pairs(v.gunIdList) do
                for k3, v3 in pairs(playerInfos) do
                    if v2 == v3.userId then
                        table.insert(v.indexs, v3.sitDownIndex + 1)
                    end
                end
            end
        end
    else
        this.showCards2(showCardData, showSmallfun)
        return
    end
    --开始动画
    local index = 1 --打枪者下标
    local indexMax = #guns
    local indexs = 1 --被打者下标
    local showIndex = 1 --第几个动画
    local showTime
    local scz = {}
    local gunFiles = {}
    for j = 1, 3 do
        for i = 1, 8 do
            table.insert(gunFiles, "effect_doublegun" .. i)
        end
    end
    local bullectFiles = {"a_0000", "a_0001", "a_0002", "a_0003", "a_0004"}
    if not (bullectList) then
        bullectList = {}
    end
    local fun = function()
        if showIndex > 24 then
            showIndex = 1
            indexs = indexs + 1
            if indexs > #guns[index].indexs then
                LuaHelper.SetActive(img_guns[guns[index].index], false)
                index = index + 1
                if index > indexMax then
                    showTime:Stop()
                    this.showCards2(showCardData, showSmallfun)
                    return
                end
                indexs = 1
            end
        end
        if showIndex == 1 then
            scz.x, scz.y, scz.z = this.getRotateZ(guns[index].index, guns[index].indexs[indexs])
            img_guns[guns[index].index].transform.localScale = {x = scz.x, y = scz.y, z = 0}
            img_guns[guns[index].index].transform.localEulerAngles = {x = 0, y = 0, z = scz.z}
            Event.Brocast(GameEvent.PlaySFX, 70011)
        end
        uiutil.UpdateSprite(gunFiles[showIndex], img_guns[guns[index].index], "atlas/shisanshuigame")
        if showIndex == 8 then
            Event.Brocast(GameEvent.PlaySFX, 70012)
        end
        LuaHelper.SetActive(img_guns[guns[index].index], true)
        if (showIndex + 4) % 8 == 0 then
            local bullectFileIndex, bullectPosition = this.getBulletPosition()
            local obj =
                LuaHelper.CloneRectTransform(
                img_bulletItems[guns[index].indexs[indexs]].transform,
                obj_bullets[guns[index].indexs[indexs]]
            )
            local objImg = LuaHelper.FindComponent(obj, "", "Image")
            uiutil.UpdateSprite(bullectFiles[bullectFileIndex], objImg, "atlas/shisanshuigame")
            obj.localPosition = bullectPosition
            LuaHelper.SetActive(objImg, true)
            table.insert(bullectList, obj)
        end
        showIndex = showIndex + 1
    end
    showTime = Timer.New(fun, 0.05, -1, false)
    table.insert(timers, showTime)
    showTime:Start()
end
--进行全垒打
function ShiSanShuiGamePanel.QuanLeiDa(index, timer)
    -- 全垒打三段完整版:① 棒球击球(quanleida03 帧序列) ② 火箭发射(quanleida01) ③ 炸弹下落爆炸+烟雾(quanleida02)
    -- 纯代码逐帧播放(DragonBones 空实现)。播完才启动结算倒计时(timer)。
    local img = img_quanleida
    if not img then
        if timer then timer:Start() end
        return
    end
    img.preserveAspect = true
    LuaHelper.SetActive(img, true)
    local ox = img.transform.localPosition
    local baseX, baseY, baseZ = ox.x, ox.y, ox.z
    local baseSize = img.transform.sizeDelta -- 03 帧用预制原始尺寸

    -- 帧格式: {kind, a, b, w, h, alpha, yoff, dur}
    --   kind="atlas": a=精灵名 b=图集路径(UpdateSprite); kind="custom": a=custom文件名(SetCustomImage)
    --   w=0 表示用 baseSize
    local frames = {}
    -- ① 棒球击球:quanleida03 奇数帧 A_00001..A_00075
    for k = 1, 75, 2 do
        local s = (k < 10) and ("A_0000" .. k) or ("A_000" .. k)
        table.insert(frames, { "atlas", s, "atlas/shisanshuigamequanleida03", 0, 0, 1, 0, 0.025 })
    end
    -- ② 火箭发射:发射器出现 → 火箭从中心向上飞出并缩小
    local launch = {
        { "custom", "qld1_launcher.png", nil, 240, 215, 1, -130, 0.10 },
        { "custom", "qld1_rocket.png", nil, 150, 235, 1, 0, 0.06 },
        { "custom", "qld1_rocket.png", nil, 130, 205, 1, 130, 0.06 },
        { "custom", "qld1_rocket.png", nil, 100, 160, 1, 280, 0.06 },
        { "custom", "qld1_rocket.png", nil, 70, 110, 1, 430, 0.06 },
    }
    for _, f in ipairs(launch) do table.insert(frames, f) end
    -- ③ 炸弹下落 → 爆炸火球(由小到大) → 烟雾淡出
    local boom = {
        { "custom", "qld2_bomb.png", nil, 120, 300, 1, 300, 0.05 },
        { "custom", "qld2_bomb.png", nil, 120, 300, 1, 200, 0.05 },
        { "custom", "qld2_bomb.png", nil, 120, 300, 1, 100, 0.05 },
        { "custom", "qld2_bomb.png", nil, 120, 300, 1, 20, 0.05 },
        { "custom", "qld2_e1.png", nil, 230, 340, 1, 0, 0.06 },
        { "custom", "qld2_e2.png", nil, 300, 400, 1, 0, 0.06 },
        { "custom", "qld2_e3.png", nil, 360, 450, 1, 0, 0.06 },
        { "custom", "qld2_e4.png", nil, 390, 500, 1, 0, 0.07 },
        { "custom", "qld2_e5.png", nil, 410, 560, 1, 0, 0.07 },
        { "custom", "qld2_e6.png", nil, 400, 520, 1, 0, 0.07 },
        { "custom", "qld2_s1.png", nil, 380, 350, 0.9, 0, 0.14 },
        { "custom", "qld2_s2.png", nil, 380, 310, 0.6, 0, 0.14 },
        { "custom", "qld2_s2.png", nil, 380, 310, 0.25, 0, 0.14 },
    }
    for _, f in ipairs(boom) do table.insert(frames, f) end

    local i = 0
    local t
    local function show()
        i = i + 1
        if i > #frames then
            if t then t:Stop() end
            LuaHelper.SetActive(img, false)
            img.transform.localPosition = Vector3.New(baseX, baseY, baseZ)
            img.transform.sizeDelta = baseSize
            img.color = Color.New(1, 1, 1, 1)
            if timer then timer:Start() end -- 三段全播完才启动结算倒计时
            return
        end
        local f = frames[i]
        if f[1] == "atlas" then
            uiutil.UpdateSprite(f[2], img, f[3])
        else
            uiutil.SetCustomImage(img, f[2])
        end
        img.preserveAspect = true
        if f[4] ~= 0 then
            img.transform.sizeDelta = Vector2(f[4], f[5])
        else
            img.transform.sizeDelta = baseSize
        end
        img.color = Color.New(1, 1, 1, f[6])
        img.transform.localPosition = Vector3.New(baseX, baseY + f[7], baseZ)
        if t then t:Stop() end
        t = Timer.New(show, f[8], 1, false)
        table.insert(timers, t)
        t:Start()
    end
    show()
    Event.Brocast(GameEvent.PlaySFX, 70043)
end
--亮牌动画(普通牌型)
function ShiSanShuiGamePanel.showCards(showCardData, fun2)
    --showCardData
    --index=位置下标
    --socres=头中尾道3个分数
    print("[SSS] showCards 被调用, showCardData 长度=" .. tostring(#showCardData))
    for idx, cd in pairs(showCardData) do
        print(string.format("[SSS]   showCardData[%s] index=%s type=%s cardType=%s scores=%s",
            tostring(idx), tostring(cd.index), tostring(cd.type),
            tostring(cd.cardType and table.concat(cd.cardType, ",")),
            tostring(cd.scores and table.concat(cd.scores, ","))))
    end
    -- 检查 Pokers3 容器路径是否存在
    for _, cd in pairs(showCardData) do
        local p3 = LuaHelper.FindRectTransform(players[cd.index].tf, "Pokers3")
        print(string.format("[SSS] showCards 玩家 index=%d Pokers3=%s",
            cd.index, tostring(p3)))
        if p3 then
            for i = 1, 3 do
                local ps = LuaHelper.FindRectTransform(players[cd.index].tf, "Pokers3/Ps" .. i)
                print(string.format("[SSS]   Pokers3/Ps%d=%s", i, tostring(ps)))
            end
        end
    end
    local data = {}
    for i = 1, 3 do
        for j = 1, #showCardData - 1 do
            for k = 1, #showCardData - j do
                if showCardData[k].scores[i] > showCardData[k + 1].scores[i] then
                    local temp = showCardData[k]
                    showCardData[k] = showCardData[k + 1]
                    showCardData[k + 1] = temp
                end
            end
        end
        data[i] = {}
        for k, v in pairs(showCardData) do
            if v.type == 0 then
                table.insert(data[i], {index = v.index, type = v.type, cardType = v.cardType[i]})
            end
        end
        if #data[i] == 0 then
            for k, v in pairs(showCardData) do
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.index].tf, "Pokers2"), false)
                for l = 2, 3 do
                    for j = 1, 3 do
                        LuaHelper.SetActive(
                            LuaHelper.FindRectTransform(players[v.index].tf, "Pokers" .. l .. "/Ps" .. j),
                            true
                        )
                    end
                end
            end
            if fun2 then
                fun2()
            end
            return
        end
    end
    for k, v in pairs(players) do
        for j = 1, 3 do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(v.tf, "Pokers3/Ps" .. j), false)
        end
        LuaHelper.SetActive(LuaHelper.FindRectTransform(v.tf, "Pokers3"), true)
    end
    local timer
    local index = 0
    local indexslen = #data[1]
    local dao = 1
    local function fun()
        index = index + 1
        if index > indexslen then
            index = 1
            dao = dao + 1
            if dao > 3 then
                timer:Stop()
                for k, v in pairs(showCardData) do
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.index].tf, "Pokers2"), false)
                    for i = 2, 3 do
                        for j = 1, 3 do
                            LuaHelper.SetActive(
                                LuaHelper.FindRectTransform(players[v.index].tf, "Pokers" .. i .. "/Ps" .. j),
                                true
                            )
                        end
                    end
                end
                if fun2 then
                    fun2()
                end
                return
            end
        end
        local poker2s = LuaHelper.FindRectTransform(players[data[dao][index].index].tf, "Pokers2/Ps" .. dao)
        local poker3s = LuaHelper.FindRectTransform(players[data[dao][index].index].tf, "Pokers3/Ps" .. dao)
        LuaHelper.SetActive(LuaHelper.FindRectTransform(players[data[dao][index].index].tf, "T" .. dao), true)
        if data[dao][index].cardType == 1 then
            Event.Brocast(GameEvent.PlaySFX, 70003)
        elseif data[dao][index].cardType == 2 then
            Event.Brocast(GameEvent.PlaySFX, 70009)
        elseif data[dao][index].cardType == 3 then
            Event.Brocast(GameEvent.PlaySFX, 70002)
        elseif data[dao][index].cardType == 4 then
            Event.Brocast(GameEvent.PlaySFX, 70001)
        elseif data[dao][index].cardType == 5 then
            Event.Brocast(GameEvent.PlaySFX, 70015)
        elseif data[dao][index].cardType == 6 then
            Event.Brocast(GameEvent.PlaySFX, 70007)
        elseif data[dao][index].cardType == 7 then
            Event.Brocast(GameEvent.PlaySFX, 70013)
        elseif data[dao][index].cardType == 8 then
            Event.Brocast(GameEvent.PlaySFX, 70014)
        elseif data[dao][index].cardType == 9 then
            Event.Brocast(GameEvent.PlaySFX, 70008)
        elseif data[dao][index].cardType == 10 then
            Event.Brocast(GameEvent.PlaySFX, 70001)
        elseif data[dao][index].cardType == 11 then
            Event.Brocast(GameEvent.PlaySFX, 70001)
        elseif data[dao][index].cardType == 12 then
            Event.Brocast(GameEvent.PlaySFX, 70004)
        end
        LuaHelper.SetActive(poker2s, false)
        LuaHelper.SetActive(poker3s, true)
        -- 亮牌动画:两种效果,改 REVEAL_ANIM 这个变量就能切换对比
        --   "flip"  = 翻牌:横向翻开(只缩放X宽度,Y高度保持1 -> 绝不会往上跳)
        --   "breath"= 呼吸:围绕中心放大再缩回(居中,理论上也不跳)
        --   "none"  = 不要动画
        pcall(function()
            if poker3s then
                if REVEAL_ANIM == "flip" then
                    -- 翻牌只缩放X(宽度),不需要移轴心(移了反而让中道/尾道和Layout打架造成卡顿)
                    local steps = 6
                    local i = 0
                    poker3s.localScale = Vector3.New(0, 1, 1) -- 从侧立(宽度0)开始横向翻开
                    local flipT
                    flipT = Timer.New(function()
                        i = i + 1
                        local s = i / steps
                        if s > 1 then s = 1 end
                        poker3s.localScale = Vector3.New(s, 1, 1)
                    end, 0.014, steps, false) -- 调快:6步×0.014≈0.084s
                    flipT:Start()
                    table.insert(timers, flipT)
                elseif REVEAL_ANIM == "breath" then
                    LuaHelper.SetPivotCenter(poker3s) -- 呼吸效果才需要轴心居中
                    poker3s.localScale = Vector3.New(1, 1, 1)
                    LuaHelper.DOScale(poker3s, 1.25, 0.32)
                    local backT = Timer.New(function()
                        LuaHelper.DOScale(poker3s, 1.0, 0.32)
                    end, 0.32, 1, false)
                    backT:Start()
                    table.insert(timers, backT)
                end
            end
        end)
    end
    timer = Timer.New(fun, 0.7, -1, false)
    table.insert(timers, timer)
    timer:Start()
end
--亮牌动画(特殊牌型)
function ShiSanShuiGamePanel.showCards2(showCardData, fun2)
    local data = {}
    for j = 1, #showCardData - 1 do
        for k = 1, #showCardData - j do
            if showCardData[k].totalScore > showCardData[k + 1].totalScore then
                local temp = showCardData[k]
                showCardData[k] = showCardData[k + 1]
                showCardData[k + 1] = temp
            end
        end
    end
    for k, v in pairs(showCardData) do
        if v.type > 0 then
            table.insert(data, {index = v.index, type = v.type})
        end
    end
    local index = 1
    local timer
    local fun = function()
        if data[index] then
            for i = 1, 3 do
                local poker2s = LuaHelper.FindRectTransform(players[data[index].index].tf, "Pokers2/Ps" .. i)
                LuaHelper.SetActive(poker2s, false)
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[data[index].index].tf, "Pokers3"), true)
                local poker3s = LuaHelper.FindRectTransform(players[data[index].index].tf, "Pokers3/Ps" .. i)
                LuaHelper.SetActive(poker3s, true)
            end
            LuaHelper.SetActive(LuaHelper.FindRectTransform(players[data[index].index].tf, "T2"), true)
            --播放音乐
            Event.Brocast(GameEvent.PlaySFX, 70022 + data[index].type)
            -- 翻牌呼吸动画:平滑放大到1.25,再平滑缩回原大小(1.0),不生硬直接显示
            pcall(function()
                local p3 = LuaHelper.FindRectTransform(players[data[index].index].tf, "Pokers3")
                if p3 then
                    p3.localScale = Vector3.New(1, 1, 1)
                    LuaHelper.DOScale(p3, 1.25, 0.2) -- 放大(动画过渡)
                    local backT = Timer.New(function()
                        LuaHelper.DOScale(p3, 1.0, 0.2) -- 缩回原大小(动画过渡)
                    end, 0.2, 1, false)
                    backT:Start()
                    table.insert(timers, backT)
                end
            end)
        elseif fun2 then
            fun2()
            if timer then
                timer:Stop()
            end
        end
        index = index + 1
    end
    timer = Timer.New(fun, 0.7, -1, false)
    timer:Start()
    table.insert(timers, timer)
end
-- 获取座位
function ShiSanShuiGamePanel.getNewSeat(index)
    local seattab = {[0] = 3, [1] = 4, [2] = 1, [3] = 2, [4] = 5, [5] = 6, [6] = 7, [7] = 8, [8] = 9, [9] = 10}
    if moveSeat == -1 then
        return index
    end
    if index then
        if index < moveSeat then
            return seattab[index + 1] - 1
        elseif index == moveSeat then
            return seattab[0] - 1
        else
            return seattab[index] - 1
        end
    else
        return seattab[#playerInfos - 1] - 1
    end
end

function ShiSanShuiGamePanel.ByteHaveOne(n1, n2)
    local pos1 = 1
    for i = 1, n2 - 1 do
        pos1 = pos1 * 2
    end
    return n1 % (pos1 * 2) >= pos1
end
------------------------------------ UI事件 ------------------------------------
function ShiSanShuiGamePanel.onClickSetDown(go)
    cmds.cmd_1714.request()
end
--设置按键
function ShiSanShuiGamePanel.onClickSetting(go)
    if not (setting_show) then
        LuaHelper.SetActive(btn_music, true)
        LuaHelper.SetActive(btn_quit, true)
        LuaHelper.SetActive(img_setting, true)
        LuaHelper.SetActive(btn_dissovle, true)
        setting_show = true
    else
        LuaHelper.SetActive(btn_music, false)
        LuaHelper.SetActive(btn_quit, false)
        LuaHelper.SetActive(img_setting, false)
        LuaHelper.SetActive(btn_dissovle, false)
        setting_show = false
    end
end
--玩家按键
function ShiSanShuiGamePanel.onClickPlayer(go)
    Event.Brocast(
        GameEvent.ShowUI,
        "ShiSanShuiPlayersPanel",
        {standPlayerInfos = standPlayerInfos, playerInfos = playerInfos}
    )
end
--玩法/规则按键：弹出十三水玩法说明弹窗(与创建房间"参数详情/玩法"同一个 ShiSanShuiRulePanel)
function ShiSanShuiGamePanel.onClickRule(go)
    Event.Brocast(GameEvent.ShowUI, "ShiSanShuiRulePanel")
end
--聊天按键
function ShiSanShuiGamePanel.onClickChat(go)
    if lastChatTime and Time.time - lastChatTime < 10 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    Event.Brocast(GameEvent.ShowUI, "ShiSanShuiChatPanel")
end
--快捷语
function ShiSanShuiGamePanel.onClickKuaiJieYu(go)
    local index = tonumber(string.sub(go.name, 5, 5))
    cmds.cmd_1017.request(6, chatData[index].id)
end
--语音按键按下
function ShiSanShuiGamePanel.OnDownVoice(go)
    if
        (nil ~= chatCoolTab) and (nil ~= chatCoolTab[4]) and ((os.time() - chatCoolTab[4]) < 5) and
            (nil ~= chatCoolTab[1]) and
            ((os.time() - chatCoolTab[1]) < 5)
     then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    LuaHelper.SetActive(img_voice, true)
    Event.Brocast(GameEvent.CloseBGM, {})
    Event.Brocast(GameEvent.CloseSFX, {})
    LuaHelper.GetGCloudVoiceManager():StartRecording(
        string.format("%s/recording1.dat", luaAppConfig.GCloundVoiceLocalPath)
    )
    if voiceTimer == nil then
        voiceTimer = UpdateBeat:CreateListener(this.VoiceAnim)
    end
    UpdateBeat:AddListener(voiceTimer)
end
function ShiSanShuiGamePanel.VoiceAnim()
    local delta = Time.deltaTime or Time.unscaledDeltaTime
    if voiceTimer ~= nil then
        UpdateBeat:RemoveListener(voiceTimer)
    end
    if voiceTimer ~= nil then
        UpdateBeat:RemoveListener(voiceTimer)
    end
end
--语音按键松开
function ShiSanShuiGamePanel.OnUpVoice(go)
    LuaHelper.SetActive(img_voice, false)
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
    end
end
--音乐按键
function ShiSanShuiGamePanel.onClickMusic(go)
    Event.Brocast(GameEvent.ShowUI, "SettingPanel")
end
--退出按键:已发牌(currRound>=2)不许退,直接提示、不弹确认框(参考吓牌);未发牌才弹退出确认
function ShiSanShuiGamePanel.onClickQuit(go)
    if IS_SSS_REPLAY then -- 回放中直接关闭,不弹退出/解散(没有真实房间)
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
        return
    end
    if (pv_currRound or 0) >= 2 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "当前游戏进行中，不允许退出，请等待本局结束"})
        return
    end
    Event.Brocast(GameEvent.ShowUI, "ShiSanShuiExitPanel")
end
--解散按键:已发牌不许解散,直接提示、不弹确认框;未发牌才弹解散确认
function ShiSanShuiGamePanel.onClickDissovle(go)
    if IS_SSS_REPLAY then
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
        return
    end
    if (pv_currRound or 0) >= 2 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "当前游戏进行中，不允许解散，请等待本局结束"})
        return
    end
    local funok = function()
        cmds.cmd_1708.request()
    end
    Event.Brocast(
        GameEvent.ShowUI,
        "DialogPanel",
        {
            content = "您确定要解散游戏房间么?",
            funcCommit = funok,
            funcCancel = function()
            end
        }
    )
end
--准备按钮（所有的准备按钮的点击事件都是这个函数）
function ShiSanShuiGamePanel.onClickReady(go)
    if IS_SSS_REPLAY then return end -- 回放中禁止准备
    cmds.cmd_1716.request()
end
--牌的点击事件
function ShiSanShuiGamePanel.onClickPv_Poker(go)
    local index = tonumber(string.sub(go.name, 3, 3))
    local index2 = tonumber(string.sub(go.name, 4, 4))
    if index2 then
        index = index * 10 + index2
    end
    -- 新交互:点已摆好的牌 = 选中高亮 / 不同道互换 / 同道无反应。不再退回下方列表。
    if pv_cardInfo[index].index > 0 then
        if pv_swapSel == nil then
            -- 第一次点:选中并四周高亮
            pv_swapSel = index
            LuaHelper.SetHighlight(pv_cardInfo[index].image, true)
            return
        end
        if pv_swapSel == index then
            -- 再点自己:取消选中
            LuaHelper.SetHighlight(pv_cardInfo[index].image, false)
            pv_swapSel = nil
            return
        end
        local sel = pv_swapSel
        local s1 = pv_cardInfo[sel].index   -- 选中牌所在槽位
        local s2 = pv_cardInfo[index].index -- 新点牌所在槽位
        local d1 = this.pvDaoOf(s1)
        local d2 = this.pvDaoOf(s2)
        if d1 == d2 then
            -- 同道:换位不影响牌型,无反应(保持选中,方便改点其他道)
            return
        end
        -- 不同道:互换两张牌的槽位与显示位置
        pv_cardInfo[sel].index = s2
        pv_cardInfo[index].index = s1
        pv_cardInfo[sel].image.transform.localPosition = pv_cardInfo[s2].seat.localPosition
        pv_cardInfo[sel].image.transform.sizeDelta = pv_cardInfo[s2].seat.sizeDelta
        pv_cardInfo[index].image.transform.localPosition = pv_cardInfo[s1].seat.localPosition
        pv_cardInfo[index].image.transform.sizeDelta = pv_cardInfo[s1].seat.sizeDelta
        -- 取消高亮
        LuaHelper.SetHighlight(pv_cardInfo[sel].image, false)
        pv_swapSel = nil
        -- 互换后重新判定这两道牌型,刷新左边牌型图标
        this.refreshDaoTypes({d1, d2})
        return
    end
end

-- 槽位(1-13)属于哪一道:1=头道(1-3) 2=中道(4-8) 3=尾道(9-13)
function ShiSanShuiGamePanel.pvDaoOf(slot)
    if slot <= 3 then
        return 1
    elseif slot <= 8 then
        return 2
    else
        return 3
    end
end

-- 重新判定指定道的牌型并刷新左边显示(复用 1731:服务端按牌返回牌型,Callback1731 写入 Dao{n}_Img)
-- daoList: 需要刷新的道号列表(1/2/3)
function ShiSanShuiGamePanel.refreshDaoTypes(daoList)
    -- 收集未摆的牌(surplus)
    local surplus = {}
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            table.insert(surplus, v.num)
        end
    end
    local surplusStr = table.concat(surplus, ",")
    -- 按道收集已摆满的牌,pv_dao 与请求一一对应(Callback1731 按顺序出队刷新)
    pv_dao = {}
    local reqs = {}
    for _, d in ipairs(daoList) do
        local lo, hi
        if d == 1 then lo, hi = 1, 3 elseif d == 2 then lo, hi = 4, 8 else lo, hi = 9, 13 end
        local cards = {}
        for slot = lo, hi do
            for k, v in pairs(pv_cardInfo) do
                if v.index == slot then
                    table.insert(cards, v.num)
                    break
                end
            end
        end
        local need = (d == 1) and 3 or 5
        if #cards == need then
            table.insert(pv_dao, d)
            table.insert(reqs, table.concat(cards, ","))
        end
    end
    if not IS_SSS_REPLAY then -- 回放中不向服务器请求牌型
        for i, cardsStr in ipairs(reqs) do
            if i == 1 then
                cmds.cmd_1731.request(cardsStr, surplusStr)
            else
                cmds.cmd_1731.request(cardsStr, "")
            end
        end
    end
end

-- 把三道牌型名重置为占位文案"头道/中道/尾道"(没摆好牌时显示)。
-- 与清理按钮(onClickPv_Clean)用的是同一套占位图(sssyouxpzgna-29/30/31, size 150x74)。
function ShiSanShuiGamePanel.resetDaoTypeImgs()
    pcall(function()
        local daoImgs = {}
        for i = 1, 3 do
            daoImgs[i] = LuaHelper.FindComponent(transform, "Play_View/Dao" .. i .. "_Img", "Image")
            if daoImgs[i] then
                daoImgs[i].transform.sizeDelta = {x = 150, y = 74}
            end
        end
        local scripts = {"sssyouxpzgna-29", "sssyouxpzgna-30", "sssyouxpzgna-31"}
        uiutil.UpdateSprites(scripts, daoImgs, "atlas/shisanshuigame")
    end)
end

-- 清除摆牌互换的选中态与高亮(清理/提交/重置时调用)
function ShiSanShuiGamePanel.clearSwapSel()
    if pv_swapSel and pv_cardInfo and pv_cardInfo[pv_swapSel] then
        LuaHelper.SetHighlight(pv_cardInfo[pv_swapSel].image, false)
    end
    pv_swapSel = nil
end

----------------------------------------------------------------------
-- 自动理牌 / 推荐牌型面板(参考 m1/m2)
----------------------------------------------------------------------
-- 创建"自动/手动"切换按钮(clone 清除按钮得到可点击按钮,换图标+换位置+换事件)
function ShiSanShuiGamePanel.createAutoBtn()
    if pv_autoBtn then return end -- 防重复创建
    local rt = LuaHelper.CloneRectTransform(btn_pv_clean.transform, btn_pv_clean.transform.parent)
    if not rt then return end
    -- 位置:移到"尾道"文案左边(以尾道牌型图标 Dao3_Img 为参照,向左偏移)
    local dao3 = LuaHelper.FindComponent(transform, "Play_View/Dao3_Img", "Image")
    if dao3 then
        local dp = dao3.transform.localPosition
        -- 位置:在尾道(Dao3)基础上左移。【调位置】数字越大越靠左(X);第二个参数(dp.y)调上下
        rt.localPosition = Vector3.New(dp.x - 300, dp.y - 50, dp.z)
    else
        local cp = btn_pv_clean.transform.localPosition
        rt.localPosition = Vector3.New(cp.x, cp.y + 120, cp.z)
    end
    rt.sizeDelta = Vector2(190, 198) -- 【调大小】这里改宽x高(原132x90,这里放大一倍)
    -- 去掉 clone 来的"清理"文字
    local atxt = LuaHelper.FindComponent(rt, "Text", "Text")
    if atxt then atxt.text = "" end
    -- 按钮图标=自动(智能理牌)
    pv_autoBtn = LuaHelper.FindComponent(rt, "", "Image")
    if pv_autoBtn then
        uiutil.SetCustomImage(pv_autoBtn, "auto_btn.png")
        pv_autoBtn.preserveAspect = true
    end
    UIEventListener.Get(rt.gameObject).onClick = this.onClickAutoToggle
    pv_autoMode = false
end

-- 点击切换自动/手动
function ShiSanShuiGamePanel.onClickAutoToggle(go)
    this.setAutoMode(not pv_autoMode)
end

-- 切换模式:自动=隐藏底部牌型按钮+显示推荐面板+请求推荐;手动=反之
function ShiSanShuiGamePanel.setAutoMode(on)
    pv_autoMode = on
    if pv_autoBtn then
        uiutil.SetCustomImage(pv_autoBtn, on and "manual_btn.png" or "auto_btn.png")
        pv_autoBtn.preserveAspect = true
    end
    -- 清除按钮只在【手动】模式显示(自动模式下牌不可去掉,只能互换/选推荐)
    if btn_pv_clean then LuaHelper.SetActive(btn_pv_clean, not on) end
    if on then
        for i = 1, 11 do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S" .. i .. "_Btn"), false)
        end
        this.buildRecPanel()
        if pv_recPanel then
            LuaHelper.SetActive(pv_recPanel, true)
            pv_recPanel.transform:SetAsLastSibling() -- 面板盖住底部手牌条/牌型背景
        end
        this.clearBoardToHand() -- 先清掉手动摆的牌(回手里),再请求推荐
        this.clearRecList()     -- 立即清掉上一局残留的推荐项,避免新一局先闪一下旧数据
        pv_recArranges = nil    -- 旧推荐数据作废,等新响应
        if not IS_SSS_REPLAY then cmds.cmd_1733.request() end -- 请求推荐摆法(回放中不请求);响应在 Callback1733 填充列表
        -- OK/自动切换按钮置于面板之上,保证可点
        if btn_pv_ok then btn_pv_ok.transform:SetAsLastSibling() end
        if pv_autoBtn then pv_autoBtn.transform:SetAsLastSibling() end
    else
        -- 只点亮 S1-S9 普通牌型快选按钮；S10=特殊牌按钮、S11=特殊牌型显示(右侧"三同花顺")已禁用，
        -- === 暂时关闭特殊牌型 === 切到手动时不再激活它俩(此前 for i=1,11 会把它们一并显示出来)。
        for i = 1, 9 do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S" .. i .. "_Btn"), true)
        end
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S10_Btn"), false)
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S11_Btn"), false)
        if pv_recPanel then LuaHelper.SetActive(pv_recPanel, false) end
        -- 切到手动:清空界面已摆的牌,回到手里让玩家自己摆
        this.clearBoardToHand()
        -- 切到手动时还没摆牌,清掉自动模式残留的三道牌型名,恢复"头道/中道/尾道"占位文案,摆好牌才显示牌型名
        this.resetDaoTypeImgs()
        -- 重新点亮底部牌型快选按钮:把全部手牌当 surplus 请求一次可用牌型(Callback1731 会点亮)
        local surplus = {}
        for k, v in pairs(pv_cardInfo) do
            table.insert(surplus, v.num)
        end
        pv_dao = nil
        if not IS_SSS_REPLAY then cmds.cmd_1731.request(nil, table.concat(surplus, ",")) end
    end
end

-- 把已摆的牌全部清回手里并重排(切手动/需要清空时用)
function ShiSanShuiGamePanel.clearBoardToHand()
    this.clearSwapSel()
    for k, v in pairs(pv_cardInfo) do
        v.index = -1
        v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
    end
    local pks, len = {}, 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            len = len + 1
            table.insert(pks, v.image.transform)
        end
    end
    local leftx = -(len - 1) * 67.5
    for k, v in pairs(pks) do
        v.localPosition = Vector2(leftx, v.localPosition.y)
        v.sizeDelta = Vector2(168, 240)
        leftx = leftx + 135
    end
end

-- 复用"理牌中"那套已验证能显示中文的做法:克隆玩家的 Score_Img(自带可显示中文的 Score_Txt)。
-- 返回 (tf=克隆出来的根RectTransform(含黑底Image), txt=里面的Score_Txt)
function ShiSanShuiGamePanel.recMakeText(parent, content)
    local src = nil
    for i = 1, #players do
        local s = LuaHelper.FindRectTransform(players[i].tf, "Score_Img")
        if s then src = s break end
    end
    if not src then return nil, nil end
    local tf = LuaHelper.CloneRectTransform(src, parent)
    if not tf then return nil, nil end
    LuaHelper.SetActive(tf, true)
    -- 递归关掉克隆里【所有】Image(分图标/底图/人物图等杂物),只保留中文 Text,做到干净纯文字
    local function strip(t)
        pcall(function()
            local im = t:GetComponent("Image")
            if im then im.enabled = false end
        end)
        for ci = 0, t.childCount - 1 do
            strip(t:GetChild(ci))
        end
    end
    strip(tf)
    local txt = LuaHelper.FindComponent(tf, "Score_Txt", "Text")
    if txt then txt.text = content end
    return tf, txt
end

-- 构建推荐牌型面板(只建一次):黑色底【全屏宽】 + 顶边黄线(与牌型背景上边框一致) + 左侧"推荐牌型"
function ShiSanShuiGamePanel.buildRecPanel()
    if pv_recPanel then return end
    -- 顶边Y:与手动"牌型背景"上边框一致(用 S1 按钮顶边推算) —— 这是之前 img2 正确的算法
    local topY = -250
    local sBtn = LuaHelper.FindRectTransform(transform, "Play_View/S1_Btn")
    if sBtn then
        topY = sBtn.localPosition.y + sBtn.sizeDelta.y / 2 + 8
    end
    local panelH = 360
    -- 面板底:暖色深棕(参考 cankao),纯代码无法做圆角/渐变,降级为暖色半透明纯色
    local bg = LuaHelper.CreateChildImage(play_view, 100, panelH)
    bg.color = Color.New(0.10, 0.07, 0.045, 0.96) -- 暖色深棕,替代生硬纯黑
    bg.raycastTarget = true
    local rt = bg.transform
    rt.anchorMin = Vector2(0, 0.5)     -- 水平拉伸=全屏宽
    rt.anchorMax = Vector2(1, 0.5)
    rt.pivot = Vector2(0.5, 1)         -- 以顶边为基准
    rt.sizeDelta = Vector2(0, panelH)  -- 宽度0+水平拉伸 => 铺满父宽
    rt.anchoredPosition = Vector2(0, topY)
    pv_recPanel = bg.gameObject
    -- 顶边琥珀色高光线(比生硬黄线柔和)
    local line = LuaHelper.CreateChildImage(rt, 100, 3)
    line.color = Color.New(1, 0.80, 0.40, 0.95)
    local lrt = line.transform
    lrt.anchorMin = Vector2(0, 1)
    lrt.anchorMax = Vector2(1, 1)
    lrt.pivot = Vector2(0.5, 1)
    lrt.sizeDelta = Vector2(0, 3)
    lrt.anchoredPosition = Vector2(0, 0)
    -- 顶部柔光渐变(用一条低透明度暖色带伪造渐变发光)
    local glow = LuaHelper.CreateChildImage(rt, 100, 26)
    glow.color = Color.New(1, 0.78, 0.35, 0.10)
    glow.raycastTarget = false
    local grt = glow.transform
    grt.anchorMin = Vector2(0, 1)
    grt.anchorMax = Vector2(1, 1)
    grt.pivot = Vector2(0.5, 1)
    grt.sizeDelta = Vector2(0, 26)
    grt.anchoredPosition = Vector2(0, -3)
    -- "推荐牌型"文字(白色,放大,水平与切换按钮对齐,上下居中)。克隆 Score_Img(可显示中文,图已去掉)
    local lblTf, lblTxt = this.recMakeText(rt, "推荐牌型")
    if lblTf then
        local bx = 0 -- 与"自动/手动"切换按钮水平对齐(同在play_view空间,面板全屏宽中心=play_view中心)
        if pv_autoBtn then bx = pv_autoBtn.transform.localPosition.x end
        lblTf.anchorMin = Vector2(0.5, 1)
        lblTf.anchorMax = Vector2(0.5, 1)
        lblTf.pivot = Vector2(0.5, 0.5)
        lblTf.sizeDelta = Vector2(280, 130)
        lblTf.anchoredPosition = Vector2(bx, REC_ITEM_CY) -- REC_ITEM_CY=方案项垂直中心,上下居中对齐
        if lblTxt then
            lblTxt.supportRichText = true
            lblTxt.text = "<b>推荐牌型</b>" -- 加粗
            lblTxt.color = Color.New(1, 0.776, 0.06, 1) -- 金黄色(#FFC60F)
            lblTxt.fontSize = 54               -- 放大(原30,约1.8倍)
            LuaHelper.SetTextCenter(lblTxt)
            pcall(function()
                lblTxt.transform.anchorMin = Vector2(0, 0)
                lblTxt.transform.anchorMax = Vector2(1, 1)
                lblTxt.transform.pivot = Vector2(0.5, 0.5)
                lblTxt.transform.sizeDelta = Vector2(0, 0)
                lblTxt.transform.localPosition = Vector3.New(0, 0, 0)
            end)
        end
    end
end

-- 在每个字之间插入空格,拉开左右间距(按 UTF-8 逐字切)
function ShiSanShuiGamePanel.spaceChars(s)
    local out, i = {}, 1
    while i <= #s do
        local c = string.byte(s, i)
        local len = 1
        if c >= 0xF0 then len = 4 elseif c >= 0xE0 then len = 3 elseif c >= 0xC0 then len = 2 end
        table.insert(out, string.sub(s, i, i + len - 1))
        i = i + len
    end
    return table.concat(out, " ")
end

-- 一道牌型名:特殊(中墩葫芦/铁支/同花顺/五同)红色,其它金黄色;加粗、字间拉开。
-- dao: 1头道 2中道 3尾道; typeId 见 SSS_TYPE_NAME
function ShiSanShuiGamePanel.recTypeLine(dao, typeId)
    local name = this.spaceChars(SSS_TYPE_NAME[typeId] or "?")
    -- 金黄:铁支/同花顺/五同(任意道),以及"头道冲三(三条)";其余灰色
    local hi = (typeId == 8) or (typeId == 9) or (typeId == 12) or (dao == 1 and typeId == 4)
    local col = hi and "#FFC60F" or "#A6A6AD" -- 特殊金黄 / 其余接近灰边色
    return "<b><color=" .. col .. ">" .. name .. "</color></b>"
end

-- 用推荐列表刷新面板里的方案项(参考 WechatIMG268:白色圆角卡,选中加黄色圆角边框+边距)
function ShiSanShuiGamePanel.showRecList(arranges)
    this.buildRecPanel()
    this.clearRecList()
    pv_recItems = {}
    local n = #arranges
    if n == 0 then return end
    local itemW, itemH, gap = 230, 250, 60 -- gap=卡片之间的间距(加大,避免贴在一起)
    local itemY = REC_ITEM_CY + itemH / 2
    for i, arr in ipairs(arranges) do
        -- 容器(透明,负责点击与定位)
        local cont = LuaHelper.CreateChildImage(pv_recPanel.transform, itemW, itemH)
        cont.color = Color.New(0, 0, 0, 0)
        cont.raycastTarget = true
        local crt = cont.transform
        crt.anchorMin = Vector2(0.5, 1)
        crt.anchorMax = Vector2(0.5, 1)
        crt.pivot = Vector2(0.5, 1)
        crt.sizeDelta = Vector2(itemW, itemH)
        local cx = REC_GROUP_SHIFT + (i - (n + 1) / 2) * (itemW + gap)
        crt.anchoredPosition = Vector2(cx, itemY)
        -- 卡片:圆角描边,无填充(中间透明)。默认灰色,选中直接把灰边变金黄色(见 setRecSelected)
        local card = LuaHelper.CreateChildImage(crt, itemW, itemH)
        LuaHelper.ApplyRoundedFrame(card)
        card.color = Color.New(0.65, 0.65, 0.68, 0.85) -- 灰色描边
        card.raycastTarget = false
        local krt = card.transform
        krt.anchorMin = Vector2(0, 0); krt.anchorMax = Vector2(1, 1); krt.pivot = Vector2(0.5, 0.5)
        krt.sizeDelta = Vector2(0, 0); krt.anchoredPosition = Vector2(0, 0)
        -- 文字(金黄/红、加粗、字间拉开),克隆 Score_Img 显示中文
        local tf, txt = this.recMakeText(crt,
            this.recTypeLine(1, arr.cardType1) .. "\n" ..
            this.recTypeLine(2, arr.cardType2) .. "\n" ..
            this.recTypeLine(3, arr.cardType3))
        if tf then
            tf.anchorMin = Vector2(0, 0); tf.anchorMax = Vector2(1, 1); tf.pivot = Vector2(0.5, 0.5)
            tf.sizeDelta = Vector2(0, 0); tf.anchoredPosition = Vector2(0, 0)
            if txt then
                txt.supportRichText = true
                txt.color = Color.New(1, 1, 1, 1) -- 基础色(rich text 按行覆盖为绿/红)
                txt.fontSize = 46
                txt.lineSpacing = 1.5 -- 上下行间距拉开
                LuaHelper.SetTextCenter(txt)
                pcall(function()
                    txt.transform.anchorMin = Vector2(0, 0)
                    txt.transform.anchorMax = Vector2(1, 1)
                    txt.transform.pivot = Vector2(0.5, 0.5)
                    txt.transform.sizeDelta = Vector2(0, 0)
                    txt.transform.localPosition = Vector3.New(0, 0, 0)
                end)
            end
        end
        local idx = i
        UIEventListener.Get(cont.gameObject).onClick = function()
            this.applyArrange(pv_recArranges and pv_recArranges[idx])
            this.setRecSelected(idx)
        end
        table.insert(pv_recItems, { go = cont.gameObject, card = card })
    end
end

-- 设置选中的推荐项:选中项的描边变金黄色,其它保持灰色(不再额外套框)
function ShiSanShuiGamePanel.setRecSelected(idx)
    pv_recSel = idx
    if not pv_recItems then return end
    for i, it in ipairs(pv_recItems) do
        local sel = (i == idx)
        if it.card then
            it.card.color = sel and Color.New(1, 0.82, 0.2, 1) or Color.New(0.65, 0.65, 0.68, 0.85)
        end
    end
end

-- 清掉推荐项节点
function ShiSanShuiGamePanel.clearRecList()
    if pv_recItems then
        for k, v in pairs(pv_recItems) do
            if v and v.go then GameObject.Destroy(v.go) end
        end
    end
    pv_recItems = nil
    pv_recSel = nil
end

-- 应用一个推荐方案到三道(只摆牌,不提交)
function ShiSanShuiGamePanel.applyArrange(arrange)
    if not arrange then return end
    this.clearSwapSel()
    -- 所有牌先清回手里
    for k, v in pairs(pv_cardInfo) do
        v.index = -1
        v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
    end
    local function parseCards(str)
        local result = {}
        if str and str ~= "" then
            for s in string.gmatch(str, "[^,]+") do
                table.insert(result, tonumber(s))
            end
        end
        return result
    end
    local head = parseCards(arrange.cardIdStr1)
    local mid = parseCards(arrange.cardIdStr2)
    local tail = parseCards(arrange.cardIdStr3)
    local function assignToSlots(cards, startSlot)
        for i, cardNum in ipairs(cards) do
            local slotIdx = startSlot + i - 1
            for k, v in pairs(pv_cardInfo) do
                if v.num == cardNum and v.index < 0 then
                    v.index = slotIdx
                    v.image.transform.localPosition = pv_cardInfo[slotIdx].seat.localPosition
                    v.image.transform.sizeDelta = pv_cardInfo[slotIdx].seat.sizeDelta
                    break
                end
            end
        end
    end
    assignToSlots(head, 1)
    assignToSlots(mid, 4)
    assignToSlots(tail, 9)
    -- 重排仍在手里的牌(正常为0)
    local pv_pks = {}
    local pv_pks_len = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            pv_pks_len = pv_pks_len + 1
            table.insert(pv_pks, v.image.transform)
        end
    end
    if pv_pks_len > 0 then
        local leftx = -(pv_pks_len - 1) * 67.5
        for k, v in pairs(pv_pks) do
            v.localPosition = Vector2(leftx, v.localPosition.y)
            v.sizeDelta = Vector2(168, 240)
            leftx = leftx + 135
        end
    end
    -- 刷新三道牌型显示(左边图标)
    this.refreshDaoTypes({1, 2, 3})
end
--牌按下时候松手的事件
function ShiSanShuiGamePanel.onUpPv_Poker(go)
    if pokers_listener then
        UpdateBeat:RemoveListener(pokers_listener)
        pokers_listener = nil
    end
end
--指针到牌上的事件
function ShiSanShuiGamePanel.onEnterPv_Poker(go)
    local index = tonumber(string.sub(go.name, 3, 3))
    local index2 = tonumber(string.sub(go.name, 4, 4))
    if index2 then
        index = index * 10 + index2
    end
    if pv_cardInfo[index].index == -1 then
        pv_cardInfo[index].index = -2
        go.transform.localPosition = Vector2(go.transform.localPosition.x, pv_pokersy[2])
    elseif pv_cardInfo[index].index == -2 then
        pv_cardInfo[index].index = -1
        go.transform.localPosition = Vector2(go.transform.localPosition.x, pv_pokersy[1])
    elseif pv_cardInfo[index].index > 0 then
        return
    end
    --如果是下面的牌，恢复到原来的大小
    local pv_pks = {}
    local pv_pks_len = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            pv_pks_len = pv_pks_len + 1
            table.insert(pv_pks, v.image.transform)
        end
    end
    local leftx = -(pv_pks_len - 1) * 67.5
    for k, v in pairs(pv_pks) do
        v.localPosition = Vector2(leftx, v.localPosition.y)
        v.sizeDelta = Vector2(168, 240)
        leftx = leftx + 135
    end
end
--摆牌空位
function ShiSanShuiGamePanel.onClickTp_empty(go)
    local index = tonumber(string.sub(go.name, 3, 3))
    local index2 = tonumber(string.sub(go.name, 4, 4))
    if index2 then
        index = index * 10 + index2
    end
    --点上去的牌的数量
    local topCard = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index == -2 then
            topCard = topCard + 1
        end
    end
    --如果都点了,那就一口气全排上去吧
    if topCard == 13 then
        for k, v in pairs(pv_cardInfo) do
            v.image.transform.localPosition = v.seat.localPosition
            v.image.transform.sizeDelta = v.seat.sizeDelta
            v.index = k
        end
        for i = 1, 10 do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S" .. i .. "_Btn/Image"), true)
        end
        pv_cardType = nil
        pv_cardTypeCanClick = nil
        return
    end
    --剩余空位
    local haveCardnil = 5
    local pkstart
    local pkend
    if index <= 3 then
        --头道
        haveCardnil = 3
        pkstart = 1
        pkend = 3
    elseif index <= 8 then
        --中道
        pkstart = 4
        pkend = 8
    else
        --尾道
        pkstart = 9
        pkend = 13
    end
    --检查有几张牌
    for i = pkstart, pkend do
        for k, v in pairs(pv_cardInfo) do
            if v.index == i then
                haveCardnil = haveCardnil - 1
                break
            end
        end
    end
    if topCard > haveCardnil then
        --点上去的牌比空位的多，不摆上去
        print("点上去的牌比空位的多，不摆上去" .. topCard .. "-" .. haveCardnil)
        return
    end
    --牌够点上去，进行摆牌
    for i = pkstart, pkend do
        local putpoker = true
        for k, v in pairs(pv_cardInfo) do
            if v.index == i then
                putpoker = false
                break
            end
        end
        if putpoker then
            for k, v in pairs(pv_cardInfo) do
                if v.index == -2 then
                    v.index = i
                    v.image.transform.localPosition = pv_cardInfo[i].seat.localPosition
                    v.image.transform.sizeDelta = pv_cardInfo[i].seat.sizeDelta
                    break
                end
            end
        end
    end
    --如果是下面的牌，恢复到原来的大小
    local pv_pks = {}
    local pv_pks_len = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            pv_pks_len = pv_pks_len + 1
            table.insert(pv_pks, v.image.transform)
        end
    end
    local leftx = -(pv_pks_len - 1) * 67.5
    for k, v in pairs(pv_pks) do
        v.localPosition = Vector2(leftx, v.localPosition.y)
        v.sizeDelta = Vector2(168, 240)
        leftx = leftx + 135
    end
    local currentCompCardIdArray = {}
    for k, v in pairs(pv_cardInfo) do
        if v.index >= pkstart and v.index <= pkend then
            table.insert(currentCompCardIdArray, v.num)
        end
    end
    local currentCompCardIdArrayStr
    local surplusCardIdArrayStr = ""
    local surplusCardIdArray = {}
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            table.insert(surplusCardIdArray, v.num)
        end
    end
    if #surplusCardIdArray > 1 then
        for k, v in pairs(surplusCardIdArray) do
            if k == 1 then
                surplusCardIdArrayStr = v
            else
                surplusCardIdArrayStr = surplusCardIdArrayStr .. "," .. v
            end
        end
    end
    pv_dao = {}
    if currentCompCardIdArray and (#currentCompCardIdArray == 3 or #currentCompCardIdArray == 5) then
        for k, v in pairs(currentCompCardIdArray) do
            if k == 1 then
                currentCompCardIdArrayStr = v
            else
                currentCompCardIdArrayStr = currentCompCardIdArrayStr .. "," .. v
            end
        end
        if pkstart == 1 then
            pv_dao[1] = 1
        elseif pkstart == 4 then
            pv_dao[1] = 2
        else
            pv_dao[1] = 3
        end
    end
    local dao1 = {}
    local dao2 = {}
    local dao3 = {}
    for k, v in pairs(pv_cardInfo) do
        if v.index > 0 then
            if v.index <= 3 then
                table.insert(dao1, v.num)
            elseif v.index <= 8 then
                table.insert(dao2, v.num)
            else
                table.insert(dao3, v.num)
            end
        end
    end
    local maxdao = {}
    local daoIndex
    local lostCardDao
    if #dao1 == 3 then
        table.insert(maxdao, dao1)
    else
        lostCardDao = 1
        daoIndex = 1
    end
    if #dao2 == 5 then
        table.insert(maxdao, dao2)
    else
        lostCardDao = 2
        daoIndex = 4
    end
    if #dao3 == 5 then
        table.insert(maxdao, dao3)
    else
        lostCardDao = 3
        daoIndex = 9
    end
    --正好有1道的牌没摆齐
    local currentCompCardIdArray2 = ""
    if #maxdao == 2 then
        table.insert(pv_dao, lostCardDao)
        for k, v in pairs(pv_cardInfo) do
            if v.index < 0 then
                local putIndex = 0
                for i = daoIndex, daoIndex + 4 do
                    putIndex = i
                    for k2, v2 in pairs(pv_cardInfo) do
                        if v2.index == i then
                            putIndex = 0
                        end
                    end
                    if putIndex ~= 0 then
                        break
                    end
                end
                v.index = putIndex
                v.image.transform.sizeDelta = pv_cardInfo[putIndex].seat.sizeDelta
                v.image.transform.localPosition = pv_cardInfo[putIndex].seat.localPosition
            end
        end
        local maxdaoIndex = daoIndex + 4
        if daoIndex == 1 then
            maxdaoIndex = daoIndex + 2
        end
        for k, v in pairs(pv_cardInfo) do
            if v.index >= daoIndex and v.index <= maxdaoIndex then
                if currentCompCardIdArray2 == "" then
                    currentCompCardIdArray2 = "" .. v.num
                else
                    currentCompCardIdArray2 = currentCompCardIdArray2 .. "," .. v.num
                end
            end
        end
    end
    if not IS_SSS_REPLAY and not (pv_cardTypeCanClick and pv_cardTypeCanClick[1] == 10) then
        if surplusCardIdArrayStr then
            cmds.cmd_1731.request(currentCompCardIdArrayStr, surplusCardIdArrayStr)
        end
        if currentCompCardIdArray2 ~= "" then
            cmds.cmd_1731.request(currentCompCardIdArray2, "")
        end
    end
end
--提交比牌
function ShiSanShuiGamePanel.onClickPv_Ok(go)
    if IS_SSS_REPLAY then return end -- 回放中禁止提交
    this.clearSwapSel() -- 提交前清掉互换选中高亮
    local cardIdStr1 = {}
    local cardIdStr2 = {}
    local cardIdStr3 = {}
    local len = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            return
        elseif v.index <= 3 then
            table.insert(cardIdStr1, v.num)
        elseif v.index <= 8 then
            table.insert(cardIdStr2, v.num)
        else
            table.insert(cardIdStr3, v.num)
        end
    end
    pv_submitted = true -- 标记已提交(供摆牌超时判断,避免重复提交)
    local payload = table.concat(cardIdStr1, ",") .. "|" .. table.concat(cardIdStr2, ",") .. "|" .. table.concat(cardIdStr3, ",")
    local id = ActionId.Ensure(sssPendingActions, "submit", payload)
    cmds.cmd_1719.request(cardIdStr1, cardIdStr2, cardIdStr3, nil, id)
end

-- 摆牌倒计时结束:还没点确定就用默认第一推荐自动比牌,并关掉摆牌界面(防卡住)
function ShiSanShuiGamePanel.onArrangeTimeout()
    if IS_SSS_REPLAY then return end -- 回放中不自动提交
    if not pv_submitted then
        local arr = pv_recArranges and pv_recArranges[1]
        if arr then
            this.applyArrange(arr) -- 摆上第一推荐方案
            this.onClickPv_Ok()    -- 提交(内部置 pv_submitted)
        end
        -- 若客户端暂无推荐(3733还没回),则不在客户端提交,
        -- 由服务端 onArrangeTimeout 用同样的最优摆法自动比牌,效果一致。
    end
    -- 无论是否提交,都关掉摆牌界面避免卡住(后续开牌/结算由服务端驱动)
    if play_view then LuaHelper.SetActive(play_view, false) end
end
--清理摆牌:把已摆的牌全部清回手里(纯清除功能;推荐摆法已移到"自动理牌"按钮)
function ShiSanShuiGamePanel.onClickPv_Clean(go)
    this.clearSwapSel() -- 清理前先清掉互换选中高亮
    for k, v in pairs(pv_cardInfo) do
        v.index = -1
        v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
    end
    --如果是下面的牌，恢复到原来的大小
    local pv_pks = {}
    local pv_pks_len = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            pv_pks_len = pv_pks_len + 1
            table.insert(pv_pks, v.image.transform)
        end
    end
    local leftx = -(pv_pks_len - 1) * 67.5
    for k, v in pairs(pv_pks) do
        v.localPosition = Vector2(leftx, v.localPosition.y)
        v.sizeDelta = Vector2(168, 240)
        leftx = leftx + 135
    end
    if pv_defCardType then
        this.Callback1712(pv_defCardType)
    end
    local go2 = {name = "bt1"}
    this.onClickTp_empty(go2)
    local daoImgs = {}
    for i = 1, 3 do
        daoImgs[i] = LuaHelper.FindComponent(transform, "Play_View/Dao" .. i .. "_Img", "Image")
        daoImgs[i].transform.sizeDelta = {x = 150, y = 74}
    end
    local scripts = {"sssyouxpzgna-29", "sssyouxpzgna-30", "sssyouxpzgna-31"}
    uiutil.UpdateSprites(scripts, daoImgs, "atlas/shisanshuigame")
end
--牌型快速弹出的点击事件
function ShiSanShuiGamePanel.onClickCardType(go)
    local num = tonumber(string.sub((go.name), 2, 2))
    local num2 = tonumber(string.sub((go.name), 3, 3))
    if num2 then
        num = num * 10 + num2
    end
    local clickcardType
    if num <= 8 then
        clickcardType = num + 1
    elseif num == 9 then
        clickcardType = 12
    end
    --判断是否可以点击
    if not (pv_cardTypeCanClick) then
        print("不可以点击退出1")
        return
    else
        local canClick = false
        for k, v in pairs(pv_cardTypeCanClick) do
            if v == num then
                canClick = true
            end
        end
        if not (canClick) then
            print("不可以点击退出2")
            return
        end
    end
    --点的是特殊牌
    if num >= 10 then
        local fun = function()
            local cardIdStr1 = {}
            local cardIdStr2 = {}
            local cardIdStr3 = {}
            for k, v in pairs(pv_cardInfo) do
                v.index = k
                v.image.transform.localPosition = v.seat.localPosition
                v.image.transform.sizeDelta = v.seat.sizeDelta
                if k <= 3 then
                    table.insert(cardIdStr1, v.num)
                elseif k <= 8 then
                    table.insert(cardIdStr2, v.num)
                else
                    table.insert(cardIdStr3, v.num)
                end
            end
            cmds.cmd_1719.request(cardIdStr1, cardIdStr2, cardIdStr3, speType, ActionId.Ensure(sssPendingActions, "submit", "spe:" .. tostring(speType)))
        end
        Event.Brocast(
            GameEvent.ShowUI,
            "DialogPanel",
            {
                content = "是否提交特殊牌型？",
                funcCommit = fun,
                funcCancel = function()
                end
            }
        )
        return
    end
    --下面的所有牌
    local pks = {}
    --下面弹上去的牌
    local pkst = {}
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            table.insert(pks, v)
            if v.index == -2 then
                table.insert(pkst, v)
            end
        end
    end
    --没有牌型记录牌型的时候进行获取
    if not (pv_cardType and pv_cardType[clickcardType]) then
        local surplusCardIdArray
        for k, v in pairs(pks) do
            if not (surplusCardIdArray) then
                surplusCardIdArray = tostring(v.num)
            else
                surplusCardIdArray = surplusCardIdArray .. "," .. v.num
            end
        end
        if surplusCardIdArray and not IS_SSS_REPLAY then
            cmds.cmd_1730.request(clickcardType, surplusCardIdArray)
            pv_cardTypeClick = clickcardType
            return
        end
    else
        --有牌型的时候进行摆上
        if pv_cardType and pv_cardType[clickcardType] then
            --先检查点击的牌中是否已经有一种点上去了
            local pkstnums = {}
            for k, v in pairs(pkst) do
                table.insert(pkstnums, v.num)
            end
            local whichType
            if pv_cardTypeIndex and pv_cardTypeIndex[clickcardType] then
                pv_cardTypeIndex[clickcardType] = pv_cardTypeIndex[clickcardType] + 1
            elseif pv_cardTypeIndex then
                pv_cardTypeIndex[clickcardType] = 1
            else
                pv_cardTypeIndex = {}
                pv_cardTypeIndex[clickcardType] = 1
            end
            if #pv_cardType[clickcardType] < pv_cardTypeIndex[clickcardType] then
                if #pv_cardType[clickcardType] >= 1 then
                    pv_cardTypeIndex[clickcardType] = 1
                end
            end
            if pv_cardType and pv_cardType[clickcardType] and #pv_cardType[clickcardType] >= 1 then
                local pct = pv_cardType[clickcardType]
                whichType = string.split(pct[pv_cardTypeIndex[clickcardType]], ",")
            end
            if whichType then
                for k, v in pairs(pv_cardInfo) do
                    if v.index == -2 then
                        v.index = -1
                        v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
                    end
                end
                for k, v in pairs(whichType) do
                    for k2, v2 in pairs(pv_cardInfo) do
                        if v2.index == -1 and v2.num == tonumber(v) then
                            v2.index = -2
                            v2.image.transform.localPosition =
                                Vector2(v2.image.transform.localPosition.x, pv_pokersy[2])
                            break
                        end
                    end
                end
            end
        end
    end
end
--关闭聊天界面
function ShiSanShuiGamePanel.onClickChatBlcak(go)
    LuaHelper.SetActive(chat, false)
end
--聊天界面快捷语
function ShiSanShuiGamePanel.onClickChatKuaijieyu(go)
    LuaHelper.SetActive(LuaHelper.FindRectTransform(chat, "KuaiJieYu"), true)
    LuaHelper.SetActive(LuaHelper.FindRectTransform(chat, "Face"), false)
end
--聊天界面标签
function ShiSanShuiGamePanel.onClickChatFace(go)
    LuaHelper.SetActive(LuaHelper.FindRectTransform(chat, "KuaiJieYu"), false)
    LuaHelper.SetActive(LuaHelper.FindRectTransform(chat, "Face"), true)
end
--打字聊天
function ShiSanShuiGamePanel.onClickChatOK(go)
    local msg = LuaHelper.FindComponent(chat, "KuaiJieYu/InputField", "InputField").text
    if msg and msg ~= "" then
        cmds.cmd_1017.request(1, msg)
        LuaHelper.SetActive(chat, false)
    end
end
function ShiSanShuiGamePanel.OnClickInvite(go)
    local roomInfo = info.baNum .. "局 " .. info.playerNum .. "人 " .. "底分" .. info.baseScore .. "分"
    Event.Brocast(
        GameEvent.ShowUI,
        "ShiSanShuiInvitePanel",
        {
            clubId = this.roomClubId,
            roomId = info.roomId,
            token = this.token,
            roomInfo = roomInfo
        }
    )
end
--玩家信息
function ShiSanShuiGamePanel.OnClickPlayerInfo(index)
    for k, v in pairs(playerInfos) do
        if v.sitDownIndex == index - 1 then
            local playerdata = {
                toUserNickName = v.nickName,
                toUserHead = v.icon,
                score = v.score
            }
            local e = false -- 【需求·写死屏蔽】互动表情一律不可点,不受房间参数影响
            local tbl = {userId = v.userId, data = playerdata, emoji = e}
            Event.Brocast(GameEvent.ShowUI, "ShiSanShuiPlayerInfoPanel", tbl)
            break
        end
    end
end
------------------------------------ 语音 ------------------------------------
function ShiSanShuiGamePanel.GCVoiceOnJoinRoomComplete(msg)
    LuaHelper.GetGCloudVoiceManager():ApplyMessageKey(5000)
end

function ShiSanShuiGamePanel.GCVoiceOnApplyMessageKeyComplete(msg)
    -- canUseRecordVoice = true
    LuaHelper.GetGCloudVoiceManager():SetMaxMessageLength(10000)
end

function ShiSanShuiGamePanel.GCVoiceOnUploadReccordFileComplete(msg)
    cmds.cmd_1017.request(3, msg.fileid)
end

function ShiSanShuiGamePanel.GCVoiceOnDownloadRecordFileComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local userId = tblVoice[msg.filepath]
        for k, v in pairs(playerInfos) do
            if v.userId == userId then
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Voice_Img"), true)
            end
        end
    end
    LuaHelper.GetGCloudVoiceManager():PlayRecordedFile(msg.filepath)
end

function ShiSanShuiGamePanel.GCVoiceOnPlayRecordFilComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local userId = tblVoice[msg.filepath]
        for k, v in pairs(playerInfos) do
            if v.userId == userId then
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Voice_Img"), false)
            end
        end
        tblVoice[msg.filepath] = nil
    end
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX, {})
    Event.Brocast(GameEvent.PlayBGM, 70044)
end
------------------------------------ 协议事件 ------------------------------------
--登录
function ShiSanShuiGamePanel.CallbackLogin(msg)
    if logintoconnect and msg.code == 0 and not (isGameOver) then
        if msg.roomId and msg.roomId ~= "" and tostring(msg.roomId) ~= "0" then
            this.RequestReconnectOnce(msg.roomId, "CallbackLogin")
        elseif this._sszReconnectRoomId and tostring(this._sszReconnectRoomId) ~= "" then
            this.RequestReconnectOnce(nil, "CallbackLogin")
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "房间不存在或者已解散"})
            this.BackToHallAfterReconnectFail()
        end
    end
end
--聊天
function ShiSanShuiGamePanel.Callback1017(msg)
    if msg.code == 0 then
        LuaHelper.FindComponent(transform, "Chat/KuaiJieYu/InputField", "InputField").text = ""
        LuaHelper.SetActive(chat, false)
        lastChatTime = Time.time
        return
    end
end
--聊天
function ShiSanShuiGamePanel.Callback1037(msg)
    for k, v in pairs(playerInfos) do
        if v.userId == msg.userId then
            if msg.msgType == 1 then
                --普通文本
                local msgtxt = LuaHelper.FindComponent(players[v.sitDownIndex + 1].tf, "Chat_Txt", "Text")
                msgtxt.text = msg.content
                local t
                local function removemsgtxt()
                    msgtxt.text = ""
                    if t then
                        t:Stop()
                    end
                end
                t = Timer.New(removemsgtxt, 1, 1, false)
                table.insert(timers, t)
                t:Start()
            elseif msg.msgType == 2 then
                --表情
                local index = tonumber(msg.content)
                local tab = {}
                tab.abName = chatData.FaceContent[index].abName
                tab.fileName = chatData.FaceContent[index].fileName
                tab.count = chatData.FaceContent[index].count
                tab.frame = chatData.FaceContent[index].frame
                if (nil ~= tab) and nil ~= next(tab) then
                    LuaHelper.SetActive(players[v.sitDownIndex + 1].Image_Face, true)
                    players[v.sitDownIndex + 1].Image_Face:PlayAnim(
                        tab.abName,
                        tab.fileName,
                        tab.count,
                        2,
                        tab.frame,
                        function()
                            LuaHelper.SetActive(players[v.sitDownIndex + 1].Image_Face, false)
                        end
                    )
                end
            elseif msg.msgType == 3 then
                -- 语音
                local recordFilePath = string.format("%s/%s1.dat", luaAppConfig.GCloundVoiceLocalPath, msg.content)
                if nil == tblVoice then
                    tblVoice = {}
                end
                tblVoice[recordFilePath] = msg.userId
                LuaHelper.GetGCloudVoiceManager():DownloadRecordedFile(msg.content, recordFilePath, 10000)
                Event.Brocast(GameEvent.CloseBGM, {})
                Event.Brocast(GameEvent.CloseSFX, {})
            elseif msg.msgType == 6 then
                --固定文本
                local msgtxt = LuaHelper.FindComponent(players[v.sitDownIndex + 1].tf, "Chat_Txt", "Text")
                msgtxt.text = chatData.Sound[tonumber(msg.content)].content
                local t
                local function removemsgtxt()
                    msgtxt.text = ""
                    if t then
                        t:Stop()
                    end
                end
                t = Timer.New(removemsgtxt, 1, 1, false)
                table.insert(timers, t)
                t:Start()
                Event.Brocast(GameEvent.PlaySFX, chatData.Sound[tonumber(msg.content)].soundId)
            elseif msg.msgType == 7 then
                --7互动表情
                local strArr = string.split(msg.content, ",")
                if 2 == #strArr then
                    local index = tonumber(strArr[1])
                    local touserId = tonumber(strArr[2])
                    if (nil ~= index) and (nil ~= touserId) then
                        local fromPlayer = players[v.sitDownIndex + 1]
                        local toPlayer
                        for k2, v2 in pairs(playerInfos) do
                            if v2.userId == touserId then
                                toPlayer = players[v2.sitDownIndex + 1]
                                break
                            end
                        end
                        local fromPos = fromPlayer.tf.localPosition
                        local toPos = toPlayer.tf.localPosition
                        local pre = FacePool[index]:Spawn(true)
                        pre.localPosition = fromPos
                        local fun = function()
                            FacePool[index]:Despawn(pre.gameObject)
                            local tab = {}
                            tab.abName = chatData.InteractiveEmoticons[index].abName
                            tab.fileName = chatData.InteractiveEmoticons[index].fileName
                            tab.count = chatData.InteractiveEmoticons[index].count
                            tab.frame = chatData.InteractiveEmoticons[index].frame
                            LuaHelper.SetActive(toPlayer.Image_Face2, true)
                            toPlayer.Image_Face2:PlayAnim(
                                tab.abName,
                                tab.fileName,
                                tab.count,
                                2,
                                tab.frame,
                                function()
                                    LuaHelper.SetActive(toPlayer.Image_Face2, false)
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
            break
        end
    end
end
--踢下线
function ShiSanShuiGamePanel.Callback1099(msg)
    if msg.msgCode == "OTHER_DEVICE_LOGIN" then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "该账号在其他设备上登陆了"})
    elseif msg.msgCode == "FORCED_OFFLINE" then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "强制下线"})
    end
    print("1099退出")
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = clubId})
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
end

function ShiSanShuiGamePanel.BackToHallAfterReconnectFail()
    local backClubId = clubId or this.roomClubId
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "服务器已重启或房间已解散"})
    if backClubId and backClubId ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = backClubId})
    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui"})
    end
end
-- 按 userId 设置玩家在线/掉线视觉:复用吓牌/豹子同名 IsOnLine_Img，不再用头像置灰当离线标志
function ShiSanShuiGamePanel.setPlayerOnlineVisual(userId, online)
    if not playerInfos then return end
    for _, v in pairs(playerInfos) do
        if v.userId == userId then
            v.onlineStatus = online and 0 or 1 -- 统一:0在线 1离线
            local seat = (v.sitDownIndex or 0) + 1
            if players[seat] then
                -- 【掉线标志·对齐跑得快】掉线时头像置灰(0.45),在线时恢复(白)。不依赖预制体 IsOnLine_Img 节点
                -- (十三水预制体无该节点)。分数不足者头像另有处理,但掉线以离线灰为准(离线优先)。
                if players[seat].rimg then
                    if not online then
                        players[seat].rimg.color = Color.New(0.45, 0.45, 0.45, 1)
                    elseif not (lowScoreSet and lowScoreSet[userId]) then
                        players[seat].rimg.color = Color.New(1, 1, 1, 1)
                    end
                end
                if players[seat].isOnline_Img then
                    LuaHelper.SetActive(players[seat].isOnline_Img, not online)
                end
                -- 头像上显示"已掉线"标志(复用分数不足样式);在线时隐藏。
                this.showOfflineTip(seat, not online)
            end
            break
        end
    end
end
--离线、上线:统一语义 0=在线 1=离线(与吓牌/豹子/跑得快一致)
function ShiSanShuiGamePanel.Callback1703(msg)
    cmds.cmd_1900.request("SSS", string.format("Callback1703 在线状态广播 uid=%s otherUserId=%s onlineStatus=%s", tostring(userData.ID), tostring(msg.userId), tostring(msg.onlineStatus)))
    local online = (tonumber(msg.onlineStatus) or 1) == 0
    this.setPlayerOnlineVisual(msg.userId, online)
end
--加入房间
function ShiSanShuiGamePanel.Callback1706(msg)
    if callbackJoin then
        callbackJoin(msg.code)
    end
    if msg.code == 0 then
        logintoconnect = true
        this.startClock(msg.serverTime) -- 牌桌时钟:显示服务器时间
        info.roomId = msg.roomId
        info.thisBaNum = msg.roundStage
        info.baNum = msg.ruleInfo.baNum
        info.playerNum = msg.ruleInfo.gameUserNum
        info.thisPlayerNum = #msg.playerInfo
        info.baseScore = msg.ruleInfo.baseScore
        info.wangPai = msg.ruleInfo.jokerNum
        info.canVoice = msg.ruleInfo.canVoice
        info.sitDownScore = msg.ruleInfo.sitDownScore
        info.faPaiScore = msg.ruleInfo.faPaiScore
        local jokers = {[0] = "无王", [2] = "双王", [4] = "四王", [8] = "八王"}
        local jokerstr = ""
        if jokers[info.wangPai] then
            jokerstr = "  " .. jokers[info.wangPai]
        end
        this.updateTopText()
        this.roomClubId = msg.roomClubId
        if msg.roomClubId and msg.roomClubId ~= 0 and info.thisBaNum == 0 and this.token then
            LuaHelper.SetActive(this.btnInvite, true)
        end
        ruleInfo = msg.ruleInfo
        standPlayerInfos = {}
        playerInfos = {}
        -- 先清空所有座位UI:1706 会在中途加入提升入座(moveSeat 改变→座位重映射)时重发,
        -- 不清旧座位会残留出现"复制别人头像昵称的幽灵玩家"(观战3 现象)。回放不走重映射,跳过以免影响回放。
        if not IS_SSS_REPLAY then
            this.hideAllSeatPlaceholders()
        end
        for k, v in pairs(msg.standPlayerInfo or {}) do -- 回放快照可能无旁观席,容错
            table.insert(standPlayerInfos, v)
        end
        -- 先确定自己的座位并设 moveSeat,让"未开始(准备)"阶段自己就在下方中间;其余按 getNewSeat 重映射。
        for k, v in pairs(msg.playerInfo) do
            if v.userId == userData.ID then
                moveSeat = v.sitDownIndex
            end
        end
        for k, v in pairs(msg.playerInfo) do
            local ns = this.getNewSeat(v.sitDownIndex)
            if ns >= 10 then
                ns = ns - 10
            elseif ns < 0 then
                ns = ns + 10
            end
            v.sitDownIndex = ns
            table.insert(playerInfos, v)
            --初始化角色(已重映射到以自己为中心的座位)
            this.initPlayer(
                v.sitDownIndex + 1,
                v.userId,
                v.icon,
                v.nickName,
                v.score,
                v.status,
                v.cardSize,
                v.currRound
            )
        end
        clubId = msg.clubId
        -- 【需求·写死屏蔽】语音/聊天按钮一律隐藏,不受房间参数影响
        LuaHelper.SetActive(btn_chat, false)
        LuaHelper.SetActive(btn_voice, false)
    end
    this.Callback1721({currRound = msg.currRound, countdown = msg.countdown})
    log("加入房间 1706  完整~")
end
--其他玩家加入房间
function ShiSanShuiGamePanel.Callback1707(msg)
    local standPlayer = {
        userId = msg.userId,
        nickName = msg.nickName,
        icon = msg.icon,
        identity = 0,
        score = msg.score,
        status = msg.status,
        onlineStatus = msg.onlineStatus,
        sitDownIndex = msg.sitDownIndex
    }
    table.insert(standPlayerInfos, standPlayer)
end
--离开房间
function ShiSanShuiGamePanel.Callback1708(msg)
    if msg.code == 0 then
        print("1708退出")
        local globalData = require "Common.GlobalData"
        -- 优先返回"来源俱乐部"(合并俱乐部里 server 的 clubId 是牌桌副俱乐部,中途加入者可能非其成员→积分报错为空)
        local savedClubId = clubId
        if globalData.CurClubId and globalData.CurClubId ~= 0 then
            savedClubId = globalData.CurClubId
        end
        globalData.CurGameCode = 0 -- 重置,防止残留十三水类型导致下次进吓牌桌误开十三水面板
        if not IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = savedClubId})
        end
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
        -- 退出/解散后返回【俱乐部牌桌列表】(不是停在大厅,参考吓牌)
        if savedClubId ~= nil and savedClubId ~= 0 then
            Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
        end
    end
end
--其他玩家离开房间
function ShiSanShuiGamePanel.Callback1709(msg)
    for k, v in pairs(playerInfos) do
        if msg.userId == v.userId then
            --从位置上删除
            LuaHelper.SetActive(players[v.sitDownIndex + 1].tf, false)
            --从玩家信息列删除
            table.remove(playerInfos, k)
            return
        end
    end
    for k, v in pairs(standPlayerInfos) do
        if msg.userId == v.userId then
            --从旁观者信息列表删除
            table.remove(standPlayerInfos, k)
            return
        end
    end
end
--移除玩家
function ShiSanShuiGamePanel.Callback1710(msg)
    if msg.userId == userData.ID then
        print("1710退出")
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = clubId})
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
    else
        for k, v in pairs(playerInfos) do
            if v.userId == msg.userId then
                LuaHelper.SetActive(players[v.sitDownIndex + 1].tf, false)
                table.remove(playerInfos, k)
                return
            end
        end
        for k, v in pairs(standPlayerInfos) do
            if v.userId == msg.userId then
                table.remove(standPlayerInfos, k)
                return
            end
        end
    end
end
--刷新房间信息
function ShiSanShuiGamePanel.Callback1711(msg)
    info.thisBaNum = msg.currentBaNo
    local jokers = {[0] = "无王", [2] = "双王", [4] = "四王", [8] = "八王"}
    local jokerstr = ""
    if jokers[info.wangPai] then
        jokerstr = "  " .. jokers[info.wangPai]
    end
    this.updateTopText()
end
--手牌信息(摆牌)
function ShiSanShuiGamePanel.Callback1712(msg)
    pv_cardType = nil
    pv_defCardType = msg
    print("[SSS] Callback1712 手牌, handCardsInfo=" .. tostring(msg.RESULT and msg.RESULT.handCardsInfo))
    --牌的数字信息
    local pokers = string.split(msg.RESULT.handCardsInfo, ",")
    print("[SSS] split 后牌数=" .. tostring(#pokers) .. " pv_cardInfo 长度=" .. tostring(#pv_cardInfo))
    for k, v in pairs(pokers) do
        if pv_cardInfo[k] then
            pv_cardInfo[k].index = -1
            pv_cardInfo[k].num = tonumber(v)
            --摆牌的时候下面的一排牌
            uiutil.UpdateSprite(v, pv_cardInfo[k].image, uiutil.Tiles)
            LuaHelper.SetActive(
                LuaHelper.FindRectTransform(pv_cardInfo[k].image.transform, "Image"),
                horseCard == tonumber(v)
            )
        else
            print("[SSS] ! pv_cardInfo[" .. tostring(k) .. "] 不存在")
        end
    end
    --清理按键
    for i = 1, 10 do
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S" .. i .. "_Btn/Image"), true)
    end
    --显示按键
    pv_cardTypeCanClick = {}
    local bt11 = LuaHelper.FindComponent(transform, "Play_View/S11_Btn", "Image")
    showCardFun = function()
        -- === 暂时关闭特殊牌型 ===
        -- 摆牌界面不再显示特殊牌型选择按钮(S11)，即使服务端意外返回 speType 也不展示，
        -- 因此 pv_cardTypeCanClick 不会包含 10/11，特殊牌型提交路径(num>=10)也不可达。
        -- 恢复特殊牌型时还原下方被注释的原逻辑即可。
        LuaHelper.SetActive(bt11, false)
        -- if msg.RESULT.speType ~= 0 then
        --     speType = msg.RESULT.speType
        --     local image = fileImage.ts[msg.RESULT.speType]
        --     uiutil.UpdateSprite(image, bt11, "atlas/shisanshuigame")
        --     LuaHelper.SetActive(bt11, true)
        --     LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S10_Btn/Image"), false)
        --     pv_cardTypeCanClick = {10, 11}
        -- else
        --     LuaHelper.SetActive(bt11, false)
        -- end
        for k, v in pairs(msg.RESULT.commonType) do
            local index
            if v >= 2 and v <= 9 then
                index = v - 1
            elseif v == 12 then
                index = 9
            end
            table.insert(pv_cardTypeCanClick, index)
            if index then
                LuaHelper.SetActive(
                    LuaHelper.FindRectTransform(transform, "Play_View/S" .. index .. "_Btn/Image"),
                    false
                )
            end
        end
    end
    --清理摆牌
    local pv_pks = {}
    for k, v in pairs(pv_cardInfo) do
        table.insert(pv_pks, v.image.transform)
    end
    local leftx = -810
    for k, v in pairs(pv_pks) do
        v.localPosition = Vector2(leftx, pv_pokersy[1])
        v.sizeDelta = Vector2(168, 240)
        leftx = leftx + 135
    end
    log("手牌信息 1712 完整~")
end
--发牌
-- 清空所有头像上的子弹孔(打枪痕迹)+隐藏枪。每段独立 pcall,互不影响。
function ShiSanShuiGamePanel.clearBullets()
    pcall(function()
        if bullectList then
            for k, v in pairs(bullectList) do
                if v and v.gameObject then
                    GameObject.Destroy(v.gameObject)
                end
            end
        end
        bullectList = {}
    end)
    -- 兜底:直接销毁每个 Bullets 容器下的克隆(Item(Clone)),保留模板 Item
    pcall(function()
        if obj_bullets then
            for k, container in pairs(obj_bullets) do
                if container then
                    for ci = container.childCount - 1, 0, -1 do
                        local child = container:GetChild(ci)
                        if child and string.find(child.name, "Clone") then
                            GameObject.Destroy(child.gameObject)
                        end
                    end
                end
            end
        end
    end)
    pcall(function()
        if img_guns then
            for k, v in pairs(img_guns) do
                LuaHelper.SetActive(v, false)
            end
        end
    end)
end

function ShiSanShuiGamePanel.Callback1713(msg)
    -- 【重连等待遮罩】下一局发牌 = 重连者恢复正常游玩的时刻,关闭"请等待所有人比牌结束"遮罩。
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    -- 正常清除重连静默标志:本局结算已走完静默终态,下一局起恢复正常比牌动画。
    sssJustReconnected = false
    -- 【重连遮罩文案覆盖】新的一局开始:此后若断线，StartReconnect直接显示这句游戏内等待提示，
    -- 不显示通用的"网络重连中"，避免两种文案来回跳字。具体的waitCompare文案由Callback1726收到
    -- 重连快照后再校正(见下方)；Callback1724(isGameOver,本局大结算)/OnDisableView(离开面板)时清空。
    local globalData1713 = require "Common.GlobalData"
    globalData1713.ReconnectMaskContent = "请等待所有人比牌结束"
    this.clearBullets() -- 下一局发牌前:清空上一局头像上的子弹孔/打枪痕迹
    if msg.horseCard then
        horseCard = msg.horseCard
        for k, v in pairs(pv_cardInfo) do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(v.image.transform, "Image"), horseCard == v.num)
        end
    else
        horseCard = 0
    end
    local poker1ss = {}
    print("[SSS] Callback1713 发牌, cardInfo=" .. tostring(msg.cardInfo and #msg.cardInfo) .. " playerInfos=" .. tostring(#playerInfos))
    for k, v in pairs(playerInfos) do
        v.pokerNum = nil
        for k2, v2 in pairs(msg.cardInfo) do
            if v.userId == v2.userId then
                v.pokerNum = v2.handCardsNum
                print(string.format("[SSS]   匹配 userId=%s pokerNum=%s sit=%s",
                    tostring(v.userId), tostring(v.pokerNum), tostring(v.sitDownIndex)))
                local pk1 = LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Pokers1")
                LuaHelper.SetActive(pk1, true)
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Ready_Img"), false)
            end
        end
        if not v.pokerNum then
            print(string.format("[SSS]   ! userId=%s 没匹配到 cardInfo", tostring(v.userId)))
        end
    end
    --游戏开始动画
    this.gameStart()
    this.dealSlideAnim() -- 发牌:每个座位手牌从左侧滑入,营造从左到右发牌的推进感
end

-- 发牌推进动画:所有座位的 Pokers1 手牌【同时】从左侧滑入到原位(不按座位错开)
function ShiSanShuiGamePanel.dealSlideAnim()
    pcall(function()
        for _, pl in pairs(playerInfos) do
            local tf = players[pl.sitDownIndex + 1].tf
            local p1 = tf and LuaHelper.FindRectTransform(tf, "Pokers1")
            if p1 then
                local lp = p1.localPosition
                local ox = lp.x
                p1.localPosition = Vector3.New(ox - 280, lp.y, lp.z) -- 先移到左侧
                LuaHelper.DOLocalMoveX(p1, ox, 0.30)                  -- 立即同时滑回原位
            end
        end
    end)
end
--坐下
function ShiSanShuiGamePanel.Callback1714(msg)
    msg.userId = userData.ID
    if msg.code == 0 and ruleInfo.autoReady == 1 then
        cmds.cmd_1716.request()
    end
end
--其他玩家坐下
function ShiSanShuiGamePanel.Callback1715(msg)
    print(string.format("[SSS] Callback1715 入座 userId=%s sitDownIndex=%s moveSeat=%s standCnt=%s",
        tostring(msg.userId), tostring(msg.sitDownIndex), tostring(moveSeat), tostring(#standPlayerInfos)))
    local found = false
    for k, v in pairs(standPlayerInfos) do
        if v.userId == msg.userId then
            v.sitDownIndex = this.getNewSeat(msg.sitDownIndex)
            if v.sitDownIndex >= 10 then
                v.sitDownIndex = v.sitDownIndex - 10
            elseif v.sitDownIndex < 0 then
                v.sitDownIndex = v.sitDownIndex + 10
            end
            print(string.format("[SSS] 1715 在standList中找到 userId=%s newSeat=%s players[%d]",
                tostring(msg.userId), tostring(v.sitDownIndex), v.sitDownIndex + 1))
            this.initPlayer(v.sitDownIndex + 1, v.userId, v.icon, v.nickName, v.score, v.status)
            table.remove(standPlayerInfos, k)
            table.insert(playerInfos, v)
            found = true
            break
        end
    end
    -- 如果不在旁观列表中（如机器人直接加入），用消息数据直接创建
    if not found and msg.userId then
        local newSeat = this.getNewSeat(msg.sitDownIndex)
        if newSeat >= 10 then newSeat = newSeat - 10 end
        if newSeat < 0 then newSeat = newSeat + 10 end
        print(string.format("[SSS] 1715 fallback userId=%s newSeat=%s players[%d]",
            tostring(msg.userId), tostring(newSeat), newSeat + 1))
        local newPlayer = {
            userId = msg.userId,
            nickName = msg.nickName or "玩家",
            icon = msg.icon or "",
            score = msg.score or 0,
            status = msg.status or 0,
            sitDownIndex = newSeat
        }
        this.initPlayer(newSeat + 1, newPlayer.userId, newPlayer.icon, newPlayer.nickName, newPlayer.score, newPlayer.status)
        table.insert(playerInfos, newPlayer)
    end
    local jokers = {[0] = "无王", [2] = "双王", [4] = "四王", [8] = "八王"}
    local jokerstr = ""
    if jokers[info.wangPai] then
        jokerstr = "  " .. jokers[info.wangPai]
    end
    info.thisPlayerNum = #playerInfos
    this.updateTopText()
end
--准备
function ShiSanShuiGamePanel.Callback1716(msg)
    if msg.code == 0 or msg.code == 343 then
        for k, v in pairs(playerInfos) do
            if v.userId == userData.ID then
                v.status = 1
                local player = players[v.sitDownIndex + 1].tf
                local btn_ready = LuaHelper.FindComponent(player, "Ready_Btn", "Button")
                local img_ready = LuaHelper.FindComponent(player, "Ready_Img", "Image")
                LuaHelper.SetActive(btn_ready, false)
                LuaHelper.SetActive(img_ready, not pv_inSettle)
            end
        end
        print("准备 3716 完整~")
    end
end
--其他玩家准备
function ShiSanShuiGamePanel.Callback1717(msg)
    for k, v in pairs(playerInfos) do
        if v.userId == msg.userId then
            local player = players[v.sitDownIndex + 1].tf
            local img_ready = LuaHelper.FindComponent(player, "Ready_Img", "Image")
            LuaHelper.SetActive(img_ready, not pv_inSettle)
            v.status = 1
            if v.userId == userData.ID then
                local btn_ready = LuaHelper.FindComponent(player, "Ready_Btn", "Button")
                LuaHelper.SetActive(btn_ready, false)
            end
            return
        end
    end
end
--开牌信息
function ShiSanShuiGamePanel.Callback1718(msg)
    if sssReconnecting then
        print("[SSS] 重连快照重建中,丢弃开牌广播1718(以1726快照为准)")
        cmds.cmd_1900.request("SSS", string.format("Callback1718 重连期间到达,丢弃 uid=%s", tostring(userData.ID)))
        return
    end
    --清理牌桌
    print("[SSS] Callback1718 开牌信息, cardInfos=" .. tostring(msg.cardInfos and #msg.cardInfos))
    LuaHelper.SetActive(play_view, false)
    -- 【bug1修复】重连到比牌阶段:先统一清掉【所有座位】的摆牌态残留(理牌中提示 + Pokers1手牌堆),
    -- 再逐家渲染比牌牌面。否则掉线未重连/不在cardInfos里的玩家(如截图"尔东")会残留"理牌中"+
    -- 一列牌背手牌堆,不更新成比牌态。正常流程从摆牌动画过来无此问题,重连静态重建必须显式清。
    if sssJustReconnected then
        this.hideAllArrangeTips()
        for _, pl in pairs(playerInfos) do
            local ptf = players[pl.sitDownIndex + 1] and players[pl.sitDownIndex + 1].tf
            if ptf then
                LuaHelper.SetActive(LuaHelper.FindRectTransform(ptf, "Pokers1"), false)
                LuaHelper.SetActive(LuaHelper.FindRectTransform(ptf, "Ready_Img"), false)
            end
        end
    end
    for k, v in pairs(playerInfos) do
        for k2, v2 in pairs(msg.cardInfos) do
            if v.userId == v2.userId then
                -- 每家单独 pcall:某一家渲染异常不能中断整个循环,否则会出现"只显示一家牌"
                -- (观战者中途加入时观战2现象:Callback1718 只渲染了第一家就被异常打断)。
                local ok, err = pcall(function()
                    local seat = players[v.sitDownIndex + 1]
                    local player = seat and seat.tf
                    print(string.format("[SSS]   1718 userId=%s sit=%s player=%s",
                        tostring(v.userId), tostring(v.sitDownIndex), tostring(player)))
                    if not player then
                        print("[SSS]   !!! player 引用是 nil，无法填充牌面")
                        return
                    end
                    local ps = {
                        string.split(v2.cardIdStr1, ","),
                        string.split(v2.cardIdStr2, ","),
                        string.split(v2.cardIdStr3, ",")
                    }
                    for i = 1, 3 do
                        for j = 1, 5 do
                            local psi = LuaHelper.FindComponent(player, "Pokers3/Ps" .. i .. "/Image" .. j, "Image")
                            if psi == nil then
                                print(string.format("[SSS]   !!! 找不到 Pokers3/Ps%d/Image%d (sit=%s)", i, j, tostring(v.sitDownIndex)))
                            else
                                LuaHelper.SetActive(
                                    LuaHelper.FindRectTransform(psi.transform, "Image"),
                                    -- 必须是布尔:观战者中途加入时 horseCard 为 nil,
                                    -- 写成 "horseCard and ..." 会得到 nil,SetActive(rect,nil) 直接崩溃→整家牌都不显示
                                    horseCard ~= nil and tonumber(horseCard) == tonumber(ps[i][j])
                                )
                                uiutil.UpdateSprite(ps[i][j], psi, uiutil.Tiles)
                            end
                            if i == 1 and j == 3 then
                                break
                            end
                        end
                    end
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers1"), false)
                    if sssJustReconnected then
                        -- 【bugB修复】重连到比牌/结算阶段:牌面已填进 Pokers3,直接显示 Pokers3(全亮三墩终态),
                        -- 隐藏空的 Pokers2。原代码显示Pokers2隐藏Pokers3→Pokers2是空的→"只显示输赢不显示牌"。
                        -- (正常流程 Pokers3 由 Callback1722 的 showCards 动画显示,但重连走静默模式跳过了动画,
                        --  所以必须在这里直接显示 Pokers3。)
                        LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers2"), false)
                        for _dao = 1, 3 do
                            LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers3/Ps" .. _dao), true)
                        end
                        LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers3"), true)
                    else
                        --子弹孔:正常流程,Pokers3留给后续比牌动画显示
                        LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers2"), true)
                        LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers3"), false)
                    end
                end)
                if not ok then
                    print(string.format("[SSS] !!! 1718 渲染异常 userId=%s err=%s", tostring(v.userId), tostring(err)))
                end
            end
        end
    end
    log("开牌信息 1718 完整~")
end
--提交比牌
function ShiSanShuiGamePanel.Callback1719(msg)
    if msg.code == 0 then
        ActionId.Clear(sssPendingActions, "submit")
        LuaHelper.SetActive(play_view, false)
    end
    log("提交比牌 1719 完整~")
end
--某玩家已提交比牌
function ShiSanShuiGamePanel.Callback1720(msg)
    if sssReconnecting then
        print("[SSS] 重连快照重建中,丢弃提交比牌广播1720(以1726快照为准)")
        cmds.cmd_1900.request("SSS", string.format("Callback1720 重连期间到达,丢弃 uid=%s otherUserId=%s", tostring(userData.ID), tostring(msg.userId)))
        return
    end
    for k, v in pairs(playerInfos) do
        if v.userId == msg.userId then
            this.showArrangeTip(v.sitDownIndex + 1, false) -- 该玩家已摆好,隐藏其"理牌中"
            -- 该玩家已理好牌:显示 OK 手势标志(复用"准备"的 Ready_Img),表示"我摆好了,在等其他人"。比牌/结算阶段禁止。
            LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Ready_Img"), not pv_inSettle)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Pokers1"), false)
            local poker2tf = LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Pokers2")
            for i = 1, 3 do
                LuaHelper.SetActive(LuaHelper.FindRectTransform(poker2tf, "Ps" .. i), true)
            end
            LuaHelper.SetActive(poker2tf, true)
            LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Pokers3"), false)
            -- 自己提交后:支持等待期间点击自己的牌切换明牌/盖牌
            if v.userId == userData.ID then
                ActionId.Clear(sssPendingActions, "submit")
                this.setupSelfPeek(players[v.sitDownIndex + 1].tf)
            end
            break
        end
    end
    log("某玩家已提交比牌 1720 完整~")
end

-- 自己摆好后:缓存摆法 + 给每张牌挂点击(等待期间切换明牌/盖牌)
function ShiSanShuiGamePanel.setupSelfPeek(selfTf)
    pv_selfTf = selfTf
    pv_peek = false
    local head, mid, tail = {}, {}, {}
    for _, c in pairs(pv_cardInfo) do
        if c.index >= 1 and c.index <= 3 then
            head[c.index] = c.num
        elseif c.index >= 4 and c.index <= 8 then
            mid[c.index - 3] = c.num
        elseif c.index >= 9 and c.index <= 13 then
            tail[c.index - 8] = c.num
        end
    end
    pv_myArrange = { head, mid, tail }
    for i = 1, 3 do
        local cnt = (i == 1) and 3 or 5
        for j = 1, cnt do
            local img = LuaHelper.FindComponent(selfTf, "Pokers2/Ps" .. i .. "/Image" .. j, "Image")
            if img then
                UIEventListener.Get(img.gameObject).onClick = this.onClickSelfPeek
            end
        end
    end
end

-- 点击自己的牌:等待期间切换明/盖;比牌/结算期间无反应
function ShiSanShuiGamePanel.onClickSelfPeek(go)
    if pv_inSettle then return end
    this.setSelfPeek(not pv_peek)
end

-- on=true 显示明牌,false 盖回(521=牌背)
function ShiSanShuiGamePanel.setSelfPeek(on)
    if not (pv_selfTf and pv_myArrange) then return end
    pv_peek = on
    for i = 1, 3 do
        local cnt = (i == 1) and 3 or 5
        for j = 1, cnt do
            local img = LuaHelper.FindComponent(pv_selfTf, "Pokers2/Ps" .. i .. "/Image" .. j, "Image")
            if img then
                local id = on and tostring(pv_myArrange[i][j] or 521) or "521"
                uiutil.UpdateSprite(id, img, uiutil.Tiles)
            end
        end
    end
end
-- 自己本局是否观战:中途加入进了旁观席,本局没发到牌,下一局才正式入座参与。
-- 观战时不能弹摆牌界面/不请求推荐(没牌→未知错误),只静静看别人摆牌+比牌。
function ShiSanShuiGamePanel.isSelfSpectating()
    -- 发牌限制:本局分数不足→没发牌,等同观战(不弹摆牌界面/不请求推荐/不自动比牌)
    if lowScoreSet and lowScoreSet[userData.ID] then
        return true
    end
    for _, v in pairs(playerInfos) do
        if v.userId == userData.ID then
            return false -- 在座位列表里=本局参与者
        end
    end
    return true -- 只在旁观席=本局观战
end
--阶段信息
function ShiSanShuiGamePanel.Callback1721(msg)
    --msg.currRound:0-未开始游戏,1-准备阶段,2-发牌阶段,3-摆拍阶段,4-开牌阶段,5-结算
    pv_currRound = msg.currRound or 0 -- 记录当前阶段:退出/解散按钮据此判断"是否已发牌"(>=2即已发牌,不许退)
    -- 开牌/结算阶段(比牌+打枪+全垒打期间)禁止显示OK手势(Ready_Img),防止动画时误亮
    pv_inSettle = (msg.currRound == 4 or msg.currRound == 5)
    if msg.currRound == 0 or msg.currRound == 1 or msg.currRound == 2 then
        pv_reconnectSelfSubmitted = false
        pv_commitUsers = {}
        pv_submitted = false
    end
    local selfSubmitted = pv_submitted == true or pv_reconnectSelfSubmitted == true or (pv_commitUsers and pv_commitUsers[userData.ID] == true)
    if msg.countdown > 0 and msg.currRound ~= 2 then
        if msg.currRound == 3 and not this.isSelfSpectating() and not selfSubmitted then
            -- 摆牌倒计时结束:用默认第一推荐自动比牌 + 关掉摆牌界面(防卡住)。观战者不自动摆牌
            this.countdown(msg.countdown, this.onArrangeTimeout)
        else
            this.countdown(msg.countdown)
        end
    end
    local content = ""
    if msg.currRound == 0 then
        --未开始游戏,清理牌局
        --清理分数
        if waitToDestroyScore then
            for k, v in pairs(waitToDestroyScore) do
                GameObject.Destroy(v.gameObject)
            end
        end
        waitToDestroyScore = nil
        local pokerImages = {}
        for k, v in pairs(players) do
            for i = 1, 3 do
                --清理右边点数
                LuaHelper.SetActive(LuaHelper.FindRectTransform(v.tf, "T" .. i), false)
                --清理牌
                LuaHelper.SetActive(LuaHelper.FindRectTransform(v.tf, "Pokers" .. i), false)
            end
            for i = 1, 13 do
                table.insert(pokerImages, LuaHelper.FindComponent(v.tf, "Pokers1/Image" .. i, "Image"))
            end
            for i = 1, 3 do
                for j = 1, 5 do
                    table.insert(
                        pokerImages,
                        LuaHelper.FindComponent(v.tf, "Pokers2/Ps" .. i .. "/Image" .. j, "Image")
                    )
                    table.insert(
                        pokerImages,
                        LuaHelper.FindComponent(v.tf, "Pokers3/Ps" .. i .. "/Image" .. j, "Image")
                    )
                    if i == 1 and j == 3 then
                        break
                    end
                end
            end
        end
        local script521 = {}
        for i = 1, #pokerImages do
            table.insert(script521, "521")
        end
        uiutil.UpdateSprites(script521, pokerImages, uiutil.Tiles) -- 修复:应传名字数组(之前误传字符串"521"导致ipairs报错)
        local daoimgfinle = "sssyouxpzgna-"
        for i = 1, 3 do
            local daoImg = LuaHelper.FindComponent(transform, "Play_View/Dao" .. i .. "_Img", "Image")
            uiutil.UpdateSprite(daoimgfinle .. (28 + i), daoImg, "atlas/shisanshuigame")
        end
        if bullectList then
            for k, v in pairs(bullectList) do
                GameObject.Destroy(v.gameObject)
            end
        end
        bullectList = {}
        -- 清理打枪痕迹:停掉残留动画计时器、隐藏所有枪、清空头像上的子弹孔
        if timers then
            for k, v in pairs(timers) do
                if v then pcall(function() v:Stop() end) end
            end
            timers = {}
        end
        if img_guns then
            for k, v in pairs(img_guns) do
                LuaHelper.SetActive(v, false)
            end
        end
        this.hideAllArrangeTips()
        content = "未开始游戏->清理牌局"
    elseif msg.currRound == 1 then
        LuaHelper.SetActive(this.btnInvite, false)
        --准备阶段
        content = "准备阶段"
        horseCard = 0
        if IsPanelActive("ShiSanShuiSmallCalculatePanel") then
            Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel")
        end
    elseif msg.currRound == 2 then
        --发牌阶段
        content = "发牌阶段"
        if moveSeat == -1 then
            print(string.format("[SSS] 1721 currRound=2 开始座位重映射，playerInfos=%d", #playerInfos))
            for k2, v2 in pairs(playerInfos) do
                print(string.format("[SSS]   隐藏 userId=%s 原sit=%s → players[%d]",
                    tostring(v2.userId), tostring(v2.sitDownIndex), v2.sitDownIndex + 1))
                LuaHelper.SetActive(players[v2.sitDownIndex + 1].tf, false)
                if v2.userId == userData.ID then
                    moveSeat = v2.sitDownIndex
                end
            end
            print("[SSS] 1721 moveSeat=" .. tostring(moveSeat))
            for k2, v2 in pairs(playerInfos) do
                local oldSeat = v2.sitDownIndex
                v2.sitDownIndex = this.getNewSeat(v2.sitDownIndex)
                print(string.format("[SSS]   重映射 userId=%s %s→%s → players[%d]",
                    tostring(v2.userId), tostring(oldSeat), tostring(v2.sitDownIndex), v2.sitDownIndex + 1))
                this.initPlayer(v2.sitDownIndex + 1, v2.userId, v2.icon, v2.nickName, v2.score, v2.status)
            end
        end
    elseif msg.currRound == 3 then
        --摆牌阶段（Go服务端对应 PhaseArrange=3）
        print("[SSS] Callback1721 currRound=3 摆牌阶段, playerInfos=" .. #playerInfos)
        for k, v in pairs(playerInfos) do
            print(string.format("[SSS]   idx=%s userId=%s myId=%s pokerNum=%s sit=%s",
                tostring(k), tostring(v.userId), tostring(userData.ID),
                tostring(v.pokerNum), tostring(v.sitDownIndex)))
            if v.userId == userData.ID and (not v.pokerNum or v.pokerNum <= 0) then
                print("[SSS]   ! pokerNum 异常，强制设为 13")
                v.pokerNum = 13
            end
        end
        -- 观战者(中途加入本局无牌)不弹摆牌界面、不请求推荐(否则没牌→未知错误),只看别人摆牌
        local spectating = this.isSelfSpectating()
        -- 已提交/掉线托管提交的玩家重连回来不能重开摆牌界面,否则客户端会以为未提交、服务端又拒绝"已提交"。
        print("[SSS] 准备激活 play_view, play_view=" .. tostring(play_view) .. " spectating=" .. tostring(spectating) .. " submitted=" .. tostring(selfSubmitted))
        if play_view and not spectating and not selfSubmitted then
            local okActivate, errActivate = pcall(function()
                LuaHelper.SetActive(play_view, true)
                play_view:SetAsLastSibling()
                this.setAutoMode(true) -- 每局摆牌默认进【智能(自动)摆牌】界面(内部会请求推荐+默认应用并选中第一方案)
            end)
            pv_submitted = false -- 本局未提交
            -- 注:推荐请求已由 setAutoMode(true) 内部发出(并作为超时自动比牌的兜底),此处不再重复请求
            if not okActivate then
                print("[SSS] !!! play_view 激活异常: " .. tostring(errActivate))
            else
                print(string.format("[SSS] play_view active=%s localPos=%s",
                    tostring(play_view.gameObject.activeSelf),
                    tostring(play_view.localPosition)))
            end
        elseif play_view then
            -- 观战/分数不足/已提交:绝不弹摆牌界面(否则点确定/请求推荐→未知错误或"已提交")
            LuaHelper.SetActive(play_view, false)
            if selfSubmitted then
                pv_submitted = true
            end
        end
        -- 用 pcall 保护 Dao 分割线贴图，失败也不影响摆牌
        pcall(function()
            local daoImgs = {}
            for i = 1, 3 do
                local img = LuaHelper.FindComponent(transform, "Play_View/Dao" .. i .. "_Img", "Image")
                if img then
                    img.transform.sizeDelta = {x = 150, y = 74}
                    daoImgs[i] = img
                else
                    print("[SSS] !!! 找不到 Play_View/Dao" .. i .. "_Img")
                end
            end
            if #daoImgs == 3 then
                local scripts = {"sssyouxpzgna-29", "sssyouxpzgna-30", "sssyouxpzgna-31"}
                uiutil.UpdateSprites(scripts, daoImgs, "atlas/shisanshuigame")
            end
        end)
        -- 显示 13 张可摆动的正面牌
        pcall(function()
            for k2, v2 in pairs(pv_cardInfo) do
                if v2.image then
                    LuaHelper.SetActive(v2.image, true)
                end
            end
        end)
        if showCardFun then
            pcall(showCardFun)
        end
        -- 摆牌阶段:每家显示盖牌(Pokers1)+ 上方"理牌中..."。
        -- 观战者中途加入没收到发牌(3713),这里补激活别人的盖牌,否则只有"理牌中"没有牌(观战1 现象)。
        for k, v in pairs(playerInfos) do
            local idx = v.sitDownIndex + 1
            local low = lowScoreSet and lowScoreSet[v.userId] == true
            local seatTf = players[idx] and players[idx].tf
            if seatTf then
                local pk1 = LuaHelper.FindRectTransform(seatTf, "Pokers1")
                -- 分数不足者本局没发牌:不显示牌堆(Pokers1),其它人视角也不显示
                if pk1 then LuaHelper.SetActive(pk1, not low) end
            end
            -- 分数不足/已提交者不显示"理牌中"
            this.showArrangeTip(idx, (not low) and not (pv_commitUsers and pv_commitUsers[v.userId] == true))
        end
        content = "摆牌阶段"
    elseif msg.currRound == 4 then
        --开牌阶段(比牌开始):清掉摆牌倒计时 + 清掉所有"理牌中"提示
        LuaHelper.SetActive(play_view, false)
        if centertimer then
            centertimer:Stop()
            centertimer = nil
        end
        LuaHelper.SetActive(img_timer, false)
        this.hideAllArrangeTips()
        -- 比牌开始:清掉所有"已理好牌"的 OK 手势
        for k, v in pairs(players) do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(v.tf, "Ready_Img"), false)
        end
        content = "开牌阶段"
    elseif msg.currRound == 5 then
        --结算阶段
        LuaHelper.SetActive(play_view, false)
        content = "结算阶段"
    end
    log("阶段：" .. content .. " 1721 完整~")
end
--小结算
function ShiSanShuiGamePanel.Callback1722(msg)
    if sssReconnecting then
        print("[SSS] 重连快照重建中,丢弃小结算广播1722(以1726快照为准)")
        cmds.cmd_1900.request("SSS", string.format("Callback1722 重连期间到达,丢弃 uid=%s", tostring(userData.ID)))
        return
    end
    if msg.hoserCard then
        horseCard = msg.hoserCard
    end

    LuaHelper.SetActive(play_view, false)
    if pv_peek then this.setSelfPeek(false) end -- 比牌开始:把偷看的明牌重置回盖牌状态
    pv_inSettle = true -- 进入比牌/打枪阶段,期间禁止显示OK手势/禁止点击翻牌
    -- 比牌/打枪开始前:清掉所有"已理好牌"的 OK 手势(否则打枪时还残留)
    for k, v in pairs(players) do
        LuaHelper.SetActive(LuaHelper.FindRectTransform(v.tf, "Ready_Img"), false)
    end
    if waitToDestroyScore then
        for k, v in pairs(waitToDestroyScore) do
            GameObject.Destroy(v.gameObject)
        end
    end
    local numSize = {add = {x = 30, y = 32}, sub = {x = 30, y = 8}, def = {x = 24, y = 36}}
    waitToDestroyScore = {}
    local scripts = {}
    local images = {}
    local pokerimages = {}
    local pokerscripts = {}
    local guns = {}
    local allGunIndex
    local showCardData = {}
    local showSamllCalculateData = {}
    for k, v in pairs(msg.RESULT) do
        for k2, v2 in pairs(playerInfos) do
            if v.userId == v2.userId then
                local player = players[v2.sitDownIndex + 1].tf
                local ps = {
                    string.split(v.cardInfo1, ","),
                    string.split(v.cardInfo2, ","),
                    string.split(v.cardInfo3, ",")
                }
                table.insert(
                    showSamllCalculateData,
                    {
                        userId = v.userId,
                        totalScore = v.totalScore,
                        icon = v.icon,
                        nickName = v.nickName,
                        cardInfo1 = v.cardInfo1,
                        cardInfo2 = v.cardInfo2,
                        cardInfo3 = v.cardInfo3,
                        speType = v.speType,
                        heShui = v.heShui
                    }
                )
                --所有玩家出的牌
                for i = 1, 3 do
                    for j = 1, 5 do
                        local psi = LuaHelper.FindComponent(player, "Pokers3/Ps" .. i .. "/Image" .. j, "Image")
                        if psi ~= nil then -- 防 psi 为空时 psi.transform 崩溃→比牌动画只渲染一家就中断(观战2)
                            --马牌(必须是布尔:观战者中途加入 horseCard 为 nil,否则 SetActive(rect,nil) 崩溃→比牌动画不播放)
                            LuaHelper.SetActive(
                                LuaHelper.FindRectTransform(psi.transform, "Image"),
                                horseCard ~= nil and horseCard == tonumber(ps[i][j])
                            )
                            table.insert(pokerimages, psi)
                            table.insert(pokerscripts, ps[i][j])
                        end
                        if i == 1 and j == 3 then
                            break
                        end
                    end
                end
                --子弹孔
                if not sssJustReconnected then
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers1"), false)
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers2"), true)
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(player, "Pokers3"), false)
                end
                if v.homeRun then
                    allGunIndex = v2.sitDownIndex + 1
                elseif v.gunIdList and #v.gunIdList >= 1 then
                    table.insert(guns, {userId = v.userId, gunIdList = v.gunIdList})
                end
                local scores = {v.score1, v.score2, v.score3}
                table.insert(
                    showCardData,
                    {
                        index = v2.sitDownIndex + 1,
                        scores = {v.score1, v.score2, v.score3},
                        type = v.speType,
                        cardType = {v.cardType1, v.cardType2, v.cardType3},
                        totalScore = v.totalScore
                    }
                )
                local goscores = {
                    LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "T1/Score"),
                    LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "T2/Score"),
                    LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "T3/Score")
                }
                local items = {
                    LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "T1/Score/Item"),
                    LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "T2/Score/Item"),
                    LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "T3/Score/Item")
                }
                if v.speType == 0 then
                    --普通牌型
                    table.insert(scripts, fileImage.pt[v.cardType1])
                    table.insert(scripts, fileImage.pt[v.cardType2])
                    table.insert(scripts, fileImage.pt[v.cardType3])
                    table.insert(images, LuaHelper.FindComponent(players[v2.sitDownIndex + 1].tf, "T1/T1_Img", "Image"))
                    table.insert(images, LuaHelper.FindComponent(players[v2.sitDownIndex + 1].tf, "T2/T1_Img", "Image"))
                    table.insert(images, LuaHelper.FindComponent(players[v2.sitDownIndex + 1].tf, "T3/T1_Img", "Image"))
                    for i = 1, 3 do
                        if scores[i] > 0 then
                            local obj = LuaHelper.CloneRectTransform(items[i], goscores[i])
                            obj.sizeDelta = Vector2(numSize.add.x, numSize.add.y)
                            table.insert(scripts, "paiztxsz-+")
                            table.insert(images, LuaHelper.FindComponent(obj, "", "Image"))
                            table.insert(waitToDestroyScore, obj)
                        elseif scores[i] < 0 then
                            local obj = LuaHelper.CloneRectTransform(items[i], goscores[i])
                            obj.sizeDelta = Vector2(numSize.sub.x, numSize.sub.y)
                            table.insert(scripts, "paiztxsz--")
                            table.insert(images, LuaHelper.FindComponent(obj, "", "Image"))
                            table.insert(waitToDestroyScore, obj)
                            scores[i] = -scores[i]
                        end
                        local scorestr = tostring(scores[i])
                        for j = 1, string.len(scorestr) do
                            local obj = LuaHelper.CloneRectTransform(items[i], goscores[i])
                            obj.sizeDelta = Vector2(numSize.def.x, numSize.def.y)
                            table.insert(scripts, "paiztxsz-" .. string.sub(scorestr, j, j))
                            table.insert(images, LuaHelper.FindComponent(obj, "", "Image"))
                            table.insert(waitToDestroyScore, obj)
                        end
                    end
                else
                    table.insert(scripts, fileImage.ts[v.speType])
                    table.insert(images, LuaHelper.FindComponent(players[v2.sitDownIndex + 1].tf, "T2/T1_Img", "Image"))
                end
                break
            end
        end
    end
    for k, v in pairs(waitToDestroyScore) do
        LuaHelper.SetActive(v, true)
    end
    uiutil.UpdateSprites(pokerscripts, pokerimages, uiutil.Tiles)
    uiutil.UpdateSprites(scripts, images, "atlas/shisanshuigame")
    -- 缺陷A修复:重连后补发的 3722 走【静默终态】,不重播17秒比牌+打枪动画。
    -- 直接把牌桌摆成"已比完牌"的终态(每家亮出三墩Pokers3、显示分数T1/T2/T3),
    -- 再进入5秒结算倒计时(通往3716准备→下一局的唯一通道),避免整桌卡死。
    if sssJustReconnected then
        sssJustReconnected = false
        print("[SSS] 重连补发3722:静默摆终态,跳过比牌/打枪动画")
        -- 【bug1顽疾根治】牌面已由 Callback1718 填进并显示 Pokers3(比牌全亮态)。
        -- 此处【绝不再动 Pokers1/2/3 显隐】——原代码 for i=2,3 把 Pokers2/Ps 也激活了,
        -- 和 Callback1718 的 Pokers3 叠加 → "牌背(Pokers2残留)+明牌(Pokers3)叠加"顽疾根源。
        -- 静默分支只负责:显示各家比分 T1/2/3 + 触发开下一局倒计时。牌面唯一交给 Callback1718。
        for k, v in pairs(showCardData) do
            local ptf = players[v.index] and players[v.index].tf
            if ptf then
                for i = 1, 3 do
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(ptf, "T" .. i), true)
                end
            end
        end
        this.startSettleCountdown() -- 5秒后自动发3716开下一局(与正常动画链末端一致)
        log("小结算 1722 静默重建完整~")
        return
    end
    -- 先播"开始比牌"倒计时(开始→3→2→1),播完再翻牌比牌
    this.playCompareCountdown(function()
        this.showCards(
            showCardData,
            function()
                this.shoot(guns, showSamllCalculateData, allGunIndex, showCardData)
            end
        )
    end)
    log("小结算 1722 完整~")
end
--总结算
function ShiSanShuiGamePanel.Callback1724(msg)
    isGameOver = true
    -- 本局彻底结束(走大结算),之后"请等待所有人比牌结束"这套遮罩文案不再适用，
    -- 清空覆盖,若这之后断线就回退显示通用的"网络重连中"。
    local globalData1724 = require "Common.GlobalData"
    globalData1724.ReconnectMaskContent = nil
    if msg.isDisband == 1 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "分数不足解散房间", time = 2})
    end
    -- 最后一局的大结算不立即弹:服务端在3722后紧接着发3724,此时客户端还在播比牌/打枪/全垒打动画。
    -- 改为存起来,等本局动画+小结算+5秒倒计时结束(startSettleCountdown 的结束回调)再弹。
    pv_gameOverMsg = msg
    -- 兜底:正常应由"比牌+打枪/全垒打+小结算+5秒倒计时结束"触发大结算(startSettleCountdown)。
    -- 这里只作异常兜底,延时放到 45 秒——必须远大于多人(8-10人)整段比牌动画(showCards逐张约0.7s,
    -- 8人三道≈17秒 + 打枪/全垒打 + 小结算 + 5秒),否则会在比牌途中提前弹出各家输赢。
    local t
    t = Timer.New(function()
        if t then t:Stop() end
        this.showFinalResult()
    end, 45, 1, false)
    table.insert(timers, t)
    t:Start()
end

-- 弹出大结算(总结算)。只在比牌+小结算+倒计时全部结束后调用,避免盖住比牌动画。
function ShiSanShuiGamePanel.showFinalResult()
    if not pv_gameOverMsg then return end
    local m = pv_gameOverMsg
    pv_gameOverMsg = nil
    -- 大结算弹出:关掉重连等待遮罩(本局到此彻底结束)
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    if IsPanelActive("ShiSanShuiSmallCalculatePanel") then
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel")
    end
    LuaHelper.SetActive(play_view, false)
    Event.Brocast(GameEvent.ShowUI, "ShiSanShuiResultPanel", {msg = m, playerInfos = playerInfos, clubId = clubId})
    -- 移除重连自动关闭大结算的逻辑，解决UI来回闪动的问题
    -- 现场玩家和重连玩家都自行手动关闭大结算面板
end
--自动销毁房间
function ShiSanShuiGamePanel.Callback1725(msg)
    print("1725退出")
    -- 最后一局:若大结算还没弹(还在比牌/打枪/小结算)或正在看大结算,不强制退出,
    -- 让比牌动画+大结算正常走完,玩家自己从大结算面板返回(房间服务端已销毁不影响本地展示)
    if pv_gameOverMsg or IsPanelActive("ShiSanShuiResultPanel") then
        return
    end
    if IsPanelActive("ShiSanShuiSmallCalculatePanel") then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui"})
    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = clubId})
    end
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
end
--重新连接
function ShiSanShuiGamePanel.Callback1726(msg)
    cmds.cmd_1900.request("SSS", string.format("Callback1726 收到响应 uid=%s code=%s", tostring(userData.ID), tostring(msg.code)))
    -- 快照到达(不论成功/失败):重连窗口结束,恢复正常处理增量广播。必须放在最前面——
    -- 下面用快照数据调用 Callback1718/1722 做重建时,不能被自己设的拦截标志短路掉。
    sssEndReconnect()
    -- 同时放开去重锁
    this._sszReconnectRequested = false
    if msg.code == 0 then
        -- === 快照重连:深度清理(不论断线前处于哪个阶段,一律先清空旧计时器/动画残留再重建) ===
        -- 【bug1修复·世界末日级清理】先无条件复位所有本地状态标志,再重建。
        -- 否则 initPlayer(下方按 status==1 and not pv_inSettle 画准备图)会用到【上一局残留的
        -- pv_inSettle 等标志】,导致重连后残留"开始比牌"标记 / 准备按钮错乱。必须在任何重建前清零。
        pv_inSettle = false
        pv_submitted = false
        pv_reconnectSelfSubmitted = false
        pv_peek = false
        pv_isReconnectedGame = false
        pv_commitUsers = {}
        pv_gameOverMsg = nil
        settleSent = false
        if IsPanelActive("ShiSanShuiSmallCalculatePanel") then Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel") end
        if play_view then LuaHelper.SetActive(play_view, false) end -- 关摆牌/比牌交互界面
        pv_replayCo = nil
        if pv_replayCtrlOpened then
            if IsPanelActive("XiaPaiReplayPanel") then Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel") end
            pv_replayCtrlOpened = nil
        end
        if players then for i = 1, #players do LuaHelper.SetActive(players[i].tf, false) end end
        if timers then
            for k, v in pairs(timers) do
                if v then pcall(function() v:Stop() end) end
            end
        end
        timers = {}
        if centertimer then
            centertimer:Stop()
            centertimer = nil
        end
        if settleTimer then
            settleTimer:Stop()
            settleTimer = nil
        end
        if bullectList then
            for k, v in pairs(bullectList) do
                if v and v.gameObject then GameObject.Destroy(v.gameObject) end
            end
        end
        bullectList = {}
        if img_guns then
            for k, v in pairs(img_guns) do
                LuaHelper.SetActive(v, false)
            end
        end
        this.hideAllArrangeTips()
        -- === 快照重建 ===
        if not msg.info_room or not msg.info_room.ruleInfo or not msg.info_room.playerInfo then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "重连数据异常，请重新进入房间"})
            this.BackToHallAfterReconnectFail()
            return
        end
        logintoconnect = true
        this.startClock(msg.serverTime) -- 重连后也显示服务器时间时钟
        info.roomId = msg.roomId
        info.thisBaNum = msg.currentBaNo
        info.baNum = msg.info_room.ruleInfo.baNum
        info.playerNum = msg.info_room.ruleInfo.gameUserNum
        info.thisPlayerNum = #msg.info_room.playerInfo
        info.baseScore = msg.info_room.ruleInfo.baseScore
        info.wangPai = msg.info_room.ruleInfo.jokerNum
        info.sitDownScore = msg.info_room.ruleInfo.sitDownScore
        info.faPaiScore = msg.info_room.ruleInfo.faPaiScore
        local jokers = {[0] = "无王", [2] = "双王", [4] = "四王", [8] = "八王"}
        local jokerstr = ""
        if jokers[info.wangPai] then
            jokerstr = "  " .. jokers[info.wangPai]
        end
        this.updateTopText()
        ruleInfo = msg.info_room.ruleInfo
        standPlayerInfos = {}
        playerInfos = {}
        pv_reconnectSelfSubmitted = msg.submitted == 1
        pv_commitUsers = {}
        if msg.info_room.standPlayerInfo then
            for k, v in pairs(msg.info_room.standPlayerInfo) do
                table.insert(standPlayerInfos, v)
            end
        end
        for k, v in pairs(players) do
            LuaHelper.SetActive(v.tf, false)
        end
        local my
        for k, v in pairs(msg.info_room.playerInfo) do
            if v.userId == userData.ID then
                moveSeat = v.sitDownIndex
                my = players[3].tf
            end
        end
        for k, v in pairs(msg.info_room.playerInfo) do
            v.sitDownIndex = this.getNewSeat(v.sitDownIndex)
            table.insert(playerInfos, v)
            if v.userId == userData.ID then
                my = players[v.sitDownIndex + 1].tf
            end
            --初始化角色
            this.initPlayer(
                v.sitDownIndex + 1,
                v.userId,
                v.icon,
                v.nickName,
                v.score,
                v.status,
                v.cardSize,
                v.currRound
            )
            if v.cardSize and (msg.info_room.roundStage == 2 or msg.info_room.roundStage == 3) then
                LuaHelper.SetActive(LuaHelper.FindRectTransform(players[v.sitDownIndex + 1].tf, "Pokers1"), true)
            end
        end
        -- 【统一重连表现】waitCompare=本局尚未结算(发牌/摆牌阶段)重连:一律进比牌界面等待,
        -- 不显示摆牌UI(不恢复自己手牌到 play_view),各家显示暗牌(背面),等本局结算3722到达再翻明牌。
        -- 【bug2·明牌保持】只要本局已有全场明牌(msg.cardInfos)就【不】走暗牌,直接走下方明牌重建分支,
        -- 避免"明牌闪一下又变暗牌"(多次重连/状态竞争时暗牌覆盖明牌)。
        local waitCompare = (tonumber(msg.reconnectCompareWait) == 1) and not msg.cardInfos
        if waitCompare then
            -- 不恢复摆牌界面:自己各墩用背面(Pokers2手牌堆)占位,等待结算翻牌。
            -- 全场暗牌 = 各座位显示 Pokers1/Pokers2 背面,不进 play_view 摆牌交互。
            for _, pl in pairs(playerInfos) do
                local ptf = players[pl.sitDownIndex + 1] and players[pl.sitDownIndex + 1].tf
                if ptf then
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(ptf, "Pokers1"), true)  -- 背面手牌堆
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(ptf, "Ready_Img"), false)
                end
            end
            if play_view then LuaHelper.SetActive(play_view, false) end
        elseif msg.handCardsInfo then
            for k, v in pairs(playerInfos) do
                if v.userId == userData.ID then
                    v.pokerNum = this.cardCount(msg.handCardsInfo)
                    break
                end
            end
            this.Callback1712(
                {RESULT = {handCardsInfo = msg.handCardsInfo, commonType = msg.commonType, speType = msg.speType}}
            )
        elseif msg.cardIdStr1 then
            this.renderSubmittedCards(userData.ID, msg.cardIdStr1, msg.cardIdStr2, msg.cardIdStr3)
        end
        if msg.commitCardUsers then
            for k, v in pairs(msg.commitCardUsers) do
                pv_commitUsers[v] = true
                if v == userData.ID then
                    pv_reconnectSelfSubmitted = true
                    pv_submitted = true
                end
                for k2, v2 in pairs(playerInfos) do
                    if v == v2.userId then
                        LuaHelper.SetActive(
                            LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "Pokers1"),
                            false
                        )
                        LuaHelper.SetActive(
                            LuaHelper.FindRectTransform(players[v2.sitDownIndex + 1].tf, "Pokers2"),
                            true
                        )
                        this.showArrangeTip(v2.sitDownIndex + 1, false)
                    end
                end
            end
        end
        -- 【必须在 Callback1718/1722 之前置位】标记"重连静态重建中":
        -- ① 让 Callback1718 走静态分支直接显示 Pokers3 全亮牌面(bugB修复);
        -- ② 让紧随的补发 3722 走静默,不重播17秒比牌/打枪动画。
        sssJustReconnected = true
        pv_isReconnectedGame = true
        if msg.cardInfos then
            msg.cardInfos = json.decode(msg.cardInfos)
            this.Callback1718({cardInfos = msg.cardInfos})
        end
        if msg.calInfo then
            msg.calInfo.RESULT = json.decode(msg.calInfo.RESULT)
            this.Callback1722(msg.calInfo)
        end
        -- 【bug1修复】inSettleDisplay 时服务端 currRound=1(准备),但实际是比牌结算展示态。
        -- 若按 currRound=1 走 Callback1721 会当准备阶段(清牌/pv_inSettle=false),破坏刚重建的比牌牌面→叠加错乱。
        -- 传 currRound=5(结算态):pv_inSettle=true、不清牌,保住比牌牌面。
        -- waitCompare(未结算重连):不走摆牌阶段(3,会开 play_view 摆牌UI),按开牌态(4)处理→只显牌桌暗牌不显摆牌交互。
        local _stageForCb1721
        if waitCompare then
            _stageForCb1721 = 4
        else
            _stageForCb1721 = ((msg.inSettleDisplay == 1) or (tonumber(msg.currRound) == 6)) and 5 or msg.currRound
        end
        this.Callback1721({currRound = _stageForCb1721, countdown = waitCompare and 0 or msg.countdown})
        -- 【bug1/3修复】inSettleDisplay=1:服务端Phase已是PhaseReady但本局刚结算(比牌动画期重连),
        -- 快照已带cardInfos+calInfo,上面已重建比牌牌面。这里走startSettleCountdown:5秒后自动发3716
        -- 开下一局(与正常小结算完一致),并显示3秒倒计时,修bug2的"倒计时消失干等十几秒"。
        -- 缺陷A(currRound4/5):开牌/结算阶段同理走startSettleCountdown。
        local isSettleDisplay = (msg.inSettleDisplay == 1) or (tonumber(msg.currRound) == 6)
        if msg.currRound == 4 or msg.currRound == 5 or msg.currRound == 6 or isSettleDisplay then
            this.startSettleCountdown()
        end
        -- 【bug1修复·准备一律自动准备】重连到准备阶段(currRound 0未开始/1准备)时...
        if (msg.currRound == 0 or msg.currRound == 1) and not isSettleDisplay and not IS_SSS_REPLAY and not this.isSelfSpectating() then
            settleSent = true
            cmds.cmd_1716.request()
        end
        -- 兜底:sssJustReconnected 让本局结算的 3722 走【静默终态】(不重播17秒动画)。
        -- 摆牌阶段重连时本局可能十几秒后才结算,故兜底延长到 20 秒(远大于结算等待);
        -- 正常清除交给下一局发牌 Callback1713(那时才恢复正常动画),避免本局结算被误当下一局重播。
        -- waitCompare(未结算重连)时本局可能几十秒后才结算,20秒兜底会过早清除标志→本局结算被当正常动画重播。
        -- 故 waitCompare 不张兜底,交给下一局发牌 Callback1713 清除;其余情况保留20秒兜底。
        if not waitCompare then
            local jrTimer = Timer.New(function() sssJustReconnected = false end, 20, 1, false)
            if timers then table.insert(timers, jrTimer) end
            jrTimer:Start()
        end
        clubId = msg.clubId
        -- 【重连等待遮罩】方案:重连一律显示"结算态明牌+顶部提示",放弃参与本局,下一局才正常。
        -- 复用 CommonMaskPanel(半透明,透出明牌)显示白字提示;下一局发牌(Callback1713)或总结算时关闭。
        -- 仅当本局未走到总结算时挂(总结算走大结算画面,不挂)。60秒兜底自动关(远大于一局)。
        -- 【bug1修复】waitCompare(Phase还在摆牌/发牌,尚无cardInfos)时手牌其实已在掉线瞬间被服务端托管提交,
        -- 并非"正在比牌",用"比牌结束"字样会误导；真正处于比牌/结算展示期(isSettleDisplay)才用原文案。
        if not isGameOver and not IS_SSS_REPLAY and not this.isSelfSpectating() then
            local maskContent = waitCompare and "您的手牌已托管，请等待本局结束" or "请等待所有人比牌结束"
            Event.Brocast(GameEvent.ShowUI, "CommonMaskPanel", {content = maskContent, time = 60})
            -- 校正遮罩文案覆盖:换成这次快照算出来的准确文案，万一在等待期内再次断线，
            -- StartReconnect用的就是这个更准的版本，而不是Callback1713时兜底设的默认版本。
            local globalData1726 = require "Common.GlobalData"
            globalData1726.ReconnectMaskContent = maskContent
        end
    elseif msg.code == 119 then
        print("1726退出")
        local func = function()
            this.BackToHallAfterReconnectFail()
        end
        local funcTimer = Timer.New(func, 1, 1, false)
        funcTimer:Start()
    elseif msg.code and msg.code ~= 0 then
        this.BackToHallAfterReconnectFail()
    end
    cmds.cmd_1900.request("SSS", string.format("Callback1726 处理完毕 uid=%s sssReconnecting=%s", tostring(userData.ID), tostring(sssReconnecting)))
    log("断线重连 1726 完整~")
end
--其他玩家重新连接
-- 其他玩家重连上线:头像恢复正常
function ShiSanShuiGamePanel.Callback1727(msg)
    cmds.cmd_1900.request("SSS", string.format("Callback1727 收到其他玩家重连广播 uid=%s otherUserId=%s", tostring(userData.ID), tostring(msg.userId)))
    this.setPlayerOnlineVisual(msg.userId, true)
end
--中途加入房间
function ShiSanShuiGamePanel.Callback1728(msg)
end
--玩家游戏分数
function ShiSanShuiGamePanel.Callback1729(msg, show)
    serverMsg = msg
    if show then
        print(type(show))
        if msg then
            for k, v in pairs(msg.scoreInfo) do
                for k2, v2 in pairs(playerInfos) do
                    if v.userId == v2.userId then
                        v2.score = v.score
                        LuaHelper.FindComponent(players[v2.sitDownIndex + 1].tf, "Score_Img/Score_Txt", "Text").text =
                            v.score
                    end
                end
            end
        end
    end
    log("玩家游戏分数 1729 完整~")
end
--通过类型获取点击的牌
function ShiSanShuiGamePanel.Callback1730(msg)
    if msg.code == 0 then
        if not (pv_cardType) then
            pv_cardType = {}
        end
        pv_cardType[msg.cardType] = {}
        for k, v in pairs(msg.cardIdArray) do
            table.insert(pv_cardType[msg.cardType], v)
        end
        if not (pv_cardTypeIndex) then
            pv_cardTypeIndex = {}
        end
        pv_cardTypeIndex[msg.cardType] = 1
        if pv_cardTypeClick and msg.cardType == pv_cardTypeClick and #pv_cardType[msg.cardType] >= 1 then
            --如果之前点击过，那么这次进行弹起
            for k, v in pairs(pv_cardInfo) do
                if v.index == -2 then
                    v.index = -1
                    v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
                end
            end
            local pm = pv_cardType[msg.cardType]
            local pmlit = string.split(pm[1], ",")
            for k, v in pairs(pmlit) do
                for k2, v2 in pairs(pv_cardInfo) do
                    if v2.index == -1 and tonumber(v) == v2.num then
                        v2.index = -2
                        v2.image.transform.localPosition = Vector2(v2.image.transform.localPosition.x, pv_pokersy[2])
                        break
                    end
                end
            end
            pv_cardTypeClick = nil
        end
    end
end
--通过牌获取点击的类型
function ShiSanShuiGamePanel.Callback1731(msg)
    if msg.code == 0 then
        pv_cardTypeIndex = nil
        pv_cardType = nil
        --currentCompCardType:当前摆牌的信息原本的图[150,74],后来的图[103,55]
        if pv_dao and pv_dao[1] then
            local daoImg = LuaHelper.FindComponent(transform, "Play_View/Dao" .. pv_dao[1] .. "_Img", "Image")
            table.remove(pv_dao, 1)
            if msg.currentCompCardType and msg.currentCompCardType >= 1 then
                uiutil.UpdateSprite(fileImage.pt[msg.currentCompCardType], daoImg, "atlas/shisanshuigame")
                daoImg.transform.sizeDelta = Vector2(103, 55)
            end
        end
        pv_cardTypeCanClick = {}
        for i = 1, 10 do
            LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Play_View/S" .. i .. "_Btn/Image"), true)
        end
        for k, v in pairs(msg.surplusCardTypes) do
            local index
            if v >= 2 and v <= 9 then
                index = v - 1
            elseif v == 12 then
                index = 9
            end
            table.insert(pv_cardTypeCanClick, index)
            if index then
                LuaHelper.SetActive(
                    LuaHelper.FindRectTransform(transform, "Play_View/S" .. index .. "_Btn/Image"),
                    false
                )
            end
        end
    end
end
--洗牌
function ShiSanShuiGamePanel.Callback1732(msg)
    if msg.code == 0 then
        for k, v in pairs(playerInfos) do
            if v.userId == msg.userId then
                this.shuffle(v.sitDownIndex + 1)
                break
            end
        end
    end
end

--推荐摆法响应 (3733):填充"推荐牌型"面板的方案列表(点某项才应用,不自动应用)
function ShiSanShuiGamePanel.Callback1733(msg)
    if msg.code ~= 0 then
        print("[SSS] 推荐摆法请求失败 code=" .. tostring(msg.code))
        return
    end
    if not msg.arrangeList or #msg.arrangeList == 0 then
        print("[SSS] 推荐摆法：无可用方案")
        pv_recArranges = {}
        if pv_autoMode then this.showRecList({}) end
        return
    end
    pv_recArranges = msg.arrangeList
    if pv_autoMode then
        this.showRecList(msg.arrangeList)
        this.applyArrange(msg.arrangeList[1]) -- 切到自动默认摆好第一推荐方案
        this.setRecSelected(1)                -- 默认选中第一方案(框高亮)
    end
    UnityEditorLog("3733 Callback1733 共" .. #msg.arrangeList .. "个推荐方案")
end

--应用当前推荐列表中的下一个方案（循环）
function ShiSanShuiGamePanel.applyBestArrange()
    if not pv_best.arranges or #pv_best.arranges == 0 then return end
    pv_best.idx = pv_best.idx + 1
    if pv_best.idx > #pv_best.arranges then
        --已循环完所有推荐，回到手动模式
        pv_best.arranges = nil
        pv_best.idx = 0
        --清空所有摆牌，回到初始手牌状态
        for k, v in pairs(pv_cardInfo) do
            v.index = -1
            v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
        end
        local pv_pks = {}
        local pv_pks_len = 0
        for k, v in pairs(pv_cardInfo) do
            if v.index < 0 then
                pv_pks_len = pv_pks_len + 1
                table.insert(pv_pks, v.image.transform)
            end
        end
        local leftx = -(pv_pks_len - 1) * 67.5
        for k, v in pairs(pv_pks) do
            v.localPosition = Vector2(leftx, v.localPosition.y)
            v.sizeDelta = Vector2(168, 240)
            leftx = leftx + 135
        end
        local cleanTxt = LuaHelper.FindComponent(btn_pv_clean.transform, "Text", "Text")
        if cleanTxt then cleanTxt.text = "清理" end
        return
    end
    local arrange = pv_best.arranges[pv_best.idx]
    --先将所有牌清回手里
    for k, v in pairs(pv_cardInfo) do
        v.index = -1
        v.image.transform.localPosition = Vector2(v.image.transform.localPosition.x, pv_pokersy[1])
    end
    --解析牌串 "101,201,301" → {101,201,301}
    local function parseCards(str)
        local result = {}
        if str and str ~= "" then
            for s in string.gmatch(str, "[^,]+") do
                table.insert(result, tonumber(s))
            end
        end
        return result
    end
    local head = parseCards(arrange.cardIdStr1)
    local mid  = parseCards(arrange.cardIdStr2)
    local tail = parseCards(arrange.cardIdStr3)
    --将牌分配到对应槽位：头道槽1-3，中道槽4-8，尾道槽9-13
    local function assignToSlots(cards, startSlot)
        for i, cardNum in ipairs(cards) do
            local slotIdx = startSlot + i - 1
            for k, v in pairs(pv_cardInfo) do
                if v.num == cardNum and v.index < 0 then
                    v.index = slotIdx
                    v.image.transform.localPosition = pv_cardInfo[slotIdx].seat.localPosition
                    v.image.transform.sizeDelta = pv_cardInfo[slotIdx].seat.sizeDelta
                    break
                end
            end
        end
    end
    assignToSlots(head, 1)
    assignToSlots(mid,  4)
    assignToSlots(tail, 9)
    --重新排列仍在手里的牌（正常情况为0张）
    local pv_pks = {}
    local pv_pks_len = 0
    for k, v in pairs(pv_cardInfo) do
        if v.index < 0 then
            pv_pks_len = pv_pks_len + 1
            table.insert(pv_pks, v.image.transform)
        end
    end
    if pv_pks_len > 0 then
        local leftx = -(pv_pks_len - 1) * 67.5
        for k, v in pairs(pv_pks) do
            v.localPosition = Vector2(leftx, v.localPosition.y)
            v.sizeDelta = Vector2(168, 240)
            leftx = leftx + 135
        end
    end
    --更新按钮文字：显示当前方案编号和总数
    local cleanTxt = LuaHelper.FindComponent(btn_pv_clean.transform, "Text", "Text")
    if cleanTxt then
        cleanTxt.text = string.format("推荐%d/%d\n再点换下一个", pv_best.idx, #pv_best.arranges)
    end
end
