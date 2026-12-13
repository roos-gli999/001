---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:推送当前叫牌人
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1715"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1715 listener 推送当前叫牌人"..getTableString(msg))
end

---@param callCardScore int 叫牌分数
---@param actionId string|nil 逻辑动作幂等id(可选)
function M.request(callCardScore, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("callCardScore",callCardScore)
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1715 request 推送当前叫牌人 callCardScore:"..tostring(callCardScore).." actionId:"..tostring(actionId))
end
return M 