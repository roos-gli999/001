require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "6764"
local content = "总结算"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    print("json="..sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    if msg.totalCalculate then
        msg.totalCalculate = json.decode(msg.totalCalculate)
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end
return M
