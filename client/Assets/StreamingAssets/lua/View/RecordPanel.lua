---
--- Created by Tool
--- DateTime:
--- Des: zhanji
---

require "Common.define"
local Event = require "events"
local globalData = require "Common.GlobalData"
local uiUtils = require "Util.UiUtils"
local userData = require "Common.UserData"
local json = require "cjson"
local luaAppConfig = require "Common.LuaAppConfig"

local Cmd_1301 = require "Network.cmd.1301"
local Cmd_1302 = require "Network.cmd.1302"

local transform
local gameObject
local luaBehaviour

RecordPanel = {}
local this = RecordPanel

local btnClose
local Record
local RecordScrollView
local imageSelfTitle
local imageClubTitle
local Num_Txt
local Next_Btn
local Previous_Btn

local Details
local DetailsClose_Btn
local PlayerNames
local ScrollView_Details

local PlayerID_InputF
local Search_Btn
--local Game_Tog
--local Game_Txt
local SwitchGame_Btn
local SwitchGame_Txt
local SwitchGameScrollView
-----------------------------------------------------------------
local ScrollViewItem

-- 战绩详情格子里"动态生成的卡牌图片"缓存与尺寸(纯代码生成，不依赖编辑器/prefab)
-- key = 格子(Text组件)的InstanceID, value = {Image,...}
local DetailCardCache = {}
local DETAIL_CARD_W = 52       -- 单张牌宽(大幅放大)
local DETAIL_CARD_H = 78       -- 单张牌高(大幅放大)
local DETAIL_CARD_STEP = 24    -- 同一行相邻牌横向间距(<宽=叠放)
local DETAIL_ROW_GAP = 28      -- 上行(底牌)/下行(明牌)各自相对中心的垂直偏移
local DETAIL_ROW_H = 180       -- 详情每行高度(大幅加高以容纳上下两行放大的牌)

local pageNo = 1
local totalPage = 1

local clubId = nil
local userId = nil

local uniqueCode = nil
local gameCode = nil

local playerNameList = {}

--local mahjongAndpaodekuaiData = {}

local gameCodeValue;
--------------------------------------------------------------------------------------------------
-- 全量游戏列表（运行时根据globalData.EnabledGameZones过滤）
local allGameCodeConfigTab = {
    {name = "吓牌",value = "xiapai"},
    {name = "豹子",value = "baozi"},
    {name = "跑得快",value = "paodekuai"},
    {name = "麻将",value = "mahjong"},
    {name = "十三水",value = "shisanshui"},
}
local gameCodeConfigTab = {}

local function refreshGameCodeConfigTab()
    gameCodeConfigTab = {}
    local enabled = globalData.EnabledGameZones or {}
    for _, item in ipairs(allGameCodeConfigTab) do
        if enabled[item.value] then
            table.insert(gameCodeConfigTab, item)
        end
    end
    -- 如果没有任何启用游戏（可能还没收到1008），显示全部
    if #gameCodeConfigTab == 0 then
        gameCodeConfigTab = allGameCodeConfigTab
    end
end

--启动事件--
function RecordPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function RecordPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(Cmd_1301.cmd, this.Callback1301)
    Event.AddListener(Cmd_1302.cmd, this.Callback1302)
end

function RecordPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function RecordPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(Cmd_1301.cmd, this.Callback1301)
    Event.RemoveListener(Cmd_1302.cmd, this.Callback1302)
end

function RecordPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    btnClose = LuaHelper.FindComponent(transform, "Record/Button_Close", "Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    Record = LuaHelper.FindComponent(transform, "Record", "RectTransform")

    RecordScrollView = LuaHelper.FindComponent(transform, "Record/ScrollView_Record", "ScrollRect")

    imageSelfTitle = LuaHelper.FindComponent(transform, "Image_SelfTitle", "Image")
    imageClubTitle = LuaHelper.FindComponent(transform, "Image_ClubTitle", "Image")
    -- Image_ClubTitle 在预制体里没指定sprite(空图会渲染成白色方块)，透明隐藏避免"所有人战绩"视图顶部出现白块
    if nil ~= imageClubTitle then imageClubTitle.color = Color.New(1, 1, 1, 0) end

    Num_Txt = LuaHelper.FindComponent(transform, "Record/Num_Txt", "Text")
    Next_Btn = LuaHelper.FindComponent(transform, "Record/Next_Btn", "Button")
    listener = UIEventListener.Get(Next_Btn.gameObject)
    listener.onClick = this.NextBtnEvent
    Previous_Btn = LuaHelper.FindComponent(transform, "Record/Previous_Btn", "Button")
    listener = UIEventListener.Get(Previous_Btn.gameObject)
    listener.onClick = this.PreviousBtnEvent

    Details = LuaHelper.FindComponent(transform, "Details", "RectTransform")
    DetailsClose_Btn = LuaHelper.FindComponent(transform, "Details/Close_Btn", "Button")
    listener = UIEventListener.Get(DetailsClose_Btn.gameObject)
    listener.onClick = this.DetailsCloseBtnEvent
    -- 战绩详情表头字号(原25太小看不清)，只调表头(Details_Img下的标题)，行内数据字号不动
    local DETAIL_HEADER_FONT = 28
    PlayerNames = {}
    for i = 1, 10 do
        local temp =
            LuaHelper.FindComponent(transform, string.format("Details/Details_Img/PlayerName%d_Txt", i), "Text")
        -- 昵称表头保持原有BestFit自动适配(不改字号)，否则长昵称会显示不全
        table.insert(PlayerNames, temp)
    end
    -- 表头"局数"列标题也调大
    local headIndexTxt = LuaHelper.FindComponent(transform, "Details/Details_Img/Index_Txt", "Text")
    if nil ~= headIndexTxt then headIndexTxt.fontSize = DETAIL_HEADER_FONT end
    playerNameList = {}
    ScrollView_Details = LuaHelper.FindComponent(transform, "Details/ScrollView_Details", "ScrollRect")

    PlayerID_InputF = LuaHelper.FindComponent(transform, "Record/Search/PlayerID_InputF", "InputField")
    Search_Btn = LuaHelper.FindComponent(transform, "Record/Search/Search_Btn", "Button")
    listener = UIEventListener.Get(Search_Btn.gameObject)
    listener.onClick = this.SearchBtnEvent

    --Game_Tog = LuaHelper.FindComponent(transform, "Record/Game_Tog", "Toggle")
    --Game_Tog.onValueChanged:AddListener(this.OnValueChangedGameTog)
    --Game_Txt = LuaHelper.FindComponent(transform, "Record/Game_Tog/Label", "Text")

    SwitchGame_Btn = LuaHelper.FindComponent(transform, "Record/SwitchGame_Btn", "Button")
    listener = UIEventListener.Get(SwitchGame_Btn.gameObject)
    listener.onClick = this.SwitchGameBtnEvent
    SwitchGame_Txt = LuaHelper.FindComponent(transform, "Record/SwitchGame_Btn/Text", "Text")
    SwitchGameScrollView = LuaHelper.FindComponent(transform, "Record/SwitchGame_Btn/SwitchGameScrollView", "ScrollRect")

    listener = nil
end

function RecordPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnClose = nil
    Record = nil
    RecordScrollView = nil
    imageSelfTitle = nil
    imageClubTitle = nil
    Num_Txt = nil
    Next_Btn = nil
    Previous_Btn = nil
    Details = nil
    DetailsClose_Btn = nil
    PlayerNames = {}
    ScrollView_Details = nil

    PlayerID_InputF = nil
    Search_Btn = nil

    --Game_Tog = nil
    --Game_Txt = nil
    SwitchGame_Btn = nil
    SwitchGame_Txt = nil
    SwitchGameScrollView = nil

    ScrollViewItem = nil
    pageNo = 1
    totalPage = 1
    clubId = nil
    userId = nil
    uniqueCode = nil
    gameCode = nil
    playerNameList = {}

    --mahjongAndpaodekuaiData = {}
    gameCodeValue = nil;
    --logWarn("RecordPanel.OnDestroy---->>>");
end

function RecordPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    refreshGameCodeConfigTab()
    -- 支持从指定游戏直达战绩(如麻将大厅「战绩」按钮直达麻将)：argTable.gameCode 优先，否则默认第一个启用游戏
    local pickValue = nil
    local pickName = nil
    if nil ~= argTable and nil ~= argTable.gameCode then
        for _, item in ipairs(gameCodeConfigTab) do
            if item.value == argTable.gameCode then
                pickValue = item.value
                pickName = item.name
                break
            end
        end
    end
    if nil == pickValue and nil ~= gameCodeConfigTab[1] then
        pickValue = gameCodeConfigTab[1].value
        pickName = gameCodeConfigTab[1].name
    end
    if nil ~= pickValue then
        gameCodeValue = pickValue
        SwitchGame_Txt.text = pickName
    end
    this.SetScrollViewData(SwitchGameScrollView, gameCodeConfigTab, this.SwitchGameScrollView)

    if argTable ~= nil and argTable.clubId ~= nil then
        clubId = argTable.clubId
        --if Game_Tog.isOn then
        if ("mahjong" == gameCodeValue) then
            Cmd_1301.request(argTable.clubId, 0, nil, gameCodeValue)
        else
            Cmd_1301.request(argTable.clubId, 0)
        end
        LuaHelper.SetActive(imageSelfTitle, false)
        LuaHelper.SetActive(imageClubTitle, true)
    else
        userId = userData.ID
        clubId = nil -- 大厅个人战绩：无俱乐部上下文，重置避免残留上次俱乐部
        Cmd_1301.request(nil, 0, nil, gameCodeValue)
        LuaHelper.SetActive(imageSelfTitle, true)
        LuaHelper.SetActive(imageClubTitle, false)
    end

    -- 麻将回放退出→直接回到战绩【详情列表】(而非只回到战绩列表)：带 detailUniqueCode 时补发 1302 跳到详情。
    -- 上面已按 clubId 请求过 1301(刷新战绩列表作为详情的返回底);这里再请求 1302，Callback1302 会切到详情子视图。
    if nil ~= argTable and nil ~= argTable.detailUniqueCode then
        gameCode = argTable.gameCode
        uniqueCode = argTable.detailUniqueCode
        Cmd_1302.request(argTable.detailUniqueCode, argTable.gameCode)
    end
end

function RecordPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "RecordPanel")
    Event.Brocast(GameEvent.PlaySFX, 10)
end

function RecordPanel.DetailsCloseBtnEvent(go)
    LuaHelper.SetActive(Record, true)
    LuaHelper.SetActive(Details, false)
    uniqueCode = nil
    gameCode = nil
    Event.Brocast(GameEvent.PlaySFX, 10)
end

function RecordPanel.SearchBtnEvent(go)
    local toUserId = tonumber(PlayerID_InputF.text)
    if (nil == toUserId) or (0 == toUserId) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "搜索的玩家ID不能为空"})
        return
    end
    --这个一般是个人的
    Cmd_1301.request(clubId, 0, toUserId,gameCodeValue)
    Event.Brocast(GameEvent.PlaySFX, 10)
end

