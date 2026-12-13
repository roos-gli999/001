---
--- Created by Tool
--- DateTime:
--- Des: 规则
---

require "Common.define"
local Event = require "events"

local transform
local gameObject
local luaBehaviour

local btnClose

ShengSiDuRulePanel = {}
local this = ShengSiDuRulePanel

--启动事件--
function ShengSiDuRulePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuRulePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuRulePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuRulePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuRulePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button")
    UIEventListener.Get(btnClose.gameObject).onClick = this.onClickClose
end

function ShengSiDuRulePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ShengSiDuRulePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    btnClose = nil
    --logWarn("ShengSiDuRulePanel.OnDestroy---->>>");
end

function ShengSiDuRulePanel.onClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuRulePanel")
end
