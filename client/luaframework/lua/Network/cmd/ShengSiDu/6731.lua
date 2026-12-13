require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"
local outErrorCode = require "Logic.ShengSiDu.ShengSiDuOutErrorCode"

local M = {}
M.cmd = "6731"
local content = "出牌"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        if msg.outErrorCode then
            -- 只展示出牌错误码的中文文案(如"不允许过牌"),不再带"未知错误[-1]"前缀
            local codetxt = outErrorCode.idToCode(msg.outErrorCode)
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = codetxt})
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
        end
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request(tobeCardIds, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("tobeCardIds", tobeCardIds)
    local ActionId = require "Common.ActionId"
    ActionId.Put(sfsObj, actionId)
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end
return M
