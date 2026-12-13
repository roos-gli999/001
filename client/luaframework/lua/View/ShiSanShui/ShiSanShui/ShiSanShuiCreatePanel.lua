---
--- Created by Tool
--- DateTime:
--- Des:
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local cmd_1705 = require "Network.cmd.ShiSanShui.3705" --创建房间
local cmd_1155SSZ = require "Network.cmd.1155SSZ" --修改俱乐部房间参数
local cmd_1152 = require "Network.cmd.1152" --修改俱乐房所属游戏
local cmd_1200 = require "Network.cmd.1200" --俱乐部牌桌列表(改完配置刷新列表)

local transform
local gameObject
local luaBehaviour

local UITable

local clubId
local gameCode
local roomSoleId

local defualtColor = "#634400"
local clickColor = "#800000"

local cmd1155Fun

ShiSanShuiCreatePanel = {}
local this = ShiSanShuiCreatePanel

local ScrollViewItem

--启动事件--
function ShiSanShuiCreatePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")
    this.InitPanel()
    --logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiCreatePanel.OnEnableView()
    Event.AddListener(cmd_1152.cmd, this.Callback1152)
    Event.AddListener(cmd_1705.cmd, this.Callback1705)
    Event.AddListener(cmd_1155SSZ.cmd, this.CallBack1155SSZ)
end

function ShiSanShuiCreatePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiCreatePanel.OnDisableView()
    Event.AddListener(cmd_1152.cmd, this.Callback1152)
    Event.RemoveListener(cmd_1705.cmd, this.Callback1705)
    Event.RemoveListener(cmd_1155SSZ.cmd, this.CallBack1155SSZ)
end

