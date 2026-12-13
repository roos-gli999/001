--用户离线/上线
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3703"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    --0代表成功，其他皆失败，参考错误码说明
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 用户离线/上线 >>" .. getTableString(msg))
end
return M
