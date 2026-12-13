---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 对话框
---

require "Common.define"
require "Common.GameEvent"
local Event = require "events"

DialogPanel = {}
local this = DialogPanel

-- local disBtn = 160

local transform
local gameObject
local luaBehaviour

local btnCommit
local btnCancel
local textContent
local funcCommit
local funcCancel

--启动事件--
function DialogPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
    --logWarn("Init lua--->>"..gameObject.name)
end

function DialogPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function DialogPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function DialogPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function DialogPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnCommit = nil
    btnCancel = nil
    textContent = nil
    funcCommit = nil
    funcCancel = nil
end


--初始化面板--
function DialogPanel.InitPanel()
    btnCommit = LuaHelper.FindComponent(transform,"Button_Commit","Button")
    local listener = UIEventListener.Get(btnCommit.gameObject)
    listener.onClick = this.OnClickCommit

    btnCancel = LuaHelper.FindComponent(transform,"Button_Cancel","Button")
    listener = UIEventListener.Get(btnCancel.gameObject)
    listener.onClick = this.OnClickCancel

    textContent = LuaHelper.FindComponent(transform,"Text_Content","Text")
end

function DialogPanel.ShowViewByArgs(argTable)
    textContent.text = ""
    funcCommit = nil
    funcCancel = nil
    if nil ~= argTable then
        funcCommit = argTable.funcCommit
        funcCancel = argTable.funcCancel
        if nil ~= argTable.content then
            textContent.text = argTable.content
        end
    end
    if nil ~= funcCancel then
        -- LuaHelper.SetLocalPosX(btnCommit, disBtn)
        LuaHelper.SetActive(btnCancel, true)
    else
        -- LuaHelper.SetLocalPosX(btnCommit, 0)
        LuaHelper.SetActive(btnCancel, false)
    end
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

function DialogPanel.OnClickCommit(go)
    if nil ~= funcCommit then
        funcCommit()
    end
    Event.Brocast(GameEvent.CloseUI, "DialogPanel")
end

function DialogPanel.OnClickCancel(go)
    if nil ~= funcCancel then
        funcCancel()
    end
    Event.Brocast(GameEvent.CloseUI, "DialogPanel")
end

