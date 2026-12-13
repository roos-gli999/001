---
--- Created by Tool
--- DateTime: 
--- Des: 设置 
---

require "Common.define"
local Event = require "events"
local localDataUtils =  require "Util.LocalDataUtils"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Music_Slider;
local Volume_Slider;
local Card_ToggleGroup;
local Desktop_ToggleGroup;
local YuYin_ToggleGroup;

-----------------------------------------------------------
 local cardConfig = {"521","522","523"}
 local betConfig = {0,1}
 local desktopConfig = {1,2,3}


BaoZiSetPanel = {};
local this = BaoZiSetPanel;


--启动事件--
function BaoZiSetPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function BaoZiSetPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function BaoZiSetPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function BaoZiSetPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function BaoZiSetPanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn= LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	Music_Slider= LuaHelper.FindComponent(transform,"Music_Slider","Slider")
	Music_Slider.onValueChanged:AddListener(this.OnValueChangedMusicSlider)

	Volume_Slider= LuaHelper.FindComponent(transform,"Volume_Slider","Slider")
	Volume_Slider.onValueChanged:AddListener(this.OnValueChangedVolumeSlider)

	Card_ToggleGroup = {};
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("Card_ToggleGroup/Toggle%d",i), "Toggle")
		 temp.onValueChanged:AddListener(this.GetOnValueChangedCard(cardConfig,i))
		table.insert(Card_ToggleGroup,temp)
	end

	Desktop_ToggleGroup = {};
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("Desktop_ToggleGroup/Toggle%d",i), "Toggle")
		 temp.onValueChanged:AddListener(this.GetOnValueChangedDesktop(desktopConfig,i))
		table.insert(Desktop_ToggleGroup,temp)
	end

	YuYin_ToggleGroup = {};
	for i=1,2 do
		local temp = LuaHelper.FindComponent(transform, string.format("YuYin_ToggleGroup/Toggle%d",i), "Toggle")
		 temp.onValueChanged:AddListener(this.GetOnValueChangedYuYin(betConfig,i))
		table.insert(YuYin_ToggleGroup,temp)
	end

end

function BaoZiSetPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	Music_Slider.value = localDataUtils.GetBGM()
	Volume_Slider.value =  localDataUtils.GetSFX()
	------------------------------------------------------------
	 local cardBack = localDataUtils.GetCardBack()
    if (nil == cardBack) or ("" == cardBack) then
        cardBack = "521"
        localDataUtils.SaveCardBack("521")
    end
	 for k,v in ipairs(cardConfig) do
	 	if cardBack == v then
	 		Card_ToggleGroup[k].isOn = true
	 	end
	 end
	 --------------------------------------------------------------
	 local desktop = localDataUtils.GetDesktop()
	 if (nil == desktop) or (0 == desktop) then
	 	desktop = 1
	 	localDataUtils.SaveDesktop(1)
	 end
	 for k,v in ipairs(desktopConfig) do
	 	if desktop == v then
	 		Desktop_ToggleGroup[k].isOn = true
	 	end
	 end
	 --------------------------------------------------------------
	 local betType = localDataUtils.GetLanguage()
	 if nil == betType then
	 	betType = 0
	 	localDataUtils.SaveLanguage(0)
	 end
	 for k,v in ipairs(betConfig) do
	 	if betType == v then
	 		YuYin_ToggleGroup[k].isOn = true
	 	end
	 end
end

function BaoZiSetPanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	Close_Btn = nil;
	Music_Slider = nil;
	Volume_Slider = nil;
	Card_ToggleGroup = {};
	Desktop_ToggleGroup = {};
	YuYin_ToggleGroup = {};
	--logWarn("BaoZiSetPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function BaoZiSetPanel.BgBtnEvent(go)
	UnityEditorLog("BaoZiSetPanel.BgBtnEvent(go) 点击")
end

function BaoZiSetPanel.CloseBtnEvent(go)
	UnityEditorLog("BaoZiSetPanel.CloseBtnEvent(go) 点击")
	localDataUtils.SaveBGM(Music_Slider.value)
	localDataUtils.SaveSFX(Volume_Slider.value)
	Event.Brocast(GameEvent.CloseUI, "BaoZiSetPanel")
end

 function BaoZiSetPanel.GetOnValueChangedCard(configTab,index)
 	local fun =  function (isOn)
 		if isOn then
 			if (nil~= configTab) and (nil~=index) and (nil~=configTab[index]) then
 	            localDataUtils.SaveCardBack(configTab[index])
 			end
 		end
 	end
 	return fun
 end

 function BaoZiSetPanel.GetOnValueChangedDesktop(configTab,index)
 	local fun =  function (isOn)
 		if isOn then
 			if (nil~= configTab) and (nil~=index) and (nil~=configTab[index]) then
 	            localDataUtils.SaveDesktop(configTab[index])
 	            Event.Brocast("ChangeDesktop",index)
 			end
 		end
 	end
 	return fun
 end


 function BaoZiSetPanel.GetOnValueChangedYuYin(configTab,index)
 	local fun =  function (isOn)
 		if isOn then
 			if (nil~= configTab) and (nil~=index) and (nil~=configTab[index]) then
 	            localDataUtils.SaveLanguage(configTab[index])
 			end
 		end
 	end
 	return fun
 end

function BaoZiSetPanel.OnValueChangedMusicSlider(num)
	if num ~= nil then
		Event.Brocast(GameEvent.BGMVolume,num)
	end
end

function BaoZiSetPanel.OnValueChangedVolumeSlider(num)
	if num ~= nil then
		Event.Brocast(GameEvent.SFXVolume,num)
	end
end