--function RecordPanel.OnValueChangedGameTog(isOn)
--    pageNo = 1
--    if isOn then
--        --cmd_1174.request(clubId, nil, 0)
--        Game_Txt.text = "麻将"
--        --if nil ~= clubId then
--        --    coroutine.start(this.Http_coroutine2, "mahjong", userId, 0, 5, clubId)
--        --else
--        --    coroutine.start(this.Http_coroutine2, "mahjong", userId, 0, 5, clubId)
--        --end
--        local toUserId = tonumber(PlayerID_InputF.text)
--        if (nil == toUserId) or (0 == toUserId) then
--            coroutine.start(this.Http_coroutine2, gameCodeValue, userId, 0, 5, clubId)
--        else
--            coroutine.start(this.Http_coroutine2, gameCodeValue, toUserId, 0, 5, clubId)
--        end
--    else
--        --cmd_1108.request(clubId, 0)
--        Game_Txt.text = "吓牌豹子"
--        if nil ~= clubId then
--            Cmd_1301.request(clubId, 0,nil,gameCodeValue)
--            LuaHelper.SetActive(imageSelfTitle, false)
--            LuaHelper.SetActive(imageClubTitle, true)
--        else
--            Cmd_1301.request(nil, 0,nil,gameCodeValue)
--            LuaHelper.SetActive(imageSelfTitle, true)
--            LuaHelper.SetActive(imageClubTitle, false)
--        end
--    end
--    Event.Brocast(GameEvent.PlaySFX, 10)
--end

function RecordPanel.SwitchGameBtnEvent(go)
    UnityEditorLog("RecordPanel.SwitchGameBtnEvent(go)")
    LuaHelper.SetActive(SwitchGameScrollView,not (SwitchGameScrollView.gameObject.activeSelf))
    Event.Brocast(GameEvent.PlaySFX, 10)
end

function RecordPanel.NextBtnEvent(go)
    if pageNo < totalPage then
        --Cmd_1301.request(clubId, pageNo + 1)

        local toUserId = tonumber(PlayerID_InputF.text)
        if (nil == toUserId) or (0 == toUserId) then
            Cmd_1301.request(clubId, pageNo + 1,nil,gameCodeValue)
        else
            Cmd_1301.request(clubId, pageNo + 1, toUserId,gameCodeValue)
        end
    --Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1200 })
    end
    Event.Brocast(GameEvent.PlaySFX, 10)
end

function RecordPanel.PreviousBtnEvent(go)
    if pageNo > 0 then
        --local toUserId = tonumber(PlayerID_InputF.text)
        --if (nil == toUserId) or (0 == toUserId) then
        --    Cmd_1301.request(clubId, pageNo - 1)
        --else
        --    Cmd_1301.request(nil, pageNo - 1, toUserId)
        --end

        local toUserId = tonumber(PlayerID_InputF.text)
        if (nil == toUserId) or (0 == toUserId) then
            Cmd_1301.request(clubId, pageNo - 1,nil,gameCodeValue)
        else
            Cmd_1301.request(clubId, pageNo - 1, toUserId,gameCodeValue)
        end
    --Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1200 })
    end
    Event.Brocast(GameEvent.PlaySFX, 10)
end

function RecordPanel.Callback1301(msg)
    UnityEditorLog("RecordPanel.Callback1301(msg) msg:" .. getTableString(msg))
    if msg.code ~= 0 then
        return
    end
    pageNo = msg.pageNo
    totalPage = msg.totalPage
    Num_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
    this.SetScrollViewData(RecordScrollView, msg.RESULT, this.ShangScrollView)
end

function RecordPanel.Callback1302(msg)
    UnityEditorLog("------------------------------1302----->>:" .. getTableString(msg))
    if msg.code ~= 0 then
        return
    end
    playerNameList = {}
    if nil ~= msg.RESULT then
        -- 先汇总所有小局出现过的玩家(去重,保持首次出现顺序)：用于表头昵称 + 每格分数的列对应
        for _, g in ipairs(msg.RESULT) do
            local ri = g.resultInfo
            if "string" == type(ri) then ri = json.decode(ri) end
            if nil ~= ri then
                for _, v in ipairs(ri) do
                    local exists = false
                    for i = 1, #playerNameList do
                        if playerNameList[i].userId == v.userId then exists = true end
                    end
                    if not exists then
                        table.insert(playerNameList, {userId = v.userId, name = v.name})
                    end
                end
            end
        end
        this.SetScrollViewData(ScrollView_Details, msg.RESULT, this.ScrollView_Details)
    end
    -- 表头直接显示玩家昵称(与下面每列分数一一对应)，不再依赖渲染行的副作用和延时
    for i = 1, 10 do
        if nil ~= PlayerNames[i] then
            if (nil ~= playerNameList[i]) and (nil ~= playerNameList[i].name) then
                PlayerNames[i].text = tostring(playerNameList[i].name)
            else
                PlayerNames[i].text = ""
            end
        end
    end

    LuaHelper.SetActive(Record, false)
    LuaHelper.SetActive(Details, true)
end

