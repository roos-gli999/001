---
--- Created by Tool
--- DateTime:
--- Des: 游戏界面
---
require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"
local uiutil = require "Util.UiUtils"
local json = require "cjson"
local localDataUtils = require "Util.LocalDataUtils"
local chatData = require "Logic.ShengSiDu.ShengSiDuData"
local ssdGPS = require "Logic.ShengSiDu.ShengSiDuGPS"
local luaAppConfig = require "Common.LuaAppConfig"
local tipPoker = require "Logic.ShengSiDu.ShengSiDuPokerTip2"
local cmd_1900 = require "Network.cmd.1900" --[临时诊断]重连卡死排查用日志上报
local ReconnectGate = require "Common.ReconnectGate"
local ActionId = require "Common.ActionId"
local cmd_login = require "Network.cmd.login" --登录
local cmd_1017 = require "Network.cmd.1017" --聊天
local cmd_1037 = require "Network.cmd.1037" --聊天广播
local cmd_1094 = require "Network.cmd.ShengSiDu.6094" --位置信息
local cmd_1099 = require "Network.cmd.1099" --踢下线(用户被踢下线)
local cmd_1703 = require "Network.cmd.ShengSiDu.6703" --在线/离线
local cmd_1704 = require "Network.cmd.ShengSiDu.6704" --房间分数实时更新
local cmd_1713 = require "Network.cmd.ShengSiDu.6713" --加入房间(其他玩家)
local cmd_1714 = require "Network.cmd.ShengSiDu.6714" --离开房间
local cmd_1715 = require "Network.cmd.ShengSiDu.6715" --离开房间(通知全部玩家)
local cmd_1721 = require "Network.cmd.ShengSiDu.6721" --准备
local cmd_1722 = require "Network.cmd.ShengSiDu.6722" --准备
local cmd_1723 = require "Network.cmd.ShengSiDu.6723" --游戏开始
local cmd_1731 = require "Network.cmd.ShengSiDu.6731" --出牌
local cmd_1732 = require "Network.cmd.ShengSiDu.6732" --出牌
local cmd_1741 = require "Network.cmd.ShengSiDu.6741" --解散
local cmd_1742 = require "Network.cmd.ShengSiDu.6742" --解散
local cmd_1743 = require "Network.cmd.ShengSiDu.6743" --解散投票
local cmd_1744 = require "Network.cmd.ShengSiDu.6744" --解散结果
local cmd_1751 = require "Network.cmd.ShengSiDu.6751" --优先出牌人
local cmd_1752 = require "Network.cmd.ShengSiDu.6752" --发牌
local cmd_1753 = require "Network.cmd.ShengSiDu.6753" --发牌
local cmd_1761 = require "Network.cmd.ShengSiDu.6761" --小结算
local cmd_1762 = require "Network.cmd.ShengSiDu.6762" --摊开手牌
local cmd_1764 = require "Network.cmd.ShengSiDu.6764" --总结算
local cmd_1771 = require "Network.cmd.ShengSiDu.6771" --自动销毁房间
local cmd_1781 = require "Network.cmd.ShengSiDu.6781" --重新连接
local cmd_1782 = require "Network.cmd.ShengSiDu.6782" --重新连接(其他玩家)
local cmd_1795 = require "Network.cmd.ShengSiDu.6795" --重新连接1795

local transform
local gameObject
local luaBehaviour

ShengSiDuGamePanel = {}
local this = ShengSiDuGamePanel

-- 重连门禁(单飞/超时/增量排队)
local ssdGate = ReconnectGate.New({timeoutSec = 10})
local reconnectFixTried = false
local ssdReconnecting = false
local pendingBroadcastDuringReconnect = nil
-- 逻辑动作幂等槽:出牌/过牌在点击时生成 id,重试与重连补发复用
local pendingActions = {}
local function ssdSendPlay(tobeCardIds)
    local id = ActionId.Ensure(pendingActions, "play", tobeCardIds)
    cmd_1731.request(tobeCardIds, id)
end
local function ssdClearPlayPending()
    ActionId.Clear(pendingActions, "play")
end
local function ssdFlushPendingPlay()
    local id, cards = ActionId.Get(pendingActions, "play")
    if id and cards then
        cmd_1731.request(cards, id)
    end
end
local function ssdBeginReconnect()
    if not ssdGate:TryBegin() then
        return false
    end
    ssdReconnecting = true
    pendingBroadcastDuringReconnect = nil
    return true
end
local function ssdEndReconnect()
    local pending = ssdGate:End()
    ssdReconnecting = false
    pendingBroadcastDuringReconnect = nil
    return pending
end
-- 防止重连时 ShowUI 复用已存在的面板重复触发 OnEnableView 导致监听叠加
local listenersAdded = false

--UI
local img_bg  --背景(牌桌)
local txt_roomId  --房间号
local txt_juShu  --局数
local btn_more  --更多(房间信息)
local btn_closeRoomInfo  --关闭按钮(房间信息)
local txt_roomInfoText1  --房间信息1
local btn_menu  --菜单
local btn_GPS  --GPS
local btn_chat  --聊天
local btn_voice  --语音
local btn_tip  --提示(出牌)
local btn_notPut  --不出
local btn_put  --出牌
local txt_shengyujushu  --剩余局数(文字)
local txt_shengyujushunum  --剩余局数(数字)
local btn_copyRoomId  --复制房间号
local players  --玩家们
local btn_ready  --准备
local obj_roomInfo  --房间信息(点更多的时候弹出)
local obj_invited  --接受邀请
local special  -- 特效
local obj_menu  --菜单
local btn_closeMenu  --关闭菜单
local tog_setting  --设置声音
local tog_desktop  --设置桌面
local tog_dissolve  --解散
local tog_quit  --退出
local img_voice  --语音显示
local img_notVoice  --取消语音
local faces  --互动表情
local obj_playVideo  --视频回放
local img_down  --减速回放
local img_play  --进行回放
local img_pause  --停止回放
local img_up  --加速回放
local txt_speed  --回放速度
local img_exitvideo  --退出视频
local TestUI
local Invite_Btn  --邀请在线玩家
local UploadLog_Btn

--玩家对牌的操作
local clickPokerFirstLocal  -- 点击牌的起始位置
local clickPokerLastLocal  -- 松开点击牌最后位置
local clickPokerUpOrDown  -- 将牌点起还是点下去
local clickPokerUpdate  -- 操作牌的更新事件
local playvideoFun  --播放函数
local playReplayCo  -- 回放协程(重写版:逐条重播 GAME_BATTLE)
-- ===== 回放对家布局微调(改完编辑器即时生效) =====
local SSD_REPLAY_OPP_INFO_RIGHT = 700  -- 对家"头像/信息"向右移动量(挪到最右,避免压住牌;越大越靠右)
local SSD_REPLAY_OPP_CARD_X = 0        -- 对家"牌"水平偏移(0=居中;负=左,正=右)
local SSD_REPLAY_OPP_CARD_Y = 0        -- 对家"牌"纵向(和信息同一行;正=上移,负=下移)
-- 对家牌大小(自家是 211x292);改小就调下面三个,W/H 建议等比
local SSD_REPLAY_OPP_CARD_W = 150      -- 对家牌宽(越小越小张)
local SSD_REPLAY_OPP_CARD_H = 207      -- 对家牌高
local SSD_REPLAY_OPP_CARD_SPACE = 65   -- 对家牌间距(牌变小,间距也相应小)

-- 登录进来是否要重新连接
local isLoginToConnect
--计时列表
local playerTimers
--服务器数据
local serverData
--客户端数据
local clientData
--回放数据
local playVideoData
--Timer
local timerList
-- 消息时间
local chatCoolTab
-- 语音文件路径
local tblVoice
-- 录音时间
local voiceTimer
-- 位置信息
local gps_info
local constNum = {
    maxPokerNum = {15, 16}, --最多几张牌
    pokerSpace = {91.2, 44, 44, 44}, -- 1~4分别4个玩家的牌的间距
    basePoker = {{874, -20}, {-124, 0}, {0, -230}, {124, 0}} --1~4分别4个玩家结算时作为牌排列的基础位置
}
-- 第一次提示
local tip1
local token

--启动事件--
function ShengSiDuGamePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
end

function ShengSiDuGamePanel.OnEnableView()
    if listenersAdded then
        UnityEditorLog("ShengSiDuGamePanel.OnEnableView ignored duplicate listeners")
        return
    end
    listenersAdded = true
    Event.AddListener(cmd_login.cmd, this.CallbackLogin)
    Event.AddListener(cmd_1017.cmd, this.Callback1017)
    Event.AddListener(cmd_1037.cmd, this.Callback1037)
    Event.AddListener(cmd_1094.cmd, this.Callback1094)
    Event.AddListener(cmd_1099.cmd, this.Callback1099)
    Event.AddListener(cmd_1703.cmd, this.Callback1703)
    Event.AddListener(cmd_1704.cmd, this.Callback1704)
    Event.AddListener(cmd_1713.cmd, this.Callback1713)
    Event.AddListener(cmd_1714.cmd, this.Callback1714)
    Event.AddListener(cmd_1715.cmd, this.Callback1715)
    Event.AddListener(cmd_1721.cmd, this.Callback1721)
    Event.AddListener(cmd_1722.cmd, this.Callback1722)
    Event.AddListener(cmd_1723.cmd, this.Callback1723)
    Event.AddListener(cmd_1731.cmd, this.Callback1731)
    Event.AddListener(cmd_1732.cmd, this.Callback1732)
    Event.AddListener(cmd_1741.cmd, this.Callback1741)
    Event.AddListener(cmd_1742.cmd, this.Callback1742)
    Event.AddListener(cmd_1743.cmd, this.Callback1743)
    Event.AddListener(cmd_1744.cmd, this.Callback1744)
    Event.AddListener(cmd_1751.cmd, this.Callback1751)
    Event.AddListener(cmd_1752.cmd, this.Callback1752)
    Event.AddListener(cmd_1753.cmd, this.Callback1753)
    Event.AddListener(cmd_1761.cmd, this.Callback1761)
    Event.AddListener(cmd_1762.cmd, this.Callback1762)
    Event.AddListener(cmd_1764.cmd, this.Callback1764)
    Event.AddListener(cmd_1771.cmd, this.Callback1771)
    Event.AddListener(cmd_1781.cmd, this.Callback1781)
    Event.AddListener(cmd_1782.cmd, this.Callback1782)
    Event.AddListener(cmd_1795.cmd, this.Callback1795)
    Event.AddListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
    Event.AddListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
    Event.AddListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
    Event.AddListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
    Event.AddListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
end

function ShengSiDuGamePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuGamePanel.OnDisableView()
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    if not listenersAdded then
        return
    end
    listenersAdded = false
    Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)
    Event.RemoveListener(cmd_1017.cmd, this.Callback1017)
    Event.RemoveListener(cmd_1037.cmd, this.Callback1037)
    Event.RemoveListener(cmd_1094.cmd, this.Callback1094)
    Event.RemoveListener(cmd_1099.cmd, this.Callback1099)
    Event.RemoveListener(cmd_1703.cmd, this.Callback1703)
    Event.RemoveListener(cmd_1704.cmd, this.Callback1704)
    Event.RemoveListener(cmd_1713.cmd, this.Callback1713)
    Event.RemoveListener(cmd_1714.cmd, this.Callback1714)
    Event.RemoveListener(cmd_1715.cmd, this.Callback1715)
    Event.RemoveListener(cmd_1721.cmd, this.Callback1721)
    Event.RemoveListener(cmd_1722.cmd, this.Callback1722)
    Event.RemoveListener(cmd_1723.cmd, this.Callback1723)
    Event.RemoveListener(cmd_1731.cmd, this.Callback1731)
    Event.RemoveListener(cmd_1732.cmd, this.Callback1732)
    Event.RemoveListener(cmd_1741.cmd, this.Callback1741)
    Event.RemoveListener(cmd_1742.cmd, this.Callback1742)
    Event.RemoveListener(cmd_1743.cmd, this.Callback1743)
    Event.RemoveListener(cmd_1744.cmd, this.Callback1744)
    Event.RemoveListener(cmd_1751.cmd, this.Callback1751)
    Event.RemoveListener(cmd_1752.cmd, this.Callback1752)
    Event.RemoveListener(cmd_1753.cmd, this.Callback1753)
    Event.RemoveListener(cmd_1761.cmd, this.Callback1761)
    Event.RemoveListener(cmd_1762.cmd, this.Callback1762)
    Event.RemoveListener(cmd_1764.cmd, this.Callback1764)
    Event.RemoveListener(cmd_1771.cmd, this.Callback1771)
    Event.RemoveListener(cmd_1781.cmd, this.Callback1781)
    Event.RemoveListener(cmd_1782.cmd, this.Callback1782)
    Event.RemoveListener(cmd_1795.cmd, this.Callback1795)
    Event.RemoveListener(GameEvent.GCVoiceOnJoinRoomComplete, this.GCVoiceOnJoinRoomComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnApplyMessageKeyComplete, this.GCVoiceOnApplyMessageKeyComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnUploadReccordFileComplete, this.GCVoiceOnUploadReccordFileComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnDownloadRecordFileComplete, this.GCVoiceOnDownloadRecordFileComplete)
    Event.RemoveListener(GameEvent.GCVoiceOnPlayRecordFilComplete, this.GCVoiceOnPlayRecordFilComplete)
end

function ShengSiDuGamePanel.InitPanel()
    local listener
    --UI
    img_bg = LuaHelper.FindComponent(transform, "Bg_Img", "Image")
    txt_roomId = LuaHelper.FindComponent(transform, "RoomId_Txt", "Text")
    txt_juShu = LuaHelper.FindComponent(transform, "JuShu_Txt", "Text")
    btn_more = LuaHelper.FindComponent(transform, "More_Btn", "Button")
    UIEventListener.Get(btn_more.gameObject).onClick = this.onClickMore
    btn_closeRoomInfo = LuaHelper.FindComponent(transform, "RoomInfo/Close_Btn", "Button")
    UIEventListener.Get(btn_closeRoomInfo.gameObject).onClick = this.onClickCloseRoomInfo
    txt_roomInfoText1 = LuaHelper.FindComponent(transform, "RoomInfo/Text1", "Text")
    btn_menu = LuaHelper.FindComponent(transform, "Menu_Btn", "Button")
    UIEventListener.Get(btn_menu.gameObject).onClick = this.onClickMenu
    btn_GPS = LuaHelper.FindComponent(transform, "GPS_Btn", "Button")
    UIEventListener.Get(btn_GPS.gameObject).onClick = this.onClickGPS
    -- GPS定位依赖原生插件,当前未接入(数据始终为空,弹窗空白),先隐藏该按钮
    LuaHelper.SetActive(btn_GPS.gameObject, false)
    btn_chat = LuaHelper.FindComponent(transform, "Chat_Btn", "Button")
    UIEventListener.Get(btn_chat.gameObject).onClick = this.onClickChat
    btn_voice = LuaHelper.FindComponent(transform, "Voice_Btn", "Button")
    listener = UIEventListener.Get(btn_voice.gameObject)
    listener.onDown = this.OnDownVoice
    listener.onUp = this.OnUpVoice
    -- 【需求·写死屏蔽】init即隐藏语音/聊天按钮,避免闪烁
    LuaHelper.SetActive(btn_chat, false)
    LuaHelper.SetActive(btn_voice, false)
    btn_tip = LuaHelper.FindComponent(transform, "Tip_Btn", "Button")
    UIEventListener.Get(btn_tip.gameObject).onClick = this.onClickTip
    btn_notPut = LuaHelper.FindComponent(transform, "NotPut_Btn", "Button")
    UIEventListener.Get(btn_notPut.gameObject).onClick = this.onClickNotPut
    -- 默认隐藏"不出";仅在【非硬管】且有可压牌时才显示(硬管下必须出,压不过自动要不起)
    LuaHelper.SetActive(btn_notPut.gameObject, false)
    btn_put = LuaHelper.FindComponent(transform, "Put_Btn", "Button")
    UIEventListener.Get(btn_put.gameObject).onClick = this.onClickPut
    txt_shengyujushu = LuaHelper.FindComponent(transform, "ShengYuJuShu_Txt", "Text")
    txt_shengyujushunum = LuaHelper.FindComponent(transform, "ShengYuJuShu_Txt/Num_Txt", "Text")
    -- 去掉牌桌中间的"剩余X局"显示(隐藏父节点连同里面的数字)
    LuaHelper.SetActive(txt_shengyujushu.gameObject, false)
    btn_copyRoomId = LuaHelper.FindComponent(transform, "CopyRoomId_Btn", "Button")
    UIEventListener.Get(btn_copyRoomId.gameObject).onClick = this.onClickCopyRoomId
    -- 复制房间信息按钮水平居中(x=0=屏幕水平中央;想左右微调改这个 0)
    do
        local cp = btn_copyRoomId.transform.localPosition
        btn_copyRoomId.transform.localPosition = {x = 0, y = cp.y, z = cp.z}
    end
    players = {}
    for i = 0, 4 do
        local playerTemp = {}
        playerTemp.tf = LuaHelper.FindRectTransform(transform, "Players/Player" .. i .. "")
        playerTemp.button = LuaHelper.FindComponent(playerTemp.tf, "Info_Btn", "Button")
        UIEventListener.Get(playerTemp.button.gameObject).onClick = this.onClickPlayerInfo
        playerTemp.rimg_head = LuaHelper.FindComponent(playerTemp.tf, "Mask_Img/Head_RImg", "RawImage")
        playerTemp.txt_score = LuaHelper.FindComponent(playerTemp.tf, "Score_Txt", "Text")
        playerTemp.txt_nickName = LuaHelper.FindComponent(playerTemp.tf, "NickName_Txt", "Text")
        playerTemp.txt_id = LuaHelper.FindComponent(playerTemp.tf, "Id_Txt", "Text")
        playerTemp.img_ready = LuaHelper.FindComponent(playerTemp.tf, "Ready_Img", "Image")
        playerTemp.txt_chat = LuaHelper.FindComponent(playerTemp.tf, "Chat_Txt", "Text")
        playerTemp.img_face1 = LuaHelper.FindComponent(playerTemp.tf, "Face1_Img", "AnimTools")
        playerTemp.img_face2 = LuaHelper.FindComponent(playerTemp.tf, "Face2_Img", "AnimTools")
        playerTemp.img_voice = LuaHelper.FindComponent(playerTemp.tf, "Voice_Img", "Image")
        playerTemp.img_timer = LuaHelper.FindComponent(playerTemp.tf, "Timer_Img", "Image")
        playerTemp.txt_timer = LuaHelper.FindComponent(playerTemp.tf, "Timer_Img/Text", "Text")
        if i >= 1 then
            playerTemp.txt_addScore = LuaHelper.FindComponent(playerTemp.tf, "AddScore_Txt", "Text")
            playerTemp.txt_subScore = LuaHelper.FindComponent(playerTemp.tf, "SubScore_Txt", "Text")
            playerTemp.armatureName = LuaHelper.FindComponent(playerTemp.tf, "armatureName", "Transform")
            playerTemp.obj_Pokers = LuaHelper.FindRectTransform(playerTemp.tf, "Pokers")
            playerTemp.txt_pokerNum = LuaHelper.FindComponent(playerTemp.tf, "PokerNum_Txt", "Text")
            playerTemp.pokers = {}
            for j = 1, 16 do
                local pokersTemp = {}
                pokersTemp.img_poker = LuaHelper.FindComponent(playerTemp.obj_Pokers, tostring(j), "Image")
                if i == 1 then
                    listener = UIEventListener.Get(pokersTemp.img_poker.gameObject)
                    listener.onDown = this.onDownPoker
                    listener.onEnter = this.onEnterPoker
                    listener.onUp = this.onUpPoker
                else
                    LuaHelper.SetActive(pokersTemp.img_poker, false)
                end
                pokersTemp.img_image = LuaHelper.FindComponent(playerTemp.obj_Pokers, j .. "/Image", "Image")
                playerTemp.pokers[j] = pokersTemp
            end
        end
        players[i] = playerTemp
    end
    special = {}
    special.img_plane = LuaHelper.FindComponent(transform, "Special/Plane_Img", "Image")
    special.img_liandui = LuaHelper.FindComponent(transform, "Special/LianDui_Img", "Image")
    special.img_shunzi = LuaHelper.FindComponent(transform, "Special/ShunZi_Img", "Image")
    special.img_bomb = LuaHelper.FindComponent(transform, "Special/Bomb_Img", "Image")
    special.img_spring = LuaHelper.FindComponent(transform, "Special/Spring_Img", "Image")
    -- 【优化】牌型动画(连对/顺子/炸弹/飞机/春天)prefab 里 sizeDelta 过大(顺子1323x600、春天1427x1079)且
    -- 全部居中显示在牌桌中央(anchoredPosition=0,110),出牌时特效横在中央把打出的牌遮住,玩家看不到对方出了什么。
    -- 这里统一缩小 scale 并把位置移到屏幕上方,让牌型特效不压住中央出牌区。只动 scale/position,不碰序列帧播放逻辑。
    local specialScale = 0.45
    local specialY = 380
    for _, img in pairs({special.img_liandui, special.img_shunzi, special.img_bomb, special.img_plane, special.img_spring}) do
        if img then
            img.transform.localScale = Vector3.New(specialScale, specialScale, 1)
            img.transform.localPosition = Vector3.New(0, specialY, 0)
        end
    end
    btn_ready = LuaHelper.FindComponent(transform, "Ready_Btn", "Button")
    UIEventListener.Get(btn_ready.gameObject).onClick = this.onClickReady
    obj_roomInfo = LuaHelper.FindRectTransform(transform, "RoomInfo")
    obj_menu = LuaHelper.FindRectTransform(transform, "Menu")
    btn_closeMenu = LuaHelper.FindComponent(obj_menu, "Close_Btn", "Button")
    UIEventListener.Get(btn_closeMenu.gameObject).onClick = this.onClickCloseMenu
    tog_setting = LuaHelper.FindComponent(obj_menu, "Bg_Img/Setting_Tog", "Toggle")
    UIEventListener.Get(tog_setting.gameObject).onClick = this.onClickSetting
    tog_desktop = LuaHelper.FindComponent(obj_menu, "Bg_Img/Desktop_Tog", "Toggle")
    UIEventListener.Get(tog_desktop.gameObject).onClick = this.onClickDesktop
    tog_dissolve = LuaHelper.FindComponent(obj_menu, "Bg_Img/Dissolve_Tog", "Toggle")
    UIEventListener.Get(tog_dissolve.gameObject).onClick = this.onClickDissolve
    Invite_Btn = LuaHelper.FindComponent(transform, "Invited_Btn", "Button")
    UIEventListener.Get(Invite_Btn.gameObject).onClick = this.InviteBtnEvent
    -- 去掉牌桌上"邀请在线人员"按钮(永久隐藏)
    LuaHelper.SetActive(Invite_Btn.gameObject, false)
    tog_quit = LuaHelper.FindComponent(obj_menu, "Bg_Img/Quit_Tog", "Toggle")
    UIEventListener.Get(tog_quit.gameObject).onClick = this.onClickQuit
    img_voice = LuaHelper.FindComponent(transform, "Voice_Img", "Image")
    img_notVoice = LuaHelper.FindComponent(transform, "NotVoice_Img", "Image")
    listener = UIEventListener.Get(img_notVoice.gameObject)
    listener.onEnter = this.onEnterNotVoice
    listener.onUp = this.onUpNotVoice
    obj_playVideo = LuaHelper.FindRectTransform(transform, "PlayVideo")
    img_down = LuaHelper.FindComponent(transform, "PlayVideo/Image_Down", "Image")
    UIEventListener.Get(img_down.gameObject).onClick = this.onClickDown
    img_play = LuaHelper.FindComponent(transform, "PlayVideo/Image_Play", "Image")
    UIEventListener.Get(img_play.gameObject).onClick = this.onClickPlay
    img_pause = LuaHelper.FindComponent(transform, "PlayVideo/Image_Pause", "Image")
    UIEventListener.Get(img_pause.gameObject).onClick = this.onClickPause
    img_up = LuaHelper.FindComponent(transform, "PlayVideo/Image_Up", "Image")
    UIEventListener.Get(img_up.gameObject).onClick = this.onClickUp
    img_exitvideo = LuaHelper.FindComponent(transform, "PlayVideo/Image_ExitVideo", "Image")
    UIEventListener.Get(img_exitvideo.gameObject).onClick = this.onClickExitVideo
    txt_speed = LuaHelper.FindComponent(transform, "PlayVideo/Text_Speed", "Text")
    faces = {}
    for i = 1, 5 do
        faces[i] = {}
        faces[i].animTools = LuaHelper.FindComponent(transform, "Faces/Face" .. i .. "_Img", "AnimTools")
        faces[i].image = LuaHelper.FindComponent(transform, "Faces/Face" .. i .. "_Img", "Image")
    end
    --其他数据
    serverData = {}
    timerList = {}
    chatCoolTab = {}
    tblVoice = {}
    --语音(Application/RuntimePlatform 在本 tolua 环境可能未绑定,需先判空,否则 InitPanel 直接崩,对齐十三水)
    if Application and RuntimePlatform and ((Application.platform == RuntimePlatform.Android) or (Application.platform == RuntimePlatform.IPhonePlayer)) then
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
    Event.Brocast(GameEvent.PlayBGM, 30001)
    TestUI = {}
    TestUI.msg = LuaHelper.FindComponent(transform, "Test/Msg", "InputField")
    TestUI.cmd = LuaHelper.FindComponent(transform, "Test/Cmd", "InputField")
    TestUI.confirm = LuaHelper.FindComponent(transform, "Test/Confirm", "Button")
    UIEventListener.Get(TestUI.confirm.gameObject).onClick = this.Test

    UploadLog_Btn = LuaHelper.FindComponent(transform, "UploadLog_Btn", "Button")
    listener = UIEventListener.Get(UploadLog_Btn.gameObject)
    listener.onClick = this.OnClickUploadLog
    -- 隐藏界面上的"报错"按钮(不对玩家暴露)
    LuaHelper.SetActive(UploadLog_Btn.gameObject, false)
