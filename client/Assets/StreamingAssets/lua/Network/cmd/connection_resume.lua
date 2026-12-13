---
--- Created by Administrator.
--- DateTime: 2018/3/21 16:19
--- Des: 接收连接服务器恢复事件
---
require "Common.define"
local M = {};
M.cmd = Sfs2X.Core.SFSEvent.CONNECTION_RESUME;
function M.listener(evt)
    print("connection_resume.OnConnectCallback");
end
return M;