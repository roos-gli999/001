require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1177"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = {}
    msg.code = sfsObj:GetInt("code")
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    UnityEditorLog(string.format("-----s2c----1177msg---->>:%s", getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request(closeScoreInfo, clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("closeScoreInfo", closeScoreInfo)
    sfsObj:PutInt("clubId", clubId)
    UnityEditorLog(string.format("1177 request closeScoreInfo:%s clubId:%s", tostring(closeScoreInfo), tostring(clubId)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end
return M
