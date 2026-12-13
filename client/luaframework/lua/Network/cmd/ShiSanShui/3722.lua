--小结算
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3722"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    msg.RESULT = json.decode(msg.RESULT)
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 小结算 >>" .. getTableString(msg))
end
return M
