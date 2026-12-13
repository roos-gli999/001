-- 其他人重新连接
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1420"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg = json.decode(sfsObj:ToJson())
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1420 listener 其他人重新连接 >>\n"..getTableString(msg))
end
return M