--
--- Info: 获取未领取奖励的邮件数量
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {}
M.cmd = "1025"
function M.listener(evt)
    --print("获取未领取奖励的邮件数量")
    local tblHelper = require "Util.TableHelper"
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")
    msg.unreceivedCount = sfsObj:GetInt("unreceivedCount")
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd,msg)
    --print("获取未领取奖励的邮件数量")
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    print("1025request")
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,extensionRequest)
    --print(string.format("cmd:%s request",M.cmd))
end
return M