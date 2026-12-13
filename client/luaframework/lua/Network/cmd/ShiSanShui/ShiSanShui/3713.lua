--发牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3713"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 发牌 >>" .. getTableString(msg))
end
return M
