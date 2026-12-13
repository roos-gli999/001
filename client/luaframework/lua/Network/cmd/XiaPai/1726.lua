---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:断线重连
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1726"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end
    msg.status = sfsObj:GetInt("status")              --用户状态：0初始化，1准备，2战斗
    msg.roomStatus = sfsObj:GetInt("roomStatus")              --房间状态：0-初始化，1-准备，2-游戏中，3-结算，4-结束
    
    local info_room = sfsObj:GetSFSObject("info_room")                        --房间信息(参照数据结构示例)
    msg.info_room = {}
    if nil ~= info_room then
        msg.info_room.roomId = info_room:GetUtfString("roomId")          -- String 房间号
        msg.info_room.roomToken = info_room:GetUtfString("roomToken")          -- String 房间令牌
        msg.info_room.roomType = info_room:GetInt("roomType")               -- int 房间类型：0-大厅，1-俱乐部房间
        msg.info_room.roomStatus = info_room:GetInt("roomStatus")               -- int  房间状态：0-初始化，1-准备，2-游戏中，3-结算，4-结束
        msg.info_room.owner = info_room:GetInt("owner")               -- int  房主的ID
        msg.info_room.currentBaNo = info_room:GetInt("currentBaNo")               -- int  当前把数
        msg.info_room.ruleInfo = {}
        local ruleInfo = info_room:GetUtfString("ruleInfo")               -- String(Json)  规则信息(参考下文示例)
        if nil ~= ruleInfo then
            -- 房间规则示例:
            -- {
            --     "baNum":0,
            --     "bankType":1,
            --     "maxBet":200
            --    
            -- }
            msg.info_room.ruleInfo = json.decode(ruleInfo)
        end

        msg.info_room.playerInfo = {}
        local playerInfo = info_room:GetSFSArray("playerInfo");
        if nil ~= playerInfo then
            for i=0,playerInfo:Size()-1 do
                local items = {};
                local arrayObj = playerInfo:GetSFSObject(i);
                items.nickName = arrayObj:GetUtfString("nickName");--昵称,
                items.userId = arrayObj:GetInt("userId");--玩家id
                items.icon = arrayObj:GetUtfString("icon");--玩家头像url
                items.sitDownIndex = arrayObj:GetInt("sitDownIndex");--坐标下标
                -- items.identity = arrayObj:GetInt("identity");--0未定义，1庄家
                -- items.score = arrayObj:GetLong("score");--分数
                items.score = arrayObj:GetInt("score");--分数
                items.status = arrayObj:GetInt("status");--玩家状态：0初始化，1准备，2战斗中
                items.onlineStatus = arrayObj:GetInt("onlineStatus");--在线状态:0在线,1离线
                table.insert(msg.info_room.playerInfo,items)
           end
        end
        msg.info_room.displayRoomId = info_room:GetUtfString("displayRoomId") --显示用房间号(6位纯数字)
        msg.info_room.clubId = info_room:GetInt("clubId") --俱乐部id  0代表没有
        msg.info_room.roomClubId = info_room:GetInt("roomClubId") --当前房间的俱乐部
    end

    msg.currentBaNo = sfsObj:GetInt("currentBaNo")              --当前房间把数
    msg.lastStepTime = sfsObj:GetLong("lastStepTime")              --最后一步执行的时间
    msg.currentTime = sfsObj:GetLong("currentTime")              --服务器当前时间
    msg.callUserId = sfsObj:GetInt("callUserId")              --叫牌人 房间进入游戏状态时推送
    msg.doUserId = sfsObj:GetInt("doUserId")              --操作人 房间进入游戏状态时推送
    msg.doScore = sfsObj:GetInt("doScore")              --跟多少分

    msg.info_card = {}
    local info_card = sfsObj:GetSFSArray("info_card");
    if nil ~= info_card then
        for i=0,info_card:Size()-1 do
            local items = {};
            local arrayObj = info_card:GetSFSObject(i);
            items.totalBetNum = arrayObj:GetInt("totalBetNum");--int 总下注
            items.userId = arrayObj:GetInt("userId");--int 哪个玩家
            items.handCardSize = arrayObj:GetInt("handCardSize");--牌的长度
            items.isDisCard = arrayObj:GetBool("isDisCard");--是否已经弃牌了  true 是的 false 不是
            items.mingCardInfo = arrayObj:GetUtfString("mingCardInfo");--在线状态:0在线,1离线
            items.handCards = arrayObj:GetUtfString("handCards");--自己的牌信息
            items.point = arrayObj:GetInt("point");--int 玩家手牌总点数
            items.revealed = arrayObj:GetBool("revealed");--是否已搓/已开牌
            table.insert(msg.info_card,items)
       end
    end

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
            items.userId = arrayObj:GetInt("userId");           --玩家id
            items.totalBetNum = arrayObj:GetInt("totalBetNum");       --阶段总投注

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
            --     items.betInfo = json.decode(betInfo)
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
    msg.advanceDirCard = sfsObj:GetInt("advanceDirCard") --下一个操作人是否已经申请提前弃牌 true 表示该重连玩家已申请提前弃牌 不要显示弃牌和投注选项   false表示没有申请 一切照旧  具体参照1733协议
    msg.clubId = sfsObj:GetInt("clubId") --俱乐部id  0代表没有


    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1726 listener 断线重连"..getTableString(msg))
end

function M.request(roomId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    if roomId ~= nil and tostring(roomId) ~= "" then
        sfsObj:PutUtfString("roomId", tostring(roomId))
    end
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1726 request 断线重连 roomId=" .. tostring(roomId))
end
return M 