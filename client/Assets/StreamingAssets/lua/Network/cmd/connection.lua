---
--- Created by Administrator.
--- DateTime: 2018/3/21 11:05
--- Des: 接收连接服务器成功事件
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local luaAppConfig = require "Common.LuaAppConfig"
local M = {}
M.cmd = Sfs2X.Core.SFSEvent.CONNECTION
function M.listener(evt)
    local success = LuaHelper.GetBaseEventParam(evt, "success")
    local msg = {}
    msg.state = success
    if success == true then
        msg.content = "connection success"
    else
        msg.content = LuaHelper.GetBaseEventParam(evt, "errorMessage")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="与服务器断开连接，正在尝试重连", time=2000})
    end
    print(string.format("connect result -> host:%s, port:%s, state:%s, content:%s", tostring(AppConst.Host), tostring(AppConst.TcpPort), tostring(msg.state), tostring(msg.content)))
    Event.Brocast(M.cmd,msg)
    Event.Brocast(GameEvent.StopBeat, {})
    if IsPanelActive("RequestingPanel") then
        UnityEditorLog("Sfs2X.Core.SFSEvent.CONNECTION CloseUI RequestingPanel")
        Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
    end

end

function M.request()
    -- 单服务器兜底：Host被原版多服务器重连逻辑设空时，回退到大厅服务器地址，避免连空地址断线
    if AppConst.Host == nil or AppConst.Host == "" or AppConst.Host == "0" or AppConst.TcpPort == nil or AppConst.TcpPort == 0 then
        AppConst.Host = luaAppConfig.HallHost
        AppConst.TcpPort = luaAppConfig.HallPort
        AppConst.WsPort = luaAppConfig.HallPort
        AppConst.Zone = luaAppConfig.HallZone
    end
    print(string.format("connecting... host:%s, port:%d, zone:%s", AppConst.Host, AppConst.TcpPort, AppConst.Zone))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    --UnityEditorLog("---------networkMgr:Connect()------------"..tostring(networkMgr))
    networkMgr:Connect()
    UnityEditorLog("M.request() ShowUI RequestingPanel")
    Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
end

return M