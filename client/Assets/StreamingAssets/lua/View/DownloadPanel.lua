---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 下载Apk界面逻辑
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local userData = require "Common.UserData"
local json = require "cjson"

local transform
local gameObject
local luaBehaviour

DownloadPanel = {}
local this = DownloadPanel
-- 登录
local txtDownload
local sliderDownload

local url
local appName
local updateEvent
local www

--启动事件--
function DownloadPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function DownloadPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end


function DownloadPanel.Start()

    --logWarn("Start lua--->>"..gameObject.name)
end


function DownloadPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function DownloadPanel.InitPanel()
    txtDownload = transform:Find("Text_Download"):GetComponent("Text")
    sliderDownload = transform:Find("Slider_Download"):GetComponent("Slider")
    --logWarn("InitPanel---->>>"..gameObject.name)
end

function DownloadPanel.ShowViewByArgs(argTable)
    sliderDownload.value = 0
    url = argTable.url
    if nil == argTable.name then
        appName = "update.apk"
    else
        appName = argTable.name
    end

    coroutine.start(DownloadPanel.CheckVersion)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

function DownloadPanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    txtDownload = nil
    sliderDownload = nil

    url = nil
    appName = nil
    www = nil
    updateEvent = nil
    --logWarn("DownloadPanel.OnDestroy---->>>")
end

function DownloadPanel.CheckVersion()
    if appName == "update.apk" then
        www = WWW(url)
    else
        www = WWW(url..appName)
    end
    updateEvent = UpdateBeat:CreateListener(DownloadPanel.UpdateDownloadProgress)
    UpdateBeat:AddListener(updateEvent)
    coroutine.www(www)
    UpdateBeat:RemoveListener(updateEvent)
    if www.error == nil or www.error == "" then
        if www.isDone then
            local path = Application.persistentDataPath.."/"..appName
            File.WriteAllBytes(path, www.bytes)
            coroutine.wait(1)
            log(path)
            --LuaHelper.InstallAPK(url)
            if LuaHelper.InstallAPK(path) then
                log("成功调用了安卓更新")
            else
                Application.OpenURL(url);
            end
        end
    else
        print(www.error)
    end
end

function DownloadPanel.UpdateDownloadProgress()
    local progress = www.progress
    txtDownload.text = string.format("%0.2f",progress*100).."%"
    sliderDownload.value = progress
    --print(tostring(www.progress))
end