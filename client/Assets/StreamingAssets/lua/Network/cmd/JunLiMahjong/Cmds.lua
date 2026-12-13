---

--- junli majiang 协议
---
require "Network.cmd.JunLiMahjong.ModuleData"
local cmdHandler = require "Network.CmdHandler"
local M = {};
M.name = "JunLiMahjong";

local module;
function M.Add()
    for key ,value in pairs(JunLiMahjongModule) do
        module = require("Network.cmd.JunLiMahjong."..value);
        cmdHandler.cmdListener[module.cmd] = module.listener;
    end
end

function M.Remove()
    for key ,value in pairs(JunLiMahjongModule) do
        module = require("Network.cmd.JunLiMahjong."..value);
        cmdHandler.cmdListener[module.cmd] = module.listener;
    end
end

return M;