---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 消息推送
---
require "Common.define"
local Event = require "events"
local json = require "cjson"

local M = {};
M.cmd = "1097";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.CMD = sfsObj:GetUtfString("CMD"); -- 源主机消息推送的指令。游戏传过来的指令 可不管
    msg.EVENT = sfsObj:GetUtfString("EVENT"); -- 事件。关于事件的解释，请见下文事件说明

    local CONTENT = sfsObj:GetUtfString("CONTENT") -- 源主机消息推送的内容。例如:{"RESULT":""}
    if (nil ~= CONTENT) and ('' ~= CONTENT) then
        msg.CONTENT = json.decode(CONTENT)
    end

    msg.SERVER_TIME = sfsObj:GetLong("SERVER_TIME"); -- 服务器当前时间戳（毫秒）
    msg.REMARK = sfsObj:GetUtfString("REMARK"); -- 预留的指令推送备注信息。(不一定有值)
    msg.SENDER_HOST = sfsObj:GetUtfString("SENDER_HOST"); -- 发送者主机信息。例如:192.168.1.11:7703
    msg.SENDER_GAMECODE = sfsObj:GetUtfString("SENDER_GAMECODE"); -- 发送者游戏名。例如：paijiu

    Event.Brocast(M.cmd,msg);
end
return M;