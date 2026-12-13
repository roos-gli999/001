---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:俱乐部房间时 玩家分数不足  无法参与游戏的提示
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1731"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- 本局"分数不足"(发牌限制下不发牌/只观战)的玩家列表
    msg.lowScoreUsers = {}
    local arr = sfsObj:GetSFSArray("lowScoreUsers")
    if nil ~= arr then
        for i=0, arr:Size()-1 do
            local o = arr:GetSFSObject(i)
            table.insert(msg.lowScoreUsers, o:GetInt("userId"))
        end
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1731 listener 俱乐部房间时 玩家分数不足  无法参与游戏的提示"..getTableString(msg))
end

return M 