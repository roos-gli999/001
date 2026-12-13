---
--- Created by Administrator.
--- DateTime: 2018/3/21 16:27
---
require "Common.define"
local M = {};
M.cmd = Sfs2X.Core.SFSEvent.SOCKET_ERROR;
function M.listener(evt)
    print("socket_error.OnConnectCallback");
    
    -- 通知 Game.lua 网络连接失败，以便清理长休眠重连导致的黑屏遮罩(resourceReady=true)
    local Event = require "events"
    local msg = {}
    msg.state = false
    msg.content = "socket error"
    Event.Brocast(tostring(Sfs2X.Core.SFSEvent.CONNECTION), msg)
end
return M;