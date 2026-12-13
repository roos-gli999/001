require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "6702"
local content = "个人物品信息"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    if msg.goodsInfo then
        msg.goodsInfo = json.decode(msg.goodsInfo)
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end
return M
