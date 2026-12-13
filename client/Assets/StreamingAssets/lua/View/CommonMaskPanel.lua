---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 通用遮罩
---
require "Common.define"
local Event = require "events"

local cmd_login = require "Network.cmd.login"

local transform
local gameObject
local luaBehaviour

CommonMaskPanel = {}
local this = CommonMaskPanel
-- 登录
local textContent

local defaultCountDownTime = 40
local countDownTime = 1.5
local countDownTimer = 0.0
local countDown = false
local beatEvent = nil


--启动事件--
function CommonMaskPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")
	
	this.InitPanel()
	
	beatEvent = UpdateBeat:CreateListener(CommonMaskPanel.Update)
	UpdateBeat:AddListener(beatEvent)
	--logWarn("Init lua--->>"..gameObject.name)
end

function CommonMaskPanel.OnEnableView()
end

function CommonMaskPanel.Start()

end

function CommonMaskPanel.Update()
	if countDown == true then
		local delta = Time.deltaTime or Time.unscaledDeltaTime
		countDownTimer = countDownTimer + delta
		if countDownTimer >= countDownTime then
			countDown = false
			countDownTimer = 0.0
			Event.Brocast(GameEvent.CloseUI,"CommonMaskPanel")
		end
	end
	
	--logWarn("Update lua--->>"..gameObject.name..delta)
end


function CommonMaskPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function CommonMaskPanel.InitPanel()
	textContent = LuaHelper.FindComponent(transform, "Image_Tip/Text_Content", "Text")
	--logWarn("InitPanel---->>>"..gameObject.name)
end

function CommonMaskPanel.OnDestroy()
	transform = nil
	gameObject= nil
	luaBehaviour= nil

	textContent = nil
	countDownTimer = 0.0
	countDown = false
	beatEvent = nil
	--logWarn("CommonMaskPanel.OnDestroy---->>>")
end

function CommonMaskPanel.ShowViewByArgs(argTable)
	if nil ~= argTable then
		if nil ~= argTable.content then
			textContent.text = argTable.content
		end
		if nil ~= argTable.time then
			countDownTime = argTable.time
		else
			countDownTime = defaultCountDownTime
		end
	else
		textContent.text = "tip"
		countDownTime = defaultCountDownTime
	end

	countDownTimer = 0.0
	countDown = true
end