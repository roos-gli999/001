---
--- Created by Tool
--- DateTime: 
--- Des: XiaPaiJoinRoom
---
require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local List = require "Util.CSharpList"
local Event = require "events"

local transform
local gameObject
local luaBehaviour

NumberPanel = {}
local this = NumberPanel

local img_Bg
local Join
local btnClear
local btnDelete
local btnCommit
local btnClose
local anyKeyboarBtn
local roomIdTxts= {}

local keyboardValueList = List:New()

--------------------------------------------------------------

local changeFun = nil;

--local confirmFun = nil;

--local cancelFun = nil;

--启动事件--
function NumberPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function NumberPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name)

	--Event.AddListener(cmd_1706.cmd,this.CallBack1706)
end

function NumberPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function NumberPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)

	--Event.RemoveListener(cmd_1706.cmd,this.CallBack1706)
end

function NumberPanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name)
	local listener = nil
	img_Bg = LuaHelper.FindComponent(transform,"Image_Bg","Image")
	listener = UIEventListener.Get(img_Bg.gameObject)
	listener.onClick = this.OnClickClose

	Join = LuaHelper.FindComponent(transform,"Join","RectTransform")

	btnClear = LuaHelper.FindComponent(transform,"Join/Button_Clear","Button")
	listener = UIEventListener.Get(btnClear.gameObject)
	listener.onClick = this.OnClickClear
	btnDelete = LuaHelper.FindComponent(transform,"Join/Button_Delete","Button")
	listener = UIEventListener.Get(btnDelete.gameObject)
	listener.onClick = this.OnClickDelete
	--btnClose = LuaHelper.FindComponent(transform,"Join/Button_Close","Button")
	--listener = UIEventListener.Get(btnClose.gameObject)
	--listener.onClick = this.OnClickClose

	for i = 0, 9 do
		anyKeyboarBtn = LuaHelper.FindComponent(transform, "Join/" .. tostring(i), "Button")
		listener = UIEventListener.Get(anyKeyboarBtn.gameObject)
		listener.onClick = this.OnClickKeyboard
	end

	roomIdTxts = {}
	for i = 0,5 do
		roomIdTxts[i] = LuaHelper.FindComponent(transform, string.format("Join/Text_Result%d",i),"Text")
		roomIdTxts[i].text = ""
	end
end

function NumberPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name)
	this:Clear()
	if nil ~= argTable then
		if nil ~= argTable.changeFun then
			changeFun = argTable.changeFun
		end
		if nil ~= argTable.number then --这个为字符串
			for i = 1, string.len(argTable.number) do
				UnityEditorLog(tostring(string.sub(argTable.number,i,i)))
				keyboardValueList:Add(string.sub(argTable.number,i,i))
			end
			this:ShowRoomId()
		end
	end
end

function NumberPanel.OnDestroy()
	this:Clear()
	transform = nil
	gameObject= nil
	luaBehaviour= nil

	btnClear = nil
	btnDelete = nil
	btnCommit = nil
	btnClose = nil
	anyKeyboarBtn = nil
	roomIdTxts = {}

	changeFun = nil

	--logWarn("NumberPanel.OnDestroy---->>>")
end


function NumberPanel.OnClickClear(go)
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
	local number = ""
	for i = 1, keyboardValueList:Count()  do
		number = number..keyboardValueList[i]
	end
	if nil ~= changeFun then
		changeFun(number)
	end
	Event.Brocast(GameEvent.PlaySFX,10)
end

function NumberPanel.OnClickDelete(go)
	if keyboardValueList:Count() > 0 then
		keyboardValueList:RemoveAt(keyboardValueList:Count())
		this:ShowRoomId()
	end
	local number = ""
	for i = 1, keyboardValueList:Count()  do
		number = number..keyboardValueList[i]
	end
	if nil ~= changeFun then
		changeFun(number)
	end
	Event.Brocast(GameEvent.PlaySFX,10)
end


function NumberPanel.OnClickClose(go)
	UnityEditorLog("NumberPanel.OnClickClose(go)")
	Event.Brocast(GameEvent.CloseUI,"NumberPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function NumberPanel.OnClickKeyboard(go)
	-- log(tostring(go.name))
	local item = go.name
	--if keyboardValueList:Count() < 6 then
		keyboardValueList:Add(item)
		this:ShowRoomId()
	--end
	Event.Brocast(GameEvent.PlaySFX,10)
end

function NumberPanel:ShowRoomId()
	local count = keyboardValueList:Count()
	--for	i = 1 , count do
	--	roomIdTxts[i-1].text = keyboardValueList[i]
	--end
    --
	--for	i = count , table.getn(roomIdTxts) do
	--	roomIdTxts[count].text = ""
	--end

	this:TriggerEnterEvent(count)
end

function NumberPanel:TriggerEnterEvent(count)
	--if count == 6 then
	local number = ""
	for i = 1, keyboardValueList:Count()  do
		number = number..keyboardValueList[i]
	end
	if nil ~= changeFun then
		changeFun(number)
	end
	--end
end

function NumberPanel:Clear()
	--print("clear")
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

