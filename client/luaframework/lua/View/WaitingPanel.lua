---
--- Created by Tool
--- DateTime: 
--- Des: 等待界面
---

require "Common.define"
local Event = require "events"

local transform;
local gameObject;
local luaBehaviour;

local Canvas;
local Waiting_Img;
local DOLocalRotateTween;
local CloseTimer;
local Cmd;

WaitingPanel = {};
local this = WaitingPanel;

--启动事件--
function WaitingPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function WaitingPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function WaitingPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function WaitingPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	if nil ~= Cmd then
		Event.RemoveListener(Cmd.cmd, this.Callback)
	end
end

function WaitingPanel.InitPanel()
  	--logWarn("InitPanel---->>>"..gameObject.name);
	Canvas = LuaHelper.FindComponent(transform, "Canvas", "RectTransform")
	Waiting_Img = LuaHelper.FindComponent(transform, "Canvas/Waiting_Img", "Image");
end

function WaitingPanel.ShowViewByArgs(argTable)
  	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	if nil ~= argTable then
		if nil ~= argTable.time then
			CloseTimer = Timer.New(this.Callback, argTable.time, 1, false)
			CloseTimer:Start()
		end
		if nil ~= argTable.cmd then
			Cmd = argTable.cmd
			Event.AddListener(Cmd.cmd, this.Callback)
		end
	end
	this.IsAnima()

	---------------------------------------------------------------------------------------
	LuaHelper.SetActive(Canvas,true)
end

function WaitingPanel.OnDestroy()
	if nil ~= CloseTimer then
		CloseTimer:Stop()
	end
	LuaHelper.TweenerKill(DOLocalRotateTween)
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Canvas = nil;
	Waiting_Img = nil;
	--logWarn("WaitingPanel.OnDestroy---->>>");
end

function WaitingPanel.IsAnima()
	-- DOTween的DOLocalRotate未注册到toLua，跳过旋转动画
	local ok, err = pcall(function()
		DOLocalRotateTween = Waiting_Img.transform:DOLocalRotate(Vector3.New(0,0,-360),2,DG.Tweening.RotateMode.FastBeyond360)
		DOLocalRotateTween:SetLoops(-1,DG.Tweening.LoopType.Incremental)
	end)
	if not ok then
		logWarn("WaitingPanel动画跳过: "..tostring(err))
	end
end

function WaitingPanel.Callback()
	-- Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请求失败" })
	if IsPanelActive("WaitingPanel") then
		Event.Brocast(GameEvent.CloseUI,"WaitingPanel")
	end
end
