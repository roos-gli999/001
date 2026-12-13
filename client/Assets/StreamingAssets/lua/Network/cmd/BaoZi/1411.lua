--设置有效座位
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1411"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")
    if msg.code == 307 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "庄家积分不足，若不上分180秒后自动结束"});
        msg.time = sfsObj:GetInt("time")
        Event.Brocast(M.cmd,msg)
        return
    elseif msg.code == 308 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "房卡不足"});
        msg.time = sfsObj:GetInt("time")
        Event.Brocast(M.cmd,msg)
        return
    end
    msg.seats = {}
    local seatsArr = sfsObj:GetSFSArray("seats")
    if nil ~= seatsArr then
        for i = 0, seatsArr:Size() - 1 do
            table.insert(msg.seats, seatsArr:GetInt(i))
        end
    end
    msg.notScore = {}
    local notScoreArr = sfsObj:GetSFSArray("notScore")
    if nil ~= notScoreArr then
        for i = 0, notScoreArr:Size() - 1 do
            table.insert(msg.notScore, notScoreArr:GetInt(i))
        end
    end
    UnityEditorLog("1411 listener 设置有效座位 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end
return M