---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 大厅界面逻辑
---

require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local globalData = require "Common.GlobalData"
local userData = require "Common.UserData"
local gameInfo = require "Common.GameInfo"
local luaAppConfig = require "Common.LuaAppConfig"
local uiUtils = require "Util.UiUtils"
local localDataUtils = require "Util.LocalDataUtils"
local animationData = require "Logic.AnimationData"

local cmd_1008 = require "Network.cmd.1008"
local cmd_connection = require "Network.cmd.connection"
local cmd_login = require "Network.cmd.login"
--local cmd_1015 = require "Network.cmd.1015"
local cmd_1021 = require "Network.cmd.1021"
local cmd_1025 = require "Network.cmd.1025"
local cmd_1127 = require "Network.cmd.1127"

local cmd_1160 = require "Network.cmd.1160"
local cmd_1097 = require "Network.cmd.1097"
local cmd_1162 = require "Network.cmd.1162"
local cmd_1190 = require "Network.cmd.1190"

MainPanel = {}
local this = MainPanel

local transform
local gameObject
local luaBehaviour

local player
local rawImageHead
local imageFrame
local textNickName
local textID
local textDiamond
local btnDiamondAdd
-- local textGold
-- local btnGoldAdd
local imageReturn
local imageTitle
local btnClub
local btnClubJoin
-- local btnBaiRen
local btnCreate
local btnCreateBaoZi
local btnCreateMahjong
local btnCreateShunZi
local btnCreatShiSanShui
local btnCreatPaoDeKuai
local btnCreateChuanZhen
local btnTemp
local btnJoinM
local btnStore
local btnActivity
local btnMore
local btnService
local btnShare
local btnRecord
local btnSetting
local btnJoin
-- local imageNotice

local RankScrollView

local toggle_Invite

local isShowActivity = false  -- 关闭活动公告弹窗的每日自动弹出（活动功能未开放，避免突然弹窗）


local versionText
local gameServers = nil

local clubId

