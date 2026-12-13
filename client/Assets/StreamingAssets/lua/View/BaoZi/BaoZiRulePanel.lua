
--
require "Common.define"
local Event = require "events"

BaoZiRulePanel = {}
local this = BaoZiRulePanel

local transform
local gameObject
local luaBehaviour

local btnClose

--启动事件--
function BaoZiRulePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function BaoZiRulePanel.OnEnableView()

end

function BaoZiRulePanel.Start()

end

function BaoZiRulePanel.OnDisableView()
    -- --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function BaoZiRulePanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    btnClose= nil
end


--初始化面板--
function BaoZiRulePanel.InitPanel()
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>用户协议界面")
    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose
end

function BaoZiRulePanel.ShowViewByArgs(argTable)
    -- --logWarn("ShowViewByArgs---->>>"..gameObject.name)

end

function BaoZiRulePanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"BaoZiRulePanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

