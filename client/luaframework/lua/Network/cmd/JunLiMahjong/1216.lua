---
--- Created by Administrator.
--- DateTime: 2018/3/21 13:51
--- Info:插花
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1216";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code == 0 then
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errDefine.idToContent(msg.code)});
    end
    Event.Brocast(M.cmd, msg);
end
function M.request(chahua)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("chahua",chahua);
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
    UnityEditorLog("1216 request 插花")
end
return M;