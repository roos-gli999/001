---
--- Created by Administrator.
--- DateTime: 2018/5/7 14:44
--- Des: 任务配表
---
require "Common.GameEvent"
local Event = require "events"



local M = {}

local _tbl = {    --ID,描述,名称,
    {Id=1,TypeId = "3",Title="签到有奖",Desc="每日签到送房卡1张",TotalCounts = 1,Func = function () Event.Brocast(GameEvent.MissionSignIn,{}) end},
    {Id=2,TypeId = "3",Title="分享有奖",Desc="每日分享到朋友圈送房卡1张",TotalCounts = 1,Func = function() print("MissionFunc2") end},
    {Id=3,TypeId = "3",Title="任意开放10次",Desc="赠送房卡2张",TotalCounts = 10,Reve = function(id) local cmd_1024 = require "Network.cmd.1024";cmd_1024.request(id); end},
    {Id=4,TypeId = "3",Title="任意加入好友游戏10次",Desc="赠送房卡2张",TotalCounts = 10,Reve = function (id)local cmd_1024 = require "Network.cmd.1024";cmd_1024.request(id) end},
}

local _idTbl = {}

for _, v in ipairs(_tbl) do
    _idTbl[v.Id] = v
end

function M.IdToMission(id)
    return _idTbl[id]
end

return M