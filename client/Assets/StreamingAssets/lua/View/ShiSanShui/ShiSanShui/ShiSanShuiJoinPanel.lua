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
local cmd_3706 = require "Network.cmd.ShiSanShui.3706"
local cmd_3728 = require "Network.cmd.ShiSanShui.3728"

local transform
local gameObject
local luaBehaviour

ShiSanShuiJoinPanel = {}
local this = ShiSanShuiJoinPanel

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
local clubId
local token = nil

--启动事件--
function ShiSanShuiJoinPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function ShiSanShuiJoinPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
    Event.AddListener(cmd_3706.cmd, this.CallBack3706)
    Event.AddListener(cmd_3728.cmd, this.CallBack3728)
end

function ShiSanShuiJoinPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function ShiSanShuiJoinPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
    Event.RemoveListener(cmd_3706.cmd, this.CallBack3706)
    Event.RemoveListener(cmd_3728.cmd, this.CallBack3728)
end

function ShiSanShuiJoinPanel.InitPanel()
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

function ShiSanShuiJoinPanel.ShowViewByArgs(argTable)
    this:Clear()
    if argTable ~= nil and argTable.roomId ~= nil and argTable.token ~= nil then
        print("argTable=" .. GetTableCode(argTable))
        roomId = argTable.roomId
        clubId = argTable.clubId
        cmd_3706.request(argTable.roomId, argTable.token, argTable.clubId)
        token = argTable.token
        LuaHelper.SetActive(Join, false)
    else
        LuaHelper.SetActive(Join, true)
    end
end

function ShiSanShuiJoinPanel.OnDestroy()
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
    clubId = nil
    token = nil
    --logWarn("ShiSanShuiJoinPanel.OnDestroy---->>>")
end

function ShiSanShuiJoinPanel.OnClickClear(go)
    keyboardValueList:Clear()
    for i = 0, #roomIdTxts do
        roomIdTxts[i].text = ""
    end
end

function ShiSanShuiJoinPanel.OnClickDelete(go)
    if keyboardValueList:Count() > 0 then
        keyboardValueList:RemoveAt(keyboardValueList:Count())
        this:ShowRoomId()
    end
end

function ShiSanShuiJoinPanel.OnClickClose(go)
    UnityEditorLog("ShiSanShuiJoinPanel.OnClickClose(go)")
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShiSanShui", clubId = clubId})
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiJoinPanel")
end

function ShiSanShuiJoinPanel.OnClickKeyboard(go)
    -- log(tostring(go.name))
    local item = go.name
    if keyboardValueList:Count() < 6 then
        keyboardValueList:Add(item)
        this:ShowRoomId()
    end
end

function ShiSanShuiJoinPanel:ShowRoomId()
    local count = keyboardValueList:Count()
    for i = 1, count do
        roomIdTxts[i - 1].text = keyboardValueList[i]
    end

    for i = count, table.getn(roomIdTxts) do
        roomIdTxts[count].text = ""
    end

    this:TriggerEnterEvent(count)
end

function ShiSanShuiJoinPanel:TriggerEnterEvent(count)
    if count == 6 then
        local number = ""
        for i = 1, keyboardValueList:Count() do
            number = number .. keyboardValueList[i]
        end
        cmd_3706.request(number)
    end
end

function ShiSanShuiJoinPanel:Clear()
    print("clear")
    keyboardValueList:Clear()
    for i = 0, #roomIdTxts do
        roomIdTxts[i].text = ""
    end
end

-- 加入房间 >> 3706
function ShiSanShuiJoinPanel.CallBack3706(msg)
    if msg.code == 0 then
        msg.joined = true
        msg.token = token
        Event.Brocast(GameEvent.ShowUI, "ShiSanShuiGamePanel", msg)
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiJoinPanel")
        if IsPanelActive("MainPanel") then
            Event.Brocast(GameEvent.CloseUI, "MainPanel")
        end
        if IsPanelActive("ClubRoomPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
        end
        if IsPanelActive("ClubViewPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
        end
    elseif clubId then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShiSanShui"})
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiJoinPanel")
    end
end

function ShiSanShuiJoinPanel.CallBack3728(msg)
end
