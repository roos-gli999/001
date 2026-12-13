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

SettingPanel = {}
local this = SettingPanel

local transform
local gameObject
local luaBehaviour

local btnClose
local btnCancel
local sliderMusic
local sliderVolume

local musicNum = 0
local volumeNum = 0

--启动事件--
function SettingPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function SettingPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function SettingPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function SettingPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function SettingPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnClose = nil
    btnCancel = nil
    sliderMusic = nil
    sliderVolume = nil
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function SettingPanel.InitPanel()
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

end

function SettingPanel.ShowViewByArgs(argTable)
    if nil ~= argTable and nil ~= argTable.from then
        LuaHelper.SetActive(btnCancel, false)
    end
    sliderMusic.value = localDataUtils.GetBGM()
    sliderVolume.value =  localDataUtils.GetSFX()

    local languageVal = localDataUtils.GetLanguage()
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

function SettingPanel.OnClickClose(go)
    --直接用滑条当前值保存,避免没动滑条时 musicNum/volumeNum 还是默认0把音量清零
    localDataUtils.SaveBGM(sliderMusic.value)
    localDataUtils.SaveSFX(sliderVolume.value)
    Event.Brocast(GameEvent.CloseUI,"SettingPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function SettingPanel.OnClickCancel(go)
    local cmdHandler = require "Network.CmdHandler"
    cmdHandler.CleanupForLogout()
    localDataUtils.ClearAccount()
    localDataUtils.SavePhone("","",2)
    localDataUtils.SaveLoginInfo("")
    localDataUtils.ClearRefreshToken() -- 清除微信refresh_token防止自动登录
    Event.Brocast(GameEvent.CloseUI,"SettingPanel")
    Event.Brocast(GameEvent.CloseUI,"MainPanel")
    Event.Brocast(GameEvent.ShowUI,"LoginPanel")
end

function SettingPanel.OnValueChangedSliderMusic(num)
    if num ~= nil then
        musicNum = num
        Event.Brocast(GameEvent.BGMVolume,num)
        localDataUtils.SaveBGM(num)  --即时保存,牌桌设置打开时跟着同步
    end
end

function SettingPanel.OnValueChangedSliderVolume(num)
    if num ~= nil then
        volumeNum = num
        Event.Brocast(GameEvent.SFXVolume,num)
        localDataUtils.SaveSFX(num)  --即时保存,牌桌设置打开时跟着同步
    end
end


function SettingPanel.onValueChangedLanguage(go)
    if togglePTH.isOn == true then 
        localDataUtils.SaveLanguage(0)
        userData.language = 0
    elseif toggleFY.isOn == true then 
        localDataUtils.SaveLanguage(1)
        userData.language = 1
    end
end