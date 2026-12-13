---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:游戏开始
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1799"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end
    
    msg.roomStatus = sfsObj:GetInt("roomStatus")              --0 等于表示 游戏已停止 这个时候都可以离开 其他值 表示游戏正常   执行

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1799 listener 游戏开始"..getTableString(msg))
end

return M 