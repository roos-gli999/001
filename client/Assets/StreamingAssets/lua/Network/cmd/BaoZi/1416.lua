-- 亮牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1416"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    msg.userId = sfsObj:GetInt("userId")
    msg.seat = sfsObj:GetInt("seat")
    msg.pokers = {}
    local pokersArr = sfsObj:GetSFSArray("pokers")
    if nil ~= pokersArr then
        for i = 0, pokersArr:Size() - 1 do
            table.insert(msg.pokers, pokersArr:GetInt(i))
        end
    end
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1416 listener 亮牌 >>\n"..getTableString(msg))
end

---@param seat int|nil
---@param actionId string|nil
function M.request(seat, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    if seat ~= nil then
        sfsObj:PutInt("seat",seat)
    end
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
end
return M
