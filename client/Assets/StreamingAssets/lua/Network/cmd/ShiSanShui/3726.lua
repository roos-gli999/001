--断线重连
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3726"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    if msg.info_room then
        if msg.info_room.ruleInfo and type(msg.info_room.ruleInfo) == "string" then
            msg.info_room.ruleInfo = json.decode(msg.info_room.ruleInfo)
        end
    end
    UnityEditorLog(M.cmd .. " listener 断线重连 >>" .. getTableString(msg))
    Event.Brocast(M.cmd, msg)
end

function M.request(roomId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    if roomId ~= nil and tostring(roomId) ~= "" then
        sfsObj:PutUtfString("roomId", tostring(roomId))
    end
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
