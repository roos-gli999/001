--选庄
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1415"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.seat = sfsObj:GetInt("seat")
    msg.sex = sfsObj:GetInt("sex")
    msg.seats = {}
    local seatsArr = sfsObj:GetSFSArray("seats")
    if nil ~= seatsArr then
        for i = 0, seatsArr:Size() - 1 do
            table.insert(msg.seats, seatsArr:GetInt(i))
        end
    end
    UnityEditorLog("1415 listener 选庄 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end
return M