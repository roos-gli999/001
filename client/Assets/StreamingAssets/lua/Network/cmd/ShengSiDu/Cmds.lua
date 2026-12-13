---

--- junli majiang 协议
---
require "Network.cmd.ShengSiDu.ModuleData"
local cmdHandler = require "Network.CmdHandler"
local M = {};
M.name = "ShengSiDu";

local module;
function M.Add()
    for key ,value in pairs(ShenSiDuModule) do
        module = require("Network.cmd.ShengSiDu."..value);
        cmdHandler.cmdListener[module.cmd] = module.listener;
    end
end

function M.Remove()
    for key ,value in pairs(ShenSiDuModule) do
        module = require("Network.cmd.ShengSiDu."..value);
        cmdHandler.cmdListener[module.cmd] = nil;
    end
end

return M;