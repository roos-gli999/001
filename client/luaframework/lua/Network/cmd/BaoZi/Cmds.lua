--
--- Des 斗地主协议
---
require "Network.cmd.BaoZi.ModuleData"
local cmdHandler = require "Network.CmdHandler"
local M = {}
M.name = "BaoZi"

local module
function M.Add()

    --for key ,value in pairs(XiaPaiModuleC2S) do
    --    module = require("Network.cmd.XiaPai."..value)
    --    cmdHandler.cmdListener[module.cmd] = module.listener
    --end

    for key ,value in pairs(BaoZiModuleC2S) do
        module = require("Network.cmd.BaoZi."..value)
        cmdHandler.cmdListener[module.cmd] = module.listener
    end
end

function M.Remove()
    --for key ,value in pairs(XiaPaiModuleC2S) do
    --    module = require("Network.cmd.XiaPai."..value)
    --    cmdHandler.cmdListener[module.cmd] = nil
    --end

    for key ,value in pairs(BaoZiModuleC2S) do
        module = require("Network.cmd.BaoZi."..value)
        cmdHandler.cmdListener[module.cmd] = nil
    end
end

return M