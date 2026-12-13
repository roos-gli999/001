--
--赠送货币

require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

local M = {}
M.cmd = "1033"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")
    -- msg.diamond = sfsObj:GetInt("diamond")

    print(string.format("----1033---->%s",getTableString(msg)))
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="赠送成功"})
    else
    	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="赠送失败"})
    end
    Event.Brocast(M.cmd,msg)
end

function M.request(currNum,givenUserId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("currId",1)   --
    sfsObj:PutInt("currNum",currNum)
    sfsObj:PutInt("givenUserId",givenUserId)
    print("----send1033---->")
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,extensionRequest)
    --print(string.format("cmd:%s request",M.cmd))
end
return M