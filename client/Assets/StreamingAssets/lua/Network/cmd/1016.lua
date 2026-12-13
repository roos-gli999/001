---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 绑定邀请码
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1016";
function M.listener(evt)
    --print("绑定邀请码");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    msg.type = sfsObj:GetInt("type");   --1绑定，2解绑
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    --print(string.format("cmd:%s, code:%d, type:%d",M.cmd,msg.code,msg.type));
    Event.Brocast(M.cmd,msg);
end

---@param inviteCode number
---@param type number
function M.request(inviteCode, type)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("inviteCode",inviteCode); -- 邀请码
    sfsObj:PutInt("type",type); -- 1绑定，2解绑
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("request cmd:%s, inviteCode:%d, type:%d",M.cmd,inviteCode,type));
end
return M;