function RecordPanel.SetScrollViewData(go, data, fun)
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
            for i = (#ScrollViewItem[name]) + 1, count do
                local obj = LuaHelper.CloneRectTransform(Item, Content)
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

function RecordPanel.ShangScrollView(go, data)
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local Num_Txt = LuaHelper.FindComponent(go.transform, "Num_Txt", "Text")
    local Round_Txt = LuaHelper.FindComponent(go.transform, "Round_Txt", "Text")
    local Time_Txt = LuaHelper.FindComponent(go.transform, "Time_Txt", "Text")
    local PlayerInfoList = {}
    for i = 1, 12 do
        local tab = {}
        tab.Player = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d", i), "RectTransform")
        tab.Name_Txt =
            LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Name_Txt", i), "Text")
        tab.ID_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/ID_Txt", i), "Text")
        tab.Result_Txt =
            LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Result_Txt", i), "Text")
        table.insert(PlayerInfoList, tab)
    end
    local Details_Btn = LuaHelper.FindComponent(go.transform, "Details_Btn", "Button")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        local name = ""
        if nil ~= data.gameCode then
            if "xiapai" == data.gameCode then
                name = "吓牌"
            elseif "baozi" == data.gameCode then
                name = "豹子"
            elseif "mahjong" == data.gameCode then
                name = "麻将"
            elseif "shisanshui" == data.gameCode then
                name = "十三水"
            elseif "paodekuai" == data.gameCode then
                name = "跑得快"
            end
            if nil ~= data.uniqueCode then
                local fun = function()
                    -- 十三水/吓牌/麻将等统一走 ws 1302(服务端按 gameCode 分流到对应游戏的战绩表)
                    Cmd_1302.request(data.uniqueCode, data.gameCode)
                    uniqueCode = data.uniqueCode
                    gameCode = data.gameCode
                    -- 麻将回放退出后要回到本「个人战绩详情列表」。RecordPanel 进回放时会被关闭销毁，
                    -- 故把定位详情所需上下文存到全局，退出回放(OnClickVideoExit)时据此重开并直达详情。
                    globalData.RecordReturnCtx = {
                        clubId = clubId,
                        gameCode = data.gameCode,
                        detailUniqueCode = data.uniqueCode,
                    }
                    Event.Brocast(GameEvent.PlaySFX, 10)
                end
                local listener = UIEventListener.Get(Details_Btn.gameObject)
                listener.onClick = fun
                LuaHelper.SetActive(Details_Btn, true)
            else
                LuaHelper.SetActive(Details_Btn, false)
            end
        end
        Name_Txt.text = name
        if nil ~= data.roomId then
            Num_Txt.text = tostring(data.roomId)
        end
        if nil ~= data.baNum then
            Round_Txt.text = tostring(data.baNum)
        end
        if nil ~= data.createTime then
            Time_Txt.text = os.date("%Y-%m-%d %H:%M:%S", (tonumber(tostring(data.createTime)) / 1000))
        end
        if nil ~= data.playerArrInfo then
            for i = 1, 12 do
                if nil ~= data.playerArrInfo[i] then
                    LuaHelper.SetActive(PlayerInfoList[i].Player, true)
                    if data.playerArrInfo[i].playerId then
                        PlayerInfoList[i].ID_Txt.text = tostring(data.playerArrInfo[i].playerId)
                    end
                    if data.playerArrInfo[i].playerName then
                        PlayerInfoList[i].Name_Txt.text = tostring(data.playerArrInfo[i].playerName)
                    end
                    if data.playerArrInfo[i].gameScore then
                        PlayerInfoList[i].Result_Txt.text = tostring(data.playerArrInfo[i].gameScore)
                    end
                else
                    LuaHelper.SetActive(PlayerInfoList[i].Player, false)
                end
            end
        end
    end
    LuaHelper.SetActive(go, true)
end

-- 详情格子显示该小局的输赢分数：赢绿色"+xxx"、输红色"-xxx"(已含负号)、平0白色
function RecordPanel.SetScoreCell(cell, score)
    if nil == cell then return end
    local n = tonumber(score) or 0
    if n > 0 then
        cell.text = "+" .. tostring(n)
        cell.color = Color.New(0.1, 0.75, 0.1, 1)
    elseif n < 0 then
        cell.text = tostring(n)
        cell.color = Color.New(0.85, 0.1, 0.1, 1)
    else
        cell.text = "0"
        cell.color = Color.New(0, 0, 0, 1) -- 平/无输赢:黑色 0
    end
end

function RecordPanel.ScrollView_Details(go, data)
    local Index_Txt = LuaHelper.FindComponent(go.transform, "Index_Txt", "Text")
    local PlayerScoreList = {}
    for i = 1, 10 do
        local temp =
            LuaHelper.FindComponent(go.transform, string.format("PlayerScoreList/PlayerScore%d_Txt", i), "Text")
        table.insert(PlayerScoreList, temp)
    end
    local Play_Btn = LuaHelper.FindComponent(go.transform, "Play_Btn", "Button")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.currentBaNo then
            Index_Txt.text = data.currentBaNo
        end
        -----------------------------------------------------------------------------------
        -- 详情每格只显示该小局每个玩家的输赢分数：赢绿色"+xxx"、输红色"-xxx"
        if nil ~= data.resultInfo then
            if "string" == type(data.resultInfo) then
                data.resultInfo = json.decode(data.resultInfo)
            end
            -- 初始化:有玩家的列默认显示黑色"0"(本局没输赢也显示0,不留空);多余的空列才清空
            for k, cell in ipairs(PlayerScoreList) do
                if nil ~= cell then
                    if k <= #playerNameList then
                        this.SetScoreCell(cell, 0)
                    else
                        cell.text = ""
                    end
                end
            end
            for k, v in ipairs(data.resultInfo) do
                local idx = nil
                for i = 1, #playerNameList do
                    if v.userId == playerNameList[i].userId then
                        idx = i
                    end
                end
                if nil == idx then
                    table.insert(playerNameList, {userId = v.userId, name = v.name})
                    idx = #playerNameList
                end
                this.SetScoreCell(PlayerScoreList[idx], v.score)
            end
        end
        -- 回放按钮：按 gameCode 路由到对应回放面板
        if nil ~= data.videoContent then
            -- 吓牌/豹子等：先拉取回放数据，成功后绑定打开对应回放面板
            -- 先设置默认点击提示(OSS异步加载中/失败时也能给用户反馈)
            local defaultListener = UIEventListener.Get(Play_Btn.gameObject)
            defaultListener.onClick = function()
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "回放数据加载中，请稍后重试~"})
            end
            local callFun = function(videoData)
                -- 【回放Bug·点回放没反应】路由判断不能读 data.gameCode：WS 1302(Callback1302) 返回的每局详情
                -- 项只有 {id,currentBaNo,videoContent,resultInfo}，服务端 GetMahjongGameDetail/GetGameDetail
                -- 都没下发 gameCode 字段(只有旧 PHP HTTP 路径 Http_coroutine3 才在 line 914 补过 v.gameCode)。
                -- 因此 data.gameCode 恒为 nil，mahjong/吓牌分支都不命中，回放按钮点了只播个音效没反应。
                -- 改用模块级 gameCodeValue(ShowViewByArgs/SwitchGameScrollView 已正确维护=当前选中游戏)。
                local gc = gameCodeValue
                local panelName = ""
                if (nil ~= gc) then
                    if ("xiapai" == gc) then
                        panelName = "XiaPaiReplayPanel"
                    elseif "baozi" == gc then
                        panelName = "BaoZiReplayPanel"
                    end
                end
                local replayFun = function()
                    if "shisanshui" == gc then
                        -- 十三水:在游戏面板内回放(无独立回放面板),传 replay 数据
                        local cmdHandler = require "Network.CmdHandler"
                        cmdHandler.AddShiSanShui()
                        Event.Brocast(GameEvent.ShowUI, "ShiSanShuiGamePanel", { replay = videoData })
                    elseif "paodekuai" == gc then
                        -- 跑得快:在游戏面板内回放(ShengSiDuGamePanel.ShowViewByArgs 检查 GAME_BATTLE→playVideo)
                        local cmdHandler = require "Network.CmdHandler"
                        cmdHandler.AddShengSiDu()
                        Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", videoData)
                    elseif "mahjong" == gc then
                        -- 麻将:在游戏面板内回放(JunLiMahjongGamePanel.ShowViewByArgs 检查 GAME_BATTLE→StartVideo)
                        local cmdHandler = require "Network.CmdHandler"
                        cmdHandler.AddJunLiMahjong()
                        Event.Brocast(GameEvent.ShowUI, "JunLiMahjongGamePanel", videoData)
                        Event.Brocast(GameEvent.CloseUI, "MainPanel")
                        Event.Brocast(GameEvent.CloseUI, "RecordPanel")
                        -- 【回放Bug·透出大厅看不到牌桌】麻将回放在 3D 牌桌(GamePanel)里播放,牌桌相机在所有
                        -- Screen Space Overlay 画布之下;个人战绩是从俱乐部牌桌列表(ClubRoomPanel/ClubViewPanel)
                        -- 点进来的,这些俱乐部面板是全屏 Overlay,不关掉就会盖在牌桌上——表现为"回放控制条出来了,
                        -- 但背后是大厅牌桌列表、看不到麻将桌"(真机实测:回放数据/发牌/转盘全正常,纯遮挡)。
                        -- 退出回放(OnClickVideoExit→ReturnMainPanle)会重新打开 MainPanel+ClubViewPanel 回到俱乐部,
                        -- 故这里关掉是安全的。CloseUI 对未打开的面板是空操作。
                        Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
                        Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
                        Event.Brocast(GameEvent.CloseUI, "ClubInfoPanel")
                    elseif (nil ~= panelName) and ("" ~= panelName) then
                        Event.Brocast(GameEvent.ShowUI, panelName, videoData)
                    end
                    Event.Brocast(GameEvent.PlaySFX, 10)
                end
                -- 战绩列表会给每局预拉取回放数据(OSS 异步)。若玩家已点进某局回放，RecordPanel 被销毁、Play_Btn 置 nil，
                -- 其它局在途的 OSS 回调仍会回到这里 → 取 Play_Btn.gameObject 报 nil。面板已没了，直接跳过绑定即可。
                if nil == Play_Btn then return end
                local listener = UIEventListener.Get(Play_Btn.gameObject)
                listener.onClick = replayFun
            end
            coroutine.start(this.Http_coroutine_OSS, data.videoContent, callFun)
        else
            -- 麻将/跑得快等
            local replayFun = function()
                if ("mahjong" == gameCodeValue) then
                    local replayFun1 = function(videoData)
                        if videoData.code == 0 then
                            if data.gameCode == "paodekuai" then
                                Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", videoData)
                            elseif data.gameCode == "mahjong" then
                                Event.Brocast(GameEvent.ShowUI, "JunLiMahjongGamePanel", videoData)
                            end
                            Event.Brocast(GameEvent.CloseUI, "MainPanel")
                            Event.Brocast(GameEvent.CloseUI, "RecordPanel")
                        else
                            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "获取视频详情失败~"})
                        end
                    end
                    if nil ~= data.haveVideoContent then
                        coroutine.start(this.Http_coroutine_OSS, data.haveVideoContent, replayFun1)
                    end
                end
                Event.Brocast(GameEvent.PlaySFX, 10)
            end
            local listener = UIEventListener.Get(Play_Btn.gameObject)
            listener.onClick = replayFun
        end
        ------------------------------------------------------------------------------------

        --if nil ~= data.currentBaNo then
        --    Index_Txt.text = data.currentBaNo
        --
        --    ------------------------------------------------------------------------------------
        --    local panelName = ""
        --    if (nil ~= gameCode) then
        --        if ("xiapai" == gameCode) then
        --            panelName = "XiaPaiReplayPanel"
        --        elseif "baozi" == gameCode then
        --            panelName = "BaoZiReplayPanel"
        --        elseif "shunzi" == gameCode then
        --            panelName = "ShunZiReplayPanel"
        --        end
        --    end
        --    local replayFun = function()
        --        if Game_Tog.isOn then
        --            if nil ~= data.id then
        --                coroutine.start(this.Http_coroutine4, data.id, "TEXT", data.gameCode)
        --            end
        --        else
        --            if nil ~= uniqueCode then
        --                local callFun = function(data)
        --                    if (nil ~= panelName) and ("" ~= panelName) then
        --                        Event.Brocast(GameEvent.ShowUI, panelName, data)
        --                    end
        --                end
        --                coroutine.start(this.Http_coroutine1, uniqueCode, data.currentBaNo, callFun)
        --            end
        --        end
        --        Event.Brocast(GameEvent.PlaySFX, 10)
        --    end
        --    local listener = UIEventListener.Get(Play_Btn.gameObject)
        --    listener.onClick = replayFun
        --end
        --if nil ~= data.resultInfo then
        --    for k, v in ipairs(PlayerScoreList) do
        --        v.text = ""
        --    end
        --    for k, v in ipairs(data.resultInfo) do
        --        local isExists = false
        --        for i = 1, #playerNameList do
        --            if v.userId == playerNameList[i].userId then
        --                if nil ~= PlayerScoreList[i] then
        --                    PlayerScoreList[i].text = v.score
        --                end
        --                isExists = true
        --            end
        --        end
        --        if (not isExists) then
        --            table.insert(playerNameList, {userId = v.userId, name = v.name})
        --            if (nil ~= PlayerScoreList[#playerNameList]) then
        --                PlayerScoreList[#playerNameList].text = v.score
        --            end
        --        end
        --    end
        --end
    end
    LuaHelper.SetActive(go, true)
end
function RecordPanel.SwitchGameScrollView(go, data)
    local Button = LuaHelper.FindComponent(go.transform, "Button", "Button")
    local Text = LuaHelper.FindComponent(go.transform, "Button/Text", "Text")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.name then
            Text.text = tostring(data.name)
        end
        if nil ~= data.value then
            local fun = function()
                -------------------------------------------------------------------
                if nil ~= data.name then
                    SwitchGame_Txt.text = tostring(data.name)
                end
                gameCodeValue = data.value
                LuaHelper.SetActive(SwitchGameScrollView,false)
                --------------------------------------------------------------------
                local toUserId = tonumber(PlayerID_InputF.text)
                if nil ~= clubId then
                    Cmd_1301.request(clubId, 0,toUserId,gameCodeValue)
                    LuaHelper.SetActive(imageSelfTitle, false)
                    LuaHelper.SetActive(imageClubTitle, true)
                else
                    Cmd_1301.request(nil, 0,toUserId,gameCodeValue)
                    LuaHelper.SetActive(imageSelfTitle, true)
                    LuaHelper.SetActive(imageClubTitle, false)
                end
                --------------------------------------------------------------------
                Event.Brocast(GameEvent.PlaySFX, 10)
            end
            local listener = UIEventListener.Get(Button.gameObject)
            listener.onClick = fun
        end
    end
    LuaHelper.SetActive(go, true)
end
--
--function RecordPanel.Http_coroutine1(uniqueCode, id, callFun)
--    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", {time = 5})
--    local url =
--        string.format(
--        "http://%s:7701/hall.video.GameRecordVideo_recordRoomVideoByUniqueCode.shtml",
--        luaAppConfig.HallHost
--    )
--    print(url)
--    local from = WWWForm()
--    from:AddField("uniqueCode", uniqueCode)
--    from:AddField("id", id)
--    local www = WWW(url, from)
--    coroutine.www(www)
--    if nil ~= www.error and "" ~= www.error then
--        --url有误
--        --logWarn("url error :"..url)
--    else
--        local msg = json.decode(www.text)
--        if msg.code == 0 then
--            if nil ~= msg.GAME_START then
--                if nil ~= msg.GAME_START.roomInfo then
--                    msg.GAME_START.roomInfo = json.decode(msg.GAME_START.roomInfo)
--                    if nil ~= msg.GAME_START.roomInfo.ruleInfo then
--                        msg.GAME_START.roomInfo.ruleInfo = json.decode(msg.GAME_START.roomInfo.ruleInfo)
--                    end
--                end
--            end
--            if nil ~= callFun then
--                callFun(msg)
--            end
--        else
--            --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="俱乐部代理总览失败"})
--        end
--        UnityEditorLog("WWW msg:" .. getTableString(msg))
--        if IsPanelActive("WaitingPanel") then
--            Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--        end
--    end
--end

function RecordPanel.Http_coroutine2(gameCode, userId, pageNo1, pageSize, clubId)
    --mahjongAndpaodekuaiData = {} --游戏数据
    --
    --local gameCodeTab = {}
    --if (nil == gameCode) or ("" == gameCode) then
    --    table.insert(gameCodeTab,"mahjong")
    --    table.insert(gameCodeTab,"paodekuai")
    --else
    --    table.insert(gameCodeTab,gameCode)
    --end
    --
    --for k,v in ipairs(gameCodeTab) do
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", {time = 5})
        local url = string.format("http://%s:7701/hall.video.RecordInfo_myRecordRoom.shtml", luaAppConfig.HallHost)
        print(url)
        local from = WWWForm()
        from:AddField("gameCode", gameCode)
        if nil ~= userId then
            --个人的才有
            from:AddField("userId", userId)
        end
        if nil ~= clubId then
            --俱乐部的才有
            from:AddField("clubId", clubId)
        end
        if nil ~= pageNo1 then
            from:AddField("pageNo", pageNo1)
        end
        if nil ~= pageSize then
            from:AddField("pageSize", pageSize)
        end
        local www = WWW(url, from)
        --local www = WWW(url)
        coroutine.www(www)
        if nil ~= www.error and "" ~= www.error then
            --url有误
            --logWarn("url error :"..url)
        else
            local msg = json.decode(www.text)
            if msg.code == 0 then
                if nil ~= msg.list then
                    for k, v in ipairs(msg.list) do
                        if nil ~= v.currentScoreInfo then
                            v.playerArrInfo = json.decode(v.currentScoreInfo)
                            for k1, v1 in ipairs(v.playerArrInfo) do
                                v1.playerId = v1.userId
                                v1.gameScore = v1.score
                                v1.playerName = v1.nickName
                            end
                        end
                        --table.insert(mahjongAndpaodekuaiData,v)
                    end
                    this.SetScrollViewData(RecordScrollView, msg.list, this.ShangScrollView)
                    --this.SetScrollViewData(RecordScrollView, mahjongAndpaodekuaiData, this.ShangScrollView)
                end

                if nil ~= msg.pageNo then
                    pageNo = tonumber(msg.pageNo)
                    totalPage = 99
                    Num_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
                end
            else
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "获取麻将战绩失败~"})
            end
            UnityEditorLog("WWW1 msg:" .. getTableString(msg))
        end
        if IsPanelActive("WaitingPanel") then
            Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
        end
    --end
