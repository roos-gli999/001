---
--- Created by Tool
--- DateTime:
--- Des: BaoZiJoinRoom
---
require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local List = require "Util.CSharpList"
local Event = require "events"
local cmd_1405 = require "Network.cmd.BaoZi.1405"
local cmd_1414 = require "Network.cmd.BaoZi.1414"

local transform
local gameObject
local luaBehaviour

BaoZiJoinPanel = {}
local this = BaoZiJoinPanel

local Join
local btnClear
local btnDelete
local btnCommit
local btnClose
local anyKeyboarBtn
local roomIdTxts = {}

local keyboardValueList = List:New()

--------------------------------------------------------------

local roomId = nil
local token = nil

--启动事件--
function BaoZiJoinPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function BaoZiJoinPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
    Event.AddListener(cmd_1405.cmd, this.CallBack1405)
    Event.AddListener(cmd_1414.cmd, this.CallBack1414)
end

function BaoZiJoinPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function BaoZiJoinPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
    Event.RemoveListener(cmd_1405.cmd, this.CallBack1405)
    Event.RemoveListener(cmd_1414.cmd, this.CallBack1414)
end

function BaoZiJoinPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name)

    Join = LuaHelper.FindComponent(transform, "Join", "RectTransform")

    btnClear = LuaHelper.FindComponent(transform, "Join/Button_Clear", "Button")
    local listener = UIEventListener.Get(btnClear.gameObject)
    listener.onClick = this.OnClickClear
    btnDelete = LuaHelper.FindComponent(transform, "Join/Button_Delete", "Button")
    listener = UIEventListener.Get(btnDelete.gameObject)
    listener.onClick = this.OnClickDelete
    btnClose = LuaHelper.FindComponent(transform, "Join/Button_Close", "Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    for i = 0, 9 do
        anyKeyboarBtn = LuaHelper.FindComponent(transform, "Join/" .. tostring(i), "Button")
        listener = UIEventListener.Get(anyKeyboarBtn.gameObject)
        listener.onClick = this.OnClickKeyboard
    end

    roomIdTxts = {}
    for i = 0, 5 do
        roomIdTxts[i] = LuaHelper.FindComponent(transform, string.format("Join/Text_Result%d", i), "Text")
        roomIdTxts[i].text = ""
    end
end

function BaoZiJoinPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    this:Clear()
    if argTable ~= nil and argTable.roomId ~= nil and argTable.token ~= nil then
        roomId = argTable.roomId
        cmd_1405.request(argTable.roomId, argTable.token,argTable.clubId)
        token = argTable.token
        LuaHelper.SetActive(Join, false)
    else
        LuaHelper.SetActive(Join, true)
    end
end

function BaoZiJoinPanel.OnDestroy()
    this:Clear()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnClear = nil
    btnDelete = nil
    btnCommit = nil
    btnClose = nil
    anyKeyboarBtn = nil
    roomIdTxts = {}

    roomId = nil
    token = nil
    --logWarn("BaoZiJoinPanel.OnDestroy---->>>")
end

function BaoZiJoinPanel.OnClickClear(go)
    keyboardValueList:Clear()
    for i = 0, #roomIdTxts do
        roomIdTxts[i].text = ""
    end
end

function BaoZiJoinPanel.OnClickDelete(go)
    if keyboardValueList:Count() > 0 then
        keyboardValueList:RemoveAt(keyboardValueList:Count())
        this:ShowRoomId()
    end
end

function BaoZiJoinPanel.OnClickClose(go)
    UnityEditorLog("BaoZiJoinPanel.OnClickClose(go)")
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi"})
    Event.Brocast(GameEvent.CloseUI, "BaoZiJoinPanel")
end

function BaoZiJoinPanel.OnClickKeyboard(go)
    -- log(tostring(go.name))
    local item = go.name
    if keyboardValueList:Count() < 6 then
        keyboardValueList:Add(item)
        this:ShowRoomId()
    end
end

function BaoZiJoinPanel:ShowRoomId()
    local count = keyboardValueList:Count()
    for i = 1, count do
        roomIdTxts[i - 1].text = keyboardValueList[i]
    end

    for i = count, table.getn(roomIdTxts) do
        roomIdTxts[count].text = ""
    end

    this:TriggerEnterEvent(count)
end

function BaoZiJoinPanel:TriggerEnterEvent(count)
    if count == 6 then
        local number = ""
        for i = 1, keyboardValueList:Count() do
            number = number .. keyboardValueList[i]
        end
        cmd_1405.request(number, nil)
    end
end

function BaoZiJoinPanel:Clear()
    print("clear")
    keyboardValueList:Clear()
    for i = 0, #roomIdTxts do
        roomIdTxts[i].text = ""
    end
end

-- 加入房间 >> 1405
function BaoZiJoinPanel.CallBack1405(msg)
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi"})
        Event.Brocast(GameEvent.CloseUI, "BaoZiJoinPanel")
    end
end

-- 加入房间后自动重新连接以获得房间信息 >> 1414
function BaoZiJoinPanel.CallBack1414(msg)
    if msg.code == 0 then
        if IsPanelActive("ClubRoomPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
        end
        if IsPanelActive("ClubViewPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
        end
        -- 进房必须关闭大厅 MainPanel：否则叠在牌桌下层,牌局进行中仍能被翻出来点其它桌,
        -- 触发换桌绕过"满桌不换人"(与生寺肚/十三水/麻将同款修复)
        if IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.CloseUI, "MainPanel")
        end
        Event.Brocast(GameEvent.ShowUI, "BaoZiGamePanel", {content = msg, token = token})
        Event.Brocast(GameEvent.CloseUI, "BaoZiJoinPanel")
    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi"})
        Event.Brocast(GameEvent.CloseUI, "BaoZiJoinPanel")
    end
end
