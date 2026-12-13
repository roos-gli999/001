---
--- Created by Tool
--- DateTime:
--- Des: 创建房间
---
require "Common.define"
local Event = require "events"
local json = require "cjson"
local cmd_1711 = require "Network.cmd.ShengSiDu.6711"
local cmd_1712 = require "Network.cmd.ShengSiDu.6712"
local cmd_1155paodekuai = require "Network.cmd.1155PDK"
local cmd_1152 = require "Network.cmd.1152" --修改俱乐房所属游戏

local transform
local gameObject
local luaBehaviour

ShengSiDuCreatePanel = {}
local this = ShengSiDuCreatePanel

local ui = {}

local clubId
local gameCode
local roomSoleId
local onclickColor = "#AE1900"
local noneColor = "#7C531F"
local cmd1155Fun

-- 启动事件--
function ShengSiDuCreatePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
end

function ShengSiDuCreatePanel.OnEnableView()
    Event.AddListener(cmd_1152.cmd, this.Callback1152)
    Event.AddListener(cmd_1155paodekuai.cmd, this.Callback1155paodekuai)
    Event.AddListener(cmd_1711.cmd, this.Callback1711)
    Event.AddListener(cmd_1712.cmd, this.Callback1712)
end

function ShengSiDuCreatePanel.Start()
    -- logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuCreatePanel.OnDisableView()
    Event.RemoveListener(cmd_1152.cmd, this.Callback1152)
    Event.RemoveListener(cmd_1155paodekuai.cmd, this.Callback1155paodekuai)
    Event.RemoveListener(cmd_1711.cmd, this.Callback1711)
    Event.RemoveListener(cmd_1712.cmd, this.Callback1712)
end

