---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:广播 玩家被踢出房间
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1738"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    msg.userId = sfsObj:GetInt("userId") --该玩家被踢出房间
    msg.userNickName = sfsObj:GetUtfString("userNickName") --被踢玩家的名称

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1738 listener 广播 玩家被踢出房间"..getTableString(msg))
end

return M 