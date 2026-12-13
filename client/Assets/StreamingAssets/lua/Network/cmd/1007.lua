---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:29
--- Info: 注册
---
require "Common.define"
local cmdHandler = require "Network.CmdHandler"
local M = {};
M.cmd = "1007";
function M.listener(evt)
    local code = LuaHelper.GetBaseEventParam(evt,"code"); -- 0：成功 1：失败
    --print("注册:"..tostring(code));
end

--- 前端要判断必须是6--15位加密密码
---@param userName string 账号
---@param pwd string 密码
---@param spwd string 确认密码
function M.request(userName, pwd, spwd)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("userName", userName);
    sfsObj:PutUtfString("pwd", pwd);
    sfsObj:PutUtfString("spwd", spwd);
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;