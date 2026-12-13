--推荐摆法（服务器计算最优分牌方案）
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3733"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = msg.error or errDefine.idToContent(msg.code)})
    end
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 推荐摆法 >>" .. getTableString(msg))
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
