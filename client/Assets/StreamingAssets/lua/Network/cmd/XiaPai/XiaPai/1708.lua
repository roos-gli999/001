---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:离开房间
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1708"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1708 listener 离开房间"..getTableString(msg))
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1708 request 离开房间")
end
return M 