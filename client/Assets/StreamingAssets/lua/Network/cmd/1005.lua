---
--- Created by Administrator.
--- DateTime: 2018/3/21 14:40
--- Info: 游戏反馈
---
require "Common.define"
local cmdHandler = require "Network.CmdHandler"
local M = {};
M.cmd = "1005";
function M.listener(evt)
    local code = LuaHelper.GetBaseEventParam(evt,"code"); -- 0：成功 1：失败
    --print("游戏反馈:"..tostring(code));
end


---@param contact string 联系方式
---@param content string 反馈信息(最长不允许超过150个字)
function M.request(contact, content)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("contact", contact);
    sfsObj:PutUtfString("content", content);
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;