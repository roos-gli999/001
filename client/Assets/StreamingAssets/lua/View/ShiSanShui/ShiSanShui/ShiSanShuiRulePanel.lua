---
--- Created by Tool
--- DateTime:
--- Des: 玩法
---

require "Common.define"
local Event = require "events"

local transform
local gameObject
local luaBehaviour

local btnClose

ShiSanShuiRulePanel = {}
local this = ShiSanShuiRulePanel

--启动事件--
function ShiSanShuiRulePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiRulePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShiSanShuiRulePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiRulePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShiSanShuiRulePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button")
    UIEventListener.Get(btnClose.gameObject).onClick = this.onClickClose
end

function ShiSanShuiRulePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ShiSanShuiRulePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    btnClose = nil
    --logWarn("ShiSanShuiRulePanel.OnDestroy---->>>");
end

function ShiSanShuiRulePanel.onClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiRulePanel")
end
