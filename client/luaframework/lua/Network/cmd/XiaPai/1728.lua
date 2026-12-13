---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:加入房间
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1728"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    msg.lastStepTime = sfsObj:GetLong("lastStepTime")              --毫秒时间戳,最后一步的时间（即当前操作人被选中的开始时间）
    msg.currentTime = sfsObj:GetLong("currentTime")              --服务器当前时间
    msg.roomStauts = sfsObj:GetInt("roomStauts")              --当前房间状态 参照上面  房间状态字段
    msg.callUserId = sfsObj:GetInt("callUserId")              --游戏中加入时，该一轮最开始的叫牌人
    msg.doUserId = sfsObj:GetInt("doUserId")              --游戏中加入时，当前叫牌人的id
    msg.doScore = sfsObj:GetInt("doScore")              --跟多少分

    msg.info_card = {}
    local info_card = sfsObj:GetSFSArray("info_card");
    if nil ~= info_card then
        for i=0,info_card:Size()-1 do
            local items = {};
            local arrayObj = info_card:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.handCardSize = arrayObj:GetInt("handCardSize");--牌的长度
            items.isDisCard = arrayObj:GetBool("isDisCard");--是否已经弃牌了  true 是的 false 不是
            items.mingCardInfo = arrayObj:GetUtfString("mingCardInfo");--在线状态:0在线,1离线
            items.handCards = arrayObj:GetUtfString("handCards");--自己的牌信息
            items.point = arrayObj:GetInt("point");--int 玩家手牌总点数
            table.insert(msg.info_card,items)
       end
    end

    -- local roundStageInfo = sfsObj:GetSFSObject("roundStageInfo")                        --回合阶段信息(参见数据结构示例)
    -- msg.roundStageInfo = {}
    -- if nil ~= roundStageInfo then
    --     msg.roundStageInfo.roundStage = roundStageInfo:GetInt("roundStage")          -- // 回合阶段:0-未定义,1-准备,2-定庄,3-发牌,4-下注,5-开牌,6-结算
    --     msg.roundStageInfo.countdown = roundStageInfo:GetInt("countdown")               -- // 倒计时
    -- end

    msg.calc_info = {}
    local calc_info = sfsObj:GetSFSObject("calc_info");
    if nil ~= calc_info then
        msg.calc_info.winUserId = calc_info:GetInt("winUserId");-- 大赢家id
        msg.calc_info.totalScore = calc_info:GetInt("totalScore");--赢了多少分数
        
        msg.calc_info.palyerCardInfo = {}
        local palyerCardInfo = calc_info:GetSFSArray("palyerCardInfo");
        if nil ~= palyerCardInfo then
            for i=0,palyerCardInfo:Size()-1 do
                local items = {};
                local arrayObj = palyerCardInfo:GetSFSObject(i);
                items.userId = arrayObj:GetInt("userId");--玩家id
                items.cardInfo = arrayObj:GetUtfString("cardInfo");--Sting (json) 手牌id 
                items.point = arrayObj:GetInt("point");--牌的总分
                items.isZha = arrayObj:GetInt("isZha");--int   1 炸弹  0不是炸弹   
                table.insert(msg.calc_info.palyerCardInfo,items)
           end
        end

        msg.calc_info.resultInfo = {}
        local resultInfo = calc_info:GetSFSArray("resultInfo");
        if nil ~= resultInfo then
            for i=0,resultInfo:Size()-1 do
                local items = {};
                local arrayObj = resultInfo:GetSFSObject(i);
                items.userId = arrayObj:GetInt("userId");--玩家id
                items.score = arrayObj:GetInt("score");--输多少   int
                table.insert(msg.calc_info.resultInfo,items)
           end
        end
    end

    msg.betInfoArr = {}
    local betInfoArr = sfsObj:GetSFSArray("betInfoArr");
    if nil ~= betInfoArr then
        for i=0,betInfoArr:Size()-1 do
            local items = {};
            local arrayObj = betInfoArr:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.totalBetNum = arrayObj:GetInt("totalBetNum");--阶段总投注
            -- local betInfo = arrayObj:GetUtfString("betInfo")               -- 当前房间的投注信息  （结算和游戏中推送）
            -- if nil ~= betInfo then
            --     -- betInfo  ：投注详细   String (json)
            --     -- betInfo  [
            --     --     {   
            --     --     1 : 1  int 为第几轮  
            --     --     score  ： int 该轮的投注额度
            --     --     },
            --     --     {
            --     --     2 : 2  int 为第几轮  
            --     --     score  ： int 该轮的投注额度

            --     --     }
            --     -- ]
            --     msg.betInfoArr.betInfo = json.decode(betInfo)
            -- end
            items.betInfo = {}
            local betInfo = arrayObj:GetSFSArray("betInfo")
            if nil ~= betInfo then
                for i=0,betInfo:Size()-1 do
                    local items2 = {};
                    local arrayObj2 = betInfo:GetSFSObject(i);
                    items2.score = arrayObj2:GetInt("score");           --int 该轮的投注额度
                    table.insert(items.betInfo,items2)
                end
            end
            table.insert(msg.betInfoArr,items)
       end
    end

    msg.calculatedTime = sfsObj:GetLong("calculatedTime")              --当前结算开始的时间   游戏结算时收到 用来计算当前时间和这个时间 还有多少秒 开始下一局

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1728 listener 加入房间"..getTableString(msg))
end

return M 