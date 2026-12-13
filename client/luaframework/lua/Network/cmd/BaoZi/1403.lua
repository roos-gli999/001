--在线离线
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1403"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.userId = sfsObj:GetInt("userId")
    msg.onlineStatus = sfsObj:GetInt("onlineStatus")
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1404 listener 创建房间 >>\n"..getTableString(msg))
end
return M;