--通过牌获取点击的类型
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3731"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 通过牌获取点击的类型 >>" .. getTableString(msg))
end

function M.request(currentCompCardIdArray,surplusCardIdArray)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    if currentCompCardIdArray then
        sfsObj:PutUtfString("currentCompCardIdArray", currentCompCardIdArray)
    else
        sfsObj:PutUtfString("currentCompCardIdArray", "")
    end
    sfsObj:PutUtfString("surplusCardIdArray", surplusCardIdArray)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
