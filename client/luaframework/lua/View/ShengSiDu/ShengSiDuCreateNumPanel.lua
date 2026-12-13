---
--- Created by Tool
--- DateTime:
--- Des: 创建房间数字弹窗
---

require "Common.define"
local Event = require "events"

local transform
local gameObject
local luaBehaviour

local txt_Num
local btn_ok
local btn_close
local btn_close1
local btn_delete
local btn_clear

local callFun

ShengSiDuCreateNumPanel = {}
local this = ShengSiDuCreateNumPanel

--启动事件--
function ShengSiDuCreateNumPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuCreateNumPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuCreateNumPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuCreateNumPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuCreateNumPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    txt_Num = LuaHelper.FindComponent(transform, "Num_Img/Text", "Text")
    for i = 0, 9 do
        local num = LuaHelper.FindComponent(transform, "" .. i, "Button")
        UIEventListener.Get(num.gameObject).onClick = this.onClickNum
    end
    btn_ok = LuaHelper.FindComponent(transform, "Ok_Btn", "Button")
    UIEventListener.Get(btn_ok.gameObject).onClick = this.onClickOk
    btn_close = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    UIEventListener.Get(btn_close.gameObject).onClick = this.onClickClose
    btn_close1 = LuaHelper.FindComponent(transform, "Close1_Btn", "Button")
    UIEventListener.Get(btn_close1.gameObject).onClick = this.onClickClose
    btn_delete = LuaHelper.FindComponent(transform, "Delete_Btn", "Button")
    UIEventListener.Get(btn_delete.gameObject).onClick = this.onClickDelete
    btn_clear = LuaHelper.FindComponent(transform, "Clear_Btn", "Button")
    UIEventListener.Get(btn_clear.gameObject).onClick = this.onClickClear
end

function ShengSiDuCreateNumPanel.ShowViewByArgs(argTable)
	if argTable and argTable.callFun then
		callFun = argTable.callFun
	end
end

function ShengSiDuCreateNumPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShengSiDuCreateNumPanel.OnDestroy---->>>");
    txt_Num = nil
    btn_ok = nil
    btn_close = nil
    btn_close1 = nil
    btn_delete = nil
    btn_clear = nil
    callFun = nil
end

--数字按键
function ShengSiDuCreateNumPanel.onClickNum(go)
    txt_Num.text = txt_Num.text .. go.name
end

--确认按键
function ShengSiDuCreateNumPanel.onClickOk(go)
    local num = tonumber(txt_Num.text)
    if num then
        callFun(num)
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuCreateNumPanel")
    end
end

--关闭按键
function ShengSiDuCreateNumPanel.onClickClose(go)
    callFun(nil)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuCreateNumPanel")
end

--删除按键
function ShengSiDuCreateNumPanel.onClickDelete(go)
    if txt_Num.text and #txt_Num.text >= 1 then
        txt_Num.text = string.sub(txt_Num.text, 1, #txt_Num.text - 1)
    end
end

--重输按键
function ShengSiDuCreateNumPanel.onClickClear(go)
    txt_Num.text = ""
end
