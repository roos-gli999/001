---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:广播房间游戏开始
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1713"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end

    msg.handCardsNum = sfsObj:GetInt("handCardsNum")    --发几张牌
    msg.currentBaNo = sfsObj:GetInt("currentBaNo")    --当前第几把
    msg.faPaiID = sfsObj:GetInt("faPaiID")    --从哪个玩家开始发牌
    
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1713 listener 广播房间游戏开始"..getTableString(msg))
end

return M 