---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:提前弃牌
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1733"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:ContainsKey("error") and sfsObj:GetUtfString("error") or nil
        if errMsg ~= nil and errMsg ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg})
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
        end
    end

     msg.point = sfsObj:GetInt("point") -- 玩家手牌总点数

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1733 listener 提前弃牌"..getTableString(msg))
end

---@param actionId string|nil 逻辑动作幂等id(可选)
function M.request(actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1733 request 提前弃牌 actionId:"..tostring(actionId))
end
return M 