---
--- Created by Tool
--- DateTime:
--- Des: 玩家列表
---

require "Common.define"
local Event = require "events"
local uiutil = require "Util.UiUtils"

local transform
local gameObject
local luaBehaviour

ShiSanShuiPlayersPanel = {}
local this = ShiSanShuiPlayersPanel

local playerInfos  --玩家
local standPlayerInfos  --旁观者
local players  --玩家列表
local others  --旁观者列表
local playerItem  --玩家模板
local otherItem  --旁观者模板
local cloneList  --克隆体
local btn_close  --关闭按键

--启动事件--
function ShiSanShuiPlayersPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiPlayersPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShiSanShuiPlayersPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiPlayersPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShiSanShuiPlayersPanel.InitPanel()
	players = LuaHelper.FindRectTransform(transform, "Players/Players")
	others = LuaHelper.FindRectTransform(transform, "Others/Players")
	playerItem = LuaHelper.FindRectTransform(transform, "Players/Players/Item")
	otherItem = LuaHelper.FindRectTransform(transform, "Others/Players/Item")
	btn_close = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	UIEventListener.Get(btn_close.gameObject).onClick = this.onClickClose
end

function ShiSanShuiPlayersPanel.ShowViewByArgs(argTable)
	if argTable then
		playerInfos = argTable.playerInfos
		standPlayerInfos = argTable.standPlayerInfos
		cloneList = {}
		for k, v in pairs(playerInfos) do
			local obj = LuaHelper.CloneRectTransform(playerItem, players)
			LuaHelper.SetActive(obj, true)
			local img_head = LuaHelper.FindComponent(obj, "Head_Img/Mask_Img/RawImage", "RawImage")
			uiutil.UpdateRawHead(v.icon, img_head)
			local txt_name = LuaHelper.FindComponent(obj, "Name_Txt", "Text")
			txt_name.text = v.nickName
			local txt_id = LuaHelper.FindComponent(obj, "ID_Txt", "Text")
			txt_id.text = "ID:" .. v.userId
			local txt_score = LuaHelper.FindComponent(obj, "Score_Img/Text", "Text")
			txt_score.text = v.score
			table.insert(cloneList, obj)
		end
		for k, v in pairs(standPlayerInfos) do
			local obj = LuaHelper.CloneRectTransform(otherItem, others)
			LuaHelper.SetActive(obj, true)
			local img_head = LuaHelper.FindComponent(obj, "Head_Img/Mask_Img/RawImage", "RawImage")
			uiutil.UpdateRawHead(v.icon, img_head)
			local txt_name = LuaHelper.FindComponent(obj, "Name_Txt", "Text")
			txt_name.text = v.nickName
			local txt_id = LuaHelper.FindComponent(obj, "ID_Txt", "Text")
			txt_id.text = "ID:" .. v.userId
			local txt_score = LuaHelper.FindComponent(obj, "Score_Img/Text", "Text")
			txt_score.text = v.score
			table.insert(cloneList, obj)
		end
	end
end

function ShiSanShuiPlayersPanel.OnDestroy()
	transform = nil
	gameObject = nil
	luaBehaviour = nil
	--logWarn("ShiSanShuiPlayersPanel.OnDestroy---->>>");
	playerInfos = nil
	standPlayerInfos = nil
	if cloneList then
		for k, v in pairs(cloneList) do
			GameObject.Destroy(v.gameObject)
		end
	end
	cloneList = nil
	btn_close = nil
end
--关闭按键
function ShiSanShuiPlayersPanel.onClickClose(go)
	Event.Brocast(GameEvent.CloseUI, "ShiSanShuiPlayersPanel")
end
