---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:获取当前叫牌分数
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1739"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    msg.callCardScore = sfsObj:GetInt("callCardScore") --当前叫牌分数

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1739 listener 获取当前叫牌分数"..getTableString(msg))
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1739 request 获取当前叫牌分数")
end
return M 