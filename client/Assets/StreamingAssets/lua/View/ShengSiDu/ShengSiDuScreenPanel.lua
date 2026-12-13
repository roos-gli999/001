---
--- Created by Tool
--- DateTime:
--- Des: 创建房间
---
require "Common.define"
local Event = require "events"
local json = require "cjson"

local transform
local gameObject
local luaBehaviour

ShengSiDuScreenPanel = {}
local this = ShengSiDuScreenPanel

local btn_close  --关闭按钮
local togg_game  --选择游戏
local togg_playerNum  --人数
local togg_difen  --底分
local btn_confirm  --确定
local togg_difentransfrom  --底分的group
local togg_difen5img  --底分第五个选项的图片
local togg_difen5txt  --底分第五个选项的文本

local togg_difenSelect  --上次底分选项
local difen  --底分(数字)
local callFun  --回调函数(筛选数据,规则说明)

-- 启动事件--
function ShengSiDuScreenPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    -- logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuScreenPanel.OnEnableView()
    -- logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuScreenPanel.Start()
    -- logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuScreenPanel.OnDisableView()
    -- logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuScreenPanel.InitPanel()
    -- logWarn("InitPanel---->>>"..gameObject.name);
    btn_close = LuaHelper.FindComponent(transform, "Button_Close", "Button")
    UIEventListener.Get(btn_close.gameObject).onClick = this.onClickClose
    --选择游戏
    togg_game = {}
    local tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_Game")
    for i = 1, 5 do
        togg_game[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(togg_game[i].gameObject).onClick = this.onClickGame
    end
    --人数
    togg_playerNum = {}
    tf = LuaHelper.FindRectTransform(transform, "ToggleGroup_PlayerNum")
    this.onSelectUpdate(tf, 3)
    for i = 1, 3 do
        togg_playerNum[i] = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        UIEventListener.Get(togg_playerNum[i].gameObject).onClick = this.onClickToggle3
    end
    --底分
    togg_difen = {}
    togg_difentransfrom = LuaHelper.FindRectTransform(transform, "ToggleGroup_Difen")
    this.onSelectUpdate(togg_difentransfrom, 5)
    for i = 1, 5 do
        togg_difen[i] = LuaHelper.FindComponent(togg_difentransfrom, "Toggle" .. i, "Toggle")
        if i < 5 then
            UIEventListener.Get(togg_difen[i].gameObject).onClick = this.onClickToggle5
        else
            UIEventListener.Get(togg_difen[i].gameObject).onClick = this.onClickDifen
        end
    end
    difen = 1
    togg_difenSelect = 1
    togg_difen5img = LuaHelper.FindComponent(togg_difen[5].transform, "Image", "Image")
    togg_difen5txt = LuaHelper.FindComponent(togg_difen[5].transform, "Image/Text", "Text")
    tf = nil
    --创建
    btn_confirm = LuaHelper.FindComponent(transform, "Button_Confirm", "Button")
    UIEventListener.Get(btn_confirm.gameObject).onClick = this.onClickConfirm
end

function ShengSiDuScreenPanel.ShowViewByArgs(argTable)
    if argTable then
        callFun = argTable.callFun
    end
end

function ShengSiDuScreenPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    -- logWarn("ShengSiDuScreenPanel.OnDestroy---->>>");
    btn_close = nil
    togg_game = nil
    togg_playerNum = nil
    togg_difen = nil
    btn_confirm = nil
    togg_difentransfrom = nil
    togg_difen5img = nil
    togg_difen5txt = nil
    togg_difenSelect = nil
    difen = nil
    callFun = nil
end

function ShengSiDuScreenPanel.onClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuScreenPanel")
end

-- 左边的选择游戏，选了哪个游戏就进去哪个游戏的创建房间界面
function ShengSiDuScreenPanel.onSelectGame(go)
end

--按下的消息
function ShengSiDuScreenPanel.onClickToggle3(go)
    this.onSelectUpdate(go.transform.parent, 3)
end
--按下的消息
function ShengSiDuScreenPanel.onClickToggle5(go)
    this.onSelectUpdate(go.transform.parent, 5)
    local difens = {1, 5, 10, 20}
    if togg_difen[5].isOn then
        LuaHelper.SetActive(togg_difen5img, true)
    else
        LuaHelper.SetActive(togg_difen5img, false)
        for i = 1, 4 do
            if togg_difen[i].isOn then
                togg_difenSelect = i
                difen = difens[i]
                break
            end
        end
    end
end

--选第5个底分选项，弹出框框
function ShengSiDuScreenPanel.onClickDifen(go)
    Event.Brocast(GameEvent.ShowUI, "ShengSiDuCreateNumPanel", {callFun = this.callFun})
end

--选第5个底分选项，确认后的回调函数
function ShengSiDuScreenPanel.callFun(num)
    if num then
        LuaHelper.SetActive(togg_difen5img, true)
        difen = num
        togg_difen5txt.text = num .. " 分"
        togg_difenSelect = 5
    else
        for k, v in ipairs(togg_difen) do
            if k == togg_difenSelect then
                v.isOn = true
            else
                v.isOn = false
            end
        end
    end
    this.onSelectUpdate(togg_difentransfrom, 5)
end

--游戏选择
function ShengSiDuScreenPanel.onClickGame(go)
    if "Toggle2" == go.name then
        return
    elseif "Toggle1" == go.name then
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuScreenPanel")
        Event.Brocast(GameEvent.ShowUI, "JunLiMahjongScreenPanel", {callFun = callFun})
    end
end

--确认
function ShengSiDuScreenPanel.onClickConfirm(go)
    local playerNum
    local playerNums = {4, 3, 2}
    --获取玩家信息
    for k, v in pairs(togg_playerNum) do
        if v.isOn then
            playerNum = playerNums[k]
            break
        end
    end
    local tab = {}
    tab.game = "ShengSiDu"
    tab.rule = {difen = difen, playerNum = playerNum}
    if callFun then
        callFun(json.encode(tab), playerNum .. "人" .. difen .. "分")
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuScreenPanel")
end

--选项更新
function ShengSiDuScreenPanel.onSelectUpdate(tf, length)
    for i = 1, length do
        local tog = LuaHelper.FindComponent(tf, "Toggle" .. i, "Toggle")
        this.onSelectUpdateColor(tog)
    end
end

--更新颜色
function ShengSiDuScreenPanel.onSelectUpdateColor(tog)
    local label = LuaHelper.FindComponent(tog.transform, "Label", "Text")
    local txt = this.findColorText(label.text)
    local color
    if tog.isOn then
        color = "E55862"
    else
        color = "252C82"
    end
    label.text = string.format("%s%s%s%s%s", "<color=#", color, ">", txt, "</color>")
end

--获取有颜色的文本，没有则返回原文本
function ShengSiDuScreenPanel.findColorText(textStr)
    local colorl1 = "<color="
    local colorl2 = ">"
    local colorr = "</color>"
    local index1 = string.find(textStr, colorl1)
    if index1 then
        local str1 = string.sub(textStr, index1 + 7, #textStr)
        local index2 = string.find(str1, colorl2)
        local index3 = string.find(str1, colorr)
        if str1 and index2 and index3 then
            local str2 = string.sub(str1, index2 + 1, index3 - 1)
            if str2 then
                return str2
            end
        end
    end
    return textStr
end
