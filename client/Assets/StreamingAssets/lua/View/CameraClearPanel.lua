
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des
---
require "Common.define"
local Event = require "events"

CameraClearPanel = {}
local this = CameraClearPanel

local transform
local gameObject
local luaBehaviour

local btnClose

--启动事件--
function CameraClearPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function CameraClearPanel.OnEnableView()

end

function CameraClearPanel.Start()

end

function CameraClearPanel.OnDisableView()
    -- --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function CameraClearPanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    btnClose= nil
end


--初始化面板--
function CameraClearPanel.InitPanel()
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>用户协议界面")
end

function CameraClearPanel.ShowViewByArgs(argTable)
    -- --logWarn("ShowViewByArgs---->>>"..gameObject.name)

end

