---
--- 临时诊断日志上报(仅用于排查跑得快/十三水重连卡死问题,不影响业务逻辑)
--- 单向上报,服务端不回包。故意不走 cmdHandler.Send——那边会把请求放进
--- M.sendRequest 5秒超时队列,永远等不到回包就会弹"网络超时"提示给玩家。
--- 直接走 networkMgr:Send 绕开这套逻辑,不改动 CmdHandler.lua 共享代码。
---
require "Common.define"

local M = {}
M.cmd = "1900"

---@param tag string 标签,如 "SSD"/"SSS"
---@param msg string 日志内容
function M.request(tag, msg)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("tag", tostring(tag))
    sfsObj:PutUtfString("msg", tostring(msg))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    networkMgr:Send(extensionRequest)
end

return M
