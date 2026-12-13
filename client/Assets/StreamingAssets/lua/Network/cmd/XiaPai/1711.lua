---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:广播房间游戏开始
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1711"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end

    msg.RESULT = {}
    local RESULT = sfsObj:GetSFSArray("RESULT");
    if nil ~= RESULT then
        for i=0,RESULT:Size()-1 do
            local items = {};
            local arrayObj = RESULT:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.difen = arrayObj:GetInt("difen");--下了多少分
            items.score = arrayObj:GetInt("score");--自己身上还剩下的分数
            table.insert(msg.RESULT,items)
       end
    end

    msg.currentBaNo = sfsObj:GetInt("currentBaNo")--当前第几把

    msg.banUserArr = {}
    local banUserArr = sfsObj:GetSFSArray("banUserArr");
    if nil ~= banUserArr then
        for i=0,banUserArr:Size()-1 do
            local items = {};
            local arrayObj = banUserArr:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            table.insert(msg.banUserArr,items)
        end
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1711 listener 广播房间游戏开始"..getTableString(msg))
end

return M 