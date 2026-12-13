---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 提示框界面逻辑
---
require "Common.define"
local Event = require "events"

local cmd_login = require "Network.cmd.login"

local transform
local gameObject
local luaBehaviour

TipPanel = {}
local this = TipPanel
-- 登录
local textContent
local imageBg

local defaultCountDownTime = 1.5
local countDownTime = 1.5
local countDownTimer = 0.0
local countDown = false
local beatEvent = nil


--启动事件--
function TipPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")
	
	this.InitPanel()
	
	beatEvent = UpdateBeat:CreateListener(TipPanel.Update)
	UpdateBeat:AddListener(beatEvent)
	--logWarn("Init lua--->>"..gameObject.name)
end

function TipPanel.OnEnableView()
	Event.AddListener(cmd_login.cmd, this.CallbackLogin)
end


function TipPanel.Start()

end

function TipPanel.Update()
	if countDown == true then
		local delta = Time.deltaTime or Time.unscaledDeltaTime
		countDownTimer = countDownTimer + delta
		if countDownTimer >= countDownTime then
			countDown = false
			countDownTimer = 0.0
			Event.Brocast(GameEvent.CloseUI,"TipPanel")
		end
	end
	
	--logWarn("Update lua--->>"..gameObject.name..delta)
end


function TipPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
	Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)
end

--初始化面板--
function TipPanel.InitPanel()
	textContent = LuaHelper.FindComponent(transform, "Image_Bg/Text_Content", "Text")
	imageBg = LuaHelper.FindComponent(transform, "Image_Bg", "Image")
	--logWarn("InitPanel---->>>"..gameObject.name)
end

function TipPanel.OnDestroy()
	transform = nil
	gameObject= nil
	luaBehaviour= nil

	textContent = nil
	countDownTimer = 0.0
	countDown = false
	beatEvent = nil
	--logWarn("TipPanel.OnDestroy---->>>")
end

function TipPanel.ShowViewByArgs(argTable)
	if IsPanelActive("TipPanel") then 
		if textContent.text == "该账号在其他设备上登陆了" or textContent.text == "强制下线" then 
			return 
		end
	end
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

function TipPanel.CallbackLogin(msg) --如果重连登录成功，就清空旧的提示~
	if msg.code == 0 then
		if IsPanelActive("TipPanel") then
			Event.Brocast(GameEvent.CloseUI, "TipPanel")
		end
	end
end