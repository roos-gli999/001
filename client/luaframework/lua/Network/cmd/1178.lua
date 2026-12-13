require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1178"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = {}
    msg.code = sfsObj:GetInt("code")
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    else
        msg.closeScoreInfo = sfsObj:GetInt("closeScoreInfo")
    end
    UnityEditorLog(string.format("-----s2c----1178msg---->>:%s", getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("clubId", clubId)
    UnityEditorLog(string.format("1178 request clubId:%s", tostring(clubId)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end
return M
