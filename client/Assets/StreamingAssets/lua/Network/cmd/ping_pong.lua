---
--- Created by Administrator.
--- DateTime: 2018/3/21 16:30
---
require "Common.define"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = Sfs2X.Core.SFSEvent.PING_PONG;
function M.listener(evt)
    print("ping_pong.OnConnectCallback");
end

function M.request()
    local pingPongRequest = Sfs2X.Requests.PingPongRequest.New();
    networkMgr:Send(pingPongRequest);
end

return M;