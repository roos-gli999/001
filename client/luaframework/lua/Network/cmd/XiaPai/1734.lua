---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:广播给玩家已开牌的最新点数  玩家开牌了推送
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1734"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

     msg.userId = sfsObj:GetInt("userId") -- 玩家id
     msg.point = sfsObj:GetInt("point") -- 玩家手牌总点数

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1734 listener 广播给玩家已开牌的最新点数  玩家开牌了推送"..getTableString(msg))
end

return M 