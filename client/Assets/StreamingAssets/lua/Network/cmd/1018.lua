---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 向玩家使用道具
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1018";
function M.listener(evt)
    --print("向玩家使用道具");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd,msg);
end

---@param site number
---@param type number
function M.request(site, type)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("site",site);
    sfsObj:PutInt("type",type);
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;