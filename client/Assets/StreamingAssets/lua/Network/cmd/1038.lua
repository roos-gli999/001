---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 向玩家使用道具广播
---
require "Common.define"
local Event = require "events"

local M = {};
M.cmd = "1038";
function M.listener(evt)
    --print("向玩家使用道具广播");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.fromSite = sfsObj:GetInt("fromSite");
    msg.toSite = sfsObj:GetInt("toSite");
    msg.type = sfsObj:GetInt("type");
    Event.Brocast(M.cmd,msg);
end
return M;