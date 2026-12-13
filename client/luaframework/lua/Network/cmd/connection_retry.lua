---
--- Created by Administrator.
--- DateTime: 2018/3/21 16:18
--- Des: 接收重试服务器连接事件
---
require "Common.define"
local M = {};
M.cmd = Sfs2X.Core.SFSEvent.CONNECTION_RETRY;
function M.listener(evt)
    print("connection_retry.OnConnectCallback");
end
return M;