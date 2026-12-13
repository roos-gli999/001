---
--- Created by Administrator.
--- DateTime: 2018/3/21 14:03
--- Info: 自定义
---
require "Common.define"
local cmdHandler = require "Network.CmdHandler"
local M = {};
M.cmd = "1003";
function M.listener(evt)
    local errorCode = LuaHelper.GetBaseEventParam(evt,"errorCode"); --错误码 0：保存成功 1：保存失败
    --print("自定义:"..tostring(errorCode));
end

---@param custom string 自定义内容
function M.request(custom)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("custom", custom);
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;