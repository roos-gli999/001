--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 客服界面
---
require "Common.define"
local Event = require "events"
local json = require "cjson"

local cmd_1300 = require "Network.cmd.1300"

ServicePanel = {}
local this = ServicePanel

local transform
local gameObject
local luaBehaviour

local btnClose
local btnCopyWeChat
local textService

--启动事件--
function ServicePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function ServicePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
    Event.AddListener(cmd_1300.cmd, this.Callback1300)
end

function ServicePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function ServicePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
    Event.RemoveListener(cmd_1300.cmd, this.Callback1300)
end

function ServicePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnClose = nil
    btnCopyWeChat = nil
    --logWarn("OnDestroy lua--->>"..gameObject.name)
end

--初始化面板--
function ServicePanel.InitPanel()
    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    -- 关闭更可靠：点击全屏遮罩(弹窗外的暗色区域)也关闭，避免右上角小X点不中
    local imgBlackBG = LuaHelper.FindComponent(transform,"Image_BlackBG","Image")
    if nil ~= imgBlackBG then
        imgBlackBG.raycastTarget = true
        local maskListener = UIEventListener.Get(imgBlackBG.gameObject)
        maskListener.onClick = this.OnClickClose
    end

    btnCopyWeChat = LuaHelper.FindComponent(transform,"Button_CopyWeChat","Button")
    listener = UIEventListener.Get(btnCopyWeChat.gameObject)
    listener.onClick = this.OnClickCopyWeChat

    textService = LuaHelper.FindComponent(transform,"Text_Service","Text")
    LuaHelper.SetActive(btnCopyWeChat,true)
end

function ServicePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    cmd_1300.request()
    textService.text = ""
end

function ServicePanel.OnClickClose(go)
    --print("------------------------------------>>>>>>>>>>>>>>>>关闭客服界面")
    Event.Brocast(GameEvent.CloseUI,"ServicePanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ServicePanel.OnClickCopyWeChat(go)
    -- 占位按钮：暂不实现复制(原 LuaHelper.OnCopy 多传参数会报错)，点击无反应
end

---------------------------------------------------------------------------------------------------------
function ServicePanel.Callback1300(msg)
    print(string.format("----s2c---->  1300 msg:%s",getTableString(msg)))
    if 0 == msg.code then
        if nil ~= msg.customerServiceList then
            local str = ""
            for k,v in ipairs(msg.customerServiceList) do
                if (nil ~= v.servicerType) and (nil ~= v.serviceNumber) and (0 == v.servicerType) then --int客服类型 0微信 1请求  2 电话号码
                    str = v.serviceNumber
                    break;
                end
            end
            textService.text = str
        end
    end
end



















