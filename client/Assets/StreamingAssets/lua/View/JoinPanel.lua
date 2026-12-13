---
--- Created by Tool
--- DateTime: 
--- Des: JoinRoom
---
require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local List = require "Util.CSharpList"
local Event = require "events"
local cmd_connection = require "Network.cmd.connection"

local transform
local gameObject
local luaBehaviour

JoinPanel = {}
local this = JoinPanel

local Join
local btnClear
local btnDelete
local btnClose
local anyKeyboarBtn
local roomIdTxts= {}

local roomConfig = {}

local keyboardValueList = List:New()

--------------------------------------------------------------

--启动事件--
function JoinPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function JoinPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function JoinPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function JoinPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
end

function JoinPanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name)

	Join = LuaHelper.FindComponent(transform,"Join","RectTransform")

	btnClear = LuaHelper.FindComponent(transform,"Join/Button_Clear","Button")
	local listener = UIEventListener.Get(btnClear.gameObject)
	listener.onClick = this.OnClickClear
	btnDelete = LuaHelper.FindComponent(transform,"Join/Button_Delete","Button")
	listener = UIEventListener.Get(btnDelete.gameObject)
	listener.onClick = this.OnClickDelete
	btnClose = LuaHelper.FindComponent(transform,"Join/Button_Close","Button")
	listener = UIEventListener.Get(btnClose.gameObject)
	listener.onClick = this.OnClickClose

	for	i = 0,9 do
		anyKeyboarBtn = LuaHelper.FindComponent(transform,"Join/"..tostring(i),"Button")
		listener = UIEventListener.Get(anyKeyboarBtn.gameObject)
		listener.onClick = this.OnClickKeyboard
	end

	roomIdTxts = {}
	for i = 0,5 do
		roomIdTxts[i] = LuaHelper.FindComponent(transform, string.format("Join/Text_Result%d",i),"Text")
		roomIdTxts[i].text = ""
	end
end

function JoinPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
	this:Clear()
	if argTable ~= nil and argTable.roomId ~= nil and argTable.token ~= nil then
		--cmd_1405.request(argTable.roomId,argTable.token)
		LuaHelper.SetActive(Join,false)
	else
		LuaHelper.SetActive(Join,true)
	end
	if (nil ~= argTable) and (nil ~= argTable.roomConfig) then
		roomConfig = argTable.roomConfig
	end
end

function JoinPanel.OnDestroy()
	this:Clear()
	transform = nil
	gameObject= nil
	luaBehaviour= nil

	btnClear = nil
	btnDelete = nil
	btnClose = nil
	anyKeyboarBtn = nil
	roomIdTxts = {}

	roomConfig = {}
	--logWarn("JoinPanel.OnDestroy---->>>")
end


function JoinPanel.OnClickClear(go)
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

function JoinPanel.OnClickDelete(go)
	if keyboardValueList:Count() > 0 then
		keyboardValueList:RemoveAt(keyboardValueList:Count())
		this:ShowRoomId()
	end
end


function JoinPanel.OnClickClose(go)
    UnityEditorLog("JoinPanel.OnClickClose(go)")
    if not(IsPanelActive("MainPanel")) then
        print("show MainPanel")
        Event.Brocast(GameEvent.ShowUI,"MainPanel")
    end
	Event.Brocast(GameEvent.CloseUI,"JoinPanel")
end

function JoinPanel.OnClickKeyboard(go)
	-- log(tostring(go.name))
	local item = go.name
	if keyboardValueList:Count() < 6 then
		keyboardValueList:Add(item)
		this:ShowRoomId()
	end
end

function JoinPanel:ShowRoomId()
	local count = keyboardValueList:Count()
	for	i = 1 , count do
		roomIdTxts[i-1].text = keyboardValueList[i]
	end

	for	i = count , table.getn(roomIdTxts) do
		roomIdTxts[count].text = ""
	end

	this:TriggerEnterEvent(count)
end

function JoinPanel:TriggerEnterEvent(count)
    if count == 6 then
       local whichGame
		local number = ""
		for i = 1, keyboardValueList:Count()  do
            number = number..keyboardValueList[i]
            if i == 1 then
                --if number == "1"or number == "3" or number == "5" or number == "7" or number == "9" then
                --    whichGame = "XiaPai"
                --elseif number == "0" or number == "2" or number == "4" then
                --    whichGame = "BaoZi"
                --elseif number == "6" or number == "8" then
                --    whichGame = "JunLiMahjong"
                --end
				if (nil ~= roomConfig)and (nil ~= roomConfig[number]) and ("" ~= roomConfig[number]) then
					whichGame = roomConfig[number]
				else
					return
				end
            end
        end
        local msg = {}
        msg.roomId = number
        msg.token = ""
        msg.game = whichGame
        msg.clubId = 0
        Event.Brocast(GameEvent.JoinRoomFromClub, msg)
        Event.Brocast(GameEvent.CloseUI,"JoinPanel")
	end
end

function JoinPanel:Clear()
	print("clear")
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end