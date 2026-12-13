---
--- Created by Tool
--- DateTime:
--- Des: 退出游戏
---

require "Common.define"
local Event = require "events"
local cmd_1708 = require "Network.cmd.ShiSanShui.3708" --离开房间

local transform
local gameObject
local luaBehaviour

ShiSanShuiExitPanel = {}
local this = ShiSanShuiExitPanel

local btn_Y
local btn_N

--启动事件--
function ShiSanShuiExitPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiExitPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShiSanShuiExitPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiExitPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShiSanShuiExitPanel.InitPanel()
    btn_Y = LuaHelper.FindComponent(transform, "Button_Y", "Button")
    UIEventListener.Get(btn_Y.gameObject).onClick = this.onClickY
    btn_N = LuaHelper.FindComponent(transform, "Button_N", "Button")
    UIEventListener.Get(btn_N.gameObject).onClick = this.onClickN
end

function ShiSanShuiExitPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ShiSanShuiExitPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    btn_Y = nil
    btn_N = nil
    --logWarn("ShiSanShuiExitPanel.OnDestroy---->>>");
end
--确认
function ShiSanShuiExitPanel.onClickY(go)
    cmd_1708.request()
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiExitPanel")
end
--取消
function ShiSanShuiExitPanel.onClickN(go)
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiExitPanel")
end