function ShengSiDuCreatePanel.InitPanel()
    ui.btn_close = LuaHelper.FindComponent(transform, "Button_Close", "Button")
    UIEventListener.Get(ui.btn_close.gameObject).onClick = this.onClickClose
    ui.baNum = {}
    local tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_BaNum")
    for i = 1, 2 do
        ui.baNum[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.baNum[i].gameObject).onClick = function(go)
            this.updateText(ui.baNum, 2)
        end
    end
    ui.playerNum = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_PlayerNum")
    for i = 1, 2 do
        ui.playerNum[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.playerNum[i].gameObject).onClick = function(go)
            this.updateText(ui.playerNum, 2)
        end
    end
    ui.pokerNum = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_PokerNum")
    for i = 1, 2 do
        ui.pokerNum[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.pokerNum[i].gameObject).onClick = function(go)
            this.updateText(ui.pokerNum, 2)
        end
    end
    ui.rule = {}
    tf = LuaHelper.FindRectTransform(transform, "Rule")
    for i = 1, 7 do
        ui.rule[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.rule[i].gameObject).onClick = function(go)
            this.updateText(ui.rule, 7)
        end
    end
    ui.surplus = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_Surplus")
    for i = 1, 2 do
        ui.surplus[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.surplus[i].gameObject).onClick = function(go)
            this.updateText(ui.surplus, 2)
        end
    end
    ui.remind = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_Remind")
    for i = 1, 2 do
        ui.remind[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.remind[i].gameObject).onClick = function(go)
            this.updateText(ui.remind, 2)
        end
    end
    ui.scoreType = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_ScoreType")
    for i = 1, 5 do
        ui.scoreType[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.scoreType[i].gameObject).onClick = function(go)
            this.updateText(ui.scoreType, 5)
        end
    end
    ui.difen = LuaHelper.FindComponent(tf, "Score_IF", "InputField")
    ui.bomb = LuaHelper.FindComponent(transform, "ToggleGroup_Bomb/Score_IF", "InputField")
    ui.diss = LuaHelper.FindComponent(transform, "ToggleGroup_Diss/Toggle1", "Toggle")
    UIEventListener.Get(ui.diss.gameObject).onClick = function(go)
        this.updateText({ui.diss}, 1)
    end
    ui.order = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_Order")
    for i = 1, 2 do
        ui.order[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.order[i].gameObject).onClick = function(go)
            this.updateText(ui.order, 2)
        end
    end
    ui.order2 = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_Order2")
    for i = 1, 3 do
        ui.order2[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(ui.order2[i].gameObject).onClick = function(go)
            this.updateText({ui.order2[i]}, 1)
        end
    end
    tf = nil
    ui.minScore = LuaHelper.FindComponent(transform, "MinScore/Score_IF", "InputField")
    ui.pokerScore = LuaHelper.FindComponent(transform, "MinScore/Poker_IF", "InputField")
    ui.kouShui_Slider = LuaHelper.FindComponent(transform, "Water/Slider", "Slider")
    ui.kouShui_Slider.onValueChanged:AddListener(this.KouShuiListener)
    ui.kouShui_Add = LuaHelper.FindComponent(transform, "Water/Slider/Add", "Button")
    ui.kouSHui_Txt = LuaHelper.FindComponent(transform, "Water/Slider/Text", "Text")
    UIEventListener.Get(ui.kouShui_Add.gameObject).onClick = this.KouShuiAddEvent
    ui.kouShui_Sub = LuaHelper.FindComponent(transform, "Water/Slider/Sub", "Button")
    UIEventListener.Get(ui.kouShui_Sub.gameObject).onClick = this.KouShuiSubEvent
    ui.create = LuaHelper.FindComponent(transform, "Button_Create", "Button")
    ui.create_Txt = LuaHelper.FindComponent(transform, "Button_Create/Text", "Text")
    UIEventListener.Get(ui.create.gameObject).onClick = this.onClickCreate
    ui.param = LuaHelper.FindComponent(transform, "Button_Param", "Button")
    UIEventListener.Get(ui.param.gameObject).onClick = this.onClickParam
end

function ShengSiDuCreatePanel.ShowViewByArgs(argTable)
    if argTable then
        print("argTable=" .. GetTableCode(argTable))
        clubId = argTable.clubId
        if clubId then
            ui.create_Txt.text = "修改参数"
        end
        gameCode = argTable.gameCode
        roomSoleId = argTable.roomSoleId
        -- 选的还是当前游戏(跑得快)→读当前桌配置;新建/从别的游戏切过来→读跑得快默认配置。
        if argTable.dataGameCode == "paodekuai" and argTable.ruleInfo then
            this.SetParam(argTable.ruleInfo)
        else
            this.SetDefaultParam()
        end
    else
        this.SetDefaultParam()
    end
    if not (clubId) or clubId == 0 then
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "MinScore"), false)
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "Water"), false)
        LuaHelper.SetActive(ui.order2[1], false)
        LuaHelper.SetActive(ui.order2[2], false)
        LuaHelper.SetActive(ui.order2[3], false)
    end
    this.updateAllText()
end

function ShengSiDuCreatePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    ui = {}
    clubId = nil
    gameCode = nil
    roomSoleId = nil
    cmd1155Fun = nil
end