end

function RecordPanel.Http_coroutine3(uniqueCode, gameCode)
    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", {time = 5})
    local url = string.format("http://%s:7701/hall.video.RecordInfo_myRecordRoomVideo.shtml", luaAppConfig.HallHost)
    print(url)
    local from = WWWForm()
    from:AddField("uniqueCode", uniqueCode)
    from:AddField("gameCode", gameCode)
    local www = WWW(url, from)
    --local www = WWW(url)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        logWarn("url error :"..url)
    else
        --UnityEditorLog("www.text:" .. www.text)
        local msg = json.decode(www.text)
        if msg.code == 0 then
            if nil ~= msg.list then
                for k, v in ipairs(msg.list) do
                    if nil ~= v.currentScoreInfo then
                        v.currentScoreInfo = json.decode(v.currentScoreInfo)
                    end
                    if nil ~= v.balanceInfo then
                        v.resultInfo = {}
                        local balanceInfo = json.decode(v.balanceInfo)
                        for k1, v1 in pairs(balanceInfo) do
                            local tab = {}
                            --tab.name =
                            if (nil ~= v.currentScoreInfo) then
                                for k2, v2 in ipairs(v.currentScoreInfo) do
                                    if v2.userId == tonumber(k1) then
                                        tab.name = v2.nickName
                                    end
                                end
                            end
                            tab.userId = k1
                            tab.score = v1
                            table.insert(v.resultInfo, tab)
                        end
                    end
                    v.gameCode = gameCode
                end
                playerNameList = {}
                this.SetScrollViewData(ScrollView_Details, msg.list, this.ScrollView_Details)
                for i = 1, 10 do
                    if (nil ~= playerNameList[i]) and (nil ~= playerNameList[i].name) then
                        PlayerNames[i].text = playerNameList[i].name
                    else
                        PlayerNames[i].text = ""
                    end
                end
                LuaHelper.SetActive(Record, false)
                LuaHelper.SetActive(Details, true)
            end
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "获取房间的对局集合失败~"})
        end
        UnityEditorLog("WWW1 msg:" .. getTableString(msg))
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
end

