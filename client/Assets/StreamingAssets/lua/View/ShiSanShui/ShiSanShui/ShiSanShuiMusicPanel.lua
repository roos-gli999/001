---
--- Created by Tool
--- DateTime: 
--- Des: 音量设置 
---

require "Common.define"
local Event = require "events"

local transform;
local gameObject;
local luaBehaviour;

ShiSanShuiMusicPanel = {};
local this = ShiSanShuiMusicPanel;


--启动事件--
function ShiSanShuiMusicPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiMusicPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShiSanShuiMusicPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiMusicPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShiSanShuiMusicPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
end

function ShiSanShuiMusicPanel.ShowViewByArgs(argTable)
  --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ShiSanShuiMusicPanel.OnDestroy()
  transform = nil;
  gameObject= nil;
  luaBehaviour= nil;
  --logWarn("ShiSanShuiMusicPanel.OnDestroy---->>>");
end