function ShengSiDuCreatePanel.SetParam(rule)
    if rule.defineScore then
        if rule.defineScore == "5,10,20" then
            ui.scoreType[2].isOn = true
        elseif rule.defineScore == "10,20,30" then
            ui.scoreType[3].isOn = true
        elseif rule.defineScore == "20,30,50" then
            ui.scoreType[4].isOn = true
        elseif rule.defineScore == "20,40,60" then
            ui.scoreType[5].isOn = true
        else
            ui.scoreType[1].isOn = true
        end
    else
        ui.scoreType[1].isOn = true
    end
    ui.difen.text = rule.difen or 0
    ui.rule[1].isOn = false
    ui.rule[2].isOn = false
    ui.rule[4].isOn = false
    ui.rule[6].isOn = false
    ui.rule[7].isOn = false
    -- playTypes 兼容:可能是 Lua 数组表、逗号串("A,B"),也可能是 cjson 把 JSON null 解出的
    -- userdata 哨兵(服务端未设玩法时 playTypes 为 null)。直接 #userdata 会崩,故先按类型归一成表。
    local playTypes = rule.playTypes
    if type(playTypes) == "string" then
        playTypes = string.split(playTypes, ",")
    elseif type(playTypes) ~= "table" then
        playTypes = nil
    end
    if playTypes then
        for k, v in pairs(playTypes) do
            if v == "YINGCALL" then
                ui.rule[1].isOn = true
            elseif v == "SANDAI2_DAI_2" then
                ui.rule[2].isOn = true
            elseif v == "SIDAI_2_3" then
                ui.rule[4].isOn = true
            elseif v == "FINALLY_SANDAI_0_1" then
                ui.rule[6].isOn = true
            elseif v == "FINALLY_SIDAI_0_1" then
                ui.rule[7].isOn = true
            end
        end
    end
    if rule.baNum == 8 then
        ui.baNum[1].isOn = true
    elseif rule.baNum == 16 then
        ui.baNum[2].isOn = true
    end
    ui.minScore.text = rule.gameScore or 0
    ui.surplus[(tonumber(rule.isShowCardNum) or 0) + 1].isOn = true
    -- 服务费比例的存储字段是 rate(commissionRate 仅用于上行请求);回显必须读 rate,否则扣水永远显示0
    local rakeRate = tonumber(rule.rate) or tonumber(rule.commissionRate) or 0
    ui.kouShui_Slider.value = rakeRate * 100
    ui.kouSHui_Txt.text = math.floor(rakeRate * 100 + 0.5) .. "%"
    -- 注意:Lua里 0 是真值,(tonumber(0) or 1) 会得到 0 → ui.remind[0] 越界崩溃。须显式钳制到合法档位。
    local remindIdx = tonumber(rule.callPoliceNum) or 1
    if remindIdx ~= 1 and remindIdx ~= 2 then remindIdx = 1 end -- 报警张数:1张→档1,2张→档2
    ui.remind[remindIdx].isOn = true
    if rule.firstOut == 1 then
        ui.order[2].isOn = true
    elseif rule.firstOut == 2 then
        ui.order[1].isOn = true
    end
    local playerIdx = (tonumber(rule.playerNum) or 2) - 1 -- 2人→档1,3人→档2
    if playerIdx ~= 1 and playerIdx ~= 2 then playerIdx = 1 end
    ui.playerNum[playerIdx].isOn = true
    ui.minScore.text = rule.gameScore or 0
    local pokerIdx = (tonumber(rule.cardNum) or 15) - 14 -- 15张→档1,16张→档2
    if pokerIdx ~= 1 and pokerIdx ~= 2 then pokerIdx = 1 end
    ui.pokerNum[pokerIdx].isOn = true
    ui.bomb.text = tostring(tonumber(rule.bombScore) or 0)
    ui.pokerScore.text = tostring(tonumber(rule.limitFapai) or 0)
    ui.diss.isOn = not (this.ByteHaveOne(rule.canVoice, 1))
    ui.order2[1].isOn = this.ByteHaveOne(rule.canVoice, 2)
    ui.order2[2].isOn = this.ByteHaveOne(rule.canVoice, 3)
    ui.order2[3].isOn = this.ByteHaveOne(rule.canVoice, 4)
end

