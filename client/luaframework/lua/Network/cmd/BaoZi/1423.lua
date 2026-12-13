-- 玩家上分
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1423"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg = json.decode(sfsObj:ToJson())
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1423 listener 玩家上分 >>\n"..getTableString(msg))
end
return M