end

function ShengSiDuGamePanel.ShowViewByArgs(argTable)
    if argTable then
        token = argTable.token
        print("<color=#39C5BB>收到的参数：</color>" .. GetTableCode(argTable))
        if argTable.reconnectRoomId then
            -- 去重:底层socket短时间内多次重连(同一次网络抖动可能触发不止一次relogin),
            -- ShowViewByArgs 会被反复调用。若上一轮 1781 还在等回包就再发一次,
            -- 两个1781请求/两个10s兜底计时器会交叉,后到的过期响应可能在真实对局已经继续后
            -- 又整体 ResetForReconnect 一次、把已经处理过的缓存广播错误地重放一遍，
            -- 这正是"跑得快"反复卡死/花屏顽疾的根因之一。用 ssdReconnecting 本身做去重：
            -- 已有一轮在飞行中就不再重复发送，让那一轮自己的回包或10s兜底去复位。
            if not ssdBeginReconnect() then
                print("[SSD] 重连已在进行中,忽略重复触发 roomId=" .. tostring(argTable.reconnectRoomId))
                cmd_1900.request("SSD", string.format("ShowViewByArgs 重连进行中,忽略重复触发 roomId=%s uid=%s", tostring(argTable.reconnectRoomId), tostring(userData.ID)))
            else
                cmd_1900.request("SSD", string.format("ShowViewByArgs 发起重连 roomId=%s uid=%s", tostring(argTable.reconnectRoomId), tostring(userData.ID)))
                cmd_1781.request(argTable.reconnectRoomId)
            end
        elseif argTable.msg then
            ssdEndReconnect()
            this.Callback1712(argTable.msg)
        elseif argTable.GAME_BATTLE then
            this.playVideo(argTable)
        end
    end
    isLoginToConnect = true
end

function ShengSiDuGamePanel.OnDestroy()
    -- 停掉牌桌服务器时钟
    if SSD_CLOCK_TIMER then SSD_CLOCK_TIMER:Stop(); SSD_CLOCK_TIMER = nil end
    -- 回放时借用的吓牌控制条一并关掉
    if IsPanelActive("XiaPaiReplayPanel") then
        Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel")
    end
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    img_bg = nil
    txt_roomId = nil
    txt_juShu = nil
    btn_more = nil
    btn_closeRoomInfo = nil
    txt_roomInfoText1 = nil
    btn_menu = nil
    btn_GPS = nil
    btn_chat = nil
    btn_voice = nil
    btn_tip = nil
    btn_notPut = nil
    btn_put = nil
    txt_shengyujushu = nil
    txt_shengyujushunum = nil
    btn_copyRoomId = nil
    players = nil
    btn_ready = nil
    obj_roomInfo = nil
    obj_invited = nil
    img_voice = nil
    img_notVoice = nil
    img_down = nil
    obj_playVideo = nil
    img_play = nil
    img_pause = nil
    img_up = nil
    txt_speed = nil
    img_exitvideo = nil
    Invite_Btn = nil
    UploadLog_Btn = nil
    faces = nil
    clickPokerFirstLocal = nil
    clickPokerLastLocal = nil
    clickPokerUpOrDown = nil
    if clickPokerUpdate then
        clickPokerUpdate:RemoveListener()
        clickPokerUpdate = nil
    end
    serverData = nil
    clientData = nil
    playVideoData = nil
    ssdReconnecting = false
    pendingBroadcastDuringReconnect = nil
    if playerTimers then
        for k, v in pairs(playerTimers) do
            v:Stop()
            v = nil
        end
    end
    playerTimers = nil
    special = nil
    obj_menu = nil
    btn_closeMenu = nil
    tog_setting = nil
    tog_desktop = nil
    tog_dissolve = nil
    tog_quit = nil
    if timerList then
        for k, v in pairs(timerList) do
            v:Stop()
            v = nil
        end
    end
    timerList = nil
    chatCoolTab = nil
    tblVoice = nil
    voiceTimer = nil
    isLoginToConnect = nil
    gps_info = nil
    playvideoFun = nil
    Event.Brocast(GameEvent.PlayBGM, 1)
end
--[====================================================================================================================================================================================[
                                                                            基本函数↑
                                                                            玩家操作事件↓
--]====================================================================================================================================================================================]
-- 更多按键(房间信息)
function ShengSiDuGamePanel.onClickMore(go)
    LuaHelper.SetActive(obj_roomInfo, true)
end
-- 关闭按键(房间信息)
function ShengSiDuGamePanel.onClickCloseRoomInfo(go)
    LuaHelper.SetActive(obj_roomInfo, false)
end
-- 聊天按钮
function ShengSiDuGamePanel.onClickChat(go)
    Event.Brocast(GameEvent.ShowUI, "ShengSiDuChatPanel", {chatCoolTab = chatCoolTab})
end
-- 菜单按钮
function ShengSiDuGamePanel.onClickMenu(go)
    LuaHelper.SetActive(obj_menu, true)
end
-- GPS定位
function ShengSiDuGamePanel.onClickGPS(go)
    Event.Brocast(GameEvent.ShowUI, "ShengSiDuGPSPanel", serverData.info_room.playerInfo)
end
-- 关闭菜单
function ShengSiDuGamePanel.onClickCloseMenu(go)
    LuaHelper.SetActive(obj_menu, false)
end
-- 设置(声音)
function ShengSiDuGamePanel.onClickSetting(go)
    Event.Brocast(GameEvent.ShowUI, "ShengSiDuSettingPanel")
end
-- 改牌桌
function ShengSiDuGamePanel.onClickDesktop(go)
    local callFun = function(index)
        uiutil.UpdateSprite(clientData.desktop[index], img_bg, "atlas/shengsidugame")
    end
    Event.Brocast(GameEvent.ShowUI, "ShengSiDuDesktopPanel", {callFun = callFun})
end
-- 解散:跑得快为托管牌桌,中途不允许退出/解散,直接提示
function ShengSiDuGamePanel.onClickDissolve(go)
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "牌局进行中，不允许退出"})
end
-- 邀请在线人员
function ShengSiDuGamePanel.InviteBtnEvent(go)
    UnityEditorLog("XiaPaiGamePanel.InviteBtnEvent(go) 点击")
    if serverData.info_room.clubId and serverData.info_room.clubId > 0 then
        local rule = serverData.info_room.ruleInfo
        local txt = rule.baNum .. "局 " .. rule.playerNum .. "人" .. rule.cardNum .. "张"
        local txtFlag = false
        if rule.playTypes and #rule.playTypes > 0 then
            for k, v in pairs(rule.playTypes) do
                local txt2 = nil
                if v == "YINGCALL" then
                    txt2 = "硬管"
                elseif v == "SANDAI2_DAI_2" then
                    txt2 = "三带二可带2"
                elseif v == "SIDAI_2_3" then
                    txt2 = "四带二、四带三"
                elseif v == "FINALLY_SANDAI_0_1" then
                    txt2 = "最后一手牌可三带一或不带"
                elseif v == "FINALLY_SIDAI_0_1" then
                    txt2 = "最后一手牌可四带一或不带"
                end
                if txt2 ~= nil then
                    if txtFlag then
                        txt = txt .. "、" .. txt2
                    else
                        txt = txt .. " " .. txt2
                    end
                    txtFlag = true
                end
            end
        end
        if rule.defineScore then
            local scoreType = string.split(rule.defineScore, ",")
            local scoreTypeFlag = false
            for k, v in pairs(scoreType) do
                if scoreTypeFlag then
                    txt = txt .. "/" .. v
                else
                    txt = txt .. " " .. v
                    scoreTypeFlag = true
                end
            end
        elseif rule.difen then
            txt = txt .. " 1张" .. rule.difen .. "分"
        end
        if rule.firstOut == 1 then
            txt = txt .. "黑桃花3先"
        elseif rule.firstOut == 2 then
            txt = txt .. " 赢家先"
        end
        txt = txt .. " 炸弹翻倍" -- 【需求】炸弹固定翻倍,不再显示配置分数
        Event.Brocast(
            GameEvent.ShowUI,
            "ShengSiDuInvitePanel",
            {
                clubId = serverData.info_room.roomClubId,
                roomId = serverData.info_room.roomId,
                token = token,
                roomInfo = txt
            }
        )
    end
end
-- 退出:未开局(对家没进/没准备、或自己没准备)可退出返回俱乐部;已发牌进行中则服务端拒绝并提示。
function ShengSiDuGamePanel.onClickQuit(go)
    cmd_1714.request()
end
--准备按键
function ShengSiDuGamePanel.onClickReady(go)
    cmd_1721.request()
end
--头像点击
function ShengSiDuGamePanel.onClickPlayerInfo(go)
    local index = tonumber(string.sub(go.transform.parent.name, 7, 7))
    if index == 0 then
        index = 1
    end
    for k, v in pairs(serverData.info_room.playerInfo) do
        if clientData.IdToSitDownIndex[v.userId] == index then
            Event.Brocast(
                GameEvent.ShowUI,
                "ShengSiDuPlayerInfoPanel",
                {
                    playerInfo = v,
                    chatCoolTab = chatCoolTab,
                    emoji = false -- 【需求·写死屏蔽】互动表情一律不可点
                }
            )
            break
        end
    end
end
--按下牌
function ShengSiDuGamePanel.onDownPoker(go)
    -- 将按到的牌都弹起,这里是给个起始位置
    if clientData.pokers[1][tonumber(go.name)].state == 0 then
        clickPokerUpOrDown = 1
    elseif clientData.pokers[1][tonumber(go.name)].state == 1 then
        clickPokerUpOrDown = 0
    end
    if clickPokerUpOrDown then
        clickPokerFirstLocal = go.transform.localPosition.x
        this.onEnterPoker(go)
    end
end
--牌的操作更新事件
function ShengSiDuGamePanel.onEnterPoker(go)
    if clickPokerUpOrDown then
        local gostate = clientData.pokers[1][tonumber(go.name)].state
        if gostate ~= 0 and gostate ~= 1 then
            return
        end
        clickPokerLastLocal = go.transform.localPosition.x
        local movey  --牌坐标y的值
        if clickPokerUpOrDown == 0 then
            --将选的牌去掉
            movey = -20
        elseif clickPokerUpOrDown == 1 then
            --选牌
            movey = 20
        end
        if movey then
            local fun = function(image)
                local imgX = image.transform.localPosition.x
                local isMove = false
                if imgX >= clickPokerLastLocal and imgX <= clickPokerFirstLocal then
                    isMove = true
                elseif imgX <= clickPokerLastLocal and imgX >= clickPokerFirstLocal then
                    isMove = true
                end
                if isMove then
                    image.transform.localPosition = {x = image.transform.localPosition.x, y = movey, z = 0}
                end
                return isMove
            end
            for k, v in pairs(clientData.pokers[1]) do
                if v.state == 0 and clickPokerUpOrDown == 1 and fun(players[1].pokers[k].img_poker) then
                    v.state = 1
                    Event.Brocast(GameEvent.PlaySFX, 31001)
                elseif v.state == 1 and clickPokerUpOrDown == 0 and fun(players[1].pokers[k].img_poker) then
                    v.state = 0
                end
            end
        end
    end
end
-- 按下牌后松开
function ShengSiDuGamePanel.onUpPoker(go)
    -- 将按到的牌都弹起,这里是给个结束位置
    this.onEnterPoker(go)
    clickPokerUpOrDown = nil
    --自动选顺子
    if tip1 == 1 then
        local tobePoker = {}
        for k, v in pairs(clientData.pokers[1]) do
            if v.state == 1 then
                table.insert(tobePoker, serverData.cards[1][k])
            end
        end
        tobePoker = tipPoker.sort32(tobePoker)
        local minK, maxK = 14, 0
        for k, v in pairs(tobePoker) do
            if k < minK then
                minK = k
            end
            if k > maxK then
                maxK = k
            end
        end
        local _, t = tipPoker.clickSendType(tobePoker)
        if t == 13 then
            local tp = tipPoker.getMyType4(tobePoker)
            for k, v in pairs(tp) do
                for k2, v2 in pairs(v) do
                    if #v2 == maxK - minK + 1 then
                        tip1 = nil
                        this.ClickPutPoker(v2)
                        return
                    end
                end
            end
            tp = tipPoker.getMyType3(tobePoker)
            for k, v in pairs(tp) do
                for k2, v2 in pairs(v) do
                    if #v2 == maxK - minK + 1 then
                        tip1 = nil
                        this.ClickPutPoker(v2)
                    end
                end
            end
        end
    end
end
-- 复制房间号
function ShengSiDuGamePanel.onClickCopyRoomId(go)
    LuaHelper.OnCopy(serverData.info_room.roomId)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "复制房间号成功"})
end
--语音按键按下
function ShengSiDuGamePanel.OnDownVoice(go)
    if
        (nil ~= chatCoolTab) and (nil ~= chatCoolTab[4]) and ((os.time() - chatCoolTab[4]) < 5) and
            (nil ~= chatCoolTab[1]) and
            ((os.time() - chatCoolTab[1]) < 5)
     then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    LuaHelper.SetActive(img_voice, true)
    LuaHelper.SetActive(img_notVoice, true)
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
function ShengSiDuGamePanel.VoiceAnim()
    if voiceTimer ~= nil then
        UpdateBeat:RemoveListener(voiceTimer)
    end
end
--语音按键松开
function ShengSiDuGamePanel.OnUpVoice(go)
    LuaHelper.SetActive(img_voice, false)
    LuaHelper.SetActive(img_notVoice, false)
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX, {})
    local ret = LuaHelper.GetGCloudVoiceManager():StopRecording()
    if not (clientData.notvoice) then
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
end
--取消语音(进入)
function ShengSiDuGamePanel.onEnterNotVoice(go)
    clientData.notvoice = true
end
--取消语音(离开)
function ShengSiDuGamePanel.onUpNotVoice(go)
    clientData.notvoice = false
end
--减速回放
function ShengSiDuGamePanel.onClickDown(go)
    local speed = tonumber(string.sub(txt_speed.text, 2))
    if speed > 1 then
        txt_speed.text = "x" .. speed - 1
        if playVideoData.speed ~= 0 then
            playVideoData.speed = speed - 1
        end
    end
end
--进行回放
function ShengSiDuGamePanel.onClickPlay(go)
    LuaHelper.SetActive(img_play, false)
    LuaHelper.SetActive(img_pause, true)
    playVideoData.speed = tonumber(string.sub(txt_speed.text, 2))
end
--停止回放
function ShengSiDuGamePanel.onClickPause(go)
    LuaHelper.SetActive(img_play, true)
    LuaHelper.SetActive(img_pause, false)
    playVideoData.speed = 0
end
--加速回放
function ShengSiDuGamePanel.onClickUp(go)
    local speed = tonumber(string.sub(txt_speed.text, 2))
    if speed < 4 then
        txt_speed.text = "x" .. speed + 1
        if playVideoData.speed ~= 0 then
            playVideoData.speed = speed + 1
        end
    end
end
--退出回放
function ShengSiDuGamePanel.onClickExitVideo(go)
    if playvideoFun then
        UpdateBeat:RemoveListener(playvideoFun)
        playvideoFun = nil
    end
    if playReplayCo then -- 停止回放协程
        coroutine.stop(playReplayCo)
        playReplayCo = nil
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu"})
end
-- 点击提示
function ShengSiDuGamePanel.onClickTip(go)
    -- 还原旧包提示逻辑:直接取下一个提示组合并选中(getNextPokers 由轮到我时的 toTipPoker 预生成)
    local index, nextPokers = tipPoker.getNextPokers()
    this.ClickPutPoker(nextPokers)
    print("选牌[" .. tostring(index) .. "]:" .. getTableString(nextPokers))
end
-- 点击不出(已隐藏不出按钮,保留兜底)
function ShengSiDuGamePanel.onClickNotPut(go)
    ssdSendPlay("0")
end
-- 是否硬管(以房间配置 playTypes 为准,面板默认勾选)
function ShengSiDuGamePanel.isYingCall()
    local ri = serverData.info_room and serverData.info_room.ruleInfo
    if ri and ri.playTypes then
        for k, v in pairs(ri.playTypes) do
            if v == "YINGCALL" then
                return true
            end
        end
    end
    return false
end
-- 自动要不起:跟牌压不过时调用。发过牌请求,"要不起"文案由广播(actionType==1)统一显示。
function ShengSiDuGamePanel.autoNoPut()
    LuaHelper.SetActive(btn_tip, false)
    LuaHelper.SetActive(btn_put, false)
    ssdSendPlay("0")
