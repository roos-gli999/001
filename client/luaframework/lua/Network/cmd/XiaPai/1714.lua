---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:每一轮发一张名牌广播房间的方式
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1714"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end

    msg.fapaiInfo = {}
    local fapaiInfo = sfsObj:GetSFSArray("fapaiInfo");
    if nil ~= fapaiInfo then
        for i=0,fapaiInfo:Size()-1 do
            local items = {};
            local arrayObj = fapaiInfo:GetSFSObject(i);
            items.userId = arrayObj:GetInt("userId");--int 发牌人id
            items.handCardsNum = arrayObj:GetInt("handCardsNum");--int  手牌长度
            items.handCardsInfo = arrayObj:GetUtfString("handCardsInfo");--String 401
            items.point = arrayObj:GetInt("point");--手牌的总点数
            table.insert(msg.fapaiInfo,items)
       end
    end

    msg.currentBaNo = sfsObj:GetInt("currentBaNo")    --当前第几把
    msg.handCardsInfo = sfsObj:GetUtfString("handCardsInfo")    --牌的id值
    
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1714 listener 每一轮发一张名牌广播房间的方式"..getTableString(msg))
end

return M 