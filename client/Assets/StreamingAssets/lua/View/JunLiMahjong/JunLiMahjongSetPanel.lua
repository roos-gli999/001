---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 设置界面
---
require "Common.define"
require "Logic.SoundManager"
local localDataUtils =  require "Util.LocalDataUtils"
local Event = require "events"
local userData = require "Common.UserData"

JunLiMahjongSetPanel = {}
local this = JunLiMahjongSetPanel

local transform
local gameObject
local luaBehaviour

local btnClose
local btnCancel
local sliderMusic
local sliderVolume

--local ToggleGroup_Language = {}

local musicNum = 0
local volumeNum = 0

--启动事件--
function JunLiMahjongSetPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()

	--logWarn("Init lua--->>"..gameObject.name)
end

function JunLiMahjongSetPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name)
end

function JunLiMahjongSetPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function JunLiMahjongSetPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
end

function JunLiMahjongSetPanel.OnDestroy()
	transform = nil
	gameObject = nil
	luaBehaviour = nil

	btnClose = nil
	btnCancel = nil
	sliderMusic = nil
	sliderVolume = nil

	--ToggleGroup_Language = {}
	--logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function JunLiMahjongSetPanel.InitPanel()
	btnClose =  LuaHelper.FindComponent(transform,"Button_Close","Button")
	local listener = UIEventListener.Get(btnClose.gameObject)
	listener.onClick = this.OnClickClose
	btnCancel =  LuaHelper.FindComponent(transform,"Button_Cancel","Button")
	listener = UIEventListener.Get(btnCancel.gameObject)
	listener.onClick = this.OnClickCancel

	sliderMusic = LuaHelper.FindComponent(transform,"Slider_Music","Slider")
	sliderMusic.onValueChanged:AddListener(this.OnValueChangedSliderMusic)
	sliderVolume = LuaHelper.FindComponent(transform,"Slider_Volume","Slider")
	sliderVolume.onValueChanged:AddListener(this.OnValueChangedSliderVolume)

	togglePTH = LuaHelper.FindComponent(transform,"groupLanguage/Toggle_Putonghua","Toggle")
	togglePTH.onValueChanged:AddListener(this.onValueChangedLanguage)
	toggleFY = LuaHelper.FindComponent(transform,"groupLanguage/Toggle_Fangyan","Toggle")

	--ToggleGroup_Language = {}
	--for i = 1, 2 do
	--	local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_Language/Toggle%d", i), "Toggle")
	--	table.insert(ToggleGroup_Language, temp)
	--end
end

function JunLiMahjongSetPanel.ShowViewByArgs(argTable)
	if nil ~= argTable and nil ~= argTable.from then
		LuaHelper.SetActive(btnCancel, false)
	end
	sliderMusic.value = localDataUtils.GetBGM()
	sliderVolume.value =  localDataUtils.GetSFX()

	local languageVal = localDataUtils.GetJunLiMahjongLanguage()
	if languageVal == 1 then
		togglePTH.isOn = false
		toggleFY.isOn = true
	else
		toggleFY.isOn = false
		togglePTH.isOn = true
	end
	--Event.Brocast(GameEvent.SFXVolume,0.1)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

function JunLiMahjongSetPanel.OnClickClose(go)
	localDataUtils.SaveBGM(musicNum)
	localDataUtils.SaveSFX(volumeNum)
	Event.Brocast(GameEvent.CloseUI,"JunLiMahjongSetPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function JunLiMahjongSetPanel.OnClickCancel(go)
	local cmdHandler = require "Network.CmdHandler"
	cmdHandler.CleanupForLogout()
	localDataUtils.ClearAccount()
	localDataUtils.SavePhone("","",2)
	localDataUtils.SaveLoginInfo("")
	localDataUtils.ClearRefreshToken()
	Event.Brocast(GameEvent.CloseUI,"JunLiMahjongSetPanel")
	Event.Brocast(GameEvent.CloseUI,"MainPanel")
	Event.Brocast(GameEvent.ShowUI,"LoginPanel")
end

function JunLiMahjongSetPanel.OnValueChangedSliderMusic(num)
	if num ~= nil then
		musicNum = num
		Event.Brocast(GameEvent.BGMVolume,num)
	end
end

function JunLiMahjongSetPanel.OnValueChangedSliderVolume(num)
	if num ~= nil then
		volumeNum = num
		Event.Brocast(GameEvent.SFXVolume,num)
	end
end


function JunLiMahjongSetPanel.onValueChangedLanguage(go)
	if togglePTH.isOn == true then
		localDataUtils.SaveJunLiMahjongLanguage(0)
		userData.language = 0
	elseif toggleFY.isOn == true then
		localDataUtils.SaveJunLiMahjongLanguage(1)
		userData.language = 1
	end
end