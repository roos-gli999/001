---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 玩家掉线/上线广播
---
require "Common.define"
local Event = require "events"

local M = {};
M.cmd = "1019";
function M.listener(evt)
    --print("玩家掉线/上线广播");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.site = sfsObj:GetInt("site");
    msg.type = sfsObj:GetInt("type");   --1掉线，2上线
    Event.Brocast(M.cmd,msg);

end
return M;