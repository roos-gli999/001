---
--- Created by Tool
--- DateTime: 
--- Des: 玩家信息 
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"

local Cmd_1017 = require "Network.cmd.1017"
local cmd_1730 = require "Network.cmd.XiaPai.1730"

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

XiaPaiPlayerInfoPanel = {};
local this = XiaPaiPlayerInfoPanel;


--启动事件--
function XiaPaiPlayerInfoPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiPlayerInfoPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(Cmd_1017.cmd, this.Callback1017)
	Event.AddListener(cmd_1730.cmd, this.CallBack1730)
end

function XiaPaiPlayerInfoPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiPlayerInfoPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(Cmd_1017.cmd, this.Callback1017)
	Event.RemoveListener(cmd_1730.cmd, this.CallBack1730)
end

function XiaPaiPlayerInfoPanel.InitPanel()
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
	-- 需求：互动表情按钮始终用屏蔽遮罩盖住，点击无反应
	LuaHelper.SetActive(ButtonsShielded, true)

end

function XiaPaiPlayerInfoPanel.ShowViewByArgs(argTable)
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
			cmd_1730.request(argTable.userId)
			Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1730 })
		end
		if nil ~= argTable.chatCoolTab then
			chatCoolTab = argTable.chatCoolTab
		end
		if nil ~= argTable.isInteractiveExpressionBlocked then
			isInteractiveExpressionBlocked = argTable.isInteractiveExpressionBlocked
		end
		-- 需求：始终用现有的屏蔽遮罩盖住互动表情按钮，使其点击无反应（不再受 isInteractiveExpressionBlocked 控制）
		LuaHelper.SetActive(ButtonsShielded, true)
	end
end

function XiaPaiPlayerInfoPanel.OnDestroy()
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

	----------------------------------------
	userId = nil;
	chatCoolTab = nil;
	isInteractiveExpressionBlocked = false;
  --logWarn("XiaPaiPlayerInfoPanel.OnDestroy---->>>");
end

-----------------------------------------------------------------------------------------------
function XiaPaiPlayerInfoPanel.InitData(tab)
	if nil ~= tab then
		if nil ~= tab.toUserNickName then
			Name_Txt.text = "昵称："..tostring(tab.toUserNickName)
		else
			Name_Txt.text = ""
		end

		if nil ~= tab.toUserHead then
			uiUtils.UpdateRawHead(tab.toUserHead, Head_RImg);
		end

		if nil ~= tab.toUserIp then
			IP_Txt.text = "I   P:"..tostring(tab.toUserIp)
		else
			IP_Txt.text = "I   P:"
		end

		if nil ~= tab.toUserLocation then
			IP_Txt.text = "定位："..tostring(tab.toUserLocation)
		else
			IP_Txt.text = "定位：中国"
		end
	end
end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiPlayerInfoPanel.BgBtnEvent(go)
	UnityEditorLog("XiaPaiPlayerInfoPanel.BgBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI, "XiaPaiPlayerInfoPanel")
end

function XiaPaiPlayerInfoPanel.GetButtonsEvent(arg)
	local fun = function(go)
		if (nil ~= userId) and (nil ~= arg) then
			--if not isInteractiveExpressionBlocked then
				if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[7]) and ((os.time() - chatCoolTab[7]) < 5) then
					Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "发送频率过快~" })
					return
				end
				local content = arg .. "," .. userId
				Cmd_1017.request(7, content)
			--end
		end
	end
	return fun
end

---------------------------------------------网络事件----------------------------------------------------
function XiaPaiPlayerInfoPanel.Callback1017(msg)
	if msg.code == 0 then
		if IsPanelActive("XiaPaiPlayerInfoPanel") then
			Event.Brocast(GameEvent.CloseUI, "XiaPaiPlayerInfoPanel")
		end
	end
end

function XiaPaiPlayerInfoPanel.CallBack1730(msg)
	UnityEditorLog(string.format("-----s2c----1730msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		this.InitData(msg)
		if IsPanelActive("WaitingPanel") then
			Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
		end
	end
end