--function RecordPanel.Http_coroutine4(id, returnType, gameCode)
--    --UnityEditorLog("id:"..tostring(id))
--    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", {time = 5})
--    local url = string.format("http://%s:7701/hall.video.RecordInfo_recordRoomVideoById.shtml", luaAppConfig.HallHost)
--    print(url)
--    local from = WWWForm()
--    from:AddField("id", id)
--    if nil ~= returnType then
--        from:AddField("returnType", returnType)
--    end
--    if nil ~= gameCode then
--        from:AddField("gameCode", gameCode)
--    end
--    local www = WWW(url, from)
--    --local www = WWW(url)
--    coroutine.www(www)
--    if nil ~= www.error and "" ~= www.error then
--        --url有误
--        --logWarn("url error :"..url)
--    else
--        UnityEditorLog(www.text)
--        local msg = json.decode(www.text)
--        if msg.code == 0 then
--            if gameCode == "paodekuai" then
--                Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", msg)
--            else
--                Event.Brocast(GameEvent.ShowUI, "JunLiMahjongGamePanel", msg)
--            end
--            Event.Brocast(GameEvent.CloseUI, "MainPanel")
--            Event.Brocast(GameEvent.CloseUI, "RecordPanel")
--        else
--            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "获取视频详情失败~"})
--        end
--        UnityEditorLog("WWW1 msg:" .. getTableString(msg))
--    end
--    if IsPanelActive("WaitingPanel") then
--        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--    end
--end