function ShiSanShuiCreatePanel.InitPanel()
    UITable = {}
    UITable.close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    UIEventListener.Get(UITable.close_Btn.gameObject).onClick = this.CloseBtnEvent
    UITable.wangPai_Togs = {}
    for i = 1, 5 do
        UITable.wangPai_Togs[i] = LuaHelper.FindComponent(transform, "WangPai_Group/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.wangPai_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, 5)
        end
    end
    UITable.juShu_Togs = {}
    for i = 1, 3 do
        UITable.juShu_Togs[i] = LuaHelper.FindComponent(transform, "JuShu_Group/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.juShu_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, 3)
        end
    end
    -- 局数选项文案统一为 8/16/24,房卡⌈局数/8⌉(8局=1张/16=2/24=3),覆盖prefab旧文案12/24/36
    local juShuLabels = { "8局(每位1房卡)", "16局(每位2房卡)", "24局(每位3房卡)" }
    for i = 1, 3 do
        local lab = LuaHelper.FindComponent(UITable.juShu_Togs[i].transform, "Label", "Text")
        if lab then lab.text = juShuLabels[i] end
    end
    UITable.zhiFu_Togs = {}
    UITable.zhiFu_Togs[1] = LuaHelper.FindComponent(transform, "ZhiFu_Group/Toggle1", "Toggle")
    UITable.renShu_Togs = {}
    for i = 1, 5 do
        UITable.renShu_Togs[i] = LuaHelper.FindComponent(transform, "RenShu_Group/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.renShu_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, 5)
        end
    end
    UITable.jiChuFen_Togs = {}
    for i = 1, 5 do
        UITable.jiChuFen_Togs[i] = LuaHelper.FindComponent(transform, "JiChuFen_Group/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.jiChuFen_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, 5)
        end
    end
    UITable.chuPaiShiJian_Togs = {}
    for i = 1, 3 do
        UITable.chuPaiShiJian_Togs[i] = LuaHelper.FindComponent(transform, "ChuPaiShiJian_Group/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.chuPaiShiJian_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, 3)
        end
    end
    -- 出牌(摆牌)时间选项文案:60秒 / 30秒 / 无限(与下方 baiPaiTimeList 对应)
    local cpsjLabels = { "60秒", "30秒", "无限" }
    for i = 1, 3 do
        local lab = LuaHelper.FindComponent(UITable.chuPaiShiJian_Togs[i].transform, "Label", "Text")
        if lab then lab.text = cpsjLabels[i] end
    end
    UITable.jinChang_IF = LuaHelper.FindComponent(transform, "XianZhi_Obj/JinChang/InputField", "InputField")
    UITable.faPai_IF = LuaHelper.FindComponent(transform, "XianZhi_Obj/FaPai/InputField", "InputField")
    UITable.kouShui_Slider = LuaHelper.FindComponent(transform, "KouShui_Obj/Slider", "Slider")
    UITable.kouShui_Slider.onValueChanged:AddListener(this.KouShuiListener)
    UITable.kouShui_Add = LuaHelper.FindComponent(transform, "KouShui_Obj/Slider/Add", "Button")
    UIEventListener.Get(UITable.kouShui_Add.gameObject).onClick = this.KouShuiAddEvent
    UITable.kouShui_Sub = LuaHelper.FindComponent(transform, "KouShui_Obj/Slider/Sub", "Button")
    UIEventListener.Get(UITable.kouShui_Sub.gameObject).onClick = this.KouShuiSubEvent
    UITable.kouSHui_Txt = LuaHelper.FindComponent(transform, "KouShui_Obj/Slider/Text", "Text")
    UITable.other_Togs = {}
    for i = 1, 5 do
        UITable.other_Togs[i] = LuaHelper.FindComponent(transform, "Other1/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.other_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, i, i)
        end
    end
    for i = 6, 10 do
        UITable.other_Togs[i] = LuaHelper.FindComponent(transform, "Other2/Toggle" .. i, "Toggle")
        UIEventListener.Get(UITable.other_Togs[i].gameObject).onClick = function(go)
            this.OnSelectToggleEvent(go.transform.parent, i, i)
        end
    end
    UITable.duoSe_Togs = {}
    for i = 1, 4 do
        UITable.duoSe_Togs[i] = LuaHelper.FindComponent(transform, "DuoSe_Group/Toggle" .. i, "Toggle")
    end
    UITable.create_Btn = LuaHelper.FindComponent(transform, "Create_Btn", "Button")
    UITable.create_Txt = LuaHelper.FindComponent(transform, "Create_Btn/Text", "Text")
    UIEventListener.Get(UITable.create_Btn.gameObject).onClick = this.onClickCreateEvent
    UITable.param_Btn = LuaHelper.FindComponent(transform, "Param_Btn", "Button")
    UIEventListener.Get(UITable.param_Btn.gameObject).onClick = this.onClickParamEvent
end

function ShiSanShuiCreatePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    UITable = nil
    clubId = nil
    gameCode = nil
    roomSoleId = nil
    cmd1155Fun = nil
end

function ShiSanShuiCreatePanel.ShowViewByArgs(argTable)
    if argTable ~= nil then
        print("argTable" .. getTableString(argTable))
        clubId = argTable.clubId
        if clubId then
            UITable.create_Txt.text = "修改参数"
        end
        gameCode = argTable.gameCode
        roomSoleId = argTable.roomSoleId
        -- 自动预填(参考吓牌:有配置就读):
        --   已是十三水牌桌且配置是【合法十三水规则】(含 baseScore/jokerNum) → 读它当前(/刚修改过)的配置;
        --   新建 / 从其他游戏切换过来 / 脏数据(吓牌规则混在十三水桌上) → 读十三水默认配置。
        local r = argTable.ruleInfo
        local isValidSSS = (argTable.dataGameCode == "shisanshui") and r and (r.baseScore ~= nil) and (r.jokerNum ~= nil)
        if isValidSSS then
            this.SetParam(r)
        else
            this.SetParam(this.DefaultRule())
        end
    end
    if not (clubId) or clubId == 0 then
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "XianZhi_Obj"), false)
        LuaHelper.SetActive(LuaHelper.FindRectTransform(transform, "KouShui_Obj"), false)
        LuaHelper.SetActive(UITable.other_Togs[4],false)
        LuaHelper.SetActive(UITable.other_Togs[6],false)
        LuaHelper.SetActive(UITable.other_Togs[10],false)
    end
    this.UpdateText()
end

-- 十三水默认配置(与服务端 defaultShiSanShuiRule 保持一致):新建/换类别时预填用
function ShiSanShuiCreatePanel.DefaultRule()
    return {
        baNum = 8,
        gameUserNum = 10,
        baseScore = 5,
        payType = 1,
        jokerNum = 8,
        cardColors = { 1, 2, 3, 4 },
        horseCard = 0,
        autoReady = 1,
        baiPaiTime = 30,
        waterRate = 0.07,
        canVoice = 6,
        sitDownScore = 1500,
        faPaiScore = 1200,
        gameJoin = 1,
        shuffle = 0,
        sitDownRandow = 0,
    }
end

function ShiSanShuiCreatePanel.SetParam(rule)
    --difen
    UITable.faPai_IF.text = tostring(tonumber(rule.faPaiScore) or 0)
    for i = 1, 4 do
        UITable.duoSe_Togs[i].isOn = false
    end
    if rule.cardColors and #rule.cardColors > 0 then
        for k, v in pairs(rule.cardColors) do
            UITable.duoSe_Togs[v].isOn = true
        end
    end
    UITable.jinChang_IF.text = tostring(tonumber(rule.sitDownScore) or 0)
    if rule.baNum == 8 then
        UITable.juShu_Togs[1].isOn = true
    elseif rule.baNum == 16 then
        UITable.juShu_Togs[2].isOn = true
    elseif rule.baNum == 24 then
        UITable.juShu_Togs[3].isOn = true
    end
    if rule.baseScore and rule.baseScore >= 1 and UITable.jiChuFen_Togs[rule.baseScore] then
        UITable.jiChuFen_Togs[rule.baseScore].isOn = true
    end
    UITable.other_Togs[3].isOn = rule.gameJoin == 1
    if rule.gameUserNum and rule.gameUserNum >= 2 and UITable.renShu_Togs[rule.gameUserNum / 2] then
        UITable.renShu_Togs[rule.gameUserNum / 2].isOn = true
    end
    --price
    UITable.other_Togs[5].isOn = rule.autoReady == 1
    UITable.kouShui_Slider.value = (tonumber(rule.waterRate) or 0) * 100
    UITable.other_Togs[9].isOn = rule.shuffle == 1
    UITable.other_Togs[1].isOn = rule.sitDownRandow == 1
    --trusteeship
    --roomSettingId
    if rule.baiPaiTime == 60 then
        UITable.chuPaiShiJian_Togs[1].isOn = true
    elseif rule.baiPaiTime == 30 then
        UITable.chuPaiShiJian_Togs[2].isOn = true
    else
        UITable.chuPaiShiJian_Togs[3].isOn = true
    end
    UITable.other_Togs[10].isOn = not(this.ByteHaveOne(rule.canVoice,1))
    UITable.other_Togs[4].isOn = this.ByteHaveOne(rule.canVoice,2)
    UITable.other_Togs[6].isOn = this.ByteHaveOne(rule.canVoice,3)
    UITable.other_Togs[8].isOn = rule.horseCard == 1
    --isDaiFen
    UITable.wangPai_Togs[((tonumber(rule.jokerNum) or 0) / 2) + 1].isOn = true
end

function ShiSanShuiCreatePanel.UpdateText()
    local allTogs = {
        UITable.wangPai_Togs,
        UITable.juShu_Togs,
        UITable.zhiFu_Togs,
        UITable.renShu_Togs,
        UITable.jiChuFen_Togs,
        UITable.chuPaiShiJian_Togs
    }
    for k, v in pairs(allTogs) do
        for k2, v2 in pairs(v) do
            if v2.isOn then
                this.UpdateTextColor(LuaHelper.FindComponent(v2.transform, "Label", "Text"), clickColor)
            else
                this.UpdateTextColor(LuaHelper.FindComponent(v2.transform, "Label", "Text"), defualtColor)
            end
        end
    end
    for k, v in pairs(UITable.other_Togs) do
        if v.isOn then
            this.UpdateTextColor(LuaHelper.FindComponent(v.transform, "Label", "Text"), clickColor)
        else
            this.UpdateTextColor(LuaHelper.FindComponent(v.transform, "Label", "Text"), defualtColor)
        end
    end
    this.UpdateTextColor(LuaHelper.FindComponent(transform, "XianZhi_Obj/JinChang/Label", "Text"), defualtColor)
    this.UpdateTextColor(LuaHelper.FindComponent(transform, "XianZhi_Obj/FaPai/Label", "Text"), defualtColor)
end

function ShiSanShuiCreatePanel.UpdateTextColor(go, color)
    local text = go.text
    local index1 = string.find(text, "<color=")
    local index2 = string.find(text, ">")
    local index3 = string.find(text, "</color>")
    local goColor = nil
    if index1 and index2 and index3 and index2 > index1 and index3 > index2 then
        goColor = string.sub(text, index1 + 1, index2 - 1)
        text = string.sub(text, index2 + 1, index3 - 1)
    end
    --如果文本的颜色跟新的颜色不一样就更新文本
    if goColor ~= color then
        if color then
            text = "<color=" .. color .. ">" .. text .. "</color>"
        end
        go.text = text
    end
end

function ShiSanShuiCreatePanel.ByteHaveOne(n1, n2)
    n1 = tonumber(n1) or 0 -- 容错:旧牌桌ruleInfo可能没有canVoice等字段(nil),按0处理
    local pos1 = 1
    for i = 1, n2 - 1 do
        pos1 = pos1 * 2
    end
    return n1 % (pos1 * 2) >= pos1
end

---@param transf userdata Transform父节点
---@param fIndex number 起
---@param tIndex number 终
function ShiSanShuiCreatePanel.OnSelectToggleEvent(transf, fIndex, tIndex)
    if tIndex == nil then
        tIndex = fIndex
        fIndex = 1
    end
    for i = fIndex, tIndex do
        local toggle = LuaHelper.FindComponent(transf, "Toggle" .. i, "Toggle")
        local label = LuaHelper.FindComponent(transf, "Toggle" .. i .. "/Label", "Text")
        if toggle.isOn then
            this.UpdateTextColor(label, clickColor)
        else
            this.UpdateTextColor(label, defualtColor)
        end
    end
end

function ShiSanShuiCreatePanel.KouShuiListener(num)
    UITable.kouSHui_Txt.text = num .. "%"
end

function ShiSanShuiCreatePanel.KouShuiAddEvent(go)
    local num = UITable.kouShui_Slider.value
    num = num + 1
    if num > 15 then
        num = 15
    end
    UITable.kouShui_Slider.value = num
    UITable.kouSHui_Txt.text = num .. "%"
end

function ShiSanShuiCreatePanel.KouShuiSubEvent(go)
    local num = UITable.kouShui_Slider.value
    num = num - 1
    if num < 0 then
        num = 0
    end
    UITable.kouShui_Slider.value = num
    UITable.kouSHui_Txt.text = num .. "%"
end

function ShiSanShuiCreatePanel.onClickCreateEvent(go)
    local baNum = 24 --把数
    local gameUserNum = 2 --游戏人数
    local baseScore = 1 --基础分数
    local payType = 1 --支付类型：0-房主，1-均分[只会是1]
    local jokerNum = 2 --鬼牌数量[没有的参数]
    local cardColor = {} --花色：1-黑桃，2-红桃，3-方块，4-梅花
    local sitDownRandow = 0 --随机入座：0-不随机，1-随机
    local horseCard = 0 --是否需要马牌：0-不要，1-要
    local autoReady = 0 --是否自动准备：0-不自动，1-自动
    local shuffle = 0 --洗牌：0-不能，1-能
    local gameJoin = 0 --游戏中途坐下：0-不能，1-能
    local baiPaiTime = -1 --摆牌的时间：小于0表示无限制
    local canVoice = 0 --语音：0-不禁言,1-禁言
    local bannedChat = 0 --聊天：0-不禁言,1-禁言
    local baNumList = {8, 16, 24}
    baNum = baNumList[this.GetIndexByTogs(UITable.juShu_Togs)]
    local gameUserNumList = {2, 4, 6, 8, 10}
    gameUserNum = gameUserNumList[this.GetIndexByTogs(UITable.renShu_Togs)]
    local baseScoreList = {1, 2, 3, 4, 5}
    baseScore = baseScoreList[this.GetIndexByTogs(UITable.jiChuFen_Togs)]
    for k, v in pairs(UITable.duoSe_Togs) do
        if v.isOn then
            table.insert(cardColor, k)
        end
    end
    local jokerNumList = {0, 2, 4, 6, 8}
    jokerNum = jokerNumList[this.GetIndexByTogs(UITable.wangPai_Togs)]
    if UITable.other_Togs[1].isOn then
        sitDownRandow = 1
    end
    if UITable.other_Togs[8].isOn then
        horseCard = 1
    end
    if UITable.other_Togs[5].isOn then
        autoReady = 1
    end
    if UITable.other_Togs[9].isOn then
        shuffle = 1
    end
    if UITable.other_Togs[3].isOn then
        gameJoin = 1
    end
    if UITable.other_Togs[10].isOn then
        canVoice = 0
        bannedChat = 0
    else
        canVoice = 1
        bannedChat = 1
    end
    if UITable.other_Togs[4].isOn then
        canVoice = canVoice + 2
    end
    if UITable.other_Togs[6].isOn then
        canVoice = canVoice + 4
    end
    local baiPaiTimeList = {60, 30, -1}
    baiPaiTime = baiPaiTimeList[this.GetIndexByTogs(UITable.chuPaiShiJian_Togs)]
    if clubId and clubId ~= 0 then
        local sitDownScore = tonumber(UITable.jinChang_IF.text) or 0
        local faPaiScore = tonumber(UITable.faPai_IF.text) or 0
        local waterRate = (tonumber(UITable.kouShui_Slider.value) or 0) / 100
        cmd1155Fun = function()
            UnityEditorLog("[SSS-DEBUG] cmd1155Fun executing! clubId=" .. tostring(clubId) .. " roomSoleId=" .. tostring(roomSoleId) .. " gameCode=" .. tostring(gameCode))
            local ok, err = pcall(cmd_1155SSZ.request,
                clubId,
                roomSoleId,
                gameCode,
                canVoice,
                baNum,
                gameUserNum,
                baseScore,
                payType,
                jokerNum,
                cardColor,
                bannedChat,
                sitDownRandow,
                horseCard,
                autoReady,
                shuffle,
                gameJoin,
                baiPaiTime,
                sitDownScore,
                faPaiScore,
                waterRate
            )
            if not ok then
                UnityEditorLog("[SSS-DEBUG] cmd1155SSZ.request ERROR: " .. tostring(err))
            else
                UnityEditorLog("[SSS-DEBUG] cmd1155SSZ.request sent OK")
            end
        end
        cmd_1152.request(clubId, gameCode, roomSoleId)
    else
        cmd_1705.request(
            baNum,
            gameUserNum,
            baseScore,
            payType,
            jokerNum,
            cardColor,
            sitDownRandow,
            horseCard,
            autoReady,
            shuffle,
            gameJoin,
            baiPaiTime,
            canVoice
        )
    end
end

function ShiSanShuiCreatePanel.GetIndexByTogs(togs)
    for k, v in pairs(togs) do
        if v.isOn then
            return k
        end
    end
end

function ShiSanShuiCreatePanel.onClickParamEvent(go)
    Event.Brocast(GameEvent.ShowUI, "ShiSanShuiRulePanel")
end

function ShiSanShuiCreatePanel.CloseBtnEvent(go)
    if not (clubId) then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShiSanShui"})
    end
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiCreatePanel")
end

function ShiSanShuiCreatePanel.Callback1152(msg)
    UnityEditorLog("[SSS-DEBUG] Callback1152 fired! code=" .. tostring(msg.code) .. " cmd1155Fun=" .. tostring(cmd1155Fun))
    if msg.code == 0 and cmd1155Fun then
        cmd1155Fun()
        cmd1155Fun = nil
    end
end

function ShiSanShuiCreatePanel.Callback1705(msg)
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "ShiSanShuiGamePanel", {msg = msg})
        if IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.CloseUI, "MainPanel")
        end
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiCreatePanel")
    end
end
--修改俱乐部房间参数
function ShiSanShuiCreatePanel.CallBack1155SSZ(msg)
    UnityEditorLog(string.format("-----s2c---- 1155SSZ msg---->>:%s", getTableString(msg)))
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "修改房间参数成功~"})
        -- 配置改完刷新俱乐部牌桌列表(局数/底分/人数/类别等立即生效)
        if clubId and clubId ~= 0 then
            cmd_1200.request(clubId)
        end
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiCreatePanel")
    end
end
