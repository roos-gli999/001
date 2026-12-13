--
---被邀请进入房间
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1160"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    --msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    --if msg.code ~= 0 then
    --    local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    --end

    msg.fromUserId = sfsObj:GetInt("fromUserId")       --邀请人id
    msg.fromUserName = sfsObj:GetUtfString("fromUserName")       --邀请人的名字
    msg.clubId = sfsObj:GetInt("clubId")       --来自哪个俱乐部的邀请
    msg.roomId = sfsObj:GetUtfString("roomId")       --房间号
    msg.token = sfsObj:GetUtfString("token")       --房间令牌
    msg.remark = sfsObj:GetUtfString("remark")       --备注信息

    Event.Brocast(M.cmd,msg)
end

return M;