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
local uiUtils = require "Util.UiUtils"

local cmd_1015 = require "Network.cmd.1015"
local cmd_1180 = require "Network.cmd.1180"

local transform
local gameObject
local luaBehaviour

ClubAddMembersPanel = {}
local this = ClubAddMembersPanel

local Join
local btnClear
local btnDelete
local btnClose
local anyKeyboarBtn
local roomIdTxts= {}

local RawImage_Head
local Text_NickName
local Button_Find
local Button_Add

local roomConfig = {}

local clubId = nil;

local keyboardValueList = List:New()

--------------------------------------------------------------

--启动事件--
function ClubAddMembersPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function ClubAddMembersPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
	Event.AddListener(cmd_1015.cmd, this.Callback1015)
	Event.AddListener(cmd_1180.cmd, this.Callback1180)
end

function ClubAddMembersPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function ClubAddMembersPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
	Event.RemoveListener(cmd_1015.cmd, this.Callback1015)
	Event.RemoveListener(cmd_1180.cmd, this.Callback1180)
end

function ClubAddMembersPanel.InitPanel()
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

	RawImage_Head = LuaHelper.FindComponent(transform, "Info/Image_Head/Image_Mask/RawImage_Head", "RawImage")
	Text_NickName= LuaHelper.FindComponent(transform, "Info/Text_NickName", "Text")

	Button_Find = LuaHelper.FindComponent(transform,"Info/Button_Find","Button")
	listener = UIEventListener.Get(Button_Find.gameObject)
	listener.onClick = this.OnClickFind

	Button_Add = LuaHelper.FindComponent(transform,"Info/Button_Add","Button")
	listener = UIEventListener.Get(Button_Add.gameObject)
	listener.onClick = this.OnClickAdd
end

function ClubAddMembersPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
	this:Clear()
	--if argTable ~= nil and argTable.roomId ~= nil and argTable.token ~= nil then
	--	--cmd_1405.request(argTable.roomId,argTable.token)
	--	LuaHelper.SetActive(Join,false)
	--else
	--	LuaHelper.SetActive(Join,true)
	--end
	if (nil ~= argTable) and (nil ~= argTable.clubId) then
		clubId = argTable.clubId
	end
end

function ClubAddMembersPanel.OnDestroy()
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
	clubId = nil
	--logWarn("ClubAddMembersPanel.OnDestroy---->>>")
end


function ClubAddMembersPanel.OnClickClear(go)
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

function ClubAddMembersPanel.OnClickDelete(go)
	if keyboardValueList:Count() > 0 then
		keyboardValueList:RemoveAt(keyboardValueList:Count())
		this:ShowRoomId()
	end
end


function ClubAddMembersPanel.OnClickClose(go)
    UnityEditorLog("ClubAddMembersPanel.OnClickClose(go)")
	Event.Brocast(GameEvent.CloseUI,"ClubAddMembersPanel")
end

function ClubAddMembersPanel.OnClickKeyboard(go)
	-- log(tostring(go.name))
	local item = go.name
	if keyboardValueList:Count() < 6 then
		keyboardValueList:Add(item)
		this:ShowRoomId()
	end
end

function ClubAddMembersPanel.OnClickFind(go)
	if 6 == keyboardValueList:Count() then
		local number = ""
		for i = 1, keyboardValueList:Count()  do
			number = number..keyboardValueList[i]
		end
		local number1 = tonumber(number)
		if nil ~= number1 then
			cmd_1015.request(number1)
		end
	end
end

function ClubAddMembersPanel.OnClickAdd(go)
    if (nil ~= clubId) and (6 == keyboardValueList:Count()) then
        local number = ""
        for i = 1, keyboardValueList:Count() do
            number = number .. keyboardValueList[i]
        end
        local number1 = tonumber(number)
        if nil ~= number1 then
            cmd_1180.request(clubId, number1)
        end
    end
end

function ClubAddMembersPanel:ShowRoomId()
	local count = keyboardValueList:Count()
	for	i = 1 , count do
		roomIdTxts[i-1].text = keyboardValueList[i]
	end

	for	i = count , table.getn(roomIdTxts) do
		roomIdTxts[count].text = ""
	end

	--this:TriggerEnterEvent(count)
end

function ClubAddMembersPanel:TriggerEnterEvent(count)
    if count == 6 then
       	local whichGame
		local number = ""
		for i = 1, keyboardValueList:Count()  do
            number = number..keyboardValueList[i]
            if i == 1 then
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
        Event.Brocast(GameEvent.CloseUI,"ClubAddMembersPanel")
	end
end

function ClubAddMembersPanel:Clear()
	print("clear")
	keyboardValueList:Clear()
	for	i = 0,#roomIdTxts do
		roomIdTxts[i].text = ""
	end
end

-----------------------------------------------------------------------------------------------------------------------
function ClubAddMembersPanel.Callback1015(msg)
	UnityEditorLog(string.format("-----s2c----1015msg---->>:%s",getTableString(msg)))
	if nil ~= msg.userInfo then
		if nil ~= msg.userInfo.head then
			uiUtils.UpdateRawHead(msg.userInfo.head,RawImage_Head)
		end
		if nil ~= msg.userInfo.nickName then
			Text_NickName.text = tostring(msg.userInfo.nickName)
		end
	end
end

function ClubAddMembersPanel.Callback1180(msg)
	UnityEditorLog(string.format("-----s2c----1180msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="快速添加成功~"})
		this:Clear()
		RawImage_Head.texture = nil
		Text_NickName.text = ""
	end
end