--刷新回合状态
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1402"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.currRound = sfsObj:GetInt("currRound")
    msg.roundStage = sfsObj:GetInt("roundStage")
    msg.countdown = sfsObj:GetInt("countdown")
    UnityEditorLog("1402 listener 刷新回合状态 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end
return M;