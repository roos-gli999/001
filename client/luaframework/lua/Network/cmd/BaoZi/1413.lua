--结算
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1413"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    local sfsarray = sfsObj:GetSFSArray("info")
    msg.info = {}
    for i = 0, sfsarray:Size() - 1 do
        local sfso = sfsarray:GetSFSObject(i)
        local infoTemp = {}
        infoTemp.userId = sfso:GetInt("userId")
        infoTemp.winScore = sfso:GetInt("winScore")
        infoTemp.score = tostring(sfso:GetLong("score"))
        infoTemp.seat = sfso:GetInt("seat")
        infoTemp.sex = sfso:GetInt("sex")
        infoTemp.pokers = {}
        local pokersArr = sfso:GetSFSArray("pokers")
        if nil ~= pokersArr then
            for j = 0, pokersArr:Size() - 1 do
                table.insert(infoTemp.pokers, pokersArr:GetInt(j))
            end
        end
        table.insert(msg.info,infoTemp)
    end
    msg.seat = sfsObj:GetInt("seat")
    UnityEditorLog("1413 listener 结算 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end
return M