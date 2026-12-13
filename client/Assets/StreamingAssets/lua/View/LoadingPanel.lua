---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des Loading界面逻辑
---


LoadingPanel = {}
local this = LoadingPanel

local transform
local gameObject
local luaBehaviour


--启动事件--
function LoadingPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function LoadingPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end


function LoadingPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end


function LoadingPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function LoadingPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name)
end

function LoadingPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

function LoadingPanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    --logWarn("LoadingPanel.OnDestroy---->>>")
end