---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 聊天广播
---
require "Common.define"
local Event = require "events"

local M = {};
M.cmd = "1037";
function M.listener(evt)
    --print("聊天广播");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.userId = sfsObj:GetInt("userId");   -- 发送聊天的玩家位置
    msg.msgType = sfsObj:GetInt("msgType");   -- 1->固定聊天内容，2->自定义聊天内容，3->表情，4->语音
    msg.content = sfsObj:GetUtfString("msg"); -- 聊天内容，客户端传什么，服务器就转发什么
    Event.Brocast(M.cmd,msg);
end
return M;