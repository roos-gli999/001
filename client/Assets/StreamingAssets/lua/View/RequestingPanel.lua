---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 网络请求中界面
---

require "Common.define"
require "Common.GameEvent"
local Event = require "events"

RequestingPanel = {}
local this = RequestingPanel

local transform
local gameObject
local luaBehaviour

local imageBg
local transRequestingParent
local imageRequesting

--------------------------------------------------------------------------
--local tweener

--local isShow = false
--local beatEvent = nil
local loopTime = 5
--local loopTimer = 0.0

local timer;		--定时器

--启动事件--
function RequestingPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function RequestingPanel.OnEnableView()
	--isShow = true
	--logWarn("OnEnableView lua--->>"..gameObject.name)

	timer = Timer.New(function()
		if nil ~= transRequestingParent then
			LuaHelper.SetActive(transRequestingParent, true)
		end
		------------------------------------------------------------------------
		if nil ~= timer then
			timer:Stop()
			timer = nil
		end
		timer = Timer.New(function()
			if IsPanelActive("RequestingPanel") then
				UnityEditorLog("RequestingPanel.OnEnableView() CloseUI RequestingPanel")
				Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
			end
		end, loopTime, 1, false)
		timer:Start()
		---------------------------------------------------------------------------
	end, loopTime, 1, false)
	timer:Start()
end

function RequestingPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
	--beatEvent = UpdateBeat:CreateListener(this.LoopCheck)
	--UpdateBeat:AddListener(beatEvent)
end

function RequestingPanel.OnDisableView()
	--isShow = false
	--loopTimer = 0.0
	----tweener:Pause()
	--LuaHelper.SetActive(transRequestingParent, false)
	--logWarn("OnDisableView lua--->>"..gameObject.name)
	if nil ~= timer then
		timer:Stop()
		timer = nil
	end
	if nil ~= transRequestingParent then
		LuaHelper.SetActive(transRequestingParent, false)
	end
end

function RequestingPanel.OnDestroy()
	transform = nil
	gameObject = nil
	luaBehaviour = nil
	imageBg = nil
	transRequestingParent = nil
	imageRequesting = nil
	--tweener = nil
	if nil ~= timer then
		timer:Stop()
		timer = nil
	end
	--logWarn("OnDestroy lua--->>"..gameObject.name)
end

--初始化面板--
function RequestingPanel.InitPanel()
	imageBg = LuaHelper.FindComponent(transform,"Image_Bg","Image")
	local listener = UIEventListener.Get(imageBg.gameObject)
	listener.onClick = this.BgBtnEvent
	transRequestingParent = LuaHelper.FindRectTransform(transform,"Canvas")
	imageRequesting = LuaHelper.FindComponent(transform,"Canvas/Image_Requesting","Image")
	--tweener = LuaHelper.DOLocalRotate(imageRequesting, 0,0,360,1,1)
	--tweener:SetEase(DG.Tweening.Ease.Linear)
	--tweener:OnComplete(this.OnComplete)
	--tweener:Pause()
end

function RequestingPanel.ShowViewByArgs(argTable)
	--isShow = true
	--logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

--function RequestingPanel.LoopCheck()
--	if isShow == true then
--		local delta = Time.deltaTime or Time.unscaledDeltaTime
--		loopTimer = loopTimer + delta
--		if loopTimer >= loopTime then
--			loopTimer = 0.0
--			isShow = false
--
--			--tweener:SetLoops(10)
--			--tweener:Play()
--			LuaHelper.SetActive(transRequestingParent, true)
--			local timer = Timer.New(function()
--				if IsPanelActive("RequestingPanel") then
--					UnityEditorLog("RequestingPanel.LoopCheck() CloseUI RequestingPanel")
--					Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
--				end
--			end, 5, 1, false)
--			timer:Start()
--		end
--	end
--end
--
--function RequestingPanel.OnComplete()
--	--网络超时
--	if IsPanelActive("RequestingPanel") then
--		UnityEditorLog("RequestingPanel.OnComplete() CloseUI RequestingPanel")
--		Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
--	end
--end

-----------------------------------------点击事件------------------------------------------------

function RequestingPanel.BgBtnEvent(go)
	UnityEditorLog("RequestingPanel.BgBtnEvent(go) 点击")
end




