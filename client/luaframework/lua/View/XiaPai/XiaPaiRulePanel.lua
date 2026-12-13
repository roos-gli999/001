---
--- Created by Tool
--- DateTime: 
--- Des: 玩法介绍 
---

require "Common.define"
local Event = require "events"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local ToggleGroup={};
local Details = {}

XiaPaiRulePanel = {};
local this = XiaPaiRulePanel;


--启动事件--
function XiaPaiRulePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiRulePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function XiaPaiRulePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiRulePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function XiaPaiRulePanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
  	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	Details = {}
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("Detail%d",i), "RectTransform")
		table.insert(Details,temp)
	end

	ToggleGroup = {};
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup/Toggle%d",i), "Toggle")
		local fun = this.GetOnValueChangedToggle(Details,i)
		-- if i == 1 then
		-- 	fun()
		-- end
		temp.onValueChanged:AddListener(fun)
		table.insert(ToggleGroup,temp)
	end
end

function XiaPaiRulePanel.ShowViewByArgs(argTable)
  --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function XiaPaiRulePanel.OnDestroy()
 	 transform = nil;
 	 gameObject= nil;
 	 luaBehaviour= nil;

	Bg_Btn =nil;
	Close_Btn =nil;
	ToggleGroup={};
	Details = {};
  --logWarn("XiaPaiRulePanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiRulePanel.BgBtnEvent(go)
	UnityEditorLog("XiaPaiRulePanel.BgBtnEvent(go) 点击")
end

function XiaPaiRulePanel.CloseBtnEvent(go)
	UnityEditorLog("XiaPaiRulePanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI, "XiaPaiRulePanel")
end

function XiaPaiRulePanel.GetOnValueChangedToggle(Details,index)
	local fun = function (isOn)
		if isOn then
			for k,v in ipairs(Details) do
				if k == index then
					LuaHelper.SetActive(v,true)
				else
					LuaHelper.SetActive(v,false)
				end
			end
		end
	end
	return fun
end