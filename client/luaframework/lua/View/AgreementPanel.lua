
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 用户协议界面
---
require "Common.define"
local Event = require "events"

AgreementPanel = {}
local this = AgreementPanel

local transform
local gameObject
local luaBehaviour

local btnClose

--启动事件--
function AgreementPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function AgreementPanel.OnEnableView()

end

function AgreementPanel.Start()

end

function AgreementPanel.OnDisableView()
    -- --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function AgreementPanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    btnClose= nil
end


--初始化面板--
function AgreementPanel.InitPanel()
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>用户协议界面")
    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose
end

function AgreementPanel.ShowViewByArgs(argTable)
    -- --logWarn("ShowViewByArgs---->>>"..gameObject.name)

end

function AgreementPanel.OnClickClose(go)

    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>关闭用户协议界面")
    Event.Brocast(GameEvent.CloseUI,"AgreementPanel")
end