end
-- ===================== "要不起"文案显示参数(在这里调) =====================
-- 1) 字号倍数:相对原聊天字号放大几倍。想更大 → 把数字调大(如 3、3.5)。
local NOPUT_FONT_SCALE = 4
-- 2) 各座位"要不起"的垂直微调(像素):负数 = 往下移,正数 = 往上移。想更低就把数字改更小(更负)。
--    座位:1=自己(底部) 2=对家(顶部) 3/4=其它(多人桌)
local NOPUT_Y_OFFSET = {
    [1] = 80,    -- 自己
    [2] = -80, -- 对家:往下移150;想再低改 -200、-250...想高一点改 -100
    [3] = -80,
    [4] = -80,
}
-- =========================================================================
-- 在指定座位短暂显示"要不起"文案(复用 txt_chat,临时移动+放大,1秒后恢复)。
function ShengSiDuGamePanel.showNoPutTip(seat)
    local p = players[seat]
    if not (seat and p and p.txt_chat) then
        return
    end
    local txt = p.txt_chat
    -- 懒记录聊天气泡原始位置/字号/自动调字号/尺寸(显示完恢复,不影响聊天)
    if not p.chatOrigPos then
        local lp = txt.transform.localPosition
        p.chatOrigPos = {x = lp.x, y = lp.y, z = lp.z}
        p.chatOrigFont = txt.fontSize
        p.chatOrigBestFit = txt.resizeTextForBestFit -- 聊天气泡可能开了BestFit(自动字号),会让fontSize失效
        local sd = txt.transform.sizeDelta
        p.chatOrigSize = {x = sd.x, y = sd.y}
    end
    -- ★关键:关掉 BestFit,否则设 fontSize 不生效(字号不会变大)
    txt.resizeTextForBestFit = false
    -- 把文本框放大,避免大字被裁切
    txt.transform.sizeDelta = {x = 400, y = 120}
    -- 左右居中(x设到该座位→桌面水平中心的偏移);上下=原y + 该座位垂直微调
    local sp = p.tf.localPosition
    local dy = NOPUT_Y_OFFSET[seat] or 0
    txt.transform.localPosition = {x = -sp.x, y = p.chatOrigPos.y + dy, z = 0}
    txt.fontSize = math.floor((p.chatOrigFont or 24) * NOPUT_FONT_SCALE) -- 字号放大
    txt.text = "<b>要不起</b>" -- 加粗(富文本)
    LuaHelper.SetTextCenter(txt) -- 文字水平居中
    LuaHelper.SetActive(txt, true)
    -- 出现"要不起"时,清掉桌上这一回合打出的牌(避免和文案重叠)
    if clientData.lastPokers and clientData.lastPokers.pokers then
        for k, v in pairs(clientData.lastPokers.pokers) do
            if v and v.img_poker then
                LuaHelper.SetActive(v.img_poker, false)
            end
        end
    end
    local t
    t = Timer.New(
        function()
            local c = players[seat] and players[seat].txt_chat
            if c then
                c.text = ""
                LuaHelper.SetActive(c, false)
                -- 恢复聊天气泡原位/字号/BestFit/尺寸
                if players[seat].chatOrigPos then
                    c.transform.localPosition = players[seat].chatOrigPos
                    c.fontSize = players[seat].chatOrigFont
                    c.resizeTextForBestFit = players[seat].chatOrigBestFit
                    if players[seat].chatOrigSize then
                        c.transform.sizeDelta = players[seat].chatOrigSize
                    end
                end
            end
            if t then
                t:Stop()
            end
        end,
        1, 1, false -- 显示1秒后清除
    )
    t:Start()
    table.insert(timerList, t)
end
-- 点击出牌
function ShengSiDuGamePanel.onClickPut(go)
    local tobeCardIds = ""
    print("pokers=" .. GetTableCode(clientData.pokers[1]))
    print("cards=" .. GetTableCode(serverData.cards[1]))
    for k, v in pairs(clientData.pokers[1]) do
        if v.state == 1 then
            if tobeCardIds == "" then
                tobeCardIds = tobeCardIds .. serverData.cards[1][k]
            else
                tobeCardIds = tobeCardIds .. "," .. serverData.cards[1][k]
            end
        end
    end
    ssdSendPlay(tobeCardIds)
end
--[====================================================================================================================================================================================[
                                                                            玩家操作事件↑
                                                                            服务器事件↓
--]====================================================================================================================================================================================]
-- 登录
function ShengSiDuGamePanel.CallbackLogin(msg)
    if msg.code == 0 and msg.roomId and msg.roomId ~= "" and tostring(msg.roomId) ~= "0" then
        cmd_1781.request(msg.roomId)
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "房间不存在或者已解散"})
        this.BackToHallAfterReconnectFail()
    end
end
-- 聊天
function ShengSiDuGamePanel.Callback1017(msg)
end
-- 聊天广播
function ShengSiDuGamePanel.Callback1037(msg)
    print("1037 msg=" .. getTableString(msg))
    local seat = clientData.IdToSitDownIndex[msg.userId]
    if seat == 1 then
        chatCoolTab[msg.msgType] = os.time()
    end
    if msg.msgType == 1 then
        -- 文本内容
        LuaHelper.SetActive(players[seat].txt_chat, true)
        players[seat].txt_chat.text = msg.content
        if seat == 1 then
            players[0].txt_chat.text = msg.content
            LuaHelper.SetActive(players[0].txt_chat, true)
        end
        local t
        local function removemsgtxt()
            players[seat].txt_chat.text = ""
            LuaHelper.SetActive(players[seat].txt_chat, false)
            if seat == 1 then
                players[0].txt_chat.text = ""
                LuaHelper.SetActive(players[0].txt_chat, false)
            end
            if t then
                t:Stop()
            end
        end
        t = Timer.New(removemsgtxt, 1, 1, false)
        t:Start()
        table.insert(timerList, t)
    elseif msg.msgType == 2 then
        --表情
        local index = tonumber(msg.content)
        local tab = {}
        tab.abName = chatData.FaceContent[index].abName
        tab.fileName = chatData.FaceContent[index].fileName
        tab.count = chatData.FaceContent[index].count
        tab.frame = chatData.FaceContent[index].frame
        if (nil ~= tab) and nil ~= next(tab) then
            LuaHelper.SetActive(players[seat].img_face1, true)
            players[seat].img_face1:PlayAnim(
                tab.abName,
                tab.fileName,
                tab.count,
                2,
                tab.frame,
                function()
                    LuaHelper.SetActive(players[seat].img_face1, false)
                end
            )
            if seat == 1 then
                LuaHelper.SetActive(players[0].img_face1, true)
                players[0].img_face1:PlayAnim(
                    tab.abName,
                    tab.fileName,
                    tab.count,
                    2,
                    tab.frame,
                    function()
                        LuaHelper.SetActive(players[0].img_face1, false)
                    end
                )
            end
        end
    elseif msg.msgType == 3 then
        --语言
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
        players[seat].txt_chat.text = chatData.WordContent[tonumber(msg.content)]
        local t
        local function removemsgtxt()
            players[seat].txt_chat.text = ""
            LuaHelper.SetActive(players[seat].txt_chat, false)
            if t then
                t:Stop()
            end
        end
        t = Timer.New(removemsgtxt, 1, 1, false)
        table.insert(timerList, t)
        t:Start()
        Event.Brocast(GameEvent.PlaySFX, tonumber(msg.content))
    elseif msg.msgType == 7 then
        --7互动表情
        local strArr = string.split(msg.content, ",")
        if 2 == #strArr then
            local index = tonumber(strArr[1])
            local touserId = tonumber(strArr[2])
            local seat2 = clientData.IdToSitDownIndex[touserId]
            if seat == 1 then
                if players[1].tf.gameObject.activeInHierarchy then
                else
                    seat = 0
                end
            end
            if seat2 == 1 then
                if players[1].tf.gameObject.activeInHierarchy then
                else
                    seat2 = 0
                end
            end
            if (nil ~= index) and (nil ~= touserId) then
                faces[index].animTools.transform.localPosition = players[seat].tf.transform.localPosition
                local toPos = players[seat2].tf.localPosition
                uiutil.UpdateSprite(
                    chatData.InteractiveEmoticons[index].fileName .. "0001",
                    faces[index].image,
                    chatData.InteractiveEmoticons[index].abName
                )
                LuaHelper.SetActive(faces[index].image, true)
                local fun = function()
                    local tab = {}
                    tab.abName = chatData.InteractiveEmoticons[index].abName
                    tab.fileName = chatData.InteractiveEmoticons[index].fileName
                    tab.count = chatData.InteractiveEmoticons[index].count
                    tab.frame = chatData.InteractiveEmoticons[index].frame
                    faces[index].animTools:PlayAnim(
                        tab.abName,
                        tab.fileName,
                        tab.count,
                        2,
                        tab.frame,
                        function()
                            LuaHelper.SetActive(faces[index].animTools, false)
                        end
                    )
                    -- Event.Brocast(GameEvent.PlaySFX, 17030 + index)
                end
                local mySequence = LuaHelper.DOTweenSequence()
                mySequence:Append(faces[index].animTools.transform:DOLocalMove(toPos, 0.5))
                mySequence:AppendCallback(fun)
            end
        end
    end
end
-- 位置信息
function ShengSiDuGamePanel.Callback1094(msg)
end
function ShengSiDuGamePanel.Callback1099(msg)
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu"})
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    local uiTbl = {"Chat", "Desktop", "Dissolve", "GPS", "Hint", "Join", "Online", "PlayerInfo", "Record", "Setting"}
    for k, v in pairs(uiTbl) do
        local p = "ShengSiDu" .. v .. "Panel"
        if IsPanelActive(p) then
            Event.Brocast(GameEvent.CloseUI, p)
        end
    end
end
-- 按 userId 设置玩家头像在线/掉线视觉:跑得快协议 onlineStatus 0=在线,1=离线。
function ShengSiDuGamePanel.setPlayerOnlineVisual(userId, online)
    if not clientData or not clientData.IdToSitDownIndex then return end
    local seat = clientData.IdToSitDownIndex[userId]
    if seat == nil then return end
    if seat == 1 and players[0] and players[0].tf and players[0].tf.gameObject.activeInHierarchy then
        seat = 0
    end
    if players[seat] and players[seat].rimg_head then
        players[seat].rimg_head.color = online and Color.New(1, 1, 1, 1) or Color.New(0.45, 0.45, 0.45, 1)
    end
    -- 头像上"已掉线"标志:掉线显示,在线隐藏(除头像置灰外的文字提示)
    this.showOfflineTip(seat, not online)
end

-- 在某座位显示/隐藏"已掉线"标志:克隆座位 NickName_Txt 做黄字标签盖在头像上。
function ShengSiDuGamePanel.showOfflineTip(seat, show)
    pcall(function()
        if not players[seat] then return end
        if not show then
            if players[seat].offlineTip and players[seat].offlineTip.go then
                LuaHelper.SetActive(players[seat].offlineTip.go, false)
            end
            return
        end
        if not players[seat].tf then return end
        local t = players[seat].offlineTip
        if not t then
            local src = LuaHelper.FindRectTransform(players[seat].tf, "NickName_Txt")
            if not src then return end
            local tf = LuaHelper.CloneRectTransform(src, players[seat].tf)
            tf.localPosition = Vector3.New(0, 0, 0) -- 盖在头像中心
            tf:SetAsLastSibling()
            local txt = tf:GetComponent("Text")
            if txt then
                txt.text = "离线"
                txt.color = Color.New(1, 0.84, 0, 1) -- 黄字
                pcall(function() LuaHelper.SetTextCenter(txt) end)
            end
            t = { go = tf.gameObject, txt = txt }
            players[seat].offlineTip = t
        end
        if t.txt then t.txt.text = "离线" end
        LuaHelper.SetActive(t.go, true)
    end)
end
-- 在线/离线
function ShengSiDuGamePanel.Callback1703(msg)
    cmd_1900.request("SSD", string.format("Callback1703 在线状态广播 uid=%s otherUserId=%s onlineStatus=%s", tostring(userData.ID), tostring(msg.userId), tostring(msg.onlineStatus)))
    this.setPlayerOnlineVisual(msg.userId, msg.onlineStatus == 0)
end
-- 房间分数实时更新
function ShengSiDuGamePanel.Callback1704(msg)
    for k, v in pairs(msg.scoreInfo) do
        players[clientData.IdToSitDownIndex[v.userId]].txt_score.text = v.score
    end
end
-- 加入房间
-- 服务器时钟(跑得快):SSD_SVR_OFFSET=服务器秒-本地秒(用全局避免upvalue超限)。房间号右边显示服务器时间。
function ShengSiDuGamePanel.refreshRoomIdText()
    if txt_roomId and serverData and serverData.info_room then
        txt_roomId.text = "房间号：" .. tostring(serverData.info_room.roomId) .. "   " .. os.date("%H:%M:%S", os.time() + (SSD_SVR_OFFSET or 0))
    end
end
function ShengSiDuGamePanel.startSsdClock(serverTimeSec)
    SSD_SVR_OFFSET = (tonumber(serverTimeSec) or os.time()) - os.time()
    if SSD_CLOCK_TIMER then SSD_CLOCK_TIMER:Stop() end
    SSD_CLOCK_TIMER = Timer.New(function() this.refreshRoomIdText() end, 1, -1, false)
    SSD_CLOCK_TIMER:Start()
    this.refreshRoomIdText()
end

function ShengSiDuGamePanel.Callback1712(msg, cmd)
    if tonumber(msg.code) == 0 then
        if not (serverData) then
            serverData = {}
        end
        serverData.info_room = msg
        if not (clientData) then
            this.initClientData()
        end
        this.startSsdClock(msg.serverTime) -- 服务器时钟:房间号右边显示服务器时间
        this.refreshRoomIdText()
        txt_juShu.text =
            string.format("局数：%d/%d", serverData.info_room.currentBaNo, serverData.info_room.ruleInfo.baNum)
        -- 邀请在线人员按钮已去掉,不再显示
        -- if serverData.info_room.currentBaNo == 0 and token then
        --     LuaHelper.SetActive(Invite_Btn, true)
        -- end
        LuaHelper.SetActive(tog_dissolve, not (this.ByteHaveOne(serverData.info_room.ruleInfo.canVoice, 1)))
        -- 【需求·写死屏蔽】语音/聊天按钮一律隐藏,不受房间参数影响
        LuaHelper.SetActive(btn_voice, false)
        LuaHelper.SetActive(btn_chat, false)
        txt_roomInfoText1.text = this.GetRoomInfoParam(serverData.info_room.ruleInfo)
        txt_shengyujushunum.text = serverData.info_room.ruleInfo.baNum - serverData.info_room.currentBaNo
        clientData.mysitdown = 0 --我的座位
        for k, v in pairs(serverData.info_room.playerInfo) do
            if tonumber(v.userId) == tonumber(userData.ID) then
                clientData.mysitdown = v.sitDownIndex
                --0号座位，也就是自己进来显示的座位，1号为自己玩的时候的座位
                uiutil.UpdateRawHead(v.icon, players[0].rimg_head)
                players[0].txt_score.text = v.score
                players[0].txt_nickName.text = v.nickName
                players[0].txt_id.text = v.userId
                break
            end
        end
        clientData.IdToSitDownIndex = {}
        for k, v in pairs(serverData.info_room.playerInfo) do
            --实际显示座位
            v.sitDownIndex = this.rotateSeat(v.sitDownIndex)
            local sitDownIndex = v.sitDownIndex
            --记录位置信息
            clientData.IdToSitDownIndex[v.userId] = sitDownIndex
            --UI显示
            uiutil.UpdateRawHead(v.icon, players[sitDownIndex].rimg_head)
            players[sitDownIndex].txt_score.text = v.score
            players[sitDownIndex].txt_nickName.text = v.nickName
            players[sitDownIndex].txt_id.text = v.userId
            if players[sitDownIndex].rimg_head and v.onlineStatus ~= nil then
                players[sitDownIndex].rimg_head.color = (v.onlineStatus == 0) and Color.New(1, 1, 1, 1) or Color.New(0.45, 0.45, 0.45, 1)
            end
            LuaHelper.SetActive(players[sitDownIndex].tf, true)
            if not (serverData.roomStatus) or serverData.roomStatus == 0 then
                LuaHelper.SetActive(players[sitDownIndex].img_ready, v.status == 1)
                if sitDownIndex == 1 then
                    LuaHelper.SetActive(players[0].img_ready, v.status == 1)
                end
            end
            if sitDownIndex == 1 then
                if v.status == 0 or v.status == 1 then
                    LuaHelper.SetActive(players[1].tf, false)
                    LuaHelper.SetActive(players[0].tf, true)
                    if v.status == 0 then
                        LuaHelper.SetActive(btn_ready, true)
                    end
                else
                    LuaHelper.SetActive(players[1].tf, true)
                    LuaHelper.SetActive(players[0].tf, false)
                end
            end
        end
    end
    LuaHelper.SetActive(btn_copyRoomId, true)
    -- LuaHelper.GetGps 在本工程未绑定(C#无此方法),直接调用会报"field GetGps does not exist"中断 Callback1712。
    -- 用 pcall 保护:有该方法就调,没有就跳过(GPS 仅用于同桌定位,缺失不影响对局)。
    pcall(function() LuaHelper.GetGps(this.GetGPS) end)
    if not (cmd) and cmd ~= 1781 then
        -- 不是重连的情况下
        if #serverData.info_room.playerInfo == serverData.info_room.ruleInfo.playerNum then
            for k, v in pairs(serverData.info_room.playerInfo) do
                if v.status == 0 then
                    local index = clientData.IdToSitDownIndex[v.userId]
                    if index == 1 then
                        index = 0
                    end
                    this.updateTimer(index, 30, false)
                end
            end
        end
        local hintStr = ssdGPS.getGpsHint(serverData.info_room.playerInfo)
        if hintStr and hintStr ~= "" then
            if IsPanelActive("ShengSiDuHintPanel") then
                Event.Brocast(GameEvent.CloseUI, "ShengSiDuHintPanel")
            end
            Event.Brocast(GameEvent.ShowUI, "ShengSiDuHintPanel", {content = hintStr})
        end
    end
    print("加入房间 1712 完整~")
end
-- 加入房间(其他玩家)
function ShengSiDuGamePanel.Callback1713(msg)
    msg.sitDownIndex = this.rotateSeat(msg.sitDownIndex)
    players[msg.sitDownIndex].txt_id.text = msg.userId
    players[msg.sitDownIndex].txt_nickName.text = msg.nickName
    players[msg.sitDownIndex].txt_score.text = msg.score
    uiutil.UpdateRawHead(msg.icon, players[msg.sitDownIndex].rimg_head)
    LuaHelper.SetActive(players[msg.sitDownIndex].tf, true)
    for k, v in pairs(serverData.info_room.playerInfo) do
        if v.userId == msg.userId then
            table.remove(serverData.info_room.playerInfo, k)
            break
        end
    end
    table.insert(serverData.info_room.playerInfo, msg)
    clientData.IdToSitDownIndex[msg.userId] = msg.sitDownIndex
    if not (serverData.cards) then
        serverData.cards = {}
    end
    serverData.cards[clientData.IdToSitDownIndex[msg.userId]] = {}
    if #serverData.info_room.playerInfo == serverData.info_room.ruleInfo.playerNum then
        for k, v in pairs(serverData.info_room.playerInfo) do
            if v.status == 0 then
                local index = clientData.IdToSitDownIndex[v.userId]
                if index == 1 then
                    index = 0
                end
                if not (players[index].img_ready.gameObject.activeInHierarchy) then
                    this.updateTimer(index, 30, false)
                end
            end
        end
    end
    local hintStr = ssdGPS.getGpsHint(serverData.info_room.playerInfo)
    if hintStr and hintStr ~= "" then
        if IsPanelActive("ShengSiDuHintPanel") then
            Event.Brocast(GameEvent.CloseUI, "ShengSiDuHintPanel")
        end
        Event.Brocast(GameEvent.ShowUI, "ShengSiDuHintPanel", {content = hintStr})
    end
    print("加入房间(其他玩家) 1713 完整~")
end
-- 离开房间(自己)
function ShengSiDuGamePanel.Callback1714(msg)
    if msg.code == 0 then
        -- 退出成功:返回俱乐部牌桌列表(参考吓牌:优先 CurClubId)
        local savedClubId = serverData.info_room and serverData.info_room.clubId or 0
        local globalData = require "Common.GlobalData"
        if globalData.CurClubId and globalData.CurClubId ~= 0 then
            savedClubId = globalData.CurClubId
        end
        if not IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = savedClubId})
        end
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
        if savedClubId ~= nil and savedClubId ~= 0 then
            Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
        end
    else
        -- 已发牌进行中,服务端拒绝
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "牌局进行中，不允许退出"})
    end
end
-- 离开房间(通知全房间)
function ShengSiDuGamePanel.Callback1715(msg)
    LuaHelper.SetActive(players[clientData.IdToSitDownIndex[msg.userId]].tf, false)
    for k, v in pairs(serverData.info_room.playerInfo) do
        if v.userId == msg.userId then
            table.remove(serverData.info_room.playerInfo, k)
            break
        end
    end
    for k, v in pairs(playerTimers) do
        v:Stop()
        LuaHelper.SetActive(players[k].img_timer, false)
        if k > 0 then
            LuaHelper.SetActive(players[k].armatureName, false)
        end
    end
    print("离开房间(通知全房间) 1715 完整~")
