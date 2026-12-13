---
--- Created by Tool
--- DateTime:
--- Des: Join
---

require "Common.define"
local Event = require "events"
local List = require "Util.CSharpList"
local json = require "cjson"
local luaAppConfig = require "Common.LuaAppConfig"

local cmd_1712 = require "Network.cmd.ShengSiDu.6712"

local transform
local gameObject
local luaBehaviour

ShengSiDuJoinPanel = {}
local this = ShengSiDuJoinPanel

local imageJoin
local btnClear
local btnDelete
local btnCommit
local btnClose
local anyKeyboarBtn
local roomIdTxts = {}
local imageWaiting

local keyboardValueList = {}

local clubId
local roomId
local token

--启动事件--
function ShengSiDuJoinPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuJoinPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1712.cmd, this.Callback1712)
end

function ShengSiDuJoinPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuJoinPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1712.cmd, this.Callback1712)
end

function ShengSiDuJoinPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    imageJoin = LuaHelper.FindComponent(transform, "Join", "RectTransform")

    btnClear = LuaHelper.FindComponent(transform, "Join/Button_Clear", "Button")
    listener = UIEventListener.Get(btnClear.gameObject)
    listener.onClick = this.OnClickClear
    btnDelete = LuaHelper.FindComponent(transform, "Join/Button_Delete", "Button")
    listener = UIEventListener.Get(btnDelete.gameObject)
    listener.onClick = this.OnClickDelete
    btnClose = LuaHelper.FindComponent(transform, "Join/Button_Close", "Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose
    imageWaiting = LuaHelper.FindComponent(transform, "Image_Waiting", "Image")

    for i = 0, 9 do
        anyKeyboarBtn = LuaHelper.FindComponent(transform, string.format("Join/%d", i), "Button")
        listener = UIEventListener.Get(anyKeyboarBtn.gameObject)
        listener.onClick = this.OnClickKeyboard
    end
    roomIdTxts = {}
    for i = 0, 5 do
        roomIdTxts[i] = LuaHelper.FindComponent(transform, string.format("Join/Text_Result%d", i), "Text")
        roomIdTxts[i].text = ""
    end
    listener = nil
end

function ShengSiDuJoinPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    this:Clear()
    LuaHelper.SetActive(imageJoin, true)
    LuaHelper.SetActive(imageWaiting, false)
    if argTable ~= nil and argTable.roomId ~= nil and argTable.clubId ~= nil and argTable.token ~= nil then
        LuaHelper.SetActive(imageJoin, false)
    end
    LuaHelper.SetActive(imageWaiting, true)
    if (nil ~= argTable) and (nil ~= argTable.roomId) then
        roomId = argTable.roomId
        clubId = argTable.clubId
        cmd_1712.request(argTable.roomId, argTable.token, argTable.clubId)
        token = argTable.token
    end
end

function ShengSiDuJoinPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    imageJoin = nil
    btnClear = nil
    btnDelete = nil
    btnCommit = nil
    btnClose = nil
    anyKeyboarBtn = nil
    roomIdTxts = nil
    clubId = nil
    roomId = nil
    imageWaiting = nil
    token = nil
end

function ShengSiDuJoinPanel.OnClickClear(go)
    keyboardValueList = {}
    for i = 0, #roomIdTxts do
        roomIdTxts[i].text = ""
    end
end

function ShengSiDuJoinPanel.OnClickDelete(go)
    if #keyboardValueList > 0 then
        table.remove(keyboardValueList, #keyboardValueList)
        this:ShowRoomId()
    end
end

function ShengSiDuJoinPanel.OnClickClose(go)
    --if clubId ~= nil then
    Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = clubId})
    --end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuJoinPanel")
end

function ShengSiDuJoinPanel.OnClickKeyboard(go)
    local item = go.name
    if #keyboardValueList < 6 then
        table.insert(keyboardValueList, tonumber(item))
        this:ShowRoomId()
    end
end

function ShengSiDuJoinPanel:ShowRoomId()
    local count = #keyboardValueList
    for i = 1, count do
        roomIdTxts[i - 1].text = keyboardValueList[i]
    end

    for i = count, table.getn(roomIdTxts) do
        roomIdTxts[count].text = ""
    end

    this:TriggerEnterEvent(count)
end

function ShengSiDuJoinPanel:TriggerEnterEvent(count)
    if count == 6 then
        local number = ""
        for i = 1, #keyboardValueList do
            number = number .. keyboardValueList[i]
        end
        cmd_1712.request(number, nil)
    end
end

function ShengSiDuJoinPanel:Clear()
    UnityEditorLog("clear")
    keyboardValueList = {}
    for i = 0, #roomIdTxts do
        roomIdTxts[i].text = ""
    end
end

--加入房间
function ShengSiDuJoinPanel.Callback1712(msg)
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", {msg = msg,token = token})
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuJoinPanel")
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
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = clubId})
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuJoinPanel")
    else
        LuaHelper.SetActive(imageJoin, true)
        LuaHelper.SetActive(imageWaiting, false)
    end
    token = nil
end
