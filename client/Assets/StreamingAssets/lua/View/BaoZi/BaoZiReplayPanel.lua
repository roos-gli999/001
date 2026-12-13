---
--- Created by Tool
--- DateTime: 
--- Des: 战绩回放 
---

require "Common.define"
local Event = require "events"
local baoZiData = require "Logic.BaoZi.BaoZiData"

local transform;
local gameObject;
local luaBehaviour;

BaoZiReplayPanel = {};
local this = BaoZiReplayPanel;

local close_btn		--关闭按钮
local add_btn		--加速按钮
local sub_btn		--减速按钮
local apeed_txt		--速度文本
local apeed			--速度

--启动事件--
function BaoZiReplayPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function BaoZiReplayPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function BaoZiReplayPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function BaoZiReplayPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function BaoZiReplayPanel.InitPanel()
	-- logWarn("InitPanel---->>>"..gameObject.name);
	local listener
	close_btn = LuaHelper.FindComponent(transform,"Close_Btn","Button")
	listener = UIEventListener.Get(close_btn.gameObject)
	listener.onClick = this.close_btnEvent
	add_btn = LuaHelper.FindComponent(transform,"Acceleration_Btn","Button")
	listener = UIEventListener.Get(add_btn.gameObject)
	listener.onClick = this.add_btnEvent
	sub_btn = LuaHelper.FindComponent(transform,"Deceleration_Btn", "Button")
	listener = UIEventListener.Get(sub_btn.gameObject)
	listener.onClick = this.sub_btnEvent
	apeed_txt = LuaHelper.FindComponent(transform, "Apeed_Txt", "Text")
	apeed = 1
	apeed_txt.text = tostring(apeed)
end


function BaoZiReplayPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	print("回放记录 >>",getTableString(argTable))
	-- 豹子原有的播放/倍速按钮隐藏掉,改用吓牌同款控制条(由 BaoZiGamePanel.ReplayRun 打开 XiaPaiReplayPanel)
	if close_btn then LuaHelper.SetActive(close_btn.gameObject, false) end
	if add_btn then LuaHelper.SetActive(add_btn.gameObject, false) end
	if sub_btn then LuaHelper.SetActive(sub_btn.gameObject, false) end
	if apeed_txt then LuaHelper.SetActive(apeed_txt.gameObject, false) end
	Event.Brocast(GameEvent.ShowUI,"BaoZiGamePanel",argTable)
end

function BaoZiReplayPanel.OnDestroy()
	transform = nil
	gameObject= nil
	luaBehaviour= nil
	close_btn = nil
	add_btn = nil
	sub_btn = nil
	apeed_txt = nil
	apeed = nil
	-- 还原播放速度
	baoZiData.apeed = 1
	--logWarn("BaoZiReplayPanel.OnDestroy---->>>");
end

function BaoZiReplayPanel.close_btnEvent(go)
	--logWarn("BaoZiReplayPanel.close_btnEvent---->>>")
	Event.Brocast(GameEvent.CloseUI,"BaoZiReplayPanel")
	Event.Brocast(GameEvent.CloseUI,"BaoZiGamePanel")
end

function BaoZiReplayPanel.add_btnEvent(go)
	if apeed > 0 and apeed < 3 then
		apeed = apeed + 1
		apeed_txt.text = tostring(apeed)
		baoZiData.apeed = apeed
	end
end

function BaoZiReplayPanel.sub_btnEvent(go)
	if apeed > 1 and apeed <= 3 then
		apeed = apeed - 1
		apeed_txt.text = tostring(apeed)
		baoZiData.apeed = apeed
	end
end