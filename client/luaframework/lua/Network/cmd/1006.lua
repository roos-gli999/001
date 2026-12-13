---
--- Created by Administrator.
--- DateTime: 2018/3/21 14:53
--- Info: 修改密码
---
require "Common.define"
local cmdHandler = require "Network.CmdHandler"
local M = {};
M.cmd = "1006";
function M.listener(evt)
    local code = LuaHelper.GetBaseEventParam(evt,"code"); -- 0：成功 1：旧密码不正确
    --print("修改密码:"..tostring(code));
end

--- 前端要判断必须是6--15位加密密码
---@param opwd string 原密码
---@param npwd string 新密码
---@param spwd string 确认密码
function M.request(opwd, npwd, spwd)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("opwd", opwd);
    sfsObj:PutUtfString("npwd", npwd);
    sfsObj:PutUtfString("spwd", spwd);
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;