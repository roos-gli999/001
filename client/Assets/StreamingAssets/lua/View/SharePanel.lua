---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 分享
---

require "Common.define"
local Event = require "events"
local luaAppConfig = require "Common.LuaAppConfig"
local shareUtils = require "Util.ShareUtils"
local cmd_1012 = require "Network.cmd.1012"

SharePanel = {}
local this = SharePanel

local transform
local gameObject
local luaBehaviour

local btnClose
local btnWeChat
local btnFriend
local tblShare
local btnDownloadAddress

local shareSucess = false
local reconnectSuccess = false

--启动事件--
function SharePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function SharePanel.OnEnableView()
    Event.AddListener(cmd_1012.cmd, this.Callback1012)
    Event.AddListener(GameEvent.NetReconnect, this.NetReconnect)
    Event.AddListener(GameEvent.OnShareResultHandler, this.OnShareResultHandler)
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end


function SharePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end


function SharePanel.OnDisableView()
    Event.RemoveListener(cmd_1012.cmd, this.Callback1012)
    Event.RemoveListener(GameEvent.NetReconnect, this.NetReconnect)
    Event.RemoveListener(GameEvent.OnShareResultHandler, this.OnShareResultHandler)
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function SharePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    btnClose = nil
    btnWeChat = nil
    btnFriend = nil
    btnDownloadAddress = nil
    tblShare = nil
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

--初始化面板--
function SharePanel.InitPanel()

    btnClose =  LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    btnWeChat =  LuaHelper.FindComponent(transform,"Button_WeChat","Button")
    listener = UIEventListener.Get(btnWeChat.gameObject)
    listener.onClick = this.OnClickWeChat

    btnFriend =  LuaHelper.FindComponent(transform,"Button_Friend","Button")
    listener = UIEventListener.Get(btnFriend.gameObject)
    listener.onClick = this.OnClickFriend

    btnDownloadAddress=  LuaHelper.FindComponent(transform,"Button_DownloadAddress","Button")
    listener = UIEventListener.Get(btnDownloadAddress.gameObject)
    listener.onClick = this.OnClickDownloadAddress

end

function SharePanel.ShowViewByArgs(argTable)
    shareSucess = false
    reconnectSuccess = false
    if argTable ~= nil then
        tblShare = argTable
    end
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
end

function SharePanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"SharePanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function SharePanel.OnClickWeChat(go)
    -- 占位：朋友圈分享暂不开放(ShareSDK未接入会报错)，点击无反应
end

function SharePanel.OnClickFriend(go)
    -- 占位：微信好友分享暂不开放(ShareSDK未接入会报错)，点击无反应
end

function SharePanel.OnClickDownloadAddress(go)
    LuaHelper.OnCopy(luaAppConfig.DownloadUrl)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "复制成功"})
end

function SharePanel.NetReconnect(msg)
    if reconnectSuccess == false then
        reconnectSuccess = true
    end

    if shareSucess == true then
        shareSucess = false
        cmd_1012.request()
    end
end

function SharePanel.OnShareResultHandler(msg)
    if shareSucess == false then
        shareSucess = true
    end

    if reconnectSuccess == true then
        reconnectSuccess = false
        cmd_1012.request()
    end
end

function SharePanel.Callback1012(msg)

end