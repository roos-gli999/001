--搓牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1412"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.seat = sfsObj:GetInt("seat")
    msg.pokers = {}
    local pokersArr = sfsObj:GetSFSArray("pokers")
    if nil ~= pokersArr then
        for i = 0, pokersArr:Size() - 1 do
            table.insert(msg.pokers, pokersArr:GetInt(i))
        end
    end
    UnityEditorLog("1412 listener 搓牌阶段 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end
return M