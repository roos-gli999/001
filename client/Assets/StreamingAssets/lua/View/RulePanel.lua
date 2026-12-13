
--
require "Common.define"
local Event = require "events"

RulePanel = {}
local this = RulePanel

local transform
local gameObject
local luaBehaviour

local btnClose

--启动事件--
function RulePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function RulePanel.OnEnableView()

end

function RulePanel.Start()

end

function RulePanel.OnDisableView()
    -- --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function RulePanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    btnClose= nil
end


--初始化面板--
function RulePanel.InitPanel()
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>用户协议界面")
    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose
end

function RulePanel.ShowViewByArgs(argTable)
    -- --logWarn("ShowViewByArgs---->>>"..gameObject.name)

end

function RulePanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"RulePanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