--重连登陆房间信息
local tblReconnectGameInfo  --{ip = "ip",port = "1001,zone="zone",gameId=0}

local loginCallFun = nil--登录账号成功后的运行函数

local ScrollViewItem;
local index

local notReconnection = false;

local isJoinRoomFromClub = false;--非加俱乐部房间状态，就是预防在加入俱乐部房间中，触发了重连
local joinRoomFromClubTab = nil;--用于俱乐部加入房间的数据，预防一加入俱乐部房间就切后台的情况

local isUpdateResource = false; --是否在更新资源
local rejoinTheRoom = false; --如果下载资源的时候出现的了重连，这个是判断是否留在大厅

local cmd1008Tab = {};

local isReconnect = true; --不重置

local isReconnectGame = false;--是否正在重连游戏

-- 防止重连/切换Panel时 ShowUI 复用已存在的面板重复触发 OnEnableView，从而重复 Event.AddListener
-- 叠加注册(与 XiaPaiGamePanel.lua/ShengSiDuGamePanel.lua 的 listenersAdded 方案保持一致)。
local listenersAdded = false

local gameCodeConfigTab = {
    xiapai = {name = "吓牌",game = "XiaPai"},
    baozi = {name = "豹子",game = "BaoZi"},
    paodekuai = {name = "跑得快",game = "ShengSiDu"},
    mahjong = {name = "麻将",game = "JunLiMahjong"},
    shisanshui = {name = "十三水",game = "ShiSanShui"},
}

--启动事件--
function MainPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
    --logWarn("Init lua--->>"..gameObject.name)
end

function MainPanel.OnEnableView()
    if not listenersAdded then
        listenersAdded = true
        Event.AddListener(GameEvent.NetReconnect, this.NetReconnect)
        Event.AddListener(cmd_1008.cmd, this.Callback1008)
        Event.AddListener(cmd_connection.cmd, this.CallbackConnection)
        --Event.AddListener(cmd_1015.cmd, this.Callback1015)
        Event.AddListener(cmd_1021.cmd, this.Callback1021)
        Event.AddListener(cmd_1025.cmd, this.Callback1025)
        Event.AddListener(cmd_1127.cmd, this.Callback1127)

        Event.AddListener(cmd_1160.cmd, this.Callback1160)
        Event.AddListener(cmd_1097.cmd, this.Callback1097)
        Event.AddListener(cmd_1162.cmd, this.Callback1162)
        Event.AddListener(cmd_1190.cmd, this.Callback1190)

        Event.AddListener(GameEvent.MissionSignIn, this.MissionSignIn)
        Event.AddListener(GameEvent.URLACTIVE, this.UrlActive)

        Event.AddListener(GameEvent.CreatRoomFromClub, this.CreatRoomFromClub)
        Event.AddListener(GameEvent.JoinRoomFromClub, this.JoinRoomFromClub)
        Event.AddListener(GameEvent.PlayVideoFromClub, this.PlayVideoFromClub)

        Event.AddListener("1134", this.UpdatePlayerMes)  -- 房卡更新推送，实时刷新右上角房卡
    else
        UnityEditorLog("MainPanel.OnEnableView ignored duplicate listeners")
    end

    -- 每次回到大厅都按最新 userData 刷新右上角(创建俱乐部扣房卡后返回大厅即更新)
    if nil ~= textDiamond and nil ~= userData.ID then
        this.UpdatePlayerMes()
    end

    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function MainPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function MainPanel.Update()
    --logWarn("Start lua--->>"..gameObject.name)
end

function MainPanel.OnDisableView()
    if not listenersAdded then
        return
    end
    listenersAdded = false
    Event.RemoveListener(GameEvent.NetReconnect, this.NetReconnect)
    Event.RemoveListener(cmd_1008.cmd, this.Callback1008)
    Event.RemoveListener(cmd_connection.cmd, this.CallbackConnection)
    --Event.RemoveListener(cmd_1015.cmd, this.Callback1015)
    Event.RemoveListener(cmd_1021.cmd, this.Callback1021)
    Event.RemoveListener(cmd_1025.cmd, this.Callback1025)
    Event.RemoveListener(cmd_1127.cmd, this.Callback1127)

    Event.RemoveListener(cmd_1160.cmd, this.Callback1160)
    Event.RemoveListener(cmd_1097.cmd, this.Callback1097)
    Event.RemoveListener(cmd_1162.cmd, this.Callback1162)
    Event.RemoveListener(cmd_1190.cmd, this.Callback1190)

    Event.RemoveListener(GameEvent.MissionSignIn, this.MissionSignIn)
    Event.RemoveListener(GameEvent.URLACTIVE, this.UrlActive)

    Event.RemoveListener(GameEvent.CreatRoomFromClub, this.CreatRoomFromClub)
    Event.RemoveListener(GameEvent.JoinRoomFromClub, this.JoinRoomFromClub)
    Event.RemoveListener(GameEvent.PlayVideoFromClub, this.PlayVideoFromClub)

    Event.RemoveListener("1134", this.UpdatePlayerMes)

    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function MainPanel.InitPanel()
    UnityEditorLog("1")
    local listener = nil

    -- 自定义大厅背景：StreamingAssets/custom/home_bg.png 热替换到背景RawImage
    uiUtils.SetLocalBg(transform, {"Image_Bg"}, "home_bg.png")
    -- 等比铺满(cover)而非拉伸：保证居中的俱乐部卡片不被左右拉伸变形(home_bg 为 1880x1024)
    uiUtils.CoverFull(transform, "Image_Bg", 1880, 1024)

    player = transform:Find("Player").transform
    rawImageHead = LuaHelper.FindComponent(player,"Image_Head/Image_Mask/RawImage_Head","RawImage")
    listener = UIEventListener.Get(rawImageHead.gameObject)
    listener.onClick = this.OnClickHead

    textNickName = LuaHelper.FindComponent(player,"Text_NickName","Text")
    textNickName.color = Color.New(1, 1, 1, 1)   -- 昵称字体改为白色 #fff
    textID = LuaHelper.FindComponent(player,"Text_ID","Text")
    textDiamond = LuaHelper.FindComponent(player,"Image_DiamondBg/Text_Diamond","Text")

    btnDiamondAdd = LuaHelper.FindComponent(player,"Image_DiamondBg/Button_Add","Button")
    listener = UIEventListener.Get(btnDiamondAdd.gameObject)
    listener.onClick = this.OnClickService

    -- textGold = LuaHelper.FindComponent(player,"Image_GoldBg/Text_Gold","Text")

    -- btnGoldAdd = LuaHelper.FindComponent(player,"Image_GoldBg/Button_Add","Button")
    -- listener = UIEventListener.Get(btnGoldAdd.gameObject)
    -- listener.onClick = this.OnClickStore

    imageReturn = LuaHelper.FindComponent(player,"Image_Return","Image")
    listener = UIEventListener.Get(imageReturn.gameObject)
    listener.onClick = this.OnClickCancellation

    imageTitle = LuaHelper.FindComponent(player,"Image_Title","Image")
    listener = UIEventListener.Get(imageTitle.gameObject)
    listener.onClick = this.OnClickTitle
    -- 大厅logo先隐藏(不删除；想恢复就注释掉下面SetActive这行、放开后面那行)
    -- LuaHelper.SetActive(imageTitle, false)
    -- 保留原包预制体 Logo，避免 ARM 翻译环境在 ImageConversion.LoadImage 中崩溃。
    -- uiUtils.SetLocalImageKeepWidth(transform, "Player/Image_Title", "logo.png", 300)

    btnClub = LuaHelper.FindComponent(transform,"MainHall/Button_Club","Button")
    listener = UIEventListener.Get(btnClub.gameObject)
    listener.onClick = this.OnClickClub

    btnClubJoin = LuaHelper.FindComponent(transform,"MainHall/Button_JoinClub","Button")
    listener = UIEventListener.Get(btnClubJoin.gameObject)
    listener.onClick = this.OnClickClubJoin

    -- btnBaiRen = LuaHelper.FindComponent(transform,"MainHall/Button_BaiRen","Button")
    -- listener = UIEventListener.Get(btnBaiRen.gameObject)
    -- listener.onClick = this.OnClickBaiRen

    btnCreate = LuaHelper.FindComponent(transform,"MainHall/Button_Create","Button")
    listener = UIEventListener.Get(btnCreate.gameObject)
    listener.onClick = this.OnClickXiaPai

    btnCreateBaoZi = LuaHelper.FindComponent(transform,"MainHall/Button_CreateBaoZi","Button")
    listener = UIEventListener.Get(btnCreateBaoZi.gameObject)
    listener.onClick = this.OnClickBaoZi

    btnCreateMahjong = LuaHelper.FindComponent(transform,"MainHall/Button_CreateMahjong","Button")
    listener = UIEventListener.Get(btnCreateMahjong.gameObject)
    listener.onClick = this.OnClickMahjong

    -- 同花顺已下线:仅保留按钮引用以便 RefreshGameButtons 将残留预制按钮隐藏(不再绑定点击)
    btnCreateShunZi = LuaHelper.FindComponent(transform,"MainHall/Button_CreateShunZi","Button")

    btnCreatShiSanShui = LuaHelper.FindComponent(transform,"MainHall/Button_CreateShiSanShui","Button")
    listener = UIEventListener.Get(btnCreatShiSanShui.gameObject)
    listener.onClick = this.OnClickShiSanShui

    btnCreatPaoDeKuai = LuaHelper.FindComponent(transform,"MainHall/Button_CreatePaoDeKuai","Button")
    listener = UIEventListener.Get(btnCreatPaoDeKuai.gameObject)
    listener.onClick = this.OnClickPaoDeKuai

    -- 穿针已下线:仅保留按钮引用以便 RefreshGameButtons 将残留预制按钮隐藏(不再绑定点击)
    btnCreateChuanZhen = LuaHelper.FindComponent(transform,"MainHall/Button_CreateChuanZhen","Button")

    btnTemp = LuaHelper.FindComponent(transform,"MainHall/Button_Temp","Button")
    listener = UIEventListener.Get(btnTemp.gameObject)
    listener.onClick = this.OnClickTemp

    btnJoinM = LuaHelper.FindComponent(transform,"MainHall/Button_Join","Button")
    listener = UIEventListener.Get(btnJoinM.gameObject)
    listener.onClick = this.OnClickJoin

    btnStore = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Store","Button")
    listener = UIEventListener.Get(btnStore.gameObject)
    listener.onClick = this.OnClickStore

    btnActivity = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Activity","Button")
    listener = UIEventListener.Get(btnActivity.gameObject)
    listener.onClick = this.OnClickActivity

    btnMore = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_More","Button")
    listener = UIEventListener.Get(btnMore.gameObject)
    listener.onClick = this.OnClickMore

    btnService = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Service","Button")
    listener = UIEventListener.Get(btnService.gameObject)
    listener.onClick = this.OnClickService

    btnShare = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Share","Button")
    listener = UIEventListener.Get(btnShare.gameObject)
    listener.onClick = this.OnClickShare

    btnRecord = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Record","Button")
    listener = UIEventListener.Get(btnRecord.gameObject)
    listener.onClick = this.OnClickRecord

    btnSetting = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Setting","Button")
    listener = UIEventListener.Get(btnSetting.gameObject)
    listener.onClick = this.OnClickSetting

    btnJoin = LuaHelper.FindComponent(transform,"MainHall/Image_DownBg/Button_Join","Button")
    listener = UIEventListener.Get(btnJoin.gameObject)
    listener.onClick = this.OnClickJoin

    -- imageNotice = LuaHelper.FindComponent(transform,"MainHall/Image_Notice","Image")

    RankScrollView = LuaHelper.FindComponent(transform,"MainHall/Image_Rank/ScrollView_Rank","ScrollRect")

    toggle_Invite = LuaHelper.FindComponent(transform,"MainHall/Toggle_Invite","Toggle")
    toggle_Invite.onValueChanged:AddListener(this.onValueChangedInvite)

    -- 大厅精简：隐藏"不接受游戏邀请"开关(含文案Label)；活动按钮保留显示但点击无反应(占位)
    LuaHelper.SetActive(toggle_Invite, false)

    -- ============ 大厅精简：只保留俱乐部一个入口 ============
    -- 注：7个游戏卡片(吓牌/豹子/麻将/顺子/十三水/跑得快/穿针)由 RefreshGameButtons() 统一隐藏
    LuaHelper.SetActive(btnTemp, false)              -- 敬请期待占位卡
    LuaHelper.SetActive(btnJoinM, false)             -- 加入房间(游戏入口)
    LuaHelper.SetActive(btnClubJoin, false)          -- 加入俱乐部(改为进俱乐部列表内加入)
    -- 俱乐部卡片居中显示 + 放大(宽+10%，高度往上+20%/往下+5%，允许拉伸)
    local clubRect = LuaHelper.FindRectTransform(transform, "MainHall/Button_Club")
    if nil ~= clubRect then
        local w = clubRect.sizeDelta.x
        local h = clubRect.sizeDelta.y
        clubRect.sizeDelta = Vector2(w * 1.25, h * 1.25)              -- 宽+10%，高+25%(上20%+下5%)
        -- pivot为中心，上多下少需把中心上移 原高*(20%-5%)/2
        clubRect.anchoredPosition = Vector2(0, -53 + h * (0.20 - 0.05) / 2)
    end
    -- 隐藏俱乐部卡片图片的显示(背景图已有俱乐部图标，避免重叠)，但整张卡区域仍可点击进入俱乐部
    local clubImg = LuaHelper.FindComponent(transform, "MainHall/Button_Club", "Image")
    if nil ~= clubImg then
        clubImg.color = Color.New(1, 1, 1, 0)   -- alpha=0：图片透明不可见
        clubImg.raycastTarget = true            -- 仍接收点击(透明不影响射线检测)
    end
    -- =====================================================

    listener = nil
    UnityEditorLog("0")

    -- 初始隐藏所有游戏按钮，等1008返回后根据服务端配置显示
    this.RefreshGameButtons()
end

function MainPanel.ShowViewByArgs(argTable)
    if nil ~= argTable and nil ~= argTable.roomId then
        isReconnectGame = true
        UnityEditorLog("登录重连~ isReconnectGame:"..tostring(isReconnectGame))
        -- 【重连闪大厅修复】重连回桌时 MainPanel 只是过渡路由(本帧下面就会 ShowUI 对应 GamePanel,
        -- 随后 GamePanel 打开时把 MainPanel 关掉销毁)。但它的大厅背景(Image_Bg)+大厅内容(MainHall)
        -- 这一帧已经可见 → 真机表现为"重连先闪一下大厅再回到牌桌"。重连分支里立刻把这两块藏掉,
        -- 整个重连过程 MainPanel 不露脸。非重连的正常进大厅走的是 ShowUI 新建实例、默认 active,不受影响。
        pcall(function()
            if nil ~= transform then
                local bg = transform:Find("Image_Bg")
                if nil ~= bg then LuaHelper.SetActive(bg.gameObject, false) end
                local hall = transform:Find("MainHall")
                if nil ~= hall then LuaHelper.SetActive(hall.gameObject, false) end
            end
        end)
    end

    local fun = function()
        -- LuaHelper.SetActive(btnTurntable, false)
        -- LuaHelper.SetActive(btnInvite, false)

        -- this.StartAnimtion()
        tblReconnectGameInfo = nil
        gameServers = {}
        globalData.CurGameCode = 0
        -- LuaHelper.SetActive(imageRedPoint, false)
        --LuaHelper.SetScreenSize(1)
        --Event.Brocast(GameEvent.SetScreenOrientation,1)
        -- GCloudVoice语音只在移动端使用，桌面端跳过（Application未注册到toLua）
        -- if (Application.platform == RuntimePlatform.Android) or (Application.platform == RuntimePlatform.IPhonePlayer) then
        --     LuaHelper.GetGCloudVoiceManager():SetAppInfo(luaAppConfig.GCloundVoiceAppId,luaAppConfig.GCloundVoiceAppKey,userData.ID)
        -- end
        -- LuaHelper.GetGCloudVoiceManager():SetServerInfo(luaAppConfig.GCloundVoiceUrl)

        --if roomId ~= nil and roomId	~= "" then
        --    Event.Brocast(GameEvent.ShowUI,"MainPanel", {roomId = roomId, ip = ip, port = port, zone = zone, gameId = gameId})
        --else
        --    Event.Brocast(GameEvent.ShowUI,"MainPanel")
        --end

        if nil ~= argTable then
            if nil ~= argTable.from then
                if argTable.isUrlActive == true then
                    AppConst.TcpPort = argTable.port
                    AppConst.Host = argTable.ip
                    AppConst.Zone = argTable.zone
                    globalData.CurGameCode = argTable.curGameCode
                    globalData.UrlRoomId = argTable.urlRoomId
                    gameServers[globalData.CurGameCode] = {}
                    gameServers[globalData.CurGameCode].gameCode = globalData.CurGameCode
                    gameServers[globalData.CurGameCode].ip = AppConst.Host
                    gameServers[globalData.CurGameCode].port = AppConst.TcpPort
                    gameServers[globalData.CurGameCode].zone = AppConst.Zone
                else
                    AppConst.TcpPort = luaAppConfig.HallPort
                    AppConst.Host = luaAppConfig.HallHost
                    AppConst.Zone = luaAppConfig.HallZone
                    if argTable.clubId ~= nil and argTable.clubId ~= 0 then
                        clubId = argTable.clubId
                    end
                end
                --print(string.format("From:%s, Host:%s, Port:%d, Zone:%s",argTable.from, AppConst.Host, AppConst.TcpPort, AppConst.Zone))
                -- 单服模式下，如果是退回到大厅(from~=nil)，此时已经在HallHost，不需要重新建立连接，否则会触发重复登录导致死循环
                if AppConst.Host == luaAppConfig.HallHost then
                    cmd_1008.request()
                else
                    cmd_connection.request()
                end
            elseif nil ~= argTable.roomId then
                -- 单服务器：登录后已连接已认证，无需再重连独立游戏服(多服务器遗留逻辑在单服会回退到大厅服、
                -- 且 CallbackLogin 用 Host~=HallHost 判断"连到游戏服"才开面板，单服永远是HallHost→卡在大厅)。
                -- 这里直接打开游戏面板并发 1726 回到之前的牌桌(服务端登录时已把 client.RoomID 设好)。
                globalData.CurGameCode = (argTable.gameId ~= nil and argTable.gameId ~= 0) and argTable.gameId or 1 -- 单服吓牌默认1
                -- 关键：注册该游戏的WS协议处理器！否则重连时1726/1722等响应会"no cmd"被丢弃→牌桌不重建→进空房。
                -- 正常进房是经 AddGameCmd 注册的，重连直接开面板这步漏了。
                if (nil ~= globalData.AddGameCmd) and (nil ~= globalData.AddGameCmd[globalData.CurGameCode]) then
                    globalData.AddGameCmd[globalData.CurGameCode]()
                end
                cmd_1008.request() -- 先拉大厅数据，作为牌桌底下的大厅(离桌后回到大厅)
                Event.Brocast(GameEvent.ShowUI, gameInfo.idToName(globalData.CurGameCode).."GamePanel", {reconnectRoomId = argTable.roomId})
                -- local tmp = {}
                -- tmp.reconnectRoomId = argTable.roomId
                -- Event.Brocast(GameEvent.ShowUI, gameInfo.idToName(globalData.CurGameCode).."GamePanel",tmp)
            elseif nil ~= argTable.groupId then
                AppConst.TcpPort = argTable.port
                AppConst.Host = argTable.ip
                AppConst.Zone = argTable.zone
                -- globalData.CurGameCode = 5--argTable.gameId
                globalData.CurGameCode = argTable.gameId
                tblReconnectGameInfo = {}
                tblReconnectGameInfo.groupId = argTable.groupId
                tblReconnectGameInfo.gameId = argTable.gameId
                tblReconnectGameInfo.ip = argTable.ip
                tblReconnectGameInfo.port = argTable.port
                tblReconnectGameInfo.zone = argTable.zone
                gameServers[tblReconnectGameInfo.gameId] = {}
                gameServers[tblReconnectGameInfo.gameId].gameCode = tblReconnectGameInfo.gameId
                gameServers[tblReconnectGameInfo.gameId].ip = tblReconnectGameInfo.ip
                gameServers[tblReconnectGameInfo.gameId].port = tblReconnectGameInfo.port
                gameServers[tblReconnectGameInfo.gameId].zone = tblReconnectGameInfo.zone
                --print(string.format("Host:%s, Port:%d, Zone:%s",AppConst.Host, AppConst.TcpPort, AppConst.Zone))
                cmd_connection.request()
            end
        else
            cmd_1008.request()
            -- cmd_1127.request()
            -- cmd_1025.request()
            if globalData.ShowAD == true then
                globalData.ShowAD = false
                -- Event.Brocast(GameEvent.ShowUI,"AdvertisePanel")
            end
            if isReconnect then
                cmd_1190.request()
                isReconnect = false
            end

        end
        this.UpdatePlayerMes()
        if isShowActivity and isShowActivity == true then
            local lastLoginDate = localDataUtils.GetLastLoginDate()
            if (nil == lastLoginDate) or (lastLoginDate ~= os.date("%x",os.time())) then
                Event.Brocast(GameEvent.ShowUI, "ActivityPanel")
                localDataUtils.SaveLastLoginDate(os.date("%x",os.time()))
            end
            isShowActivity = false
        end
        -- cmd_1025.request()
        --Event.Brocast(GameEvent.ShowUI,"SignInPanel")

        ------------------------------------------------------------------------------------------------------
        local invite = localDataUtils.GetInvite()
        UnityEditorLog("localDataUtils.GetInvite():"..tostring(invite))
        -- toggle_Invite 在 InitPanel 赋值、OnDestroy 置 nil。重连/退出游戏返回大厅时 ShowViewByArgs 可能在
        -- 面板销毁/未初始化的时序窗口被调用，此时 toggle_Invite 为 nil→抛 LuaException 中断大厅显示。加 nil 守卫。
        if nil ~= toggle_Invite then
            if (nil == invite) or (0 == invite) then
                toggle_Invite.isOn = false
            else
                toggle_Invite.isOn = true
            end
        end

    end

    if globalData.ReconnectLogin then   --之前是在游戏处理的 -- 如果出现重连的时候，等待重连完成再连大厅，延迟的时间需要大于延迟设置重连完成的时间
        UnityEditorLog("当前处于重连状态 MainPanel.ShowViewByArgs(argTable) 延迟")
        local timer = Timer.New(fun, 1, 1, false)
        timer:Start()
    else
        fun()
    end
end

function MainPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    player = nil 
    rawImageHead = nil 
    imageFrame = nil 
    textNickName = nil 
    textID = nil 
    textDiamond = nil 
    btnDiamondAdd = nil 
    -- textGold = nil 
    -- btnGoldAdd = nil 
    imageReturn = nil
    imageTitle = nil
    btnClub = nil 
    btnClubJoin = nil 
    -- btnBaiRen = nil 
    btnCreate = nil 
    btnCreateBaoZi = nil
    btnCreatShiSanShui = nil
    btnCreatPaoDeKuai = nil
    btnCreateChuanZhen = nil
    btnTemp = nil
    btnJoinM = nil 
    btnStore = nil 
    btnActivity = nil 
    btnMore = nil 
    btnService = nil 
    btnShare = nil 
    btnRecord = nil 
    btnSetting = nil 
    btnJoin = nil 
    -- imageNotice = nil 

    RankScrollView = nil

    toggle_Invite = nil

    gameServers = nil
    tblReconnectGameInfo = nil

    loginCallFun = nil--登录账号成功后的运行函数
    clubId = nil 

    ScrollViewItem = {}
    index = nil

    isJoinRoomFromClub = false;
    joinRoomFromClubTab = nil;
    isUpdateResource = false;
    rejoinTheRoom = false;

    cmd1008Tab = {};
    isReconnectGame = false;
    --logWarn("MainPanel.OnDestroy---->>>")
end

function MainPanel.CreatRoomFromClub(msg)
    -- if isReconnectGame then
    --     Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
    --     return
    -- end
    UnityEditorLog("创建房间 from club ")
    --Event.Brocast(GameEvent.ShowUI,"BaccaratCreatePanel")
    if msg.clubId == nil or msg.game == nil then 
        return 
    end
    globalData.CurGameCode = gameInfo.nameToId(msg.game)
    if (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        AppConst.Host = gameServers[globalData.CurGameCode].ip
        AppConst.TcpPort = gameServers[globalData.CurGameCode].port
        AppConst.Zone = gameServers[globalData.CurGameCode].zone
        cmd_connection.request()

        loginCallFun = function()
            if msg.clubId ~= nil then 
                local tbl = {}
                tbl.clubId = msg.clubId
                if msg.game == "JunLiMahjong" then 
                    Event.Brocast(GameEvent.ShowUI,string.format("%sCreatPanel",msg.game),tbl)
                elseif msg.game == "PaiJiu" then 
                    Event.Brocast(GameEvent.ShowUI,string.format("%sMainPanel",msg.game),tbl)
                end
            end
        end
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
    end
end

function MainPanel.JoinRoomFromClub(msg)
    -- if isReconnectGame then
    --     Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
    --     return
    -- end
    UnityEditorLog("加入房间 from club")
    UnityEditorLog(string.format("-----MainPanel.JoinRoomFromClub---->>:roomId:%s , clubId:%s",msg.roomId,msg.clubId))
    if msg == nil or msg.roomId == nil or msg.clubId == nil or msg.game == nil or msg.token == nil then
        return
    end
    --if msg == nil or msg.roomId == nil or msg.clubId == nil or msg.game == nil then
    --    return
    --end
    globalData.CurGameCode = gameInfo.nameToId(msg.game)
    if (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        if globalData.ReconnectLogin then
            Event.Brocast(GameEvent.StopBeat, {})
            networkMgr:Stop()
            globalData.ReconnectLogin = false
        end

        AppConst.Host = gameServers[globalData.CurGameCode].ip
        AppConst.TcpPort = gameServers[globalData.CurGameCode].port
        AppConst.Zone = gameServers[globalData.CurGameCode].zone
        cmd_connection.request()

        isJoinRoomFromClub = true
        joinRoomFromClubTab = msg

        --msg.missFun = function()
        --    AppConst.TcpPort = luaAppConfig.HallPort
        --    AppConst.Host = luaAppConfig.HallHost
        --    AppConst.Zone = luaAppConfig.HallZone
        --    if argTable.clubId ~= nil and argTable.clubId ~= 0 then
        --        clubId = msg.clubId
        --    end
        --    cmd_connection.request()
        --end

        loginCallFun = function()
            if msg.game == "PaiJiu" then 
                Event.Brocast(GameEvent.ShowUI,string.format("%sMatchPanel",msg.game),msg)
            else
                Event.Brocast(GameEvent.ShowUI,string.format("%sJoinPanel",msg.game),msg)
            end
        end
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
    end
end

function MainPanel.PlayVideoFromClub(msg)
    if msg == nil or msg.game == nil or msg.callBackFun == nil then 
        return 
    end
    globalData.CurGameCode = gameInfo.nameToId(msg.game)
    if (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        AppConst.Host = gameServers[globalData.CurGameCode].ip
        AppConst.TcpPort = gameServers[globalData.CurGameCode].port
        AppConst.Zone = gameServers[globalData.CurGameCode].zone
        cmd_connection.request()

        loginCallFun = function()
            if msg.callBackFun ~= nil then 
                msg.callBackFun()
            end
        end
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
    end
end


function MainPanel.UpdatePlayerMes()
    -- 【重连崩溃防护】重连回桌时 MainPanel 只是过渡路由,其 ShowViewByArgs 里 fun() 被延迟 1s 执行,
    -- 这 1s 内 GamePanel 打开会把 MainPanel 关掉销毁(Unload 把 textNickName 等置 nil),延迟到点的 fun()
    -- 再访问就 "index nil value" 崩(真机日志每次重连必现)。面板已销毁则直接跳过,不影响已在牌桌的重连。
    if nil == textNickName then return end
    textNickName.text = userData.NickName
    textID.text = userData.ID
    textDiamond.text  = PecuniaryUnit(userData.RoomCard or 0)  -- 右上角显示房卡数量
    -- textGold.text  = PecuniaryUnit(userData.NiuDou)
    uiUtils.UpdateRawHead(userData.Head,rawImageHead)
end

function MainPanel.OnClickHead(go)
    -- Event.Brocast(GameEvent.ShowUI,"PlayerMsgsPanel")
end
---@param msg table 回调数据
function MainPanel.Callback1008(msg)
    print(string.format("----s2c---->  1008 msg:%s",getTableString(msg)))
    --print("Callback1008:")
    if nil == gameServers then
        gameServers = {}
    end
    cmd1008Tab = {}
    -- 清空并重新收集已启用的游戏zone列表
    globalData.EnabledGameZones = {}
    if nil ~= msg then
        for k, v in ipairs(msg) do
            if nil ~= v then
                gameServers[v.gameCode] = v
                -- 记录已启用的zone到globalData供其他面板使用
                if nil ~= v.zone then
                    globalData.EnabledGameZones[v.zone] = true
                end
                -----------------------------------------------------------------
                if nil ~= v.zone and nil ~= v.room_id_prefix then
                    local game = ""
                    if (nil ~= gameCodeConfigTab)and (nil ~= gameCodeConfigTab[v.zone]) and (nil ~= gameCodeConfigTab[v.zone].game) then
                        game = gameCodeConfigTab[v.zone].game
                        --UnityEditorLog("game:"..game)
                    else
                        logError("没有找到对应的游戏~")
                    end
                    local roomArr = string.split(v.room_id_prefix, ',');
                    for k,v in ipairs(roomArr) do
                        cmd1008Tab[v] = game
                    end
                end
                ----------------------------------------------------------------------
            end
        end
    end
    ------------------------------------



    ----------------temp--------------
    -- local tab = {}
    -- tab.gameCode = 1
    -- tab.zone = 'doudizhu'
    -- tab.ip = '192.168.1.11'
    -- tab.port = 9703
    -- gameServers[1]=tab

    -- tab = {}
    -- tab.gameCode = 2
    -- tab.zone = 'niuniu'
    -- tab.ip = '192.168.1.55'
    -- tab.port = 9704
    -- gameServers[2] = tab

    -- tab = {}
    -- tab.gameCode = 3
    -- tab.zone = 'niuniu'
    -- tab.ip = '192.168.1.55'
    -- tab.port = 9705
    -- gameServers[3] = tab

    -- tab = {}
    -- tab.gameCode = 4
    -- tab.zone = 'junlimajiang'
    -- tab.ip = '192.168.1.11'
    -- tab.port = 9706
    -- gameServers[4] = tab

    --local tab = {}
    --tab.gameCode = 29
    --tab.zone = 'zhangpumajiang'
    --tab.ip = '192.168.1.11'
    --tab.port = 9705
    --gameServers[29] = tab

    ---------------------------------
    -- 根据服务端返回的游戏列表控制按钮显隐
    this.RefreshGameButtons()
end

-- 根据gameServers中的游戏列表显示/隐藏大厅游戏按钮
function MainPanel.RefreshGameButtons()
    -- gameCode到按钮的映射
    local buttonMap = {
        [1]  = btnCreate,           -- 欢乐吓牌
        [28] = btnCreateBaoZi,      -- 豹子
        [29] = btnCreateMahjong,    -- 漳浦麻将
        [30] = btnCreateShunZi,     -- 同花顺吓牌
        [31] = btnCreatShiSanShui,  -- 十三水
        [32] = btnCreatPaoDeKuai,   -- 跑得快
        [33] = btnCreateChuanZhen,  -- 穿针
    }
    -- 大厅只保留俱乐部一个入口，所有游戏卡片(含欢乐吓牌)一律隐藏
    for gameCode, btn in pairs(buttonMap) do
        if btn ~= nil then
            LuaHelper.SetActive(btn.gameObject, false)
        end
    end
end

---@param msg table 回调数据
function MainPanel.CallbackConnection(msg)
    print(string.format("----s2c---->  connrction msg:%s",getTableString(msg)))
    --if (globalData.ReconnectLogin == true) and (not isJoinRoomFromClub) then
    --    if AppConst.Host ~= luaAppConfig.HallHost or AppConst.TcpPort ~= luaAppConfig.HallPort or AppConst.Zone ~= luaAppConfig.HallZone then
    --        Event.AddListener(cmd_login.cmd, this.CallbackLogin)
    --    end
    --    return
    --end
    if (globalData.ReconnectLogin == true) then
        if isUpdateResource then
            rejoinTheRoom = true
            return
        end
        if (isJoinRoomFromClub) and (nil ~= joinRoomFromClubTab) then
            --如果当前处于加入俱乐部房间的状态
            Event.Brocast(GameEvent.JoinRoomFromClub, joinRoomFromClubTab)
            return
        else
            if AppConst.Host ~= luaAppConfig.HallHost or AppConst.TcpPort ~= luaAppConfig.HallPort or AppConst.Zone ~= luaAppConfig.HallZone then
                Event.AddListener(cmd_login.cmd, this.CallbackLogin)
            end
            return
        end
    end
    Event.AddListener(cmd_login.cmd, this.CallbackLogin)
    if AppConst.Host == luaAppConfig.HallHost and AppConst.TcpPort == luaAppConfig.HallPort and AppConst.Zone == luaAppConfig.HallZone then
        cmd_login.request(userData.Account,userData.Language,userData.Passwd,userData.AccountType,AppConst.Zone,userData.LoginType,userData.NickName,userData.Head,userData.Sex,userData.verifyCode,userData.loginToken)
    else
        if msg.state == true then
            if nil == globalData.LoadedGameResource[globalData.CurGameCode] or globalData.LoadedGameResource[globalData.CurGameCode] == false then
                local loadFiles = gameInfo.idToFiles(globalData.CurGameCode)
                if (nil ~= loadFiles) and ("" ~= loadFiles) then
                    --Event.Brocast(GameEvent.ShowUI, "LoadingPanel")
                    UnityEditorLog("开始下载游戏"..tostring(loadFiles).."资源~")
                    isUpdateResource = true
                    local zone = ""
                    if (nil ~= globalData.CurGameCode) and (nil ~= gameServers) and (nil ~= gameServers[globalData.CurGameCode]) and (nil ~= gameServers[globalData.CurGameCode].zone) then
                        zone = gameServers[globalData.CurGameCode].zone
                    end
                    LuaHelper.GetGameManager():CheckExtractResource(loadFiles,
                            function()
                                UnityEditorLog(tostring(loadFiles) .."资源下载完成~")
                                globalData.LoadedGameResource[globalData.CurGameCode] = true
                                globalData.AddGameCmd[globalData.CurGameCode]()
                                --登陆
                                if (rejoinTheRoom) then
                                    UnityEditorLog("下载资源过程中，重连了~ 留在大厅吧~")
                                    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "加入房间失败，请重新加入~" });
                                    --Event.Brocast(GameEvent.JoinRoomFromClub, joinRoomFromClubTab)
                                    -----------------------------------------------------------------------
                                    if globalData.ReconnectLogin then
                                        Event.Brocast(GameEvent.StopBeat, {})
                                        networkMgr:Stop()
                                        globalData.ReconnectLogin = false
                                    end

                                    AppConst.TcpPort = luaAppConfig.HallPort
                                    AppConst.Host = luaAppConfig.HallHost
                                    AppConst.Zone = luaAppConfig.HallZone
                                    cmd_connection.request()
                                    -----------------------------------------------------------------------
                                    rejoinTheRoom = false
                                elseif ("" ~= zone) then
                                    cmd_login.request(userData.Account, userData.Language, userData.Passwd, userData.AccountType, zone, userData.LoginType, userData.NickName, userData.Head, userData.Sex, userData.verifyCode, userData.loginToken)
                                end
                                isUpdateResource = false
                                --Event.Brocast(GameEvent.CloseUI, "LoadingPanel")
                            end
                    )
                else
                    if (nil ~= globalData.AddGameCmd) and (nil ~= globalData.AddGameCmd[globalData.CurGameCode]) then
                        globalData.AddGameCmd[globalData.CurGameCode]()
                    end
                    local zone = ""
                    if (nil ~= globalData.CurGameCode) and (nil ~= gameServers) and (nil ~= gameServers[globalData.CurGameCode]) and (nil ~= gameServers[globalData.CurGameCode].zone) then
                        zone = gameServers[globalData.CurGameCode].zone
                    end
                    cmd_login.request(userData.Account, userData.Language, userData.Passwd, userData.AccountType, zone, userData.LoginType, userData.NickName, userData.Head, userData.Sex, userData.verifyCode, userData.loginToken)
                end
            else
                globalData.AddGameCmd[globalData.CurGameCode]()
                cmd_login.request(userData.Account,userData.Language,userData.Passwd,userData.AccountType,gameServers[globalData.CurGameCode].zone,userData.LoginType,userData.NickName,userData.Head,userData.Sex,userData.verifyCode,userData.loginToken)
            end
            --print("connect success ip:"..AppConst.Host..", port:"..tostring(Appconst.TcpPort))
        else
            --print("connect error ip:"..Appconst.Host..", port:"..tostring(Appconst.TcpPort)..", errorMsg:"..msg.contect)
        end
    end
end

---@param msg table 回调数据
function MainPanel.CallbackLogin(msg)
    print(string.format("----s2c---->  login  msg:%s",getTableString(msg)))
    -- print(globalData.ReconnectLogin)
    --print("MainPanel.CallbackLogin")
    if (globalData.ReconnectLogin == true) then
        UnityEditorLog("重连中")
        if isUpdateResource then
            --当前在下载游戏资源，一般下载完就进入游戏了，这里不用再登陆账号了~
            UnityEditorLog("下载资源中")
            return
        end
        if (not isJoinRoomFromClub) then
            if AppConst.Host ~= luaAppConfig.HallHost or AppConst.TcpPort ~= luaAppConfig.HallPort or AppConst.Zone ~= luaAppConfig.HallZone then
                if (not notReconnection) and (nil ~= tblReconnectGameInfo) and (nil ~= tblReconnectGameInfo.roomId) and (tblReconnectGameInfo.roomId ~= "") then    --重连房间的情况
                    --这里是处理一种情况：在原来有房间的情况下，登录大厅完成重连游戏服期间切了后台的在连接游戏服里，但在大厅界面的情况
                    Event.Brocast(GameEvent.ShowUI, gameInfo.idToName(globalData.CurGameCode).."GamePanel",{reconnectRoomId = tblReconnectGameInfo.roomId})
                    tblReconnectGameInfo = {}
                    if IsPanelActive("MainPanel") then
                        --UnityEditorLog("关闭了795 MainPanel")
                        Event.Brocast(GameEvent.CloseUI,"MainPanel")
                    end
                end

                Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)
            end
            return
        end
    end

    Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)
    -- print(string.format("MainPanel.CallbackLogin code:%d, uId:%d, nickName:%s, head:%s",msg.code,msg.uid,msg.nickName,msg.head))

    if AppConst.Host == luaAppConfig.HallHost and AppConst.TcpPort == luaAppConfig.HallPort and AppConst.Zone == luaAppConfig.HallZone then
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

        if msg.loginToken and msg.loginToken ~= "" then
            userData.loginToken = msg.loginToken
            local timeStamp = tostring(msg.tokenValidTime*24*60*60 + os.time())
            localDataUtils.SavePhone(msg.loginToken,timeStamp,2)
        end

        this.UpdatePlayerMes()
        cmd_1008.request()
        cmd_1025.request()
        --cmd_1127.request()
        -- print("MainPanel.CallbackLogin")
    else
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
        if msg.loginToken and msg.loginToken ~= "" then
            userData.loginToken = msg.loginToken
            local timeStamp = tostring(msg.tokenValidTime*24*60*60 + os.time())
            localDataUtils.SavePhone(msg.loginToken,timeStamp,2)
        end
        -- print(string.format("MainPanel.CallbackLogin code:%d, uId:%d, nickName:%s, head:%s, sex:%d, roomCard:%d, inviteCode:%d",msg.code,userData.ID,userData.NickName,userData.Head,userData.Sex,userData.RoomCard,userData.InviteCode))
        if nil ~= tblReconnectGameInfo and nil ~= tblReconnectGameInfo.roomId and tblReconnectGameInfo.roomId ~= "" then
            Event.Brocast(GameEvent.ShowUI, gameInfo.idToName(globalData.CurGameCode).."GamePanel",{reconnectRoomId = tblReconnectGameInfo.roomId})
        -- elseif nil ~= tblReconnectGameInfo and nil ~= tblReconnectGameInfo.groupId and tblReconnectGameInfo.groupId ~= "" then
        --     Event.Brocast(GameEvent.ShowUI, gameInfo.idToName(globalData.CurGameCode).."MainPanel",{groupId = tblReconnectGameInfo.groupId})
        elseif nil ~= loginCallFun then
            loginCallFun()
        else
            Event.Brocast(GameEvent.ShowUI, gameInfo.idToName(globalData.CurGameCode).."MainPanel")
        end
        if IsPanelActive("ActivityPanel") then 
            Event.Brocast(GameEvent.CloseUI,"ActivityPanel")
        end
        --if not isUpdateResource then
            if IsPanelActive("MainPanel") then
                --UnityEditorLog("关闭MainPanel")
                Event.Brocast(GameEvent.CloseUI,"MainPanel")
            end
        --end
    end
    if clubId ~= nil and clubId ~= 0 then 
        Event.Brocast(GameEvent.ShowUI,"ClubViewPanel",{clubId = clubId})
        clubId = nil 
    end