--战绩详情,十三水的
function RecordPanel.Http_coroutineShiSanShui(uniqueCodeS, gameCodeS)
    local url = string.format("http://%s:7701/hall.video.RecordInfo_recordDetail.shtml", luaAppConfig.HallHost)
    local from = WWWForm()
    from:AddField("uniqueCode", uniqueCodeS)
    if gameCodeS then
        from:AddField("gameCode", gameCodeS)
    end
    print("param=" .. getTableString({uniqueCode = uniqueCodeS, gameCode = gameCodeS}))
    local www = WWW(url, from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error and www.text == "error" then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
        -- for k,v in pairs(msg.list) do
        --     v.RESULT = json.decode(v.RESULT)
        -- end
        UnityEditorLog("msg:" .. getTableString(msg))
        Event.Brocast(GameEvent.ShowUI, "ShiSanShuiSmallCalculatePanel", {msg = msg, record = true})
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
end
--
--function RecordPanel.Http_coroutine5(id,returnType)
--    --UnityEditorLog("id:"..tostring(id))
--    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5 })
--    local url = string.format("http://%s:7701/hall.video.RecordInfo_recordRoomVideoById.shtml", luaAppConfig.HallHost)
--    print(url)
--    local from = WWWForm()
--    from:AddField("id", id)
--    if nil ~= returnType then
--        from:AddField("returnType", returnType)
--    end
--    local www = WWW(url, from)
--    --local www = WWW(url)
--    coroutine.www(www)
--    if nil ~= www.error and "" ~= www.error then
--        --url有误
--        --logWarn("url error :"..url)
--    else
--        UnityEditorLog(www.text)
--        local msg = json.decode(www.text)
--        if msg.code == 0 then
--            Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGamePanel",msg)
--            Event.Brocast(GameEvent.CloseUI,"MainPanel")
--            Event.Brocast(GameEvent.CloseUI,"RecordPanel")
--        else
--            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取视频详情失败~"})
--        end
--        UnityEditorLog("WWW1 msg:" .. getTableString(msg))
--    end
--    if IsPanelActive("WaitingPanel") then
--        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--    end
--end

