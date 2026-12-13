---
--- Created by Administrator.
--- DateTime: 2018/3/21 16:17
--- Des: 接收连接服务器失败事件
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local globalData = require "Common.GlobalData"
local M = {};
M.cmd = Sfs2X.Core.SFSEvent.CONNECTION_LOST;
function M.listener(evt)
    print("connection_lost listener");
    
    -- 无论如何，一旦断线，立刻强制清理幽灵防连点遮罩，避免阻断UI输入
    if IsPanelActive("RequestingPanel") then
        UnityEditorLog("CONNECTION_LOST CloseUI RequestingPanel")
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
    end

    -- 通知 Game.lua 网络连接失败，以便清理长休眠重连导致的黑屏遮罩(resourceReady=true)
    local msg = {}
    msg.state = false
    msg.content = "connection lost"
    Event.Brocast(tostring(Sfs2X.Core.SFSEvent.CONNECTION), msg)

    Event.Brocast(GameEvent.StopBeat, {});
    if globalData.ReconnectLogin then
        return
    end
    if globalData.LoginViewShowing == true then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "与服务器断开连接", time = 3});
        return
    end
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "网络断开，正在重连", time = 2});
    Event.Brocast(GameEvent.NetReconnectBySelf, {})
end
return M;