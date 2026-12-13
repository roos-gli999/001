--离开房间
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1410"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")
    msg.userId = sfsObj:GetInt("userId")
    msg.banker = sfsObj:GetInt("banker")
    if sfsObj:ContainsKey("error") then msg.error = sfsObj:GetUtfString("error") end
    UnityEditorLog("~ 1410 listener 抢庄 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end

---@param banker int
---@param actionId string|nil
function M.request(banker, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("banker",banker)
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
end
return M
