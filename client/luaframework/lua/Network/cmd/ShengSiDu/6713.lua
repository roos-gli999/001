require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "6713"
local content = "加入房间"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 and msg.code ~= 130 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end
return M
