---
--- Created by Administrator.
--- DateTime: 2018/3/21 14:00
--- Info: 跑马灯公告
---
require "Common.define"
local Event = require "events"
local M = {};
M.cmd = "1002";
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    local msg = {}
    if nil ~= sfsObj then
        msg.title = sfsObj:GetUtfString("title");
        msg.content = sfsObj:GetUtfString("content");
        msg.type = sfsObj:GetInt("type");   -- 0=跑马灯 1=弹出框 2=维护
        print(string.format("cmd:%s title:%s type:%s",M.cmd,tostring(msg.title),tostring(msg.type)));
    else
        --print("params is nil");
    end
    Event.Brocast(M.cmd,msg);
end

return M;