-- 允许抢庄
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1421"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg = json.decode(sfsObj:ToJson())
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1421 listener 允许抢庄 >>\n"..getTableString(msg))
end
return M