-- 创建房间默认配置(用户指定):局数8/人数2/牌数15/硬管+三带二可带2+四带二+最后三带一或不带+最后四带一或不带
-- 屏蔽语音聊天表情/中途解散不勾选/剩余张数显示/报警单张/自定义计分/赢家先/进场300/发牌150/炸弹奖励0/扣水7%
function ShengSiDuCreatePanel.SetDefaultParam()
    ui.baNum[1].isOn = true       -- 局数 8局
    ui.playerNum[1].isOn = true   -- 人数 2人
    ui.pokerNum[1].isOn = true    -- 牌数 15张
    -- 玩法
    ui.rule[1].isOn = true        -- 硬管(YINGCALL)
    ui.rule[2].isOn = true        -- 三带二可带2(SANDAI2_DAI_2)
    ui.rule[4].isOn = true        -- 四带二/四带三(SIDAI_2_3)
    ui.rule[6].isOn = true        -- 最后一张手牌可三带一或不带(FINALLY_SANDAI_0_1)
    ui.rule[7].isOn = true        -- 最后一张手牌可四带一或不带(FINALLY_SIDAI_0_1)
    ui.surplus[1].isOn = true     -- 剩余张数:显示(isShowCardNum=0)
    ui.remind[1].isOn = true      -- 报警提示:单张(callPoliceNum=1)
    ui.scoreType[1].isOn = true   -- 计分方式:自定义
    ui.order[1].isOn = true       -- 出牌顺序:赢家先(firstOut=2)
    -- 互动:屏蔽语音/聊天/表情(order2 全勾选),中途解散不勾选(diss=false)
    if ui.order2[1] then ui.order2[1].isOn = true end
    if ui.order2[2] then ui.order2[2].isOn = true end
    if ui.order2[3] then ui.order2[3].isOn = true end
    if ui.diss then ui.diss.isOn = false end
    ui.bomb.text = "0"            -- 炸弹奖励 0
    ui.minScore.text = "300"      -- 进场限制 300
    ui.pokerScore.text = "150"    -- 发牌限制 150
    ui.kouShui_Slider.value = 7   -- 扣水 7%
    ui.kouSHui_Txt.text = "7%"
end

function ShengSiDuCreatePanel.ByteHaveOne(n1, n2)
    local pos1 = 1
    for i = 1, n2 - 1 do
        pos1 = pos1 * 2
    end
    return n1 % (pos1 * 2) >= pos1
end

function ShengSiDuCreatePanel.updateAllText()
    this.updateText(ui.baNum, 2)
    this.updateText(ui.playerNum, 2)
    this.updateText(ui.pokerNum, 2)
    this.updateText(ui.rule, 7)
    this.updateText(ui.surplus, 2)
    this.updateText(ui.remind, 2)
    this.updateText(ui.scoreType, 5)
    this.updateText(ui.order, 2)
    this.updateText(ui.order2, 3)
end

function ShengSiDuCreatePanel.onClickClose(go)
    if not (clubId) then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu"})
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuCreatePanel")
end

function ShengSiDuCreatePanel.KouShuiListener(num)
    ui.kouSHui_Txt.text = num .. "%"
end

function ShengSiDuCreatePanel.KouShuiAddEvent(go)
    local num = ui.kouShui_Slider.value
    num = num + 1
    if num > 15 then
        num = 15
    end
    ui.kouShui_Slider.value = num
    ui.kouSHui_Txt.text = num .. "%"
end

function ShengSiDuCreatePanel.KouShuiSubEvent(go)
    local num = ui.kouShui_Slider.value
    num = num - 1
    if num < 0 then
        num = 0
    end
    ui.kouShui_Slider.value = num
    ui.kouSHui_Txt.text = num .. "%"
end

