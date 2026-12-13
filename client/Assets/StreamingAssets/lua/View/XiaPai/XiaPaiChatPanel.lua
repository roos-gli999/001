---
--- Created by Tool
--- DateTime: 
--- Des: 斗地主聊天界面
---

require "Common.define"
local Event = require "events"
local xiaPaiData = require "Logic.XiaPai.XiaPaiData"
local Cmd_1017 = require "Network.cmd.1017"
local userData = require "Common.UserData"

local transform
local gameObject
local luaBehaviour

local imageBG

local toggleWord
local toggleFace

local transChat
local tblChat
local inputWord
local btnSend

local transFace
local tblFace

--local index
--local faceIndex
-------------------------------------------------------------------
local chatCoolTab

XiaPaiChatPanel = {}
local this = XiaPaiChatPanel

--启动事件--
function XiaPaiChatPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function XiaPaiChatPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name)
	Event.AddListener(Cmd_1017.cmd, this.Callback1017)
end

function XiaPaiChatPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function XiaPaiChatPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
	Event.RemoveListener(Cmd_1017.cmd, this.Callback1017)
end

function XiaPaiChatPanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name)

	imageBG = LuaHelper.FindComponent(transform,"Image_Bg","Image")
	local listener = UIEventListener.Get(imageBG.gameObject)
	listener.onClick = this.OnClickClose

	toggleWord = LuaHelper.FindComponent(transform,"Word_Menu/ToggleGroup_Button/Toggle_Word","Toggle")
	listener = UIEventListener.Get(toggleWord.gameObject)
	listener.onClick = this.OnClickToggleWord
	toggleFace = LuaHelper.FindComponent(transform,"Word_Menu/ToggleGroup_Button/Toggle_Face","Toggle")
	listener = UIEventListener.Get(toggleFace.gameObject)
	listener.onClick = this.OnClickToggleFace

	transChat = LuaHelper.FindRectTransform(transform,"Word_Menu/GridLayoutGroupWord")
	tblChat = {}
	for i = 1, 7 do
		local chat = {}
		chat.btnChat = LuaHelper.FindComponent(transChat,string.format("Content/Button_Chat%d",i),"Button")
		listener = UIEventListener.Get(chat.btnChat.gameObject)
		listener.onClick = this.OnClickChat
		chat.textChat = LuaHelper.FindComponent(transChat,string.format("Content/Button_Chat%d/Text",i),"Text")
		chat.textChat.text = xiaPaiData.WordContent[i]
		chat.btnChat.name = tostring(i)
		table.insert(tblChat,chat)
	end
	inputWord = LuaHelper.FindComponent(transform,"Word_Menu/GridLayoutGroupWord/InputField_Word","InputField")
	btnSend = LuaHelper.FindComponent(transform,"Word_Menu/GridLayoutGroupWord/Button_Send","Button")
	listener = UIEventListener.Get(btnSend.gameObject)
	listener.onClick = this.OnClickSend

	transFace = LuaHelper.FindRectTransform(transform,"Word_Menu/GridLayoutGroupFace")
	tblFace = {}
	for i = 1, 14 do
		local face = {}
		face.imageFace = LuaHelper.FindComponent(transFace,string.format("Image_Face%d",i),"Image")
		listener = UIEventListener.Get(face.imageFace.gameObject)
		listener.onClick = this.OnClickFace
		face.animFace = LuaHelper.FindComponent(transFace,string.format("Image_Face%d",i),"AnimTools")
		face.animFace:PlayAnim(xiaPaiData.FaceContent[i].abName, xiaPaiData.FaceContent[i].fileName, xiaPaiData.FaceContent[i].count, -1, xiaPaiData.FaceContent[i].frame, nil)
		face.imageFace.name = tostring(i)
		table.insert(tblFace, face)
		LuaHelper.SetActive(face.imageFace, true)
	end
end

function XiaPaiChatPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name)
	if nil ~= argTable then
		if nil ~= argTable.chatCoolTab then
			chatCoolTab = argTable.chatCoolTab
		end
	end
end

function XiaPaiChatPanel.OnDestroy()
	transform = nil
	gameObject = nil
	luaBehaviour = nil
	imageBG = nil
	toggleWord = nil
	toggleFace = nil
	transChat = nil
	tblChat = nil

	inputWord = nil
	btnSend = nil
	transFace = nil
	tblFace = nil

	--------------------------------------------------
	chatCoolTab = nil;
	--logWarn("XiaPaiChatPanel.OnDestroy---->>>")
end

---------------------------------------------点击事件----------------------------------------------------

function XiaPaiChatPanel.OnClickClose(go)
	Event.Brocast(GameEvent.CloseUI,"XiaPaiChatPanel")

end

function XiaPaiChatPanel.OnClickChat(go)
	if (nil ~= chatCoolTab) and (((nil ~= chatCoolTab[1]) and ((os.time() - chatCoolTab[1]) < 5)) or ((nil ~= chatCoolTab[4]) and ((os.time() - chatCoolTab[4]) < 5))) then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
		return
	end
	-- Event.Brocast(DouDiZhuEvent.SendChat,{type =1,content = go.name})
	local soundId
	if userData.Sex ==0 then
		local boyID = userData.Sex+2
		soundId = tonumber(string.format("%d%d0%d",boyID,8,tonumber(go.name)))
	else
		soundId = tonumber(string.format("%d%d0%d",userData.Sex,8,tonumber(go.name)))
	end
	Cmd_1017.request(1,tostring(soundId))
	-- Event.Brocast(GameEvent.PlaySFX,soundId)
end

function XiaPaiChatPanel.OnClickSend(go)
	if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[2]) and ((os.time() - chatCoolTab[2]) < 5) then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
		return
	end
	Cmd_1017.request(2,inputWord.text)
	-- Event.Brocast(DouDiZhuEvent.SendChat,{type = 2,content = inputWord.text})
end

function XiaPaiChatPanel.OnClickFace(go)
	if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[3]) and ((os.time() - chatCoolTab[3]) < 5) then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
		return
	end
	Cmd_1017.request(3,go.name)
	-- Event.Brocast(DouDiZhuEvent.SendChat,{type =3,content = go.name})
end

function XiaPaiChatPanel.OnClickToggleWord(go)
	if toggleWord.isOn == true then
		LuaHelper.SetActive(transChat, true)
		LuaHelper.SetActive(transFace, false)
	end
end

function XiaPaiChatPanel.OnClickToggleFace(go)
	if toggleFace.isOn == true then
		LuaHelper.SetActive(transChat, false)
		LuaHelper.SetActive(transFace, true)
	end
end

---------------------------------------------网络事件----------------------------------------------------
function XiaPaiChatPanel.Callback1017(msg)
	if msg.code == 0 then
		Event.Brocast(GameEvent.CloseUI, "XiaPaiChatPanel")
	end
end