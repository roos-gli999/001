---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 消息框界面逻辑
---
local transform
local gameObject

MessagePanel = {}
local this = MessagePanel

--启动事件--
function MessagePanel.Awake(obj)
	gameObject = obj
	transform = obj.transform

	this.InitPanel()
	--logWarn("Awake lua--->>"..gameObject.name)
end

--初始化面板--
function MessagePanel.InitPanel()
	this.btnClose = transform:Find("Button").gameObject
end

--单击事件--
function MessagePanel.OnDestroy()
	gameObject = nil
	transform = nil
	--logWarn("OnDestroy---->>>")
end

