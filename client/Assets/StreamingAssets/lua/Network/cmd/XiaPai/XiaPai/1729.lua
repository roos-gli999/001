---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:广播玩家游戏分数
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1729"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end
    
    msg.scoreInfo = {}
    local scoreInfo = sfsObj:GetSFSArray("scoreInfo");
    if nil ~= scoreInfo then
        for i=0,scoreInfo:Size()-1 do
            local items = {};
            local arrayObj = scoreInfo:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.score = arrayObj:GetInt("score");--谁的当前分数
            table.insert(msg.scoreInfo,items)
       end
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1729 listener 广播玩家游戏分数"..getTableString(msg))
end

return M 