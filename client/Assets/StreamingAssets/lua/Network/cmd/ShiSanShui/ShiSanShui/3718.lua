--开牌信息
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3718"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    msg.cardInfos = json.decode(msg.cardInfos)
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 开牌信息 >>" .. getTableString(msg))
end
return M
