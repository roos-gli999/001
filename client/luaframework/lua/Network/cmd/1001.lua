---
--- Created by Administrator.
--- DateTime: 2018/3/21 13:51
--- Info: 游戏心跳
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1001";
function M.listener(evt)
    --print("heartbeat");
    --Event.Brocast(M.cmd,{});
    Event.Brocast(GameEvent.HeartbeatPong, {})
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
end

return M;