end
--准备
function ShengSiDuGamePanel.Callback1721(msg)
    if msg.code == 0 then
        LuaHelper.SetActive(players[0].img_ready, true)
        LuaHelper.SetActive(players[1].img_ready, true)
        LuaHelper.SetActive(btn_ready, false)
    end
end
--准备
function ShengSiDuGamePanel.Callback1722(msg)
    if msg.code == 0 then
        for k, v in pairs(msg.readyInfo) do
            if v.status == 1 then
                local index = clientData.IdToSitDownIndex[v.userId]
                LuaHelper.SetActive(players[index].img_ready, true)
                LuaHelper.SetActive(players[index].img_timer, false)
                if index == 1 then
                    LuaHelper.SetActive(players[0].img_timer, false)
                    if playerTimers[0] then
                        playerTimers[0]:Stop()
                    end
                end
                if playerTimers[index] then
                    playerTimers[index]:Stop()
                end
            end
        end
    elseif msg.code == 341 then
        local nickName = ""
        for k, v in pairs(serverData.info_room.playerInfo) do
            if v.userId == msg.userId then
                nickName = v.nickName
                break
            end
        end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "玩家[" .. nickName .. "]信誉分不足，无法准备"})
    end
end
--游戏开始
function ShengSiDuGamePanel.Callback1723(msg)
    LuaHelper.SetActive(btn_copyRoomId, false)
    LuaHelper.SetActive(players[0].tf, false)
    LuaHelper.SetActive(players[1].tf, true)
    LuaHelper.SetActive(Invite_Btn, false)
    serverData.lastOutCards = {}
    -- 每局开始(发牌前)清掉上一局残留的 出牌/提示/不出 按钮 + 各家计时/要不起文案。
    -- 修复:上一局最后单张自动打出时,对家会冒出提示+出牌按钮,这些按钮残留到下一局→双方都有按钮,
    -- 对家点到失效按钮就报错。清空后由本局 6751(优先出牌人)/6732 重新判定该把按钮给谁。
    LuaHelper.SetActive(btn_tip, false)
    LuaHelper.SetActive(btn_notPut, false)
    LuaHelper.SetActive(btn_put, false)
    for i = 1, 4 do
        if players[i] and players[i].img_timer then LuaHelper.SetActive(players[i].img_timer, false) end
    end
    if serverData.info_room.ruleInfo.canVoice == 1 then
        LuaHelper.SetActive(tog_dissolve, false)
    end
end
--出牌(自己)
function ShengSiDuGamePanel.Callback1731(msg)
    if msg and msg.outErrorCode and msg.outErrorCode == -3 then
        LuaHelper.SetActive(btn_put, true)
    end
    print("出牌(自己) 1731 完整~")
    -- 成功回包:清空逻辑动作槽。失败保留 id,同牌重试仍命中服务端幂等。
    if msg and tonumber(msg.code) == 0 then
        ssdClearPlayPending()
    end
    -- 只有 -12(不存在的手牌)才是真正的手牌不同步,需要重新拉取全量纠错。
    -- -1(小于目标牌)/-9(非法操作) 都是正常的出牌被拒,提示已由 6731.lua 弹出,
    -- 这里绝不能再触发 1795 重连纠错,否则会把整手牌清空(牌就没了)。
    if 0 ~= msg.code and msg.outErrorCode == -12 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content ="手牌纠错中"});
        cmd_1795.request()
    end
end
--出牌(广播)
function ShengSiDuGamePanel.Callback1732(msg)
    if ssdGate:QueueLatest(msg) then
        cmd_1900.request("SSD", string.format("Callback1732 重连期间到达,先缓存 uid=%s fromUserId=%s", tostring(userData.ID), tostring(msg.fromUserId)))
        return
    end
    if tonumber(msg.fromUserId) == tonumber(userData.ID) then
        LuaHelper.SetActive(btn_tip, false)
        LuaHelper.SetActive(btn_notPut, false)
        LuaHelper.SetActive(btn_put, false)
        -- 广播落地也视为动作已确认(防只收到广播未收到 6731 ack 的情况)
        ssdClearPlayPending()
    end
    local sex = 1
    for k, v in pairs(serverData.info_room.playerInfo) do
        if msg.fromUserId == v.userId then
            sex = v.sex + 1
            break
        end
    end
    local sdloc = msg
    sdloc.userId = msg.fromUserId
    serverData.lastOutCards = serverData.lastOutCards or {}
    table.insert(serverData.lastOutCards, sdloc)
    local playFun = function()
        if msg.actionType == 0 then
            --不要
        elseif msg.actionType == 1 then
            --要不起:声音 + 在该玩家座位显示"要不起"文案
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 43)
            this.showNoPutTip(clientData.IdToSitDownIndex[msg.fromUserId])
        elseif msg.actionType == 11 then
            --一张
            local num = tonumber(msg.tobeCardIds) % 100
            local sourId = 0
            if num > 2 then
                sourId = num - 2
            elseif num == 1 then
                sourId = 12
            elseif num == 2 then
                sourId = 13
            end
            if sourId < 10 then
                Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 0 .. sourId)
            else
                Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. sourId)
            end
        elseif msg.actionType == 21 then
            --对子
            local num = tonumber(string.split(msg.tobeCardIds, ",")[1]) % 100
            local sourId = 0
            if num > 2 then
                sourId = num + 13
            elseif num == 1 then
                sourId = 27
            elseif num == 2 then
                sourId = 28
            end
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. sourId)
        elseif msg.actionType == 22 then
            --连对
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 30)
        elseif msg.actionType == 31 then
            --3带2
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 33)
        elseif msg.actionType == 41 then
            --顺子
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 29)
        elseif msg.actionType == 51 then
            --飞机(三带2)
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 37)
        elseif msg.actionType == 52 then
            --飞机(四带3)
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 37)
        elseif msg.actionType == 61 then
            --四带3
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 35)
        elseif msg.actionType == 71 then
            --炸弹
            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 40)
        end
    end
    local userId
    if msg.tobeCardIds and msg.tobeCardIds ~= "" and msg.tobeCardIds ~= "0" then
        userId = msg.fromUserId
        Event.Brocast(GameEvent.PlaySFX, 31002)
        local cardIdsTemp
        if msg.mainCardIds then
            cardIdsTemp = msg.mainCardIds
            if msg.attachedCardIds and msg.attachedCardIds ~= "" then
                cardIdsTemp = cardIdsTemp .. "," .. msg.attachedCardIds
            end
        else
            cardIdsTemp = msg.tobeCardIds
        end
        local tobeCardIds = string.split(cardIdsTemp, ",")
        local pokerIndex = 1
        local putPokers = {}
        local putPokerIndexs = {}
        for k, v in pairs(serverData.info_card) do
            if tonumber(v.userId) == tonumber(msg.fromUserId) then
                local hCount = tonumber(v.handCardSize) - #tobeCardIds
                if hCount < 0 then hCount = 0 end
                v.handCardSize = hCount
                break
            end
        end
        if tonumber(msg.fromUserId) ~= tonumber(userData.ID) then
            -- 其他玩家出牌
            local ok, err = pcall(function()
                local index = clientData.IdToSitDownIndex[msg.fromUserId]
                for k, v in pairs(tobeCardIds) do
                    while clientData.pokers[index][pokerIndex] and clientData.pokers[index][pokerIndex].state == 2 do
                        pokerIndex = pokerIndex + 1
                    end
                    if pokerIndex == serverData.info_room.ruleInfo.cardNum + 1 then
                        print("不存在的下标：" .. pokerIndex)
                    end
                    clientData.pokers[index][pokerIndex].state = 2
                    local pokerImageTemp = players[index].pokers[pokerIndex]
                    if not (serverData.cards[index]) then
                        serverData.cards[index] = {}
                    end
                    serverData.cards[index][pokerIndex] = tonumber(v)
                    if tonumber(v) == tonumber(serverData.firstOutCardId) then
                        LuaHelper.SetActive(pokerImageTemp.img_image, true)
                    end
                    table.insert(putPokers, pokerImageTemp.img_poker)
                    table.insert(putPokerIndexs, pokerIndex)
                end
                uiutil.UpdateSprites(tobeCardIds, putPokers, uiutil.Tiles)
                for k, v in pairs(putPokers) do
                    LuaHelper.SetActive(v, true)
                end
                this.movePokers(index, putPokerIndexs)
            end)
            if not ok then
                print("1732 其他玩家出牌逻辑异常，已被捕获跳过，异常信息:" .. tostring(err))
            end
        else
            -- 自己出牌
            -- 【Bug2修复③】当 serverData.cards[1] 里找不到要出的牌时(重连快照已先于6732扣除),
            -- removecards 为空，正常情况下 newcards1==cards[1](手牌张数不变)，UI不更新。
            -- 兜底：若找不到任何牌，说明快照已是正确状态，跳过图片移动，只刷新手牌数UI。
            local ok, err = pcall(function()
                local mypokersImg = {}
                local newcards1 = {}
                local removecards = {}
                for k, v in pairs(tobeCardIds) do
                    for k2, v2 in pairs(serverData.cards[1]) do
                        if tonumber(v) == tonumber(v2) then
                            if clientData.pokers[1][k2] then
                                clientData.pokers[1][k2].state = 2
                            end
                            table.insert(putPokerIndexs, k2)
                            table.insert(removecards, k2)
                            break
                        end
                    end
                end
                for k2, v2 in pairs(serverData.cards[1]) do
                    local remove = false
                    for k, v in pairs(removecards) do
                        if k2 == v then
                            remove = true
                            break
                        end
                    end
                    if not (remove) then
                        newcards1[k2] = v2
                    end
                end
                serverData.cards[1] = newcards1
                for i = 1, serverData.info_room.ruleInfo.cardNum do
                    if serverData.cards[1][i] then
                        table.insert(mypokersImg, players[1].pokers[i].img_poker)
                        if clientData.pokers[1][i] then
                            clientData.pokers[1][i].state = 0
                        end
                    end
                end
                for i = serverData.info_room.ruleInfo.cardNum + 1, 16 do
                    if serverData.cards[1][i] then
                        if clientData.pokers[1][i] then
                            clientData.pokers[1][i].state = 2
                        end
                    end
                end
                if #putPokerIndexs > 0 then
                    this.movePokers(1, putPokerIndexs)
                end
                this.clearUpPoker(mypokersImg)
                tip1 = 1
            end)
            if not ok then
                print("1732 自己出牌逻辑执行异常, 已被兜底捕获并跳过, 异常信息:" .. tostring(err))
            end
        end
        if not (clientData.lastPokers) then
            clientData.lastPokers = {}
        end
        clientData.lastPokers.seat = clientData.IdToSitDownIndex[msg.fromUserId]
    end
    -- 轮到我:
    --   · 首出/自由出(牌权回到自己) → 必须出,无论提示能否算出都要显示"出牌"(否则会出现没按钮没法打牌的bug)。
    --   · 跟牌且能压 → 显示出牌+提示(非硬管再显示"不出")。
    --   · 跟牌压不过 → 不显示按钮也不起倒计时,服务端会延迟自动"要不起"。
    -- 对家把最后一张打完(出完牌,本小局结束),即使服务端把出牌权回到我这,也不该显示提示/出牌按钮
    local fromFinished = false
    for k, v in pairs(serverData.info_card) do
        if v.userId == msg.fromUserId and v.handCardSize and v.handCardSize <= 0 then
            fromFinished = true
            break
        end
    end
    local iCanAct = true
    if tonumber(msg.nextUserId) == tonumber(userData.ID) and not fromFinished then
        this.toTipPoker()
        local leading
        if msg.isFreeOut ~= nil then
            leading = (tonumber(msg.isFreeOut) == 1)
        else
            leading = not (clientData.lastPokers and clientData.lastPokers.seat and clientData.lastPokers.seat ~= 1)
        end
        local canFollow
        if msg.nextCanFollow ~= nil then
            canFollow = (tonumber(msg.nextCanFollow) == 1)
        else
            canFollow = (tipPoker.length() > 0)
        end
        if msg.nextCanFollow and msg.nextCanFollow == 0 then
            iCanAct = false
        end
        if leading then
            iCanAct = true
            LuaHelper.SetActive(btn_put, true)
            if tipPoker.length() > 0 then
                LuaHelper.SetActive(btn_tip, true)
            end
        elseif canFollow then
            iCanAct = true
            LuaHelper.SetActive(btn_put, true)
            -- tipPoker 仅决定"提示"按钮是否高亮可用;能否出牌已由 canFollow 权威决定。
            -- 即便本地 tipPoker 算空(重连状态不全),也显示出牌按钮让玩家手动选牌出,服务端 6731 会校验。
            if tipPoker.length() > 0 then
                LuaHelper.SetActive(btn_tip, true)
            end
            if not this.isYingCall() then
                LuaHelper.SetActive(btn_notPut, true)
            end
        end
    end
    -- 只有"轮到别人"或"轮到我且我能出"才起倒计时;轮到我但压不过时不起(服务端延迟自动要不起);对家出完牌本局已结束,不再起倒计时
    if not fromFinished and (tonumber(msg.nextUserId) ~= tonumber(userData.ID) or iCanAct) then
        this.updateTimer(clientData.IdToSitDownIndex[msg.nextUserId], 15)
    end
    if msg.actionType == 22 then
        this.liandui()
    elseif msg.actionType == 41 then
        this.shunzi()
    elseif msg.actionType == 51 or msg.actionType == 52 then
        this.plane()
    elseif msg.actionType == 71 then
        this.bomb()
    end
    this.updateCardNum(nil, userId, sex)
    playFun()
    print("出牌(广播) 1732 完整~")
end
-- 解散
function ShengSiDuGamePanel.Callback1741(msg)
    cmd_1742.request(1)
end
-- 解散投票情况
function ShengSiDuGamePanel.Callback1742(msg)
end
-- 解散投票情况
function ShengSiDuGamePanel.Callback1743(msg, dissolveTime)
    if not (IsPanelActive("ShengSiDuDissolvePanel")) then
        Event.Brocast(
            GameEvent.ShowUI,
            "ShengSiDuDissolvePanel",
            {msg = msg, playerInfo = serverData.info_room.playerInfo, dissolveTime = dissolveTime}
        )
    end
end
-- 解散结果
function ShengSiDuGamePanel.Callback1744(msg)
    if IsPanelActive("ShengSiDuDissolvePanel") then
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuDissolvePanel")
    end
    if msg.disband == 1 then
        if IsPanelActive("ShengSiDuRecordPanel") then
            Event.Brocast(GameEvent.CloseUI, "ShengSiDuRecordPanel")
        end
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = serverData.info_room.clubId})
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    end
end
--优先出牌人
function ShengSiDuGamePanel.Callback1751(msg)
    for i = 1, 4 do
        LuaHelper.SetActive(players[i].img_ready, false)
        for j = 1, serverData.info_room.ruleInfo.cardNum do
            LuaHelper.SetActive(players[i].pokers[j].img_image, false)
            if i ~= 1 then
                LuaHelper.SetActive(players[i].pokers[j].img_poker, false)
            end
        end
        LuaHelper.SetActive(players[i].obj_Pokers, true)
    end
    serverData.firstOutCardId = msg.RESULT.firstOutCardId
    if tonumber(msg.RESULT.userId) == tonumber(userData.ID) then
        --自己出牌
        LuaHelper.SetActive(btn_put, true)
        LuaHelper.SetActive(btn_notPut, false)
        -- 首出牌型标记
        for k, v in pairs(serverData.cards[1]) do
            if tonumber(v) == serverData.firstOutCardId then
                LuaHelper.SetActive(players[1].pokers[k].img_image, true)
                break
            end
        end
    end
    this.updateTimer(clientData.IdToSitDownIndex[msg.RESULT.userId], 15)
    --清理结算分数
    for i = 1, 4 do
        LuaHelper.SetActive(players[i].txt_addScore, false)
        LuaHelper.SetActive(players[i].txt_subScore, false)
    end
    print("优先出牌人 1751 完整~")
    if tonumber(msg.RESULT.userId) == tonumber(userData.ID) then
        this.toTipPoker(serverData.firstOutCardId)
        LuaHelper.SetActive(btn_tip, true)
    end
end
--发牌(通知自己)
function ShengSiDuGamePanel.Callback1752(msg)
    if not (serverData.cards) then
        serverData.cards = {}
    end
    serverData.cards[1] = string.split(msg.handCards, ",")
    this.sort(serverData.cards[1], true)
    local pokersImages = {}
    local sprites = {}
    for k, v in pairs(serverData.cards[1]) do
        table.insert(pokersImages, players[1].pokers[k].img_poker)
        LuaHelper.SetActive(players[1].pokers[k].img_poker, false)
        table.insert(sprites, v)
        clientData.pokers[1][k].state = 0
    end
    uiutil.UpdateSprites(sprites, pokersImages, uiutil.Tiles)
    this.clearUpPoker(pokersImages)
    LuaHelper.SetActive(players[1].obj_Pokers, true)
    for i = 1, 4 do
        for k, v in pairs(clientData.pokers[i]) do
            v.state = 0
        end
    end
    this.showMyCard(pokersImages)
    print("发牌(通知自己) 1752 完整~")
end
--发牌(通知全房间)
function ShengSiDuGamePanel.Callback1753(msg)
    if not (clientData.lastPokers) then
        clientData.lastPokers = {}
    end
    clientData.lastPokers.pokers = {}
    serverData.info_room.currentBaNo = msg.currentBaNo
    txt_juShu.text = string.format("局数：%d/%d", serverData.info_room.currentBaNo, serverData.info_room.ruleInfo.baNum)
    txt_shengyujushunum.text = serverData.info_room.ruleInfo.baNum - serverData.info_room.currentBaNo
    local pokersImages = {}
    serverData.info_card = {}
    for k, v in pairs(msg.fapaiInfo) do
        if tonumber(v.userId) ~= tonumber(userData.ID) then
            for k2, v2 in pairs(players[clientData.IdToSitDownIndex[v.userId]].pokers) do
                table.insert(pokersImages, v2.img_poker)
            end
            LuaHelper.SetActive(players[clientData.IdToSitDownIndex[v.userId]].obj_Pokers, true)
        end
        local ic = {userId = v.userId, handCardSize = v.handCardsNum}
        table.insert(serverData.info_card, ic)
    end
    uiutil.UpdateSpritesToAImage("520", pokersImages, uiutil.Tiles)
    this.updateCardNum()
    print("发牌(通知全房间) 1752 完整~")
end
-- 小结算
function ShengSiDuGamePanel.Callback1761(msg)
    for k, v in pairs(msg.userScoreInfo) do
        -- 累计总分更新到头像下方分数框(totalScore=本局后的累计分);同时同步到 playerInfo
        local seatIdx = clientData.IdToSitDownIndex[v.userId]
        if seatIdx and v.totalScore ~= nil then
            if players[seatIdx] and players[seatIdx].txt_score then
                players[seatIdx].txt_score.text = v.totalScore
            end
            if seatIdx == 1 and players[0] and players[0].txt_score then
                players[0].txt_score.text = v.totalScore
            end
            for _, pi in pairs(serverData.info_room.playerInfo) do
                if pi.userId == v.userId then
                    pi.score = v.totalScore
                    break
                end
            end
        end
        if v.score > 0 then
            players[clientData.IdToSitDownIndex[v.userId]].txt_addScore.text = "+" .. v.score
            LuaHelper.SetActive(players[clientData.IdToSitDownIndex[v.userId]].txt_addScore, true)
            if tonumber(v.userId) == tonumber(userData.ID) then
                Event.Brocast(GameEvent.PlaySFX, 31004)
            end
        elseif v.score == 0 then
            players[clientData.IdToSitDownIndex[v.userId]].txt_addScore.text = tostring(v.score)
            LuaHelper.SetActive(players[clientData.IdToSitDownIndex[v.userId]].txt_addScore, true)
        else
            players[clientData.IdToSitDownIndex[v.userId]].txt_subScore.text = tostring(v.score)
            LuaHelper.SetActive(players[clientData.IdToSitDownIndex[v.userId]].txt_subScore, true)
            if tonumber(v.userId) == tonumber(userData.ID) then
                Event.Brocast(GameEvent.PlaySFX, 31003)
            end
        end
    end

    -- 优化4:小局结算后不再显示"准备"按钮(只有第一局需要准备,后续每局服务端自动开始)
    LuaHelper.SetActive(btn_ready, false)
    if msg.chuntianStatus == 1 then
        this.spring()
    end
    this.updateCardNum(0)
    if msg.guanmenList and #msg.guanmenList > 0 then
        this.spring()
    end
    print("小结算，牌=" .. getTableString(serverData.info_card))
