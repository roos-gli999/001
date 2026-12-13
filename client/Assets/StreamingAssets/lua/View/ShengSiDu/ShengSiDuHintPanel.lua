---
--- Created by Tool
--- DateTime:
--- Des: 提示
---

require "Common.define"
local Event = require "events"

local transform
local gameObject
local luaBehaviour

ShengSiDuHintPanel = {}
local this = ShengSiDuHintPanel

local text
local btn_confirm
local btn_close

--启动事件--
function ShengSiDuHintPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuHintPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuHintPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuHintPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuHintPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    text = LuaHelper.FindComponent(transform, "Text", "Text")
    btn_confirm = LuaHelper.FindComponent(transform, "Confirm_Btn", "Button")
    UIEventListener.Get(btn_confirm.gameObject).onClick = this.onClickClose
    btn_close = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    UIEventListener.Get(btn_close.gameObject).onClick = this.onClickClose
end

function ShengSiDuHintPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable then
        if argTable.content then
            text.text = argTable.content
        end
    end
end

function ShengSiDuHintPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShengSiDuHintPanel.OnDestroy---->>>");
    text = nil
    btn_confirm = nil
end

function ShengSiDuHintPanel.onClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuHintPanel")
end
