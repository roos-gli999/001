---
--- 进桌后超时未准备被请出房间(S→C)
--- 服务端:玩家进桌超过 30 秒仍未点准备,自动请出房间并下发本条,客户端据此弹确认框并返回牌桌列表。
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1219";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    msg.reason = sfsObj:GetUtfString("reason");
    msg.msg = sfsObj:GetUtfString("msg");
    Event.Brocast(M.cmd, msg);
end
return M;
