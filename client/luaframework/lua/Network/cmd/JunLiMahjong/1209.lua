---
--- GPS

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1209";
function  M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errDefine.idToContent(msg.code)}) 
    end
    Event.Brocast(M.cmd,msg);
end

function M.request(longitude,latitude)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("longitude",longitude);
    sfsObj:PutUtfString("latitude",latitude);
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,exRequest);
end

return M;