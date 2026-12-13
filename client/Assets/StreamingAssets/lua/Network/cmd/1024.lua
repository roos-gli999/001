---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 领取任务奖励
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1024";
function M.listener(evt)
    --print("领取任务奖励");
    local tblHelper = require "Util.TableHelper";
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd,msg);
    --print("领取任务奖励");
end

function M.request(id)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("id",id);   --任务Id
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    print("----------c2s---------->> 1024")
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s request",M.cmd));
end
return M;