---
--- 十三水：俱乐部房【发牌限制】下分数不足、本局不发牌只观战的玩家名单
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3735"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    -- 本局"分数不足"(发牌限制下不发牌/只观战)的玩家列表
    msg.lowScoreUsers = {}
    local arr = sfsObj:GetSFSArray("lowScoreUsers")
    if nil ~= arr then
        for i = 0, arr:Size() - 1 do
            local o = arr:GetSFSObject(i)
            table.insert(msg.lowScoreUsers, o:GetInt("userId"))
        end
    end

    Event.Brocast(M.cmd, msg)
    UnityEditorLog("3735 listener 十三水分数不足名单 " .. getTableString(msg))
end

return M
