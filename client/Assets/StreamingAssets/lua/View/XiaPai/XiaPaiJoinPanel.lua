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
local cmd_1706 = require "Network.cmd.XiaPai.1706"

local transform
local gameObject
local luaBehaviour

XiaPaiJoinPanel = {}
local this = XiaPaiJoinPanel

local Join
local btnClear
local btnDelete
local btnCommit
local btnClose
local anyKeyboarBtn
local roomIdTxts= {}

local keyboardValueList = List:New()

--------------------------------------------------------------

local roomId = nil

--启动事件--
function XiaPaiJoinPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function XiaPaiJoinPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name)

	Event.AddListener(cmd_1706.cmd,this.CallBack1706)
end

function XiaPaiJoinPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function XiaPaiJoinPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)

	Event.RemoveListener(cmd_1706.cmd,this.CallBack1706)
end

function XiaPaiJoinPanel.InitPanel()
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

function XiaPaiJoinPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name)
	this:Clear()
	if argTable ~= nil and argTable.roomId ~= nil and argTable.token ~= nil then
		roomId = argTable.roomId
		cmd_1706.request(tostring(argTable.roomId),argTable.token,argTable.clubId)
		LuaHelper.SetActive(Join,false)
	else
		LuaHelper.SetActive(Join,true)
	end
end

function XiaPaiJoinPanel.OnDestroy()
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

	roomId = nil
	--logWarn("XiaPaiJoinPanel.OnDestroy---->>>")
end


function XiaPaiJoinPanel.OnClickClear(go)
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

function XiaPaiJoinPanel.OnClickDelete(go)
	if keyboardValueList:Count() > 0 then
		keyboardValueList:RemoveAt(keyboardValueList:Count())
		this:ShowRoomId()
	end
end


function XiaPaiJoinPanel.OnClickClose(go)
	UnityEditorLog("XiaPaiJoinPanel.OnClickClose(go)")
	Event.Brocast(GameEvent.ShowUI,"MainPanel",{from = "XiaPai"})
	Event.Brocast(GameEvent.CloseUI,"XiaPaiJoinPanel")
end

function XiaPaiJoinPanel.OnClickKeyboard(go)
	-- log(tostring(go.name))
	local item = go.name
	if keyboardValueList:Count() < 6 then
		keyboardValueList:Add(item)
		this:ShowRoomId()
	end
end

function XiaPaiJoinPanel:ShowRoomId()
	local count = keyboardValueList:Count()
	for	i = 1 , count do
		roomIdTxts[i-1].text = keyboardValueList[i]
	end

	for	i = count , table.getn(roomIdTxts) do
		roomIdTxts[count].text = ""
	end

	this:TriggerEnterEvent(count)
end

function XiaPaiJoinPanel:TriggerEnterEvent(count)
	if count == 6 then
		local number = ""
		for i = 1, keyboardValueList:Count()  do
			number = number..keyboardValueList[i]
		end
		cmd_1706.request(number,nil)
	end
end

function XiaPaiJoinPanel:Clear()
	print("clear")
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end


function XiaPaiJoinPanel.CallBack1706(msg)
	UnityEditorLog(string.format("-----s2c----1706msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		if IsPanelActive("ClubRoomPanel") then
        	Event.Brocast(GameEvent.CloseUI,"ClubRoomPanel")
    	end
    	if IsPanelActive("ClubViewPanel") then
        	Event.Brocast(GameEvent.CloseUI,"ClubViewPanel")
    	end
		-- 进房必须关闭大厅 MainPanel：否则其叠在牌桌下层,牌局进行中仍能被翻出来点其它桌,
		-- 触发 1706 换桌绕过"满桌不换人"(与生寺肚/十三水/麻将同款修复)
		if IsPanelActive("MainPanel") then
			Event.Brocast(GameEvent.CloseUI,"MainPanel")
		end
		Event.Brocast(GameEvent.CloseUI,"XiaPaiJoinPanel")
		if not IsPanelActive("XiaPaiGamePanel") then 
			Event.Brocast(GameEvent.ShowUI,"XiaPaiGamePanel",msg)
		end
	else
		UnityEditorLog("code~=0 code:"..msg.code)
		--Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="加入房间失败"})
		if nil ~= roomId then
			this.OnClickClose()
		end
	end
end

