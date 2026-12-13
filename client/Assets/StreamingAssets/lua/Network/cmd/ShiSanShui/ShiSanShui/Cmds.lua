--经典梦幻
require "Network.cmd.ShiSanShui.ModuleData"
local cmdHandler = require "Network.CmdHandler"
local M = {}
M.name = "ShiSanShui"

local module
function M.Add()
    for key, value in pairs(ShiSanShuiModule) do
        module = require("Network.cmd.ShiSanShui." .. value)
        cmdHandler.cmdListener[module.cmd] = module.listener
    end
end

function M.Remove()
    for key, value in pairs(ShiSanShuiModule) do
        module = require("Network.cmd.ShiSanShui." .. value)
        cmdHandler.cmdListener[module.cmd] = nil
    end
end

return M
