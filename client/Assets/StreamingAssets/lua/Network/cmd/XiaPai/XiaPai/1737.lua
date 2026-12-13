---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:发送邀请俱乐部成员 对应大厅的   1160协议
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1737"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1737 listener 发送邀请俱乐部成员 对应大厅的   1160协议"..getTableString(msg))
end

---@param toUserId int 要邀请的玩家     --必填
function M.request(toUserId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("toUserId",toUserId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1737 request 发送邀请俱乐部成员 对应大厅的   1160协议")
end
return M 