-- 开始买牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1419"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg = {}
    msg.num = sfsObj:GetInt("num")
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1419 listener 开始买牌 >>\n"..getTableString(msg))
end
return M