function ShengSiDuCreatePanel.onClickCreate(go)
    local baNum = this.GetParam(ui.baNum, {8, 16})
    local difen = 0
    if ui.scoreType[1].isOn then
        difen = tonumber(ui.difen.text)
    end
    local cardNum = this.GetParam(ui.pokerNum, {15, 16})
    local playerNum = this.GetParam(ui.playerNum, {2, 3})
    local playTypes = ""
    if ui.rule[1].isOn then
        playTypes = this.AppendParam(playTypes, "YINGCALL")
    end
    if ui.rule[2].isOn then
        playTypes = this.AppendParam(playTypes, "SANDAI2_DAI_2")
    end
    if ui.rule[4].isOn then
        playTypes = this.AppendParam(playTypes, "SIDAI_2_3")
    end
    if ui.rule[6].isOn then
        playTypes = this.AppendParam(playTypes, "FINALLY_SANDAI_0_1")
    end
    if ui.rule[7].isOn then
        playTypes = this.AppendParam(playTypes, "FINALLY_SIDAI_0_1")
    end
    -- 1位-解散(反选)，2位-语音，3位-聊天，4位-表情
    local canVoice = 1
    if ui.diss.isOn then
        canVoice = 0
    end
    if ui.order2[1].isOn then
        canVoice = canVoice + 2
    end
    if ui.order2[2].isOn then
        canVoice = canVoice + 4
    end
    if ui.order2[3].isOn then
        canVoice = canVoice + 8
    end
    local firstOut = this.GetParam(ui.order, {2, 1})
    local isShowCardNum = this.GetParam(ui.surplus, {0, 1})
    local callPoliceNum = this.GetParam(ui.remind, {1, 2})
    local defineScore = this.GetParam(ui.scoreType, {nil, "5,10,20", "10,20,30", "20,30,50", "20,40,60"})
    local limitFapai = tonumber(ui.pokerScore.text) or 0
    local bombScore = tonumber(ui.bomb.text) or 0
    local gameScore = tonumber(ui.minScore.text) or 0
    if clubId and clubId ~= 0 then
        local commissionRate = (tonumber(ui.kouShui_Slider.value) or 0) / 100
        cmd1155Fun = function()
            cmd_1155paodekuai.request(
                clubId,
                roomSoleId,
                gameCode,
                canVoice,
                baNum,
                cardNum,
                playerNum,
                isShowCardNum,
                callPoliceNum,
                firstOut,
                difen,
                gameScore,
                commissionRate,
                playTypes,
                defineScore,
                limitFapai,
                bombScore
            )
        end
        cmd_1152.request(clubId, gameCode, roomSoleId)
    else
        cmd_1711.request(
            baNum,
            difen,
            cardNum,
            playerNum,
            playTypes,
            firstOut,
            isShowCardNum,
            callPoliceNum,
            defineScore,
            canVoice,
            bombScore
        )
    end
end

function ShengSiDuCreatePanel.onClickParam(go)
    Event.Brocast(GameEvent.ShowUI, "ShengSiDuRulePanel")
end

function ShengSiDuCreatePanel.Callback1152(msg)
    print("Callback1152 msg = " .. GetTableCode(msg))
    if msg.code == 0 and cmd1155Fun then
        cmd1155Fun()
        cmd1155Fun = nil
    end
end

--创建房间回调
function ShengSiDuCreatePanel.Callback1711(msg)
    if msg.code == 0 then
        cmd_1712.request(msg.roomId)
    end
end

--加入房间
function ShengSiDuCreatePanel.Callback1712(msg)
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", {msg = msg})
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuCreatePanel")
        if IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.CloseUI, "MainPanel")
        end
    end
end

function ShengSiDuCreatePanel.Callback1155paodekuai(msg)
    UnityEditorLog(string.format("-----s2c---- 1155paodekuai msg---->>:%s", getTableString(msg)))
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "修改房间参数成功~"})
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuCreatePanel")
    end
end

function ShengSiDuCreatePanel.GetParam(tbl, values)
    for k, v in pairs(tbl) do
        if v.isOn then
            return values[k]
        end
    end
    return nil
end

function ShengSiDuCreatePanel.AppendParam(txt, txt2)
    if txt and txt ~= "" then
        return txt .. "," .. txt2
    end
    return txt2
end

--点击换颜色
function ShengSiDuCreatePanel.updateText(tbl, num)
    if tbl then
        for i = 1, num do
            if tbl[i] and tbl[i].transform then
                local tf = tbl[i].transform
                if tf then
                    local label = LuaHelper.FindComponent(tf, "Label", "Text")
                    if label then
                        this.updateText2(label, tbl[i].isOn)
                    end
                end
            end
        end
    end
end

function ShengSiDuCreatePanel.updateText2(label, flag)
    local color = noneColor
    if flag then
        color = onclickColor
    end
    label.text = this.updateText3(label.text, color)
end

function ShengSiDuCreatePanel.updateText3(txt, color)
    local index1 = string.find(txt, "<color=")
    local index2 = string.find(txt, ">")
    local index3 = string.find(txt, "</color>")
    if index1 and index2 and index3 and index3 > index2 and index2 > index1 then
        local left = string.sub(txt, 1, index1 - 1)
        local centre = string.sub(txt, index2 + 1, index3 - 1)
        local right = string.sub(txt, index3 + 8)
        return left .. "<color=" .. color .. ">" .. centre .. "</color>" .. right
    end
    return txt
end