end
-- 摊开手牌
function ShengSiDuGamePanel.Callback1762(msg)
    local images = {}
    local sprites = {}
    for k, v in pairs(msg.handCards_info) do
        local index = clientData.IdToSitDownIndex[v.userId]
        if
            not (clientData.lastPokers and clientData.lastPokers.seat and clientData.lastPokers.seat == index) and
                index ~= 1
         then
            if v.handCards ~= "" then
                v.handCards = string.split(v.handCards, ",")
            else
                v.handCards = {}
            end
            local leftPokerPosition = {}
            if index == 1 then
                leftPokerPosition.x = -(#v.handCards - 1) * 26.5 + 874
                leftPokerPosition.y = 228
            elseif index == 2 then
                leftPokerPosition.x = -(#v.handCards - 1) * 53 - 146
                leftPokerPosition.y = 0
            elseif index == 3 then
                leftPokerPosition.x = -(#v.handCards - 1) * 26.5
                leftPokerPosition.y = -230
            else
                leftPokerPosition.x = 146
                leftPokerPosition.y = 0
            end
            for i = 1, serverData.info_room.ruleInfo.cardNum do
                clientData.pokers[index][i].state = 2
                if i <= #v.handCards then
                    players[index].pokers[i].img_poker.transform.sizeDelta = {x = 119, y = 164}
                    players[index].pokers[i].img_poker.transform.localPosition = {
                        x = leftPokerPosition.x + 53 * (i - 1),
                        y = leftPokerPosition.y,
                        z = 0
                    }
                    LuaHelper.SetActive(players[index].pokers[i].img_image, false)
                    LuaHelper.SetActive(players[index].pokers[i].img_poker, true)
                    table.insert(images, players[index].pokers[i].img_poker)
                    table.insert(sprites, v.handCards[i])
                else
                    LuaHelper.SetActive(players[index].pokers[i].img_poker, false)
                end
            end
        end
    end
    uiutil.UpdateSprites(sprites, images, uiutil.Tiles)
    for i = 1, 4 do
        LuaHelper.SetActive(players[i].obj_Pokers, true)
    end
    print("摊开手牌 1762 完整~")
end
-- 总结算
function ShengSiDuGamePanel.Callback1764(msg)
    LuaHelper.SetActive(LuaHelper.FindComponent(transform, "Black_Img", "Image"), true)
    local func = function()
        Event.Brocast(
            GameEvent.ShowUI,
            "ShengSiDuRecordPanel",
            {
                msg = msg,
                clubId = serverData.info_room.clubId,
                bigWinnerMinScore = serverData.info_room.ruleInfo.bigWinnerMinScore
            }
        )
    end
    local timer = Timer.New(func, 3, 1, false)
    timer:Start()
end
-- 自动销毁房间
function ShengSiDuGamePanel.Callback1771(msg)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = serverData.info_room.clubId})
end
-- 重连纠错重试标记：1781手牌缺失时只自动请求一次1795，避免无限循环
function ShengSiDuGamePanel.NormalizeCardList(value)
    local result = {}
    if value == nil or value == "" or value == "0" then
        return result
    end
    if type(value) == "string" then
        for _, val in pairs(string.split(value, ",")) do
            local card = tonumber(val)
            if card and card ~= 0 then
                table.insert(result, card)
            end
        end
    elseif type(value) == "table" then
        for _, val in pairs(value) do
            local card = tonumber(val)
            if card and card ~= 0 then
                table.insert(result, card)
            end
        end
    else
        local card = tonumber(value)
        if card and card ~= 0 then
            table.insert(result, card)
        end
    end
    return result
end

function ShengSiDuGamePanel.IsSelfInfoCard(info)
    return info and tonumber(info.userId) == tonumber(userData.ID)
end

function ShengSiDuGamePanel.GetOutCardIds(outInfo)
    if not outInfo then
        return {}
    end
    local cardIdsTemp = nil
    if outInfo.mainCardIds and tostring(outInfo.mainCardIds) ~= "" and tostring(outInfo.mainCardIds) ~= "0" then
        cardIdsTemp = tostring(outInfo.mainCardIds)
        if outInfo.attachedCardIds and tostring(outInfo.attachedCardIds) ~= "" and tostring(outInfo.attachedCardIds) ~= "0" then
            cardIdsTemp = cardIdsTemp .. "," .. tostring(outInfo.attachedCardIds)
        end
    else
        cardIdsTemp = outInfo.tobeCardIds
    end
    return this.NormalizeCardList(cardIdsTemp)
end

function ShengSiDuGamePanel.FindLatestRealOut(lastOutCards)
    if not lastOutCards then
        return nil, {}
    end
    for i = #lastOutCards, 1, -1 do
        local outInfo = lastOutCards[i]
        local cards = this.GetOutCardIds(outInfo)
        if outInfo and tonumber(outInfo.actionType or 0) > 1 and #cards > 0 then
            return outInfo, cards
        end
    end
    return nil, {}
end

function ShengSiDuGamePanel.RenderReconnectCards(reconnectCmd)
    serverData.cards = {}
    serverData.info_card = serverData.info_card or {}
    local cardNum = tonumber(serverData.info_room.ruleInfo.cardNum) or 16
    local myPokersImages = {}
    local mySprites = {}
    local allPokersImages = {}
    local allSprites = {}
    local firstPut = nil
    local selfInfo = nil
    local selfHandCards = {}

    print("<color=#39C5BB>==============重连设置牌==============</color>")
    for k, v in pairs(serverData.info_card) do
        local seatIdx = clientData.IdToSitDownIndex[v.userId]
        if seatIdx and players[seatIdx] then
            serverData.cards[seatIdx] = {}
            local handCardSize = tonumber(v.handCardSize) or 0
            if this.IsSelfInfoCard(v) then
                selfInfo = v
                local handCards = this.NormalizeCardList(v.handCards)
                selfHandCards = handCards
                v.handCards = handCards
                if #handCards > 0 then
                    this.sort(handCards, true)
                    local startIdx = cardNum + 1 - #handCards
                    local hIdx = 1
                    for i = startIdx, cardNum do
                        serverData.cards[seatIdx][i] = handCards[hIdx]
                        if tonumber(handCards[hIdx]) == tonumber(serverData.firstOutCardId) then
                            LuaHelper.SetActive(players[seatIdx].pokers[i].img_image, true)
                            firstPut = serverData.firstOutCardId
                        end
                        hIdx = hIdx + 1
                    end
                    for i = startIdx, cardNum do
                        table.insert(myPokersImages, players[seatIdx].pokers[i].img_poker)
                        table.insert(mySprites, tostring(serverData.cards[seatIdx][i]))
                        clientData.pokers[seatIdx][i].state = 0
                    end
                    for i = 1, startIdx - 1 do
                        if clientData.pokers[seatIdx][i] then
                            clientData.pokers[seatIdx][i].state = 2
                        end
                    end
                end
            else
                for i = 1, handCardSize do
                    if players[seatIdx].pokers[i] then
                        table.insert(allPokersImages, players[seatIdx].pokers[i].img_poker)
                        table.insert(allSprites, "520")
                        clientData.pokers[seatIdx][i].state = 0
                    end
                end
                for i = handCardSize + 1, cardNum do
                    if clientData.pokers[seatIdx][i] then
                        clientData.pokers[seatIdx][i].state = 2
                    end
                end
            end
            LuaHelper.SetActive(players[seatIdx].obj_Pokers, true)
        end
    end

    if selfInfo and tonumber(selfInfo.handCardSize or 0) > 0 and #selfHandCards == 0 then
        if reconnectCmd == 1781 and not reconnectFixTried then
            reconnectFixTried = true
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "手牌纠错中"})
            cmd_1795.request()
            return false, nil
        end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "重连手牌数据异常，请重新进入房间"})
        this.BackToHallAfterReconnectFail()
        return false, nil
    end
    reconnectFixTried = false

    uiutil.UpdateSprites(allSprites, allPokersImages, uiutil.Tiles)
    for _, img in pairs(allPokersImages) do LuaHelper.SetActive(img, true) end
    -- 自己手牌:直接激活+排版,不用showMyCard异步Timer(重连应立即显示,与旧版一致)
    uiutil.UpdateSprites(mySprites, myPokersImages, uiutil.Tiles)
    for _, img in pairs(myPokersImages) do LuaHelper.SetActive(img, true) end
    this.clearUpPoker(myPokersImages)
    return true, firstPut
end

function ShengSiDuGamePanel.RenderReconnectLastOut()
    print("<color=#39C5BB>==============重连显示出牌==============</color>")
    local outInfo, outCards = this.FindLatestRealOut(serverData.lastOutCards)
    if not outInfo or #outCards == 0 then
        clientData.lastPokers = clientData.lastPokers or {seat = nil, pokers = {}}
        return
    end
    local outUserId = outInfo.userId or outInfo.fromUserId
    local seatIdx = clientData.IdToSitDownIndex[outUserId]
    if not seatIdx or not players[seatIdx] then
        return
    end
    serverData.cards[seatIdx] = serverData.cards[seatIdx] or {}
    local infoCard = nil
    for _, v in pairs(serverData.info_card or {}) do
        if tonumber(v.userId) == tonumber(outUserId) then
            infoCard = v
            break
        end
    end
    local cardNum = tonumber(serverData.info_room.ruleInfo.cardNum) or 16
    local handCardSize = tonumber(infoCard and infoCard.handCardSize or 0) or 0
    local startIdx
    if seatIdx == 1 then
        local selfHandCount = 0
        if serverData.cards[1] then
            for _, card in pairs(serverData.cards[1]) do
                if card then selfHandCount = selfHandCount + 1 end
            end
        end
        startIdx = cardNum + 1 - selfHandCount - #outCards
    else
        startIdx = handCardSize + 1
        if startIdx + #outCards - 1 > cardNum then
            startIdx = cardNum - #outCards + 1
        end
    end
    if startIdx < 1 then startIdx = 1 end

    local pokersImages = {}
    local sprites = {}
    local moveIds = {}
    for i = 1, #outCards do
        local idx = startIdx + i - 1
        if idx <= cardNum and players[seatIdx].pokers[idx] then
            serverData.cards[seatIdx][idx] = outCards[i]
            table.insert(pokersImages, players[seatIdx].pokers[idx].img_poker)
            table.insert(sprites, tostring(outCards[i]))
            table.insert(moveIds, idx)
            if tonumber(outCards[i]) == tonumber(serverData.firstOutCardId) then
                LuaHelper.SetActive(players[seatIdx].pokers[idx].img_image, true)
            end
        end
    end
    for _, img in pairs(pokersImages) do LuaHelper.SetActive(img, true) end
    uiutil.UpdateSprites(sprites, pokersImages, uiutil.Tiles)
    this.movePokers(seatIdx, moveIds)
    -- 记录最后出牌信息(旧版在重连中设置,用于后续出牌比较)
    clientData.lastPokers = {seat = seatIdx, pokers = {}}
    for i = 1, #outCards do
        local idx = startIdx + i - 1
        if idx <= cardNum and players[seatIdx].pokers[idx] then
            table.insert(clientData.lastPokers.pokers, {
                img_poker = players[seatIdx].pokers[idx].img_poker,
                index = idx
            })
        end
    end
end

function ShengSiDuGamePanel.ReconnectTurnSeconds()
    -- 重连倒计时优先用服务端墙钟 actionEndAt / countdown,禁止写死15导致与托管脱节
    local endAt = tonumber(serverData and serverData.actionEndAt)
    if endAt and endAt > 0 then
        local nowMs = tonumber(serverData.serverTimeMs) or tonumber(serverData.currentTime) or 0
        local remain = math.floor((endAt - nowMs) / 1000 + 0.5)
        if remain < 1 then remain = 1 end
        if remain > 15 then remain = 15 end
        return remain
    end
    local c = tonumber(serverData and serverData.countdown)
    if c and c > 0 then
        if c < 1 then c = 1 end
        if c > 15 then c = 15 end
        return c
    end
    return 15
end

function ShengSiDuGamePanel.RestoreReconnectState(firstPut)
    if serverData.roomStatus ~= 0 then
        LuaHelper.SetActive(players[1].tf, true)
        LuaHelper.SetActive(players[0].tf, false)
    end
    print("<color=#39C5BB>==============重连设置首出==============</color>")
    if serverData.currentBaNo > 0 and serverData.playStatus > 0 and tonumber(serverData.nextUserId) == tonumber(userData.ID) then
        LuaHelper.SetActive(btn_notPut, not this.isYingCall())
        LuaHelper.SetActive(btn_tip, false)
        LuaHelper.SetActive(btn_put, true)
    end
    print("<color=#39C5BB>==============重连其他设置==============</color>")
    xpcall(
        function()
            if serverData.nextUserId and serverData.nextUserId > 0 and clientData.IdToSitDownIndex[serverData.nextUserId] then
                this.updateTimer(clientData.IdToSitDownIndex[serverData.nextUserId], this.ReconnectTurnSeconds())
            end
            if serverData.info_vote then
                local dissolveTime = serverData.currentTime - serverData.info_vote.applyVoteTime
                dissolveTime = dissolveTime / 1000
                dissolveTime = dissolveTime - dissolveTime % 1
                dissolveTime = 180 - dissolveTime
                this.Callback1743(serverData.info_vote, dissolveTime)
            end
            this.updateCardNum()
            if serverData.info_room.currentBaNo == 0 and #serverData.info_room.playerInfo == serverData.info_room.ruleInfo.playerNum then
                local lastJoinTime = 0
                for k, v in pairs(serverData.info_room.playerInfo) do
                    if v.joinTime > lastJoinTime then
                        lastJoinTime = v.joinTime
                    end
                end
                local uptime = serverData.currentTime - lastJoinTime
                uptime = uptime / 1000
                uptime = uptime - uptime % 1
                uptime = 30 - uptime
                for k, v in pairs(serverData.info_room.playerInfo) do
                    if v.status == 0 then
                        local index = clientData.IdToSitDownIndex[v.userId]
                        if index == 1 then
                            index = 0
                        end
                        this.updateTimer(index, uptime, false)
                    end
                end
            end
            if serverData.currentBaNo > 0 and serverData.playStatus > 0 and tonumber(serverData.nextUserId) == tonumber(userData.ID) then
                this.toTipPoker(firstPut)
                if tipPoker.length() > 0 then
                    LuaHelper.SetActive(btn_tip, true)
                end
                tip1 = 1
            end
        end,
        function()
            print(debug.traceback())
        end
    )
    if serverData.info_room.ruleInfo.canVoice == 1 then
        LuaHelper.SetActive(tog_dissolve, false)
    end
end

function ShengSiDuGamePanel.ApplyReconnectSnapshot(msg, reconnectCmd)
    if msg.code == 0 then
        if not msg.info_room or not msg.info_room.ruleInfo or not msg.info_room.playerInfo then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "重连数据异常，请重新进入房间"})
            this.BackToHallAfterReconnectFail()
            return
        end
        serverData = msg
        this.initClientData()
        this.ResetForReconnect()
        serverData.info_room.code = 0
        this.Callback1712(serverData.info_room, reconnectCmd)
        LuaHelper.SetActive(btn_copyRoomId, msg.roomStatus == 0)
        local ok, firstPut = this.RenderReconnectCards(reconnectCmd)
        if not ok then
            return
        end
        this.RenderReconnectLastOut()
        this.RestoreReconnectState(firstPut)
    elseif msg.code == 119 then
        local function func()
            this.BackToHallAfterReconnectFail()
        end
        local reconnectTimer = Timer.New(func, 1, 1, false)
        reconnectTimer:Start()
    elseif msg.code and msg.code ~= 0 then
        this.BackToHallAfterReconnectFail()
    end
end

