--加入房间
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3706"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 and msg.code ~= 130 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    if msg.ruleInfo then
        msg.ruleInfo = json.decode(msg.ruleInfo)
    end
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 加入房间 >>" .. getTableString(msg))
end

---@param roomId string
---@param token string
---@param clubId number
function M.request(roomId, token, clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("roomId", roomId)
    if token then
        sfsObj:PutUtfString("token", token)
    end
    if clubId then
        sfsObj:PutInt("clubId", clubId)
    end
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
