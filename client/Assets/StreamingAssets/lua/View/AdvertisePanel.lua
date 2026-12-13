---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 广告界面
---
require "Common.define"
local Event = require "events"
local luaAppConfig = require "Common.LuaAppConfig"

AdvertisePanel = {}
local this = AdvertisePanel

local transform
local gameObject
local luaBehaviour

local btnClose
local rawImageAd

local canClose = false
local timer
--启动事件--
function AdvertisePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function AdvertisePanel.OnEnableView()
    --Event.AddListener(cmd_connection.cmd, this.CallbackConnection)
    --Event.AddListener(cmd_login.cmd, this.CallbackLogin)

    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function AdvertisePanel.Start()

end

function AdvertisePanel.OnDisableView()
    -- --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function AdvertisePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    btnClose = nil
    rawImageAd = nil

    canClose = false
    if timer ~= nil then
        timer:Stop()
    end
    timer = nil
end


--初始化面板--
function AdvertisePanel.InitPanel()
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>进入广告界面初始化")

    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    rawImageAd = LuaHelper.FindComponent(transform,"Image_Advertise","RawImage")
end

function AdvertisePanel.ShowViewByArgs(argTable)
    coroutine.start(this.GetAD)
    -- --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    timer = Timer.New(function() canClose = true end, 4, 1, false)
    timer:Start()
end

function AdvertisePanel.OnClickClose(go)
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>关闭广告界面")
    if canClose ==true then
        coroutine.stop(this.GetAD)
        Event.Brocast(GameEvent.CloseUI,"AdvertisePanel")
    end
end

--批量注册账号
function AdvertisePanel.GetAD()
    local url = luaAppConfig.ADImageUrl
    local www = WWW(url)
    coroutine.www(www)
    rawImageAd.texture = www.texture
    LuaHelper.SetActive(rawImageAd, true)
    canClose = true
end

