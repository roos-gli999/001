---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:玩家跟注
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1718"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg ~= nil and errMsg ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg})
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
        end
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1718 listener 玩家跟注"..getTableString(msg))
end

---@param betScore int 跟注分数 只能是第一个叫牌的分数(或者弃牌)     --必填
---@param actionId string|nil 逻辑动作幂等id(可选)
function M.request(betScore, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("betScore",betScore)
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1718 request 玩家跟注 betScore："..tostring(betScore).." actionId:"..tostring(actionId))
end
return M 