require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "6781"
local content = "断线重连"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    if msg.lastOutCards and type(msg.lastOutCards) == "string" then
        msg.lastOutCards = json.decode(msg.lastOutCards)
    end
    if msg.info_room and msg.info_room.ruleInfo and type(msg.info_room.ruleInfo) == "string" then
        msg.info_room.ruleInfo = json.decode(msg.info_room.ruleInfo)
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, GetTableCode(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request(roomId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    if roomId ~= nil and tostring(roomId) ~= "" then
        sfsObj:PutUtfString("roomId", tostring(roomId))
    end
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, content, GetTableCode(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end
return M