-- 重新连接
function ShengSiDuGamePanel.Callback1781(msg)
    cmd_1900.request("SSD", string.format("Callback1781 收到响应 uid=%s code=%s", tostring(userData.ID), tostring(msg.code)))
    if tonumber(msg.code) == 0 then
        serverData = msg
        serverData.lastOutCards = serverData.lastOutCards or {}
        -- pokersImages/sprites/firstPut 提到最外层:哪怕下面第1/2/3步中途抛异常,
        -- 收尾阶段(务必执行块)仍要能引用到它们已经积累的部分结果。
        local pokersImages = {}
        local sprites = {}
        local firstPut = nil
        local skipUIRestore = false
        local isWaitingFor1795 = false
        local ok, errMsg = xpcall(function()
            this.initClientData()
            clientData = nil -- 强制重建
            -- 断线前残留的准备/语音/手牌等UI状态先清空,避免与快照重建的新状态叠加
            this.ResetForReconnect()
            -- 第1步:用 info_room 完整重建房间/玩家信息(与 ShowViewByArgs 正常进房一致)
            if msg.info_room then
                this.Callback1712(msg.info_room, 1781)
            end
            LuaHelper.SetActive(btn_copyRoomId, msg.roomStatus == 0)
            -- 第二步:恢复牌面+出牌(与旧版 lua_src Callback1781 一样)
            serverData.cards = {}
            local selfHandCardSize = 0
            local selfHandCardsOk = true
            if serverData.info_card then
                for k, v in pairs(serverData.info_card) do
                    local seatIdx = clientData.IdToSitDownIndex[v.userId]
                    if seatIdx and players[seatIdx] then
                        serverData.cards[seatIdx] = {}
                        -- 【优化】原地覆盖:先清空该座位16张牌(牌面img_poker/首出标记img_image),
                        -- 再由下面按快照 handCards 重新填充。替代旧版 ResetForReconnect 一次性全藏,
                        -- 使重连时牌桌骨架与牌面不消失,只做原地刷新,避免闪屏/卡顿与异常时的永久空白。
                        for j = 1, 16 do
                            LuaHelper.SetActive(players[seatIdx].pokers[j].img_poker, false)
                            LuaHelper.SetActive(players[seatIdx].pokers[j].img_image, false)
                        end
                        if tonumber(v.userId) == tonumber(userData.ID) then
                            selfHandCardSize = tonumber(v.handCardSize) or 0
                        end
                        if v.handCards and v.handCards ~= "" then
                            local vhandCards = string.split(v.handCards, ",")
                            v.handCards = {}
                            for key, value in pairs(vhandCards) do
                                table.insert(v.handCards, tonumber(value))
                            end
                            this.sort(v.handCards, true)
                            local handCardsIndex = 1
                            local cardNum = serverData.info_room.ruleInfo.cardNum
                            for i = cardNum + 1 - #v.handCards, cardNum do
                                serverData.cards[seatIdx][i] = v.handCards[handCardsIndex]
                                if v.handCards[handCardsIndex] == serverData.firstOutCardId then
                                    LuaHelper.SetActive(players[seatIdx].pokers[i].img_image, true)
                                    firstPut = serverData.firstOutCardId
                                end
                                LuaHelper.SetActive(players[seatIdx].pokers[i].img_poker, true)
                                handCardsIndex = handCardsIndex + 1
                            end
                        end
                        for i = 1, serverData.info_room.ruleInfo.cardNum do
                            if i >= serverData.info_room.ruleInfo.cardNum + 1 - v.handCardSize then
                                clientData.pokers[seatIdx][i].state = 0
                            else
                                clientData.pokers[seatIdx][i].state = 2
                            end
                        end
                        if tonumber(v.userId) == tonumber(userData.ID) then
                            selfHandCardsOk = type(v.handCards) == "table" and #v.handCards > 0
                            for i = 1, serverData.info_room.ruleInfo.cardNum + 1 - #v.handCards - 1 do
                                if serverData.cards[seatIdx][i] then
                                    clientData.pokers[1][i].state = 2
                                end
                            end
                            for i = serverData.info_room.ruleInfo.cardNum + 1 - #v.handCards, serverData.info_room.ruleInfo.cardNum do
                                if serverData.cards[seatIdx][i] then
                                    table.insert(pokersImages, players[seatIdx].pokers[i].img_poker)
                                    clientData.pokers[1][i].state = 0
                                    table.insert(sprites, tostring(serverData.cards[seatIdx][i]))
                                else
                                    table.insert(sprites, "520")
                                end
                            end
                            for i = serverData.info_room.ruleInfo.cardNum + 1, 16 do
                                if serverData.cards[seatIdx][i] then
                                    clientData.pokers[1][i].state = 2
                                end
                            end
                            this.clearUpPoker(pokersImages)
                        end
                        LuaHelper.SetActive(players[seatIdx].obj_Pokers, true)
                    end
                end
            else
                serverData.info_card = {}
            end
            -- 手牌纠错:声明的手牌数>0但实际一张没解析出来(旧版RenderReconnectCards同款异常),
            -- 请求1795做一次全量纠错重试;仍失败则提示异常退回大厅,避免手牌永久消失
            if selfHandCardSize > 0 and not selfHandCardsOk then
                if not reconnectFixTried then
                    reconnectFixTried = true
                    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "手牌纠错中"})
                    cmd_1795.request()
                    skipUIRestore = true
                    isWaitingFor1795 = true
                    return
                end
                reconnectFixTried = false
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "重连手牌数据异常，请重新进入房间"})
                this.BackToHallAfterReconnectFail()
                skipUIRestore = true
                return
            end
            reconnectFixTried = false
            -- 第三步:恢复最后出牌
            if serverData.lastOutCards and #serverData.lastOutCards >= 1 then
                for j = #serverData.lastOutCards, 1, -1 do
                    if serverData.lastOutCards[j].actionType > 1 then
                        local v = serverData.lastOutCards[j]
                        if v.tobeCardIds and v.tobeCardIds ~= "0" and v.tobeCardIds ~= "" then
                            local cardIdsTemp
                            if v.mainCardIds then
                                cardIdsTemp = v.mainCardIds
                                if v.attachedCardIds and v.attachedCardIds ~= "" then
                                    cardIdsTemp = cardIdsTemp .. "," .. v.attachedCardIds
                                end
                            else
                                cardIdsTemp = v.tobeCardIds
                            end
                            v.tobeCardIds = string.split(cardIdsTemp, ",")
                            for k2, v2 in pairs(serverData.info_card) do
                                if v.userId == v2.userId then
                                    local lastPokerIndex = serverData.info_room.ruleInfo.cardNum + 1 - v2.handCardSize - #v.tobeCardIds
                                    local moveIds = {}
                                    local tobeCardIndex = 1
                                    local seatIndex = clientData.IdToSitDownIndex[v.userId]
                                    if seatIndex and players[seatIndex] then
                                        clientData.lastPokers = {seat = seatIndex, pokers = {}}
                                        if seatIndex > 1 then serverData.cards[seatIndex] = {} end
                                        for i = lastPokerIndex, lastPokerIndex + #v.tobeCardIds - 1 do
                                            table.insert(pokersImages, players[seatIndex].pokers[i].img_poker)
                                            table.insert(sprites, v.tobeCardIds[tobeCardIndex])
                                            table.insert(moveIds, tonumber(i))
                                            if seatIndex > 1 then
                                                serverData.cards[seatIndex][i] = v.tobeCardIds[tobeCardIndex]
                                            end
                                            LuaHelper.SetActive(players[seatIndex].pokers[i].img_poker, true)
                                            if tonumber(v.tobeCardIds[tobeCardIndex]) == tonumber(serverData.firstOutCardId) then
                                                LuaHelper.SetActive(players[seatIndex].pokers[i].img_image, true)
                                            end
                                            tobeCardIndex = tobeCardIndex + 1
                                            table.insert(clientData.lastPokers.pokers, {
                                                img_poker = players[seatIndex].pokers[i].img_poker,
                                                index = i
                                            })
                                        end
                                        this.movePokers(seatIndex, moveIds)
                                    end
                                    break
                                end
                            end
                            break
                        end
                    end
                end
            end
        end, debug.traceback)
        if not ok then
            print("Callback1781 重连恢复中途异常(已保护,不影响收尾): " .. tostring(errMsg))
        end
        -- 务必执行块:不管上面第1/2/3步是否抛异常,都要恢复自己的座位UI,
        -- 否则玩家会永久卡在 ResetForReconnect 隐藏之后的空白界面。
        if not skipUIRestore then
            uiutil.UpdateSprites(sprites, pokersImages, uiutil.Tiles)
            if serverData.roomStatus ~= 0 then
                LuaHelper.SetActive(players[1].tf, true)
                LuaHelper.SetActive(players[0].tf, false)
            end
            -- 【Bug2修复①】按钮显示加入 nextCanFollow 权威校验(与Callback1732对齐):
            -- 轮到自己且能出(自由出或能压)才显示按钮;压不过时服务端会自动"要不起",不应显示按钮。
            if serverData.currentBaNo > 0 and serverData.playStatus > 0 and tonumber(serverData.nextUserId) == tonumber(userData.ID) then
                local canAct1781 = (tonumber(serverData.nextCanFollow) == 1)
                if canAct1781 then
                    LuaHelper.SetActive(btn_notPut, not this.isYingCall())
                    LuaHelper.SetActive(btn_tip, false)
                    LuaHelper.SetActive(btn_put, true)
                end
            end
            xpcall(function()
                if serverData.nextUserId and serverData.nextUserId > 0 and clientData.IdToSitDownIndex[serverData.nextUserId] then
                    this.updateTimer(clientData.IdToSitDownIndex[serverData.nextUserId], this.ReconnectTurnSeconds())
                end
                if serverData.info_vote then
                    local dissolveTime = serverData.currentTime - serverData.info_vote.applyVoteTime
                    dissolveTime = dissolveTime / 1000
                    dissolveTime = dissolveTime - dissolveTime % 1
                    dissolveTime = 180 - dissolveTime
                    this.Callback1743(serverData.info_vote, dissolveTime)
                end
                this.updateCardNum()
                if serverData.currentBaNo > 0 and serverData.playStatus > 0 and tonumber(serverData.nextUserId) == tonumber(userData.ID) then
                    local canAct1781b = (tonumber(serverData.nextCanFollow) == 1)
                    if canAct1781b then
                        this.toTipPoker(firstPut)
                        if tipPoker.length() > 0 then
                            LuaHelper.SetActive(btn_tip, true)
                        end
                        tip1 = 1
                    end
                end
            end, function() print(debug.traceback()) end)
            if serverData.info_room and serverData.info_room.ruleInfo and serverData.info_room.ruleInfo.canVoice == 1 then
                LuaHelper.SetActive(tog_dissolve, false)
            end
        end
    elseif msg.code == 119 then
        local function func()
            Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
            local clubId = serverData and serverData.info_room and serverData.info_room.clubId
            if clubId and clubId ~= 0 then
                Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = clubId})
            else
                Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu"})
            end
        end
        local reconnectTimer = Timer.New(func, 1, 1, false)
        reconnectTimer:Start()
    end
    if not isWaitingFor1795 then
        local pending = ssdEndReconnect()
        if tonumber(msg.code) == 0 and pending then
            -- 补放重连期间被拦截的最新一条 1732
            cmd_1900.request("SSD", string.format("Callback1781 收尾补放缓存的1732 uid=%s", tostring(userData.ID)))
            this.Callback1732(pending)
        end
        -- 重连成功后若仍有未确认出牌意图,用同一 clientActionId 补发(防双扣)
        if tonumber(msg.code) == 0 then
            ssdFlushPendingPlay()
        end
    end
    -- 【Bug2修复②】强制用快照权威handCardSize再刷新一次手牌数UI。
    -- 防止缓存的6732是假6732(actionType=0,不扣手牌),或6732顺序混乱导致手牌数停在快照值而非真实值。
    -- 服务端快照里的 info_card.handCardSize 是权威值(扣了已托管出的牌),可作为兜底保证。
    -- 注意:此处刷新的是文字计数UI,不影响手牌图片的显示/隐藏(图片逻辑在Callback1732里)。
    if tonumber(msg.code) == 0 and not skipUIRestore then
        xpcall(function()
            this.updateCardNum()
        end, function() print(debug.traceback()) end)
    end
    cmd_1900.request("SSD", string.format("Callback1781 处理完毕 uid=%s ssdReconnecting=%s", tostring(userData.ID), tostring(ssdReconnecting)))
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    print("重新连接 1781 完整~")
end
-- 重新连接(其他玩家)
function ShengSiDuGamePanel.Callback1782(msg)
    cmd_1900.request("SSD", string.format("Callback1782 收到其他玩家重连广播 uid=%s otherUserId=%s", tostring(userData.ID), tostring(msg.userId)))
    this.setPlayerOnlineVisual(msg.userId, true)
end
-- 重新连接
function ShengSiDuGamePanel.Callback1795(msg)
    cmd_1900.request("SSD", string.format("Callback1795 收到手牌纠错响应 uid=%s code=%s", tostring(userData.ID), tostring(msg.code)))
    if tonumber(msg.code) == 0 then
        ssdGate:ForceBegin()
        ssdReconnecting = true
        this.Callback1781(msg)
    end
    print("重新连接 1795 完整~")
end
--[====================================================================================================================================================================================[
                                                                            服务器事件↑
                                                                            自定义函数↓
--]====================================================================================================================================================================================]
function ShengSiDuGamePanel.BackToHallAfterReconnectFail()
    Timer.New(function()
        Event.Brocast(GameEvent.CloseUI, "CommonMaskPanel")
    end, 0.2 , 1, false):Start()
    local backClubId = nil
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "服务器已重启或房间已解散"})
    if serverData and serverData.info_room then
        backClubId = serverData.info_room.clubId or serverData.info_room.roomClubId
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    if backClubId and backClubId ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = backClubId})
    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu"})
    end
end

function ShengSiDuGamePanel.ResetForReconnect()
    cmd_1900.request("SSD", string.format("ResetForReconnect 调用 uid=%s players为nil=%s", tostring(userData.ID), tostring(players == nil)))
    if not players then
        return
    end
    -- 【优化】重连不藏牌桌骨架和牌面:座位框(players[i].tf)、牌区(players[i].obj_Pokers)、
    -- 每张牌(img_poker/img_image)都保持在原地,由 Callback1781 原地覆盖刷新(先清后填),
    -- 消除"整桌消失再出现"的重连闪屏/卡顿感;即使重建中途异常,牌面也不会永久空白。
    -- 只清理"瞬时标记"(准备/聊天/表情/语音/计时器/牌数/浮动分数),这些本就会在重建时重新设置。
    for i = 0, 4 do
        if players[i] then
            LuaHelper.SetActive(players[i].img_ready, false)
            LuaHelper.SetActive(players[i].txt_chat, false)
            LuaHelper.SetActive(players[i].img_face1, false)
            LuaHelper.SetActive(players[i].img_face2, false)
            LuaHelper.SetActive(players[i].img_voice, false)
            if i >= 1 then
                LuaHelper.SetActive(players[i].img_timer, false)
                LuaHelper.SetActive(players[i].txt_pokerNum, false)
                LuaHelper.SetActive(players[i].txt_addScore, false)
                LuaHelper.SetActive(players[i].txt_subScore, false)
            end
        end
    end
    LuaHelper.SetActive(btn_copyRoomId, false)
    LuaHelper.SetActive(btn_tip, false)
    LuaHelper.SetActive(btn_notPut, false)
    LuaHelper.SetActive(btn_put, false)
    LuaHelper.SetActive(btn_ready, false)
    LuaHelper.SetActive(img_voice, false)
    LuaHelper.SetActive(img_notVoice, false)
end

-- 获取房间信息字符串
function ShengSiDuGamePanel.GetRoomInfoParam(rule)
    local txt = ""
    txt = txt .. "局数：" .. rule.baNum
    txt = txt .. "\t\t人数：" .. rule.playerNum
    txt = txt .. "\n牌数："
    if rule.cardNum == 15 then
        txt = txt .. "15张（整副牌去掉大小王，三张2）"
    elseif rule.cardNum == 16 then
        txt = txt .. "16张（整副牌去掉大小王，三张2，一张A）"
    end
    txt = txt .. "\n玩法："
    local txtFlag = false
    if rule.playTypes and #rule.playTypes > 0 then
        for k, v in pairs(rule.playTypes) do
            local txt2 = nil
            if v == "YINGCALL" then
                txt2 = "硬管（当轮其他玩家出牌，手中有此牌型必须出牌）"
            elseif v == "SANDAI2_DAI_2" then
                txt2 = "三带二可带2"
            elseif v == "SIDAI_2_3" then
                txt2 = "四带二、四带三"
            elseif v == "FINALLY_SANDAI_0_1" then
                txt2 = "最后一手牌可三带一或不带"
            elseif v == "FINALLY_SIDAI_0_1" then
                txt2 = "最后一手牌可四带一或不带"
            end
            if txt2 ~= nil then
                if txtFlag then
                    txt = txt .. "、" .. txt2
                else
                    txt = txt .. txt2
                end
                txtFlag = true
            end
        end
    end
    txt = txt .. "\n剩余张数："
    if rule.isShowCardNum == 0 then
        txt = txt .. "显示"
    else
        txt = txt .. "不可显示"
    end
    txt = txt .. "\t\t报警提示：" .. rule.callPoliceNum .. "张"
    txt = txt .. "\n房卡支付：房主\t\t计分方式："
    if rule.defineScore then
        local scoreType = string.split(rule.defineScore, ",")
        local scoreTypeFlag = false
        for k, v in pairs(scoreType) do
            if scoreTypeFlag then
                txt = txt .. "/" .. v
            else
                txt = txt .. v
                scoreTypeFlag = true
            end
        end
    elseif rule.difen then
        txt = txt .. "1张" .. rule.difen .. "分"
    end
    txt = txt .. "\n先出牌："
    if rule.firstOut == 1 then
        txt = txt .. "黑桃花3先（每一局都是分到黑桃3的玩家先出牌）"
    elseif rule.firstOut == 2 then
        txt = txt .. "赢家先（游戏开始第1局为分到黑桃3的玩家先出牌，第二局为上一局赢家先出牌）"
    end
    txt = txt .. "\n炸弹奖励：翻倍" -- 【需求】炸弹固定翻倍
    print("<color=#39C5BB>房间参数：</color>" .. txt)
    return txt
end
-- 座位转换,将服务端座位转为自己的视角
function ShengSiDuGamePanel.rotateSeat(otherSeat)
    --将座位转换成相对位置，自己为1
    local subNum = otherSeat - clientData.mysitdown + 1
    if subNum < 1 then
        subNum = subNum + serverData.info_room.ruleInfo.playerNum
    end
    local subNums = {}
    subNums[2] = {[1] = 1, [2] = 3}
    subNums[3] = {[1] = 1, [2] = 2, [3] = 4}
    subNums[4] = {[1] = 1, [2] = 2, [3] = 3, [4] = 4}
    return subNums[serverData.info_room.ruleInfo.playerNum][subNum]
end
-- 牌按照点数排序
function ShengSiDuGamePanel.sort(pokers, desc)
    local num = 1
    if desc then
        num = -1
    end
    for i = 1, #pokers - 1 do
        for j = 1, #pokers - i do
            local pj = pokers[j] % 100
            local pj1 = pokers[j + 1] % 100
            local num2 = this.comp(pj, pj1)
            if num2 == num or (num2 == 0 and pokers[j] > pokers[j + 1]) then
                local temp = pokers[j]
                pokers[j] = pokers[j + 1]
                pokers[j + 1] = temp
            end
        end
    end
end
-- 玩家计时
function ShengSiDuGamePanel.updateTimer(index, num, showarm)
    if playerTimers then
        if nil == showarm or showarm then
            for k, v in pairs(playerTimers) do
                v:Stop()
                LuaHelper.SetActive(players[k].img_timer, false)
                if k > 0 then
                    LuaHelper.SetActive(players[k].armatureName, false)
                end
            end
            playerTimers = {}
        elseif playerTimers[index] then
            playerTimers[index]:Stop()
        end
    end
    if not (playerTimers) then
        playerTimers = {}
    end
    if not (num) then
        num = 20
    else
        num = num - num % 1
    end
    local txt_playerTimer = players[index].txt_timer
    txt_playerTimer.text = num
    local fun = function()
        num = num - 1
        txt_playerTimer.text = num
        if num <= 0 then
            if playerTimers[index] then
                playerTimers[index]:Stop()
            end
        end
    end
    playerTimers[index] = Timer.New(fun, 1, num, false)
    playerTimers[index]:Start()
    LuaHelper.SetActive(players[index].img_timer, true)
    if nil == showarm or showarm then
        LuaHelper.SetActive(players[index].armatureName, true)
    end
