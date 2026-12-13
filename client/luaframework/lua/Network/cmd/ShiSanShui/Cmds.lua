--经典梦幻
require "Network.cmd.ShiSanShui.ModuleData"
local cmdHandler = require "Network.CmdHandler"
local M = {}
M.name = "ShiSanShui"

local module
local cmd_1155SSZ = require "Network.cmd.1155SSZ"
local cmd_1152 = require "Network.cmd.1152"

function M.Add()
    for key, value in pairs(ShiSanShuiModule) do
        module = require("Network.cmd.ShiSanShui." .. value)
        cmdHandler.cmdListener[module.cmd] = module.listener
    end
    -- 注册俱乐部相关命令的监听器
    cmdHandler.cmdListener[cmd_1152.cmd] = cmd_1152.listener
    cmdHandler.cmdListener[cmd_1155SSZ.cmd] = cmd_1155SSZ.listener
end

function M.Remove()
    for key, value in pairs(ShiSanShuiModule) do
        module = require("Network.cmd.ShiSanShui." .. value)
        cmdHandler.cmdListener[module.cmd] = nil
    end
    cmdHandler.cmdListener[cmd_1152.cmd] = nil
    cmdHandler.cmdListener[cmd_1155SSZ.cmd] = nil
end

return M
