--
---获取俱乐部分数统计
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1157"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    local totalDownScoreArr = sfsObj:GetSFSArray("totalDownScoreArr")   --当前俱乐部最近七天的总下分
    msg.totalDownScoreArr = {}
    if nil ~= totalDownScoreArr then
        for i = 0, totalDownScoreArr:Size() - 1 do
            table.insert(msg.totalDownScoreArr, totalDownScoreArr:GetInt(i))
        end
    end

    local totalUpScoreArr = sfsObj:GetSFSArray("totalUpScoreArr")   --当前俱乐部最近七天的总上分
    msg.totalUpScoreArr = {}
    if nil ~= totalUpScoreArr then
        for i = 0, totalUpScoreArr:Size() - 1 do
            table.insert(msg.totalUpScoreArr, totalUpScoreArr:GetInt(i))
        end
    end

    local totalWaterArr = sfsObj:GetSFSArray("totalWaterArr")   --当前俱乐部七天总抽水
    msg.totalWaterArr = {}
    if nil ~= totalWaterArr then
        for i = 0, totalWaterArr:Size() - 1 do
            table.insert(msg.totalWaterArr, totalWaterArr:GetInt(i))
        end
    end

    msg.clubId = sfsObj:GetInt("clubId") --俱乐部 id
    msg.totalBalance = sfsObj:GetLong("totalBalance") --总余额
    msg.totalScore = sfsObj:GetLong("totalScore") --总积分
    msg.totalNegativeScore = sfsObj:GetLong("totalNegativeScore") --总负分

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;