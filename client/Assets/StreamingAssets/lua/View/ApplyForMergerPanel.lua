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

--local cmd_connection = require "Network.cmd.connection"
local cmd_1170 = require "Network.cmd.1170"

local transform
local gameObject
local luaBehaviour

ApplyForMergerPanel = {}
local this = ApplyForMergerPanel

local Join
local btnClear
local btnDelete
local btnClose
local anyKeyboarBtn
local roomIdTxts= {}

local ApplyForMerger_Btn

local keyboardValueList = List:New()

--------------------------------------------------------------
local clubId;
local position = 0;--职位 2:群主,1:管理员,0:成员  int

--启动事件--
function ApplyForMergerPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function ApplyForMergerPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
	Event.AddListener(cmd_1170.cmd, this.Callback1170)
end

function ApplyForMergerPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function ApplyForMergerPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
	Event.RemoveListener(cmd_1170.cmd, this.Callback1170)
end

function ApplyForMergerPanel.InitPanel()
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

	ApplyForMerger_Btn = LuaHelper.FindComponent(transform,"ApplyForMerger_Btn","Button")
	listener = UIEventListener.Get(ApplyForMerger_Btn.gameObject)
	listener.onClick = this.ApplyForMergerBtnEvent
end

function ApplyForMergerPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
	this:Clear()
	--if argTable ~= nil and argTable.roomId ~= nil and argTable.token ~= nil then
	--	--cmd_1405.request(argTable.roomId,argTable.token)
	--	LuaHelper.SetActive(Join,false)
	--else
	--	LuaHelper.SetActive(Join,true)
	--end
	if (nil ~= argTable) then
		if nil ~= argTable.position then
			position = argTable.position
		end
		if (nil ~= argTable.clubId) then
			clubId = argTable.clubId
		end
	end
end

function ApplyForMergerPanel.OnDestroy()
	this:Clear()
	transform = nil
	gameObject= nil
	luaBehaviour= nil

	btnClear = nil
	btnDelete = nil
	btnClose = nil
	anyKeyboarBtn = nil
	roomIdTxts = {}

	clubId = nil
	position = 0;
	--logWarn("ApplyForMergerPanel.OnDestroy---->>>")
end


function ApplyForMergerPanel.OnClickClear(go)
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

function ApplyForMergerPanel.OnClickDelete(go)
	if keyboardValueList:Count() > 0 then
		keyboardValueList:RemoveAt(keyboardValueList:Count())
		this:ShowRoomId()
	end
end


function ApplyForMergerPanel.OnClickClose(go)
    UnityEditorLog("ApplyForMergerPanel.OnClickClose(go)")
	Event.Brocast(GameEvent.CloseUI,"ApplyForMergerPanel")
end

function ApplyForMergerPanel.OnClickKeyboard(go)
	-- log(tostring(go.name))
	local item = go.name
	if keyboardValueList:Count() < 6 then
		keyboardValueList:Add(item)
		this:ShowRoomId()
	end
end

function ApplyForMergerPanel:ShowRoomId()
	local count = keyboardValueList:Count()
	for	i = 1 , count do
		roomIdTxts[i-1].text = keyboardValueList[i]
	end

	for	i = count , table.getn(roomIdTxts) do
		roomIdTxts[count].text = ""
	end

	this:TriggerEnterEvent(count)
end

function ApplyForMergerPanel:TriggerEnterEvent(count)
    --if count == 6 then
    --   local whichGame
	--	local number = ""
	--	for i = 1, keyboardValueList:Count()  do
    --        number = number..keyboardValueList[i]
    --        if i == 1 then
    --            if number == "1" then
    --                whichGame = "XiaPai"
    --            elseif number == "0" or number == "2" or number == "4" or number == "6" or number == "8" then
    --                whichGame = "BaoZi"
    --            end
    --        end
    --    end
    --    local msg = {}
    --    msg.roomId = number
    --    msg.token = ""
    --    msg.game = whichGame
    --    msg.clubId = 0
    --    Event.Brocast(GameEvent.JoinRoomFromClub, msg)
    --    Event.Brocast(GameEvent.CloseUI,"ApplyForMergerPanel")
	--end
end

function ApplyForMergerPanel:Clear()
	print("clear")
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

function ApplyForMergerPanel.ApplyForMergerBtnEvent(go)
	local number = ""
	for i = 1, keyboardValueList:Count() do
		number = number .. keyboardValueList[i]
	end
	if 6 ~= string.len(number) then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入正确的俱乐部ID" })
		return
	end
	local applyClubId = tonumber(number)
	cmd_1170.request(clubId, applyClubId,0)
	Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1170 })
end
------------------------------------------------------------------------------------------------------------------------

function ApplyForMergerPanel.Callback1170(msg)
	UnityEditorLog(string.format("-----s2c----1170msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
		Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if 0 == msg.code then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "申请合并成功~"})
		this.OnClickClose()
	end
end