--
--- Info: club apply info
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1190"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    msg.ip = sfsObj:GetUtfString("ip")         --重连房间用
    msg.zone = sfsObj:GetUtfString("zone")     --重连房间用
    msg.roomId = sfsObj:GetUtfString("roomId") --重连房间用
    msg.port = sfsObj:GetInt("port")           --重连房间用
    msg.gameId = sfsObj:GetInt("gameId")       --重连房间用

    Event.Brocast(M.cmd,msg)
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;