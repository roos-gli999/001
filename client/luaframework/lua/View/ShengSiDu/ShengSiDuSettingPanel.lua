---
--- Created by Tool
--- DateTime:
--- Des: 设置声音
---

require "Common.define"
local Event = require "events"
local localDataUtils = require "Util.LocalDataUtils"
local userData = require "Common.UserData"

local transform
local gameObject
local luaBehaviour

ShengSiDuSettingPanel = {}
local this = ShengSiDuSettingPanel

local tog_language  --语言
local tog_language1  --语言(普通话)
local tog_language2  --语言(方言)
local slid_music  --音乐
local slid_sound  --音效
local language  --语言
local musicNum  --音乐大小
local soundNum  --音效大小
local lastLanguage  --原本的语言
local lastMusicNum  --原本音乐的大小
local lastSoundNum  --原本音效的大小
local btn_close  --关闭按钮
local btn_cancel  --取消按钮
local btn_confirm  --确认按钮

--启动事件--
function ShengSiDuSettingPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuSettingPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuSettingPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuSettingPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuSettingPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    tog_language = LuaHelper.FindRectTransform(transform, "Language_Group")
    LuaHelper.SetActive(tog_language, false)
    tog_language1 = LuaHelper.FindComponent(transform, "Language_Group/Toggle1", "Toggle")
    tog_language1.onValueChanged:AddListener(this.onValueChangedLanguage)
    tog_language2 = LuaHelper.FindComponent(transform, "Language_Group/Toggle2", "Toggle")
    tog_language2.onValueChanged:AddListener(this.onValueChangedLanguage)
    slid_music = LuaHelper.FindComponent(transform, "Music_Group/Slider", "Slider")
    slid_music.onValueChanged:AddListener(this.OnValueChangedSliderMusic)
    slid_sound = LuaHelper.FindComponent(transform, "Sound_Group/Slider", "Slider")
    slid_sound.onValueChanged:AddListener(this.OnValueChangedSliderVolume)
    language = localDataUtils.GetLanguage()
    if language == 1 then
        tog_language1.isOn = false
        tog_language2.isOn = true
    end
    musicNum = localDataUtils.GetBGM()
    slid_music.value = musicNum
    soundNum = localDataUtils.GetSFX()
    slid_sound.value = soundNum
    lastLanguage = language
    lastMusicNum = musicNum
    lastSoundNum = soundNum
    btn_close = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    UIEventListener.Get(btn_close.gameObject).onClick = this.onClickClose
    btn_cancel = LuaHelper.FindComponent(transform, "Cancel_Btn", "Button")
    UIEventListener.Get(btn_cancel.gameObject).onClick = this.onClickClose
    btn_confirm = LuaHelper.FindComponent(transform, "Confirm_Btn", "Button")
    UIEventListener.Get(btn_confirm.gameObject).onClick = this.onClickConfirm
end

function ShengSiDuSettingPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ShengSiDuSettingPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShengSiDuSettingPanel.OnDestroy---->>>");
    tog_language = nil
    tog_language1 = nil
    tog_language2 = nil
    slid_music = nil
    slid_sound = nil
    language = nil
    musicNum = nil
    soundNum = nil
    lastLanguage = nil
    lastMusicNum = nil
    lastSoundNum = nil
end

function ShengSiDuSettingPanel.OnValueChangedSliderMusic(num)
    if num ~= nil then
        musicNum = num
        Event.Brocast(GameEvent.BGMVolume, num)
    end
end

function ShengSiDuSettingPanel.OnValueChangedSliderVolume(num)
    if num ~= nil then
        soundNum = num
        Event.Brocast(GameEvent.SFXVolume, num)
    end
end

function ShengSiDuSettingPanel.onValueChangedLanguage(go)
    if tog_language1.isOn then
        localDataUtils.SaveLanguage(0)
        userData.language = 0
    elseif tog_language2.isOn then
        localDataUtils.SaveLanguage(1)
        userData.language = 1
    end
end

function ShengSiDuSettingPanel.onClickClose(go)
    localDataUtils.SaveLanguage(lastLanguage)
    Event.Brocast(GameEvent.BGMVolume, lastMusicNum)
    Event.Brocast(GameEvent.SFXVolume, lastSoundNum)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuSettingPanel")
    userData.language = lastLanguage
end

function ShengSiDuSettingPanel.onClickConfirm(go)
    localDataUtils.SaveLanguage(language)
    localDataUtils.SaveBGM(musicNum)
    localDataUtils.SaveSFX(soundNum)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuSettingPanel")
end
