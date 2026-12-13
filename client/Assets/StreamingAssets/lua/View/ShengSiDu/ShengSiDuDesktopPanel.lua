---
--- Created by Tool
--- DateTime:
--- Des: 桌布设置
---

require "Common.define"
local Event = require "events"
local localDataUtils = require "Util.LocalDataUtils"

local transform
local gameObject
local luaBehaviour

ShengSiDuDesktopPanel = {}
local this = ShengSiDuDesktopPanel

local callFun  --回调函数(修改桌面用)
local btn_cancel  --取消按钮
local btn_confirm  --确认按钮
local toggers  -- 选项

--启动事件--
function ShengSiDuDesktopPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuDesktopPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuDesktopPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuDesktopPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuDesktopPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    btn_cancel = LuaHelper.FindComponent(transform, "Cancel_Btn", "Button")
    UIEventListener.Get(btn_cancel.gameObject).onClick = this.onClickCancel
    btn_confirm = LuaHelper.FindComponent(transform, "Confirm_Btn", "Button")
    UIEventListener.Get(btn_confirm.gameObject).onClick = this.onClickConfirm
    toggers = {}
    for i = 1, 4 do
        toggers[i] = LuaHelper.FindComponent(transform, "Togger_Group/Toggle" .. i, "Toggle")
    end
end

function ShengSiDuDesktopPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable then
        if argTable.callFun then
            callFun = argTable.callFun
        end
        local index = localDataUtils.GetDesktop()
        if argTable.index then
            index = argTable.index
        end
        for k, v in pairs(toggers) do
            v.isOn = k == index
        end
    end
end

function ShengSiDuDesktopPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShengSiDuDesktopPanel.OnDestroy---->>>");
    callFun = nil
    btn_cancel = nil
    btn_confirm = nil
    toggers = nil
end

function ShengSiDuDesktopPanel.onClickCancel(go)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuDesktopPanel")
end

function ShengSiDuDesktopPanel.onClickConfirm(go)
    for k, v in pairs(toggers) do
        if v.isOn then
            localDataUtils.SaveDesktop(k)
            callFun(k)
            break
        end
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuDesktopPanel")
end
