---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 充值记录界面
---

require "Common.define"
local Event = require "events"
local cmd_1010 = require "Network.cmd.1010"

RechargeRecordPanel = {}
local this = RechargeRecordPanel

local transform
local gameObject
local luaBehaviour

local btnClose
local imageNoRecord

local transItemParent
local transItem


--启动事件--
function RechargeRecordPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function RechargeRecordPanel.OnEnableView()
    Event.AddListener(cmd_1010.cmd, this.Callback1010)

    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function RechargeRecordPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function RechargeRecordPanel.OnDisableView()
    Event.RemoveListener(cmd_1010.cmd, this.Callback1010)
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function RechargeRecordPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnClose = nil
    imageNoRecord = nil

    transItemParent = nil
    transItem = nil

    --logWarn("OnDestroy lua--->>"..gameObject.name)
end

--初始化面板--
function RechargeRecordPanel.InitPanel()

    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    imageNoRecord = LuaHelper.FindComponent(transform,"RechargeRecord/Image_NoRecord","Image")

    transItemParent = LuaHelper.FindRectTransform(transform,"RechargeRecord/ScrollRectPanel/GridLayoutPanel")
    transItem = LuaHelper.FindRectTransform(transItemParent,"Item1")

end

function RechargeRecordPanel.ShowViewByArgs(argTable)
    cmd_1010.request()
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

function RechargeRecordPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"RechargeRecordPanel")
end

function RechargeRecordPanel.Callback1010(msg)
    --print(string.format("1010 code:%d,items length:%d",msg.code,#msg.items))
    if msg.code == 0 then
        if #msg.items > 0 then
            for i, v in ipairs(msg.items) do
                local mItem = LuaHelper.CloneRectTransform(transItem,transItemParent)
                local mTextId = LuaHelper.FindComponent(mItem, "Text_SerialNumber", "Text")
                local mTextCount = LuaHelper.FindComponent(mItem, "Text_Count", "Text")
                local mTextMoney = LuaHelper.FindComponent(mItem, "Text_Money", "Text")
                local mTextInviteationCode = LuaHelper.FindComponent(mItem, "Text_InvitationCode", "Text")
                local mTextState = LuaHelper.FindComponent(mItem, "Text_State", "Text")
                local mTextTime = LuaHelper.FindComponent(mItem, "Text_Time", "Text")
                mTextId.text = v.orderId
                mTextCount.text = string.format("%d张",v.card)
                mTextMoney.text = string.format("%d元",v.money)
                mTextInviteationCode.text = tostring(v.inviteCode)
                if v.status == 0 then
                    mTextState.text = "成功"
                else
                    mTextState.text = "失败"
                end
                mTextTime.text = v.time
                LuaHelper.SetActive(mItem, true)
            end
        else
            LuaHelper.SetActive(imageNoRecord, true)
        end
    end
end