end

-----@param msg table 回调数据
--function MainPanel.Callback1015(msg)
--    print(string.format("----s2c---->  1015msg:%s",getTableString(msg)))
--    userData.NickName = msg.nickName
--    userData.Head = msg.head
--    userData.Gold = msg.gold
--    userData.NiuDou = msg.niuDou
--    userData.Diamond = msg.diamond
--    userData.MaQuan = msg.maQuan
--    textNickName.text = userData.NickName
--    textDiamond.text = PecuniaryUnit(userData.Diamond)
--    -- textGold.text = PecuniaryUnit(userData.NiuDou)
--end

--@param msg table 回调数据
function MainPanel.Callback1021(msg)
    print(string.format("----s2c---->  1021msg:%s",getTableString(msg)))
    if msg.code == 0 then
        local today = os.date("%m月%d日",os.time())
        Event.Brocast(GameEvent.ShowUI, "SignInPanel",{date = today})
    else
        Event.Brocast(GameEvent.ShowUI, "SignedInPanel")
    end
end

--@param msg table 回调数据
function MainPanel.Callback1025(msg)
    print(string.format("----s2c---->  1025msg:%s",getTableString(msg)))
    if msg.code == 0 then
        -- if msg.unreceivedCount and msg.unreceivedCount > 0 then 
        --     LuaHelper.SetActive(imageRedPoint, true)
        -- else
        --     LuaHelper.SetActive(imageRedPoint, false)
        -- end
    end
