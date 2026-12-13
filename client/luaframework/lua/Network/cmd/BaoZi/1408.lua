--离开房间
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1408"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    --UnityEditorLog("1405 listener 加入房间 >> "..sfsObj:ToJson())
    --UnityEditorLog("1405 listener 加入房间 >>"..sfsObj:ToJson())
    msg.code = sfsObj:GetInt("code")
    msg.userId = sfsObj:GetInt("userId")
    msg.playerNum = sfsObj:GetInt("playerNum")
    msg.flag = sfsObj:GetBool("flag")
    UnityEditorLog("1408 listener 离开房间 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    print("~ 离开房间: 1408 >> ".. sfsObj:ToJson())
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
end
return M