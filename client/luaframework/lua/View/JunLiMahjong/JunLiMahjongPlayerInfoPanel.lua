---
--- Created by Tool
--- DateTime: 
--- Des: 玩家信息 
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"

local Cmd_1017 = require "Network.cmd.1017"
--local cmd_1730 = require "Network.cmd.XiaPai.1730"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Head_RImg;
local Name_Txt;
local Sex_Txt;
local IP_Txt;
local Address_Txt;
local Buttons = {}

local ButtonsShielded;

----------------------------------------------------------
local userId;

local chatCoolTab;

local isInteractiveExpressionBlocked = false; --是否屏蔽欢动表情

JunLiMahjongPlayerInfoPanel = {};
local this = JunLiMahjongPlayerInfoPanel;


--启动事件--
function JunLiMahjongPlayerInfoPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongPlayerInfoPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(Cmd_1017.cmd, this.Callback1017)
	--Event.AddListener(cmd_1730.cmd, this.CallBack1730)
end

function JunLiMahjongPlayerInfoPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongPlayerInfoPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(Cmd_1017.cmd, this.Callback1017)
	--Event.RemoveListener(cmd_1730.cmd, this.CallBack1730)
end

function JunLiMahjongPlayerInfoPanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name);

	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Head_RImg =  LuaHelper.FindComponent(transform, "HeadBg_Img/Mask/Head_RImg", "RawImage");
	Name_Txt = LuaHelper.FindComponent(transform, "Name_Txt", "Text")
	Sex_Txt = LuaHelper.FindComponent(transform, "Sex_Txt", "Text")
	IP_Txt = LuaHelper.FindComponent(transform, "IP_Txt", "Text")
	Address_Txt = LuaHelper.FindComponent(transform, "Address_Txt", "Text")

	Buttons = {}
	for i = 1, 5 do
		local temp = LuaHelper.FindComponent(transform, string.format("Buttons/Button%d", i), "Button")
		listener = UIEventListener.Get(temp.gameObject)
		listener.onClick = this.GetButtonsEvent(i)
		table.insert(Buttons, temp)
	end

	ButtonsShielded = LuaHelper.FindComponent(transform, "ButtonsShielded", "RectTransform")
end

function JunLiMahjongPlayerInfoPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);	
	if nil ~= argTable then
		--if nil~=argTable.toUserNickName then
		--	Name_Txt.text = argTable.toUserNickName
		--else
		--	Name_Txt.text = ""
		--end
		--
		--if nil~=argTable.toUserHead then
		--	uiUtils.UpdateRawHead(argTable.toUserHead, Head_RImg);
		--end
		--
		--if nil~=argTable.toUserIp then
		--	IP_Txt.text = argTable.toUserIp
		--else
		--	IP_Txt.text = ""
		--end
		--
		--if nil~=argTable.toUserLocation then
		--	IP_Txt.text = argTable.toUserLocation
		--else
		--	IP_Txt.text = "中国"
		--end

		if nil ~= argTable.userId then
			userId = argTable.userId
			--cmd_1730.request(argTable.userId)
			--Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1730 })
		end
		if nil ~= argTable.playerInfo then
			this.InitData(argTable.playerInfo)
		end
		if nil ~= argTable.chatCoolTab then
			chatCoolTab = argTable.chatCoolTab
		end
		if nil ~= argTable.isInteractiveExpressionBlocked then
			isInteractiveExpressionBlocked = argTable.isInteractiveExpressionBlocked
		end
		if isInteractiveExpressionBlocked then
			LuaHelper.SetActive(ButtonsShielded, true)
		else
			LuaHelper.SetActive(ButtonsShielded, false)
		end
	end
end

function JunLiMahjongPlayerInfoPanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	Head_RImg = nil;
	Name_Txt = nil;
	Sex_Txt = nil;
	IP_Txt = nil;
	Address_Txt = nil;
	Buttons = {};

	ButtonsShielded = nil;
	----------------------------------------
	userId = nil;
	chatCoolTab = nil;
	isInteractiveExpressionBlocked = false;
	--logWarn("JunLiMahjongPlayerInfoPanel.OnDestroy---->>>");
end

-----------------------------------------------------------------------------------------------
function JunLiMahjongPlayerInfoPanel.InitData(tab)
	if nil ~= tab then
		if nil ~= tab.toUserNickName then
			Name_Txt.text = "昵称："..tostring(tab.toUserNickName)
		else
			Name_Txt.text = "昵称："
		end

		if nil ~= tab.toUserHead then
			uiUtils.UpdateRawHead(tab.toUserHead, Head_RImg);
		end

		if nil ~= tab.toUserIp then
			IP_Txt.text = "I   P："..tostring(tab.toUserIp)
		else
			IP_Txt.text = "I   P："
		end

		if nil ~= tab.toUserLocation then
			Address_Txt.text = "定位："..tostring(tab.toUserLocation)
		else
			Address_Txt.text = "定位：中国"
		end
	end
end

-----------------------------------------点击事件------------------------------------------------

function JunLiMahjongPlayerInfoPanel.BgBtnEvent(go)
	UnityEditorLog("JunLiMahjongPlayerInfoPanel.BgBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI, "JunLiMahjongPlayerInfoPanel")
end

function JunLiMahjongPlayerInfoPanel.GetButtonsEvent(arg)
	local fun = function(go)
		if (nil ~= userId) and (nil ~= arg) then
			if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[7]) and ((os.time() - chatCoolTab[7]) < 5) then
				Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
				return
			end
			local content = arg .. "," .. userId
			Cmd_1017.request(7, content)
		end
	end
	return fun
end

---------------------------------------------网络事件----------------------------------------------------
function JunLiMahjongPlayerInfoPanel.Callback1017(msg)
	if msg.code == 0 then
		if IsPanelActive("JunLiMahjongPlayerInfoPanel") then
			Event.Brocast(GameEvent.CloseUI, "JunLiMahjongPlayerInfoPanel")
		end
	end
end

--function JunLiMahjongPlayerInfoPanel.CallBack1730(msg)
--	UnityEditorLog(string.format("-----s2c----1730msg---->>:%s",getTableString(msg)))
--	if 0 == msg.code then
--		this.InitData(msg)
--		if IsPanelActive("WaitingPanel") then
--			Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--		end
--	end
--end