end
-- 出牌,将牌移到中间
function ShengSiDuGamePanel.movePokers(index, pokerIndexs)
    UnityEditorLog("ShengSiDuGamePanel.movePokers(index, pokerIndexs) index:"..tostring(index).." pokerIndexs:"..getTableString(pokerIndexs or {}))
    if not clientData then
        clientData = {}
    end
    if not players or not index or not players[index] or not players[index].pokers then
        clientData.lastPokers = {seat = index, pokers = {}}
        return
    end
    pokerIndexs = pokerIndexs or {}
    for k, v in pairs((clientData.lastPokers and clientData.lastPokers.pokers) or {}) do
        if v and v.img_poker then
            LuaHelper.SetActive(v.img_poker, false)
        end
    end
    clientData.lastPokers = {seat = index, pokers = {}}
    if #pokerIndexs == 0 then
        return
    end

    local subPosition
    local leftpokersX
    if index == 1 then
        subPosition = {x = -players[index].tf.localPosition.x, y = -players[index].tf.localPosition.y, z = 0}
        leftpokersX = -(#pokerIndexs - 1) * 55 + subPosition.x
    elseif index == 2 then
        subPosition = {x = -players[index].tf.localPosition.x, y = 0, z = 0}
        leftpokersX = -124 - (#pokerIndexs - 1) * 110
    elseif index == 3 then
        subPosition = {x = -players[index].tf.localPosition.x, y = -230, z = 0}
        leftpokersX = -(#pokerIndexs - 1) * 55 + subPosition.x
    elseif index == 4 then
        subPosition = {x = -players[index].tf.localPosition.x, y = 0, z = 0}
        leftpokersX = 124
    else
        return
    end

    local positions = {}
    local pokersizeDelta = {x = 119, y = 164}
    for k, v in pairs(pokerIndexs) do
        local poker = players[index].pokers[v]
        if poker and poker.img_poker then
            local alastpokers = {}
            alastpokers.img_poker = poker.img_poker
            alastpokers.index = v
            table.insert(clientData.lastPokers.pokers, alastpokers)
            table.insert(positions, {x = leftpokersX + (#positions) * 110, y = subPosition.y, z = subPosition.z})
        end
    end
    local tabtransform = {}
    for k, v in pairs(positions) do
        local lastPoker = clientData.lastPokers.pokers[k]
        if lastPoker and lastPoker.img_poker then
            table.insert(tabtransform, lastPoker.img_poker.transform)
            if index ~= 1 then
                lastPoker.img_poker.transform.sizeDelta = pokersizeDelta
                lastPoker.img_poker.transform.localPosition = {x = 0, y = 0, z = 0}
            end
            LuaHelper.SetActive(lastPoker.img_poker, true)
        end
    end
    if #tabtransform > 0 then
        this.moves(tabtransform, positions, {pokersizeDelta}, 0.2)
    end
end
-- 整理牌
function ShengSiDuGamePanel.clearUpPoker(pokers)
    UnityEditorLog("ShengSiDuGamePanel.clearUpPoker(pokers) pokers:"..getTableString(pokers))
    local moveX = -players[1].tf.localPosition.x
    local leftpokersX = -(#pokers - 1) * constNum.pokerSpace[1] / 2 + moveX
    for k, v in pairs(pokers) do
        v.transform.localPosition = {x = leftpokersX + (k - 1) * constNum.pokerSpace[1], y = -20, z = 0}
        v.transform.sizeDelta = {x = 211, y = 292}
    end
end
-- 点数对比
function ShengSiDuGamePanel.comp(poker1, poker2)
    if (poker1 >= 3 and poker2 >= 3) or (poker1 <= 2 and poker2 <= 2) then
        if poker1 > poker2 then
            return 1
        elseif poker1 < poker2 then
            return -1
        else
            return 0
        end
    elseif poker1 <= 2 and poker2 >= 3 then
        return 1
    elseif poker1 >= 3 and poker2 <= 2 then
        return -1
    end
end
-- 点数加,num为负数则减
function ShengSiDuGamePanel.add(poker, num)
    if poker <= 2 then
        poker = poker + 13
    end
    local point = poker + num
    if point > 15 or point <= 2 then
        return nil
    elseif point <= 13 then
        return point
    else
        return point - 13
    end
end
-- 点数差
function ShengSiDuGamePanel.differ(poker1, poker2)
    if poker1 <= 2 then
        poker1 = poker1 + 13
    end
    if poker2 <= 2 then
        poker2 = poker2 + 13
    end
    return poker1 - poker2
end
-- 动画(飞机)
function ShengSiDuGamePanel.plane()
    local timer
    local index = 1
    local index2 = 1
    -- local rightposition = 760
    local dh = {}
    for i = 0, 3 do
        table.insert(dh, "spr_action_plane_" .. i)
    end
    uiutil.UpdateSprite(dh[1], special.img_plane, "atlas/shengsidugametexiao")
    -- special.img_plane.transform.localPosition = {x = rightposition, y = 0, z = 0}
    LuaHelper.SetActive(special.img_plane, true)
    local fun = function()
        index = index + 1
        if index > 50 then
            timer:Stop()
            LuaHelper.SetActive(special.img_plane, false)
            return
        end
        index2 = index2 + 1
        if index2 > #dh then
            index2 = 1
        end
        uiutil.UpdateSprite(dh[index2], special.img_plane, "atlas/shengsidugametexiao")
        -- special.img_plane.transform.localPosition = {x = rightposition - index * 60.8, y = 0, z = 0}
    end
    timer = Timer.New(fun, 0.02, 50, false)
    timer:Start()
    Event.Brocast(GameEvent.PlaySFX, 31005)
end
-- 动画(顺子)
function ShengSiDuGamePanel.shunzi()
    local timer
    local index = 1
    local dh = {}
    for i = 0, 14 do
        table.insert(dh, "skeleton-animation_" .. i)
    end
    uiutil.UpdateSprite(dh[1], special.img_shunzi, "atlas/shengsidugametexiao")
    LuaHelper.SetActive(special.img_shunzi, true)
    local fun = function()
        index = index + 1
        if index > 14 then
            timer:Stop()
            LuaHelper.SetActive(special.img_shunzi, false)
            return
        end
        uiutil.UpdateSprite(dh[index], special.img_shunzi, "atlas/shengsidugametexiao")
    end
    timer = Timer.New(fun, 0.0714, 14, false)
    timer:Start()
    Event.Brocast(GameEvent.PlaySFX, 31008)
end
-- 动画(连对)
function ShengSiDuGamePanel.liandui()
    local timer
    local index = 1
    local dh = {}
    for i = 0, 12 do
        table.insert(dh, "spr_action_dbLine_" .. i)
    end
    uiutil.UpdateSprite(dh[1], special.img_liandui, "atlas/shengsidugametexiao")
    LuaHelper.SetActive(special.img_liandui, true)
    local fun = function()
        index = index + 1
        if index > 12 then
            timer:Stop()
            LuaHelper.SetActive(special.img_liandui, false)
            return
        end
        uiutil.UpdateSprite(dh[index], special.img_liandui, "atlas/shengsidugametexiao")
    end
    timer = Timer.New(fun, 0.0833, 12, false)
    timer:Start()
    Event.Brocast(GameEvent.PlaySFX, 31007)
end
-- 动画(春天)
function ShengSiDuGamePanel.spring()
    local timer
    local index = 1
    local dh = {}
    for i = 0, 11 do
        table.insert(dh, "spr_action_spring_" .. i)
    end
    uiutil.UpdateSprite(dh[1], special.img_spring, "atlas/shengsidugametexiao")
    LuaHelper.SetActive(special.img_spring, true)
    local fun = function()
        index = index + 1
        if index > 11 then
            timer:Stop()
            LuaHelper.SetActive(special.img_spring, false)
            return
        end
        uiutil.UpdateSprite(dh[index], special.img_spring, "atlas/shengsidugametexiao")
    end
    timer = Timer.New(fun, 0.2, 11, false)
    timer:Start()
end
-- 动画(炸弹)
function ShengSiDuGamePanel.bomb()
    local timer
    local index = 1
    local dh = {}
    for i = 0, 25 do
        table.insert(dh, "spr_action_bomb_" .. i)
    end
    uiutil.UpdateSprite(dh[1], special.img_bomb, "atlas/shengsidugametexiao")
    LuaHelper.SetActive(special.img_bomb, true)
    local fun = function()
        index = index + 1
        if index > 25 then
            timer:Stop()
            LuaHelper.SetActive(special.img_bomb, false)
            return
        end
        uiutil.UpdateSprite(dh[index], special.img_bomb, "atlas/shengsidugametexiao")
    end
    timer = Timer.New(fun, 0.04, 25, false)
    timer:Start()
    Event.Brocast(GameEvent.PlaySFX, 31006)
end
-- 更新牌的数量
function ShengSiDuGamePanel.updateCardNum(num, userId, sex)
    if serverData.info_room.ruleInfo.isShowCardNum == 0 then
        if num and num == 0 then
            for i = 1, 4 do
                LuaHelper.SetActive(players[i].txt_pokerNum, false)
            end
        else
            if serverData.info_card then
                for k, v in pairs(serverData.info_card) do
                    local pokernum = players[clientData.IdToSitDownIndex[v.userId]].txt_pokerNum
                    pokernum.text = "剩余<color=#FBFF21>" .. v.handCardSize .. "</color>张"
                    LuaHelper.SetActive(pokernum, true)
                    if userId == v.userId then
                        if v.handCardSize == 1 then
                            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 41)
                        elseif v.handCardSize == 2 then
                            Event.Brocast(GameEvent.PlaySFX, 32 .. sex .. 42)
                        end
                    end
                end
            end
        end
    end
end
-- 初始化数据
function ShengSiDuGamePanel.initClientData()
    clientData = {}
    clientData.pokers = {}
    clientData.lastPokers = {seat = nil, pokers = {}}
    for i = 1, 4 do
        clientData.pokers[i] = {}
        for j = 1, serverData.info_room.ruleInfo.cardNum do
            clientData.pokers[i][j] = {}
            clientData.pokers[i][j].position = players[i].pokers[j].img_poker.transform.localPosition
            clientData.pokers[i][j].state = 0 -- 0-默认，1-弹起，2-发出去
        end
        for j = serverData.info_room.ruleInfo.cardNum + 1, 16 do
            LuaHelper.SetActive(players[i].pokers[j].img_poker, false)
        end
    end
    clientData.desktop = {}
    for i = 1, 4 do
        clientData.desktop[i] = "shengsiduyouxianpaizbj-0" .. i
    end
    local desktop = localDataUtils.GetDesktop()
    if desktop then
        local desktopstr = clientData.desktop[desktop]
        if desktopstr then
            uiutil.UpdateSprite(clientData.desktop[desktop], img_bg, "atlas/shengsidugame")
        end
    end
end
-- 出牌提示判断
function ShengSiDuGamePanel.toTipPoker(firstPut)
    xpcall(
        function()
            local sendPoker = {}
            if clientData.lastPokers and clientData.lastPokers.seat and clientData.lastPokers.seat ~= 1 then
                local lastSeatCards = serverData.cards and serverData.cards[clientData.lastPokers.seat]
                if lastSeatCards then
                    for k, v in pairs(clientData.lastPokers.pokers or {}) do
                        local card = v and lastSeatCards[v.index]
                        if tonumber(card) then
                            table.insert(sendPoker, tonumber(card))
                        end
                    end
                end
            end
            local myPoker = {}
            if myPoker and serverData.cards and serverData.cards[1] and clientData.pokers and clientData.pokers[1] then
                print("pokers=" .. GetTableCode(clientData.pokers[1]))
                for k, v in pairs(clientData.pokers[1]) do
                    if type(v) == "table" and (v.state == 1 or v.state == 0) and tonumber(serverData.cards[1][k]) then
                        table.insert(myPoker, tonumber(serverData.cards[1][k]))
                    end
                end
            end
            local isOnlyOne = false
            if serverData.info_card then
                for k, v in pairs(serverData.info_card) do
                    if v.handCardSize == 1 then
                        isOnlyOne = true
                    end
                end
            end
            local rule = {}
            if serverData.info_room.ruleInfo.playTypes then
                for k, v in pairs(serverData.info_room.ruleInfo.playTypes) do
                    if v == "YINGCALL" then
                        table.insert(rule, 1)
                    elseif v == "SANDAI2_DAI_2" then
                        table.insert(rule, 2)
                    elseif v == "SIDAI_2_3" then
                        table.insert(rule, 3)
                    elseif v == "FINALLY_SANDAI_0_1" then
                        table.insert(rule, 4)
                    elseif v == "FINALLY_SIDAI_0_1" then
                        table.insert(rule, 5)
                    end
                end
            end
            -- 【Bug1修复】之前此处写死{1,2,3,4,5}，上方已正确从 playTypes 提取 rule，
            -- 写死导致托管时 tipPoker 的跟牌类型判断不受配置约束，对顺子/连对/三带二等
            -- 复杂型的"能否压过"判断失效，超时后错误显示"要不起"而非自动硬压出牌。
            tipPoker.newTip(sendPoker, myPoker, isOnlyOne, 0, rule)
        end,
        function()
            print(debug.traceback())
        end
    )
end
--选牌
function ShengSiDuGamePanel.ClickPutPoker(poker)
    if not poker then return end -- 防御:无牌可选时不处理(避免 pairs(nil) 崩溃)
    for k, v in pairs(clientData.pokers[1]) do
        local tpFlag = false
        for k2, v2 in pairs(poker) do
            if tonumber(serverData.cards[1][k]) == tonumber(v2) then
                tpFlag = true
                break
            end
        end
        if tpFlag then
            if v.state == 0 then
                v.state = 1
                players[1].pokers[k].img_poker.transform.localPosition = {
                    x = players[1].pokers[k].img_poker.transform.localPosition.x,
                    y = 20,
                    z = 0
                }
            end
        elseif v.state == 1 then
            v.state = 0
            players[1].pokers[k].img_poker.transform.localPosition = {
                x = players[1].pokers[k].img_poker.transform.localPosition.x,
                y = -20,
                z = 0
            }
        end
    end
    Event.Brocast(GameEvent.PlaySFX, 31001)
end
-- 发牌动画
function ShengSiDuGamePanel.showMyCard(pokers)
    if not pokers or #pokers == 0 then
        return
    end
    local fun
    local timer
    local index = 1
    local lastIndex = #pokers
    fun = function()
        LuaHelper.SetActive(pokers[index], true)
        if index == lastIndex then
            if timer then
                timer:Stop()
            end
        else
            index = index + 1
        end
    end
    timer = Timer.New(fun, 0.05, lastIndex, false)
    timer:Start()
    table.insert(timerList, timer)
end
-- 获取判断大小的牌(对飞机,顺子,连对适用)
function ShengSiDuGamePanel.getLargestByContinuosCard(pokers)
    -- 同点数牌的数量以及这种数量的牌有多少个,不包含单张
    local maxCount = 1
    for k, v in pairs(pokers) do
        if v.count > maxCount then
            maxCount = v.count
        end
    end
    local key
    if maxCount <= 2 then
        -- 顺子或者连对
        for i = 1, #pokers - 1 do
            if this.add(pokers[i].point, 1) ~= pokers[i + 1].point then
                key = {point = pokers[i].point, count = pokers[i].count}
                break
            else
                key = {point = pokers[i + 1].point, count = pokers[i + 1].count}
            end
        end
    elseif maxCount == 3 then
        local pokers3 = {}
        for k, v in pairs(pokers) do
            if v.count == 3 then
                table.insert(pokers3, v)
            end
        end
        -- 飞机
        local keyslength = {}
        keyslength[1] = 1
        for i = 1, #pokers3 - 1 do
            if this.add(pokers3[i].point, 1) == pokers3[i + 1].point then
                keyslength[i + 1] = keyslength[i] + 1
            else
                keyslength[i + 1] = 1
            end
        end
        if pokers3[#pokers3].point == 2 and pokers3[1].point == 3 then
            keyslength[1] = keyslength[#pokers3] + 1
            for i = 1, #pokers3 - 1 do
                if this.add(pokers3[i].point, 1) == pokers3[i + 1].point then
                    keyslength[i + 1] = keyslength[i] + 1
                else
                    keyslength[i + 1] = 1
                end
            end
        end
        local maxlength = 0
        local maxindex = 0
        for k, v in pairs(keyslength) do
            if maxlength < v then
                maxlength = v
                maxindex = k
            end
        end
        key = {point = pokers3[maxindex].point, count = 3}
    elseif maxCount == 4 then
        local pokers3 = {}
        local pokers4 = {}
        for k, v in pairs(pokers) do
            if v.count == 3 then
                table.insert(pokers3, v)
            elseif v.count == 4 then
                table.insert(pokers4, v)
            end
        end
        if #pokers3 > #pokers4 then
            -- 3带对飞机
            key = this.getLargestByContinuosCard(pokers3)
        else
            -- 4带3飞机
            local keyslength = {}
            keyslength[1] = 1
            for i = 1, #pokers4 - 1 do
                if this.add(pokers4[i].point, 1) == pokers4[i + 1].point then
                    keyslength[i + 1] = keyslength[i] + 1
                else
                    keyslength[i + 1] = 1
                end
            end
            if pokers4[#pokers4].point == 2 and pokers4[1].point == 3 then
                keyslength[1] = keyslength[#pokers4] + 1
                for i = 1, #pokers4 - 1 do
                    if this.add(pokers4[i].point, 1) == pokers4[i + 1].point then
                        keyslength[i + 1] = keyslength[i] + 1
                    else
                        keyslength[i + 1] = 1
                    end
                end
            end
            local maxlength = 0
            local maxindex = 0
            for k, v in pairs(keyslength) do
                if maxlength < v then
                    maxlength = v
                    maxindex = k
                end
            end
            key = {point = pokers4[maxindex].point, count = 4}
        end
    end
    return key
end
---@param start number 状态(int)：0-成功，1-未开启定位权限，2-获取位置信息超时，3-无法确定设备位置
---@param latitude number 纬度(float)
---@param longitude number 经度(float)
---@param timestamp number 最近一次定位的时间戳，从1970开始(double)
---@param altitude number 海拔高度(float)
---@param horizontalAccuracy number 水平精度(float)
---@param verticalAccuracy number 垂直精度(float)
function ShengSiDuGamePanel.GetGPS(start, latitude, longitude, timestamp, altitude, horizontalAccuracy, verticalAccuracy)
    print(
        string.format(
            "状态:%d,纬度:%d,时间戳:%d海拔高度:%d,水平精度:%d,垂直精度:%d",
            start,
            latitude,
            longitude,
            timestamp,
            altitude,
            horizontalAccuracy,
            verticalAccuracy
        )
    )
    gps_info = {
        start = start,
        latitude = latitude,
        longitude = longitude,
        timestamp = timestamp,
        altitude = altitude,
        horizontalAccuracy = horizontalAccuracy,
        verticalAccuracy = verticalAccuracy
    }
    cmd_1094.request(tostring(gps_info.longitude), tostring(gps_info.latitude))
end
-- 批量移动动画
---@param transforms table 表transform,包含初始位置和大小信息
---@param localPositions table 最终位置
---@param sizeDeltas table 最终大小
---@param time number 动画时间
function ShengSiDuGamePanel.moves(transforms, localPositions, sizeDeltas, time)
    local time0 = Time.time
    local endTime = time0 + time
    local firstPositions = {}
    local positionleng = {}
    local firstSizeDeltas = {}
    local sizeDeltaleng = {}
    local psize = 0
    if localPositions then
        psize = #localPositions
    end
    local ssize = 0
    if sizeDeltas then
        ssize = #sizeDeltas
    end
    for k, v in pairs(transforms) do
        if localPositions then
            table.insert(firstPositions, {x = v.localPosition.x, y = v.localPosition.y, z = 0})
            local index = k
            if index > psize then
                index = psize
            end
            table.insert(
                positionleng,
                {
                    x = localPositions[index].x - v.localPosition.x,
                    y = localPositions[index].y - v.localPosition.y,
                    z = 0
                }
            )
        end
        if sizeDeltas then
            table.insert(firstSizeDeltas, {x = v.sizeDelta.x, y = v.sizeDelta.y})
            local index = k
            if index > ssize then
                index = ssize
            end
            table.insert(
                sizeDeltaleng,
                {
                    x = sizeDeltas[index].x - v.sizeDelta.x,
                    y = sizeDeltas[index].y - v.sizeDelta.y
                }
            )
        end
    end
    local fun
    fun =
        UpdateBeat:CreateListener(
        function()
            local time1 = Time.time
            if time1 > endTime then
                if localPositions then
                    for k, v in pairs(transforms) do
                        local index = k
                        if index > psize then
                            index = psize
                        end
                        v.localPosition = {x = localPositions[index].x, y = localPositions[index].y, z = 0}
                    end
                end
                if sizeDeltas then
                    for k, v in pairs(transforms) do
                        local index = k
                        if index > ssize then
                            index = ssize
                        end
                        v.sizeDelta = {x = sizeDeltas[index].x, y = sizeDeltas[index].y, z = 0}
                    end
                end
                UpdateBeat:RemoveListener(fun)
                return
            end
            local num = 1 - (endTime - time1) / time
            for k, v in pairs(transforms) do
                if localPositions then
                    v.localPosition = {
                        x = firstPositions[k].x + num * positionleng[k].x,
                        y = firstPositions[k].y + num * positionleng[k].y,
                        z = 0
                    }
                end
                if sizeDeltas then
                    v.sizeDelta = {
                        x = firstSizeDeltas[k].x + num * sizeDeltaleng[k].x,
                        y = firstSizeDeltas[k].y + num * sizeDeltaleng[k].y
                    }
                end
            end
        end
    )
    UpdateBeat:AddListener(fun)
end
-- 视频回放
function ShengSiDuGamePanel.playVideo(msg)
    -- 跑得快回放(重写):录像是消息流(GAME_BATTLE),用房间快照初始化牌桌,再按顺序逐条重播每条消息,最后小结算。
    -- (旧的豹子式回放依赖 START_dingzhuang/START_fapai,与跑得快录像格式不符,下方旧代码已弃用、不会执行。)
    local gs = msg.GAME_START or {}
    local rInfo = gs.roomInfo
    if type(rInfo) == "string" then rInfo = json.decode(rInfo) end
    rInfo = rInfo or {}
    if type(rInfo.ruleInfo) == "string" then rInfo.ruleInfo = json.decode(rInfo.ruleInfo) end
    rInfo.ruleInfo = rInfo.ruleInfo or {}
    rInfo.code = 0
    -- 快照里没有 currentBaNo,会让 Callback1712 在 string.format("局数%d") 处崩溃(被pcall吞掉)→座位映射没建→回放只剩占位牌。
    -- 用录像首条消息的 currentBaNo 补上(没有就0),保证 Callback1712 完整执行、建好 IdToSitDownIndex。
    if rInfo.currentBaNo == nil then
        rInfo.currentBaNo = (msg.GAME_BATTLE and msg.GAME_BATTLE[1] and msg.GAME_BATTLE[1].currentBaNo) or 0
    end
    rInfo.ruleInfo.baNum = rInfo.ruleInfo.baNum or 0
    gs.roomInfo = rInfo
    LuaHelper.SetActive(obj_playVideo, false) -- 隐藏跑得快原有的播放/倍速控制条,改用吓牌同款
    -- 复用吓牌那套回放控制条(退出/加速/减速/速度):仅控制条模式,加减速写全局 REPLAY_SPEED_MULT
    REPLAY_SPEED_MULT = 1
    Event.Brocast(GameEvent.ShowUI, "XiaPaiReplayPanel", { ctrlOnly = 1, gamePanel = "ShengSiDuGamePanel" })
    pcall(function() this.Callback1712(rInfo, 1712) end) -- 用快照初始化牌桌(房间/座位/玩家)
    -- 回放:头像下方分数先显示【本局开始前】的分(=最终累计 - 本局输赢);小结算(6761)在牌打完后才更新到最终。
    -- 否则快照里是结算后的分,一开始就显示出来,看起来像小结算提前播了。
    if msg.GAME_CALC and msg.GAME_CALC.userScoreInfo and clientData and clientData.IdToSitDownIndex then
        for _, v in ipairs(msg.GAME_CALC.userScoreInfo) do
            local si = clientData.IdToSitDownIndex[v.userId]
            if si and players[si] and players[si].txt_score and v.totalScore and v.score then
                local pre = v.totalScore - v.score
                players[si].txt_score.text = pre
                if si == 1 and players[0] and players[0].txt_score then players[0].txt_score.text = pre end
            end
        end
    end
    if playReplayCo then coroutine.stop(playReplayCo) end
    playReplayCo = coroutine.start(this.ReplayRun, msg)
    do return end
    -- ===== 以下为旧豹子式回放,已弃用(不会执行) =====
    local rule = rInfo.ruleInfo
    local playerNum = tonumber(rule.playerNum) or 2
    local curBa = tonumber(rInfo.currentBaNo) or 0
    local baNum = tonumber(rule.baNum) or 0
    local playersZ = {}
    if playerNum == 2 then
        playersZ = {players[1], players[3]}
    else
        playersZ = {players[1], players[2], players[4]}
    end
    LuaHelper.SetActive(obj_playVideo, true)
    --填充数据(房间数据,不需要做修改,不需要保存)
    txt_roomId.text = "房间号：" .. tostring(rInfo.roomId or "")
    txt_juShu.text = string.format("局数：%d/%d", curBa, baNum)
    txt_roomInfoText1.text = this.GetRoomInfoParam(rule)
    txt_shengyujushunum.text = baNum - curBa
    for k, v in pairs(rInfo.playerInfo or {}) do
        if playersZ[k] then
            uiutil.UpdateRawHead(v.icon, playersZ[k].rimg_head)
            playersZ[k].txt_score.text = v.score
            playersZ[k].txt_nickName.text = v.nickName
            playersZ[k].txt_id.text = v.userId
            LuaHelper.SetActive(playersZ[k].tf, true)
        end
    end
    playVideoData = {}
    playVideoData.speed = 0 --播放速度(默认0)
    playVideoData.play = false --是否播放(默认暂停)
    playVideoData.firstOutCardId = msg.GAME_START.START_dingzhuang.firstOutCardId
    --显示牌
    playVideoData.players = {}
    playVideoData.playerIndex = {}
    for k, v in pairs(msg.GAME_START.START_fapai) do
        playVideoData.players[k] = {}
        local pokersTemp = {}
        for k2, v2 in pairs(v) do
            table.insert(pokersTemp, v2.id)
        end
        this.sort(pokersTemp, true)
        playVideoData.players[k].pokers = pokersTemp
        playVideoData.players[k].userId = v[1].userId
        playVideoData.playerIndex[playVideoData.players[k].userId] = k
        playVideoData.players[k].pokerIndex = {}
        for k2, v2 in pairs(pokersTemp) do
            playVideoData.players[k].pokerIndex[tonumber(v2)] = k2
        end
    end
    local images = {}
    local sprites = {}
    for k, v in pairs(playVideoData.players) do
        local leftPokerPosition = {}
        local leftNum = msg.GAME_START.roomInfo.ruleInfo.cardNum - 1
        local thisPokerSpace = 0
        if k == 1 then
            thisPokerSpace = constNum.pokerSpace[1]
            leftPokerPosition.x = constNum.basePoker[1][1] - thisPokerSpace / 2 * leftNum
            leftPokerPosition.y = constNum.basePoker[1][2]
        elseif k == 2 and msg.GAME_START.roomInfo.ruleInfo.playerNum == 2 then
            thisPokerSpace = constNum.pokerSpace[3]
            leftPokerPosition.x = constNum.basePoker[3][1] - thisPokerSpace / 2 * leftNum
            leftPokerPosition.y = constNum.basePoker[3][2]
        elseif k == 2 and msg.GAME_START.roomInfo.ruleInfo.playerNum == 3 then
            thisPokerSpace = constNum.pokerSpace[2]
            leftPokerPosition.x =
                constNum.basePoker[2][1] - thisPokerSpace * (msg.GAME_START.roomInfo.ruleInfo.cardNum - 1)
            leftPokerPosition.y = constNum.basePoker[2][2]
        elseif k == 3 then
            thisPokerSpace = constNum.pokerSpace[4]
            leftPokerPosition.x = constNum.basePoker[4][1]
            leftPokerPosition.y = constNum.basePoker[4][2]
        end
        for i = 1, msg.GAME_START.roomInfo.ruleInfo.cardNum do
            if k > 1 then
                playersZ[k].pokers[i].img_poker.transform.sizeDelta = {x = 119, y = 164}
                playersZ[k].pokers[i].img_poker.transform.localPosition = {
                    x = leftPokerPosition.x + thisPokerSpace * (i - 1),
                    y = leftPokerPosition.y,
                    z = 0
                }
            else
                playersZ[k].pokers[i].img_poker.transform.sizeDelta = {x = 211, y = 292}
                playersZ[k].pokers[i].img_poker.transform.localPosition = {
                    x = leftPokerPosition.x + thisPokerSpace * (i - 1),
                    y = leftPokerPosition.y,
                    z = 0
                }
            end
            LuaHelper.SetActive(playersZ[k].pokers[i].img_poker, true)
            table.insert(images, playersZ[k].pokers[i].img_poker)
            if playVideoData.firstOutCardId and playVideoData.firstOutCardId == v.pokers[i] then
                LuaHelper.SetActive(playersZ[k].pokers[i].img_image, true)
            end
            table.insert(sprites, tostring(v.pokers[i]))
        end
        for i = msg.GAME_START.roomInfo.ruleInfo.cardNum + 1, 16 do
            LuaHelper.SetActive(playersZ[k].pokers[i].img_poker, false)
        end
    end
    uiutil.UpdateSprites(sprites, images, uiutil.Tiles)
    for k, v in pairs(playVideoData.players) do
        LuaHelper.SetActive(playersZ[k].obj_Pokers, true)
    end
    -- 加载视频数据
    playVideoData.video = {}
    for k, v in pairs(msg.GAME_BATTLE) do
        local videoTemp = {}
        if v.mainCardIds then
            local tobeCardIds = v.mainCardIds
            if v.attachedCardIds then
                tobeCardIds = tobeCardIds .. "," .. v.attachedCardIds
            end
            tobeCardIds = string.split(tobeCardIds, ",")
            videoTemp.tobeCardIds = {}
            for k2, v2 in pairs(tobeCardIds) do
                table.insert(videoTemp.tobeCardIds, tonumber(v2))
            end
        elseif v.tobeCardIds then
            local tobeCardIds = string.split(v.tobeCardIds, ",")
            videoTemp.tobeCardIds = {}
            for k2, v2 in pairs(tobeCardIds) do
                table.insert(videoTemp.tobeCardIds, tonumber(v2))
            end
        end
        videoTemp.actionType = v.actionType
        videoTemp.userId = v.userId
        videoTemp.pokerIndexs = {}
        if videoTemp.tobeCardIds then
            local pokers = {}
            for k2, v2 in pairs(playVideoData.players) do
                if v.userId == v2.userId then
                    pokers = v2.pokers
                    break
                end
            end
            for k2, v2 in pairs(videoTemp.tobeCardIds) do
                for k3, v3 in pairs(pokers) do
                    if v2 == v3 then
                        table.insert(videoTemp.pokerIndexs, k3)
                    end
                end
            end
        end
        table.insert(playVideoData.video, videoTemp)
    end
    -- 加载结算数据
    playVideoData.calc = msg.GAME_CALC
    print("视频数据加载完成,数据=" .. getTableString(playVideoData))
    this.VideoPlay(msg, playersZ)
end

-- 把某座位"当前还在手里(state~=2)的牌"横向排开并显示。出牌后再调用可【合拢不留空】。
-- 牌一律用自家间距 91.2,并按 -tf.x 抵消使其屏幕居中(和 movePokers 一致,不影响出牌动画)。
function ShengSiDuGamePanel.replayLayoutSeat(seat)
    if not players[seat] or not clientData.pokers[seat] or not serverData.cards or not serverData.cards[seat] then return end
    local list = {}
    for k = 1, 16 do
        local p = clientData.pokers[seat][k]
        if p and p.state ~= 2 and players[seat].pokers[k] and serverData.cards[seat][k] then
            table.insert(list, players[seat].pokers[k].img_poker)
        end
    end
    local n = #list
    local moveX = -players[seat].tf.localPosition.x
    -- 自家:正常大小;对家:用可调的较小尺寸/间距
    local space = (seat == 1) and constNum.pokerSpace[1] or SSD_REPLAY_OPP_CARD_SPACE
    local w = (seat == 1) and 211 or SSD_REPLAY_OPP_CARD_W
    local h = (seat == 1) and 292 or SSD_REPLAY_OPP_CARD_H
    local y = (seat == 1) and -20 or SSD_REPLAY_OPP_CARD_Y
    local cardX = (seat == 1) and 0 or SSD_REPLAY_OPP_CARD_X -- 对家牌整体水平偏移
    local startX = -(n - 1) * space / 2 + moveX + cardX
    for k, img in ipairs(list) do
        img.transform.localPosition = {x = startX + (k - 1) * space, y = y, z = 0}
        img.transform.sizeDelta = {x = w, y = h}
        LuaHelper.SetActive(img, true)
    end
end

-- 回放:把某玩家真实手牌【正面】显示在其座位(实时是私密发牌只显示自己,回放要看到所有人的牌)
function ShengSiDuGamePanel.ReplayShowHand(userId, handCardsStr)
    if not handCardsStr or handCardsStr == "" then return end
    local seat = clientData.IdToSitDownIndex and clientData.IdToSitDownIndex[userId]
    if not seat or not players[seat] then return end
    serverData.cards = serverData.cards or {}
    local cards = string.split(handCardsStr, ",")
    this.sort(cards, true)
    serverData.cards[seat] = cards
    local imgs, sprites = {}, {}
    for k, v in pairs(cards) do
        if players[seat].pokers[k] then
            table.insert(imgs, players[seat].pokers[k].img_poker)
            table.insert(sprites, v)
            if clientData.pokers[seat] and clientData.pokers[seat][k] then
                clientData.pokers[seat][k].state = 0
            end
        end
    end
    uiutil.UpdateSprites(sprites, imgs, uiutil.Tiles) -- 正面牌
    LuaHelper.SetActive(players[seat].obj_Pokers, true)
    -- 对家:把【头像/信息块(.tf)】整体右移到最右,避免压住居中的牌。
    -- 牌布局和 movePokers 都按 -tf.x 抵消,所以牌仍居中、出牌到中间的动画也不受影响(切勿动 obj_Pokers)。
    if seat ~= 1 and not players[seat]._replayMoved then
        players[seat]._replayMoved = true
        local tf = players[seat].tf
        tf.localPosition = {x = tf.localPosition.x + SSD_REPLAY_OPP_INFO_RIGHT, y = tf.localPosition.y, z = tf.localPosition.z}
    end
    this.replayLayoutSeat(seat)
end

-- 回放:把某家"打出的牌"从其手牌里挑出来,移动到中间出牌区(和实时打牌一样的动画);过牌则显示"要不起"。
-- (不走 Callback1732 是因为它取的是手牌前几张槽位,对家是正面展开时位置对不上;这里按真实打出的牌定位。)
function ShengSiDuGamePanel.ReplayPlay(m)
    local seat = clientData.IdToSitDownIndex and clientData.IdToSitDownIndex[m.fromUserId]
    if not seat or not players[seat] then return end
    if not m.tobeCardIds or m.tobeCardIds == "0" or m.actionType == 0 or m.actionType == 1 then
        if m.actionType == 1 then this.showNoPutTip(seat) end -- 要不起
        return
    end
    local played = string.split(m.tobeCardIds, ",")
    local idxs = {}
    serverData.cards = serverData.cards or {}
    local hand = serverData.cards[seat] or {}
    for _, pc in ipairs(played) do
        for k, c in pairs(hand) do
            if tonumber(c) == tonumber(pc)
               and clientData.pokers[seat] and clientData.pokers[seat][k]
               and clientData.pokers[seat][k].state ~= 2 then
                clientData.pokers[seat][k].state = 2
                table.insert(idxs, k)
                break
            end
        end
    end
    if #idxs > 0 then
        this.movePokers(seat, idxs) -- 把这些牌移动到中间出牌区(原打牌动画)
        -- 出牌后重新摆好【所有家】还在手里的牌:剩牌合拢,且对家不会因为自家出牌动画而消失。
        for s = 1, 4 do
            if players[s] and serverData.cards and serverData.cards[s] then
                this.replayLayoutSeat(s)
            end
        end
    end
end

-- 回放驱动:按顺序逐条把录制的 GAME_BATTLE 消息重新广播给现有回调(发牌/出牌/小结算等),最后发小结算。
-- 每条用 pcall 包裹,单条渲染失败也不会中断整段回放或崩溃。
function ShengSiDuGamePanel.ReplayRun(rep)
    local battle = rep.GAME_BATTLE or {}
    -- 兜底:6752(发牌私密)若因座位映射未建而被 ReplayShowHand 提前 return,serverData.cards 会保持 nil,
    -- 后续 6751/6732 重摆牌的循环直接索引 serverData.cards[s] 就会崩(index 'cards' nil)。先建空表。
    serverData.cards = serverData.cards or {}
    for _, m in ipairs(battle) do
        if m and m.CMD then
            if m.CMD == "6752" then
                -- 发牌(私密通知自己):回放时按 userId 把【每个玩家】的真实手牌正面显示在各自座位
                pcall(function() this.ReplayShowHand(m.userId, m.handCards) end)
            elseif m.CMD == "6753" then
                -- 发牌(全房通知,给别家盖背):回放要看到所有人的牌,所以跳过盖背,避免覆盖上面的正面手牌
                if serverData.info_room and m.currentBaNo then
                    serverData.info_room.currentBaNo = m.currentBaNo
                end
            elseif m.CMD == "6732" then
                -- 出牌广播:把真实打出的牌移到中间出牌区(原打牌动画),过牌显示"要不起"
                pcall(function() this.ReplayPlay(m) end)
            elseif m.CMD == "6751" then
                -- 优先出牌人:Callback1751 会把对家手牌藏起来(实时对家是盖背)。回放要一直明牌,
                -- 所以广播让它设置首出牌/计时/清分后,【同一步内立刻】把所有家的牌重新摆出来,避免闪一下。
                pcall(function() Event.Brocast(m.CMD, m) end)
                pcall(function()
                    for s = 1, 4 do
                        if players[s] and serverData.cards and serverData.cards[s] then this.replayLayoutSeat(s) end
                    end
                end)
            elseif m.CMD == "6762" then
                -- 摊开手牌(结算时把输家剩牌显示在头像下方):回放里牌一直是明牌,不需要再摊,跳过

            else
                pcall(function() Event.Brocast(m.CMD, m) end)
            end
            coroutine.wait(0.7 / (REPLAY_SPEED_MULT or 1)) -- 倍速由吓牌控制条写入全局 REPLAY_SPEED_MULT
        end
    end
    if rep.GAME_CALC then
        pcall(function() Event.Brocast("6761", rep.GAME_CALC) end) -- 小结算
    end
end

function ShengSiDuGamePanel.VideoPlay(msg, playersZ)
    local index = 0
    local lastTime
    local lastPokers = {}
    local playerPokers = {}
    for i = 1, #playersZ do
        playerPokers[i] = {}
        for k = 1, msg.GAME_START.roomInfo.ruleInfo.cardNum do
            local poker = playersZ[i].pokers[k].img_poker
            playerPokers[i][k] = poker
        end
    end
    local fun = function()
        local time = Time.time
        local canplay
        lastTime, canplay = this.canPlayVideo(lastTime, time)
        if canplay then
            if msg.GAME_BATTLE[index + 1] then
                local playerIndex0 = playVideoData.playerIndex[msg.GAME_BATTLE[index + 1].userId]
                this.updateTimer(playerIndex0, 15)
            else
                for i = 1, 4 do
                    LuaHelper.SetActive(players[i].img_timer, false)
                    LuaHelper.SetActive(players[i].armatureName, false)
                end
            end
            if index == 0 then
                index = 1
                -- 第一次,先隐藏掉牌
                for i = 2, 4 do
                    for j = 1, 16 do
                        local pokertf = players[i].pokers[j].img_poker.transform
                        LuaHelper.SetActive(pokertf, false)
                        pokertf.sizeDelta = {x = 119, y = 164}
                        pokertf.localPosition = {x = 0, y = 0, z = 0}
                    end
                end
                for i = 1, 4 do
                    players[i].txt_pokerNum.text =
                        "剩余<color=#FBFF21>" .. msg.GAME_START.roomInfo.ruleInfo.cardNum .. "</color>张"
                    LuaHelper.SetActive(players[i].txt_pokerNum, true)
                end
                return
            end
            -- 从第二次开始,出牌
            local data = msg.GAME_BATTLE[index]
            if data then
                local playerIndex = playVideoData.playerIndex[data.userId]
                local cardIdsTemp
                if data.mainCardIds then
                    cardIdsTemp = data.mainCardIds
                    if data.attachedCardIds and data.attachedCardIds ~= "" then
                        cardIdsTemp = cardIdsTemp .. "," .. data.attachedCardIds
                    end
                else
                    cardIdsTemp = data.tobeCardIds
                end
                if cardIdsTemp and #cardIdsTemp >= 3 then
                    local tobeCardIds = string.split(cardIdsTemp, ",")
                    local pokerTbl = {}
                    local pokerPositions = {}
                    local subPosition = {
                        x = -playersZ[playerIndex].tf.localPosition.x,
                        y = -playersZ[playerIndex].tf.localPosition.y,
                        z = 0
                    }
                    local leftpokersX = -(#tobeCardIds - 1) * 55 + subPosition.x
                    for k, v in pairs(tobeCardIds) do
                        local pokerIndex = playVideoData.players[playerIndex].pokerIndex[tonumber(v)]
                        local pokerTransform = playersZ[playerIndex].pokers[pokerIndex].img_poker.transform
                        LuaHelper.SetActive(pokerTransform, true)
                        table.insert(pokerTbl, pokerTransform)
                        table.insert(pokerPositions, {x = leftpokersX + (k - 1) * 110, y = subPosition.y, z = 0})
                        playerPokers[playerIndex][pokerIndex] = nil
                    end
                    local pokerNum = 0
                    for k, v in pairs(playerPokers[playerIndex]) do
                        if v then
                            pokerNum = pokerNum + 1
                        end
                    end
                    playersZ[playerIndex].txt_pokerNum.text = "剩余<color=#FBFF21>" .. pokerNum .. "</color>张"
                    for k, v in pairs(lastPokers) do
                        LuaHelper.SetActive(v, false)
                    end
                    lastPokers = pokerTbl
                    this.moves(pokerTbl, pokerPositions, {{x = 119, y = 164}}, 0.2)
                    if playerIndex == 1 then
                        local pokers = {}
                        for k, v in pairs(playerPokers[1]) do
                            if v then
                                table.insert(pokers, v)
                            end
                        end
                        this.clearUpPoker(pokers)
                    end
                    if data.actionType then
                        if data.actionType == 22 then
                            this.liandui()
                        elseif data.actionType == 41 then
                            this.shunzi()
                        elseif data.actionType == 51 or data.actionType == 52 then
                            this.plane()
                        elseif data.actionType == 71 then
                            this.bomb()
                        end
                    end
                end
            else
                --如果没有数据了,就播放结算
                this.videoCalculate(playerPokers, msg.GAME_CALC, playersZ)
                UpdateBeat:RemoveListener(playvideoFun)
                playvideoFun = nil
            end
            index = index + 1
        end
    end
    playvideoFun = UpdateBeat:CreateListener(fun)
    UpdateBeat:AddListener(playvideoFun)
end

function ShengSiDuGamePanel.canPlayVideo(lastTime, time)
    if playVideoData.speed == 0 then
        return nil, false
    end
    if lastTime == nil then
        return time, true
    end
    local timeTemp = 2 / playVideoData.speed
    if time - lastTime > timeTemp then
        return lastTime + timeTemp, true
    else
        return lastTime, false
    end
end

-- 回放结算
function ShengSiDuGamePanel.videoCalculate(playerPokers, calc, playersZ)
    local pokers = {}
    for k, v in pairs(playerPokers) do
        pokers[k] = {}
        for k2, v2 in pairs(v) do
            table.insert(pokers[k], v2)
        end
    end
    local leftPokerPosition = {}
    local pokerstf = {}
    local positions = {}
    for k, v in pairs(pokers) do
        if k ~= 1 then
            if k == 2 and #playersZ == 3 then
                leftPokerPosition.x = -(#v - 1) * constNum.pokerSpace[2] + constNum.basePoker[2][1]
                leftPokerPosition.y = constNum.basePoker[2][2]
            elseif k == 2 and playersZ == 2 then
                leftPokerPosition.x = -(#v - 1) * constNum.basePoker[3][1] / 2
                leftPokerPosition.y = constNum.basePoker[3][2]
            else
                leftPokerPosition.x = constNum.basePoker[4][1]
                leftPokerPosition.y = constNum.basePoker[4][2]
            end
            for k2, v2 in pairs(v) do
                local position = {
                    x = leftPokerPosition.x + constNum.pokerSpace[2] * (k2 - 1),
                    y = leftPokerPosition.y,
                    z = 0
                }
                table.insert(pokerstf, v2.transform)
                table.insert(positions, position)
                LuaHelper.SetActive(v2, true)
            end
        end
    end
    this.moves(pokerstf, positions, {{x = 119, y = 164}}, 0.2)
    for k, v in pairs(calc.userScoreInfo) do
        local playerIndex = playVideoData.playerIndex[v.userId]
        if v.score > 0 then
            playersZ[playerIndex].txt_addScore.text = "+" .. v.score
            LuaHelper.SetActive(playersZ[playerIndex].txt_addScore, true)
        elseif v.score == 0 then
            playersZ[playerIndex].txt_addScore.text = tostring(v.score)
            LuaHelper.SetActive(playersZ[playerIndex].txt_addScore, true)
        else
            playersZ[playerIndex].txt_subScore.text = tostring(v.score)
            LuaHelper.SetActive(playersZ[playerIndex].txt_subScore, true)
        end
    end
    if calc.chuntianStatus and calc.chuntianStatus ~= 0 then
        this.spring()
    end
    print("视频回放结束~")
end

function ShengSiDuGamePanel.GCVoiceOnJoinRoomComplete(msg)
    LuaHelper.GetGCloudVoiceManager():ApplyMessageKey(5000)
end

function ShengSiDuGamePanel.GCVoiceOnApplyMessageKeyComplete(msg)
    -- canUseRecordVoice = true
    LuaHelper.GetGCloudVoiceManager():SetMaxMessageLength(10000)
end

function ShengSiDuGamePanel.GCVoiceOnUploadReccordFileComplete(msg)
    cmd_1017.request(3, msg.fileid)
end

function ShengSiDuGamePanel.GCVoiceOnDownloadRecordFileComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local userId = tblVoice[msg.filepath]
        local seat = clientData.IdToSitDownIndex[userId]
        if seat == 1 then
            if not (players[seat].tf.gameObject.activeInHierarchy) then
                seat = 0
            end
        end
        LuaHelper.SetActive(players[seat].img_voice, true)
    end
    LuaHelper.GetGCloudVoiceManager():PlayRecordedFile(msg.filepath)
end

function ShengSiDuGamePanel.GCVoiceOnPlayRecordFilComplete(msg)
    if nil ~= tblVoice and nil ~= tblVoice[msg.filepath] then
        local userId = tblVoice[msg.filepath]
        local seat = clientData.IdToSitDownIndex[userId]
        if seat == 1 then
            if not (players[seat].tf.gameObject.activeInHierarchy) then
                seat = 0
            end
        end
        LuaHelper.SetActive(players[seat].img_voice, false)
        tblVoice[msg.filepath] = nil
    end
    Event.Brocast(GameEvent.OpenBGM, {})
    Event.Brocast(GameEvent.OpenSFX, {})
end

function ShengSiDuGamePanel.ByteHaveOne(n1, n2) 
    local pos1 = 1
    for i = 1, n2 - 1 do
        pos1 = pos1 * 2
    end
    return n1 % (pos1 * 2) >= pos1
end

function ShengSiDuGamePanel.Test()
    this["Callback" .. TestUI.cmd.text](TestUI.msg.text)
    print(
        "<color=#39C5BB>[this.Callback" .. TestUI.cmd.text .. "(msg)]</color> msg = " .. GetTableCode(TestUI.msg.text)
    )
end

function ShengSiDuGamePanel.OnClickUploadLog(go)
    UnityEditorLog("ShengSiDuGamePanel.UploadLogBtnEvent(go) 点击")

    UploadLogToOss("jinniulog"," paodekuai/" ..tostring(userData.ID),true)
    Event.Brocast(GameEvent.PlaySFX,10)
    ----------------------------------------------------------------------------------------
    cmd_1781.request() --在上传时也重连一下，更新桌面数据~
    ----------------------------------------------------------------------------------------
end