end

--@param msg table 回调数据
function MainPanel.Callback1127(msg)
    print(string.format("----s2c---->  1127msg:%s",getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    index = 1
    this.SetScrollViewData(RankScrollView,msg.rankingInfo,this.ShangScrollView)
end

--@param msg table 回调数据
function MainPanel.Callback1160(msg)
    print(string.format("----s2c---->  1160msg:%s", getTableString(msg)))
    if not toggle_Invite.isOn then
        msg.roomConfig = cmd1008Tab
        Event.Brocast(GameEvent.ShowUI, "InvitePanel", msg)
    end
    ------------------------------------------------------------------------------
    --local invite = localDataUtils.GetInvite()
    --if (nil == invite) or (0 == invite) then
    --    msg.roomConfig = cmd1008Tab
    --    Event.Brocast(GameEvent.ShowUI, "InvitePanel", msg)
    --end
end
--@param msg table 回调数据
function MainPanel.Callback1097(msg)
    print(string.format("----s2c---->  1097msg:%s", getTableString(msg)))
    if nil ~= msg.EVENT then
        if "PALYER_JOIN_CLUB_ROOM" == msg.EVENT then

        elseif "ROOM_CURRENTBANO" == msg.EVENT then

        elseif "USER_DIAMOND_UPDATE" == msg.EVENT then
            if not IsPanelActive("ClubRoomPanel") then
                cmd_1162.request()
            end
        end
    end
end
--@param msg table 回调数据
function MainPanel.Callback1162(msg)
    print(string.format("----s2c---->  1097msg:%s", getTableString(msg)))
    if ((nil == msg.toUserId) or (msg.toUserId == userData.ID)) and (nil ~= msg.diamond) then
        userData.Diamond = msg.diamond
        -- 右上角现在显示的是房卡(RoomCard)，这里不再用钻石覆盖，避免显示成0
    end
end

--@param msg table 回调数据
function MainPanel.Callback1190(msg)
    print(string.format("----s2c---->  1190msg:%s", getTableString(msg)))
    if nil ~= msg and 0 ~= msg.gameId and "" ~= msg.roomId and "" ~= msg.ip and 0 ~= msg.port and "" ~= msg.zone then
        this.ShowViewByArgs(msg)
    end
end

function MainPanel.MissionSignIn(msg)
    cmd_1021.request()
end

function MainPanel.UrlActive(msg)
    if nil ~= msg then
        if nil ~= msg.gameCode and nil ~= msg.roomId and nil ~= msg.ip and nil ~= msg.port and nil ~= msg.zone then
            AppConst.Host = msg.ip
            AppConst.TcpPort = msg.port
            AppConst.Zone = msg.zone
            globalData.CurGameCode = msg.gameCode
            globalData.UrlRoomId = msg.roomId
            gameServers[globalData.CurGameCode].ip = AppConst.Host
            gameServers[globalData.CurGameCode].port = AppConst.TcpPort
            gameServers[globalData.CurGameCode].zone = AppConst.Zone
            cmd_connection.request()
        end
    end
end

---@param msg table
function MainPanel.NetReconnect(msg)
    -- 断线重连，刷新房间信息
    this.UpdatePlayerMes()
end

function MainPanel.OnClickService(go)
    -- 客服入口:暂无功能(点击无反应)。十三水已并入俱乐部牌桌列表,从俱乐部进入。
end

function MainPanel.OnClickActivity(go)
    -- 活动入口:暂无功能(点击无反应)。
end

function MainPanel.OnClickMore(go)
    Event.Brocast(GameEvent.ShowUI, "RulePanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function MainPanel.OnClickStore(go)
    -- Event.Brocast(GameEvent.ShowUI,"RechargePanel")
end

function MainPanel.OnClickShare(go)
    Event.Brocast(GameEvent.ShowUI,"SharePanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function MainPanel.OnClickRecord(go)
    Event.Brocast(GameEvent.ShowUI,"RecordPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function MainPanel.OnClickSetting(go)
    Event.Brocast(GameEvent.ShowUI,"SettingPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function MainPanel.OnClickCancellation(go)
    Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否退出登录",
                                                    funcCommit = function()
                                                        -- 登出清理：停心跳+清空待回应请求+断连接，否则切号时旧心跳/旧请求超时误报断线
                                                        local cmdHandler = require "Network.CmdHandler"
                                                        cmdHandler.CleanupForLogout()
                                                        localDataUtils.ClearAccount()
                                                        localDataUtils.SavePhone("","",2)
                                                        localDataUtils.SaveLoginInfo("")
                                                        localDataUtils.ClearRefreshToken() -- 必须在 ShowUI(LoginPanel) 之前清除，否则 LoginPanel.Start 会先读取旧 token 导致自动重连
                                                        Event.Brocast(GameEvent.ShowUI,"LoginPanel")
                                                        Event.Brocast(GameEvent.CloseUI,"MainPanel")
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
end

function MainPanel.OnClickTitle(go)
    UnityEditorLog("MainPanel.OnClickTitle(go)")
    UploadLogToOss("jinniulog","hall/" ..tostring(userData.ID),true)
end

function MainPanel.onValueChangedInvite(isOn)
    if isOn then
        localDataUtils.SaveInvite(1)
    else
        localDataUtils.SaveInvite(0)
    end
end

function MainPanel.OnClickClub(go)
    Event.Brocast(GameEvent.ShowUI,"ClubViewPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function MainPanel.OnClickClubJoin(go)
    Event.Brocast(GameEvent.ShowUI,"ClubJoinPanel")
end

-- function MainPanel.OnClickBaiRen(go)
--     UnityEditorLog("点击了加入BaiRen房间的按键")
--     globalData.CurGameCode = gameInfo.nameToId("PaiJiu")
--     if (nil == gameServers[globalData.CurGameCode]) then
--         cmd_1008.request()
--     else
--         AppConst.Host = gameServers[globalData.CurGameCode].ip
--         AppConst.TcpPort = gameServers[globalData.CurGameCode].port
--         AppConst.Zone = gameServers[globalData.CurGameCode].zone
--         cmd_connection.request()

--         loginCallFun = function()
--             Event.Brocast(GameEvent.ShowUI,"PaiJiuMatchPanel")
--         end
--         Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
--     end
-- end


-- function MainPanel.OnClickPaiJiu(go)
--     globalData.CurGameCode = gameInfo.nameToId("PaiJiu")
--     if (nil == gameServers) or (nil == gameServers[globalData.CurGameCode]) then
--         cmd_1008.request()
--     else
--         AppConst.Host = gameServers[globalData.CurGameCode].ip
--         AppConst.TcpPort = gameServers[globalData.CurGameCode].port
--         AppConst.Zone = gameServers[globalData.CurGameCode].zone
--         cmd_connection.request()

--         loginCallFun = function()
--             Event.Brocast(GameEvent.ShowUI,"PaiJiuCreatePanel")
--         end
--         Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
--     end

-- end

function MainPanel.OnClickXiaPai(go)
    if isReconnectGame then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
        return
    end
    globalData.CurGameCode = gameInfo.nameToId("XiaPai")
    if (nil == gameServers) or (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        -- Go后端大厅和游戏在同一服务器，已登录不需要重连，直接打开创建房间面板
        -- 注册吓牌协议处理器（原版在连接游戏服时动态注册）
        local cmdHandler = require "Network.CmdHandler"
        cmdHandler.AddXiaPai()
        Event.Brocast(GameEvent.ShowUI,"XiaPaiCreatePanel")
        return
    end
    do return end
    -- 以下是原版逻辑（连接独立游戏服），暂时不走
    if (nil == gameServers) or (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        AppConst.Host = gameServers[globalData.CurGameCode].ip
        AppConst.TcpPort = gameServers[globalData.CurGameCode].port
        AppConst.Zone = gameServers[globalData.CurGameCode].zone
        cmd_connection.request()

        loginCallFun = function()
            Event.Brocast(GameEvent.ShowUI,"XiaPaiCreatePanel")
        end
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

function MainPanel.OnClickBaoZi(go)
    if isReconnectGame then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
        return
    end
    globalData.CurGameCode = gameInfo.nameToId("BaoZi")
    if (nil == gameServers) or (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    end
    -- Go后端单服务器，已登录不需要重连，直接打开创建房间面板
    local cmdHandler = require "Network.CmdHandler"
    cmdHandler.AddBaoZi()
    Event.Brocast(GameEvent.ShowUI,"BaoZiCreatePanel")
end

function MainPanel.OnClickMahjong(go)
    if isReconnectGame then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
        return
    end
    globalData.CurGameCode = gameInfo.nameToId("JunLiMahjong")
    if (nil == gameServers) or (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        AppConst.Host = gameServers[globalData.CurGameCode].ip
        AppConst.TcpPort = gameServers[globalData.CurGameCode].port
        AppConst.Zone = gameServers[globalData.CurGameCode].zone
        cmd_connection.request()

        loginCallFun = function()
            Event.Brocast(GameEvent.ShowUI,"JunLiMahjongCreatPanel")
        end
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
    end
end

function MainPanel.OnClickShiSanShui(go)
    if isReconnectGame then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
        return
    end
    -- 十三水走Go后端（十三张），和豹子一样的单服模式
    globalData.CurGameCode = gameInfo.nameToId("ShiSanShui")
    local cmdHandler = require "Network.CmdHandler"
    cmdHandler.AddShiSanShui()
    Event.Brocast(GameEvent.ShowUI,"ShiSanShuiCreatePanel")
end

function MainPanel.OnClickPaoDeKuai(go)
    if isReconnectGame then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="当前正在重连游戏~"})
        return
    end
    globalData.CurGameCode = gameInfo.nameToId("ShengSiDu")
    if (nil == gameServers) or (nil == gameServers[globalData.CurGameCode]) then
        cmd_1008.request()
    else
        AppConst.Host = gameServers[globalData.CurGameCode].ip
        AppConst.TcpPort = gameServers[globalData.CurGameCode].port
        AppConst.Zone = gameServers[globalData.CurGameCode].zone
        cmd_connection.request()

        loginCallFun = function()
            Event.Brocast(GameEvent.ShowUI,"ShengSiDuCreatePanel")
        end
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_login })
    end
end

function MainPanel.OnClickTemp(go)
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "敬请期待~"});
end

function MainPanel.OnClickJoin(go)
    UnityEditorLog("点击了加入房间的按键")
    if (nil == cmd1008Tab) or (nil == next(cmd1008Tab)) then
        cmd_1008.request()
        return
    end
    Event.Brocast(GameEvent.ShowUI,"JoinPanel",{roomConfig = cmd1008Tab})
    --Event.Brocast(GameEvent.PlaySFX,10)
end


function MainPanel.StartAnimtion()
    local animStore = btnStore.transform:Find("Sprite").transform
    LuaHelper.StartDragonBones(animStore.gameObject,"Sprite",0.5)

    -- local animNotice = imageNotice.transform:Find("armatureName").transform
    -- LuaHelper.StartDragonBones(animNotice.gameObject,"newAnimation",0.5)

    -- local animBaiRen = btnBaiRen.transform:Find("armatureName").transform
    -- LuaHelper.StartDragonBones(animBaiRen.gameObject,"brc",0.5)
    
    -- local animCreate = btnCreate.transform:Find("armatureName").transform
    -- LuaHelper.StartDragonBones(animCreate.gameObject,"cjfj",0.5)

    -- local animClub = btnClub.transform:Find("armatureName").transform
    -- LuaHelper.StartDragonBones(animClub.gameObject,"hyq",0.5)


end


function MainPanel.SetScrollViewData(go, data, fun)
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
                LuaHelper.SetActive(ScrollViewItem[name][i], false);
            end
        else
            for i = (#ScrollViewItem[name]) + 1, count do
                local obj = LuaHelper.CloneRectTransform(Item, Content);
                table.insert(ScrollViewItem[name], obj)
            end
        end
        if count > 0 then
            for i = 1, count do
                fun(ScrollViewItem[name][i], data[i])
            end
        end
    else
        UnityEditorLog("SetScrollViewData Item 为空")
    end
end

function MainPanel.ShangScrollView(go, data)

    local imageHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    local textName = LuaHelper.FindComponent(go.transform,"Text_Name","Text")
    local textIdcc = LuaHelper.FindComponent(go.transform,"Text_ID","Text")
    local textNum = LuaHelper.FindComponent(go.transform,"Image_Gold/Text_Gold","Text")
    local textRank = LuaHelper.FindComponent(go.transform,"Text_Rank","Text")

    local image1 = LuaHelper.FindComponent(go.transform,"Image1","Image")
    local image2 = LuaHelper.FindComponent(go.transform,"Image2","Image")
    local image3 = LuaHelper.FindComponent(go.transform,"Image3","Image")

    LuaHelper.SetActive(image1,false)
    LuaHelper.SetActive(image2,false)
    LuaHelper.SetActive(image3,false)
    LuaHelper.SetActive(textRank,false)

    ----------------------------------------------------------------------------------------
    if nil ~= data then
        uiUtils.UpdateRawHead(data.head, imageHead)
        textIdcc.text = "ID:" .. tostring(data.userId)
        textName.text = tostring(data.nickName)
        textNum.text = tostring(data.diamond)
        if index >  3 then 
            textRank.text = tostring(index)
            LuaHelper.SetActive(textRank,true)
        else
            if index == 1 then 
                LuaHelper.SetActive(image1,true)
            elseif index == 2 then 
                LuaHelper.SetActive(image2,true)
            elseif index == 3 then 
                LuaHelper.SetActive(image3,true)
            end
        end
    end
    index = index + 1
    LuaHelper.SetActive(go, true)
end