function RecordPanel.Http_coroutine_OSS(ossUrl,callFun)
    --UnityEditorLog("id:"..tostring(id))
    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5 })
    local url = ossUrl
    -- 修复：不再将 HTTPS 强制转为 HTTP。
    -- 生产环境 REPLAY_BASE_URL 使用 https://game.aishilu.com，
    -- HTTP 请求打到 80 端口会失败（游戏服务器在 3000 端口/仅 HTTPS 反代可达），
    -- 导致 callFun 永不调用、回放按钮无响应。Unity WWW 原生支持 HTTPS，直接使用原始 URL 即可。
    print(url)
    local www = WWW(url)
    coroutine.www(www)
    UnityEditorLog("[回放] OSS拉取 game=" .. tostring(gameCodeValue) .. " url=" .. tostring(url) .. " err=" .. tostring(www.error) .. " textLen=" .. tostring(www.text and #www.text or 0))
    if nil ~= www.error and "" ~= www.error then
        --url有误
        logWarn("url error :"..url)
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "获取回放数据失败，请检查网络~"})
    else
        UnityEditorLog("www.text:"..www.text)
        local msg = json.decode(www.text)
        if "baozi" == gameCodeValue then
            UnityEditorLog("[豹子回放] 解析: GAME_BATTLE=" .. tostring(msg.GAME_BATTLE ~= nil) .. " 条数=" .. tostring(msg.GAME_BATTLE and #msg.GAME_BATTLE or 0) .. " GAME_START=" .. tostring(msg.GAME_START ~= nil) .. " GAME_CALC=" .. tostring(msg.GAME_CALC ~= nil))
        end

        if "baozi" == gameCodeValue then
            ---------------------------------------豹子------------------------------------------------
            print("豹子~")
            -- 回放格式(/bzreplay):{GAME_START={roomInfo=<json串>}, GAME_BATTLE=[...], GAME_CALC={...}}
            -- 与十三水一致:把 GAME_START.roomInfo 及其内层 ruleInfo 解出来,供 BaoZiGamePanel 初始化牌桌。
            if (nil ~= msg.GAME_START) then
                if type(msg.GAME_START.roomInfo) == "string" then
                    msg.GAME_START.roomInfo = json.decode(msg.GAME_START.roomInfo)
                end
                if (nil ~= msg.GAME_START.roomInfo) and (type(msg.GAME_START.roomInfo.ruleInfo) == "string") then
                    msg.GAME_START.roomInfo.ruleInfo = json.decode(msg.GAME_START.roomInfo.ruleInfo)
                end
            end
            if (nil ~= msg.GAME_CALC) and (type(msg.GAME_CALC) == "string") then
                msg.GAME_CALC = json.decode(msg.GAME_CALC)
            end
            ----------------------------------------------------------------------------------------
        elseif "shisanshui" == gameCodeValue then
            -- 十三水:复刻各 cmd 监听器对嵌套JSON的解码(3712.RESULT/3718.cardInfos/3722.RESULT),
            -- 否则回放广播的是字符串,面板Callback拿到string渲染不出牌(摆牌/开牌都不出牌)。
            if (nil ~= msg.GAME_START) and (nil ~= msg.GAME_START.roomInfo) then
                msg.GAME_START.roomInfo = json.decode(msg.GAME_START.roomInfo)
                if (nil ~= msg.GAME_START.roomInfo.ruleInfo) then
                    msg.GAME_START.roomInfo.ruleInfo = json.decode(msg.GAME_START.roomInfo.ruleInfo)
                end
            end
            if (nil ~= msg.GAME_BATTLE) then
                for k, v in ipairs(msg.GAME_BATTLE) do
                    if v.CMD == "3712" and type(v.RESULT) == "string" then
                        v.RESULT = json.decode(v.RESULT)
                    elseif v.CMD == "3718" and type(v.cardInfos) == "string" then
                        v.cardInfos = json.decode(v.cardInfos)
                    end
                end
            end
            if (nil ~= msg.GAME_CALC) and (type(msg.GAME_CALC.RESULT) == "string") then
                msg.GAME_CALC.RESULT = json.decode(msg.GAME_CALC.RESULT)
            end
        else
            if (nil ~= msg.GAME_START) and (nil ~= msg.GAME_START.roomInfo) then
                msg.GAME_START.roomInfo = json.decode(msg.GAME_START.roomInfo)
                if (nil ~= msg.GAME_START.roomInfo.ruleInfo) then
                    msg.GAME_START.roomInfo.ruleInfo = json.decode(msg.GAME_START.roomInfo.ruleInfo)
                end
            end
        end

        if nil ~= callFun then
            callFun(msg)
        end
        
        UnityEditorLog("WWW1 msg:" .. getTableString(msg))
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
end