---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:小结算
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1722"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    msg.winUserId = sfsObj:GetInt("winUserId");-- 大赢家id
    msg.totalScore = sfsObj:GetInt("totalScore");--赢了多少分数
    
    msg.palyerCardInfo = {}
    local palyerCardInfo = sfsObj:GetSFSArray("palyerCardInfo");
    if nil ~= palyerCardInfo then
        for i=0,palyerCardInfo:Size()-1 do
            local items = {};
            local arrayObj = palyerCardInfo:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.cardInfo = arrayObj:GetUtfString("cardInfo");--Sting (json) 手牌id 
            items.point = arrayObj:GetInt("point");--牌的总分
            items.isZha = arrayObj:GetInt("isZha");--int   1 炸弹  0不是炸弹   
            table.insert(msg.palyerCardInfo,items)
       end
    end

    msg.resultInfo = {}
    local resultInfo = sfsObj:GetSFSArray("resultInfo");
    if nil ~= resultInfo then
        for i=0,resultInfo:Size()-1 do
            local items = {};
            local arrayObj = resultInfo:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.score = arrayObj:GetInt("score");--累计总分（用于分数栏更新）
            items.winScore = arrayObj:GetInt("winScore");--本局净赢分（正=赢, 负=输，用于ShowWin动画）
            table.insert(msg.resultInfo,items)
       end
    end

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1722 listener 小结算"..getTableString(msg))
end

return M 