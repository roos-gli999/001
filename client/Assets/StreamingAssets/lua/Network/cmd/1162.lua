--
---刷新当前所在俱乐部分数信息
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1162"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    msg.gold = sfsObj:GetLong("gold")              --玩家所在俱乐部实时货币
    msg.diamond = sfsObj:GetLong("diamond")              --用户自身砖石信息房卡
    msg.totalFund = sfsObj:GetLong("totalFund")              --俱乐部总返佣
    msg.totalExtract = sfsObj:GetLong("totalExtract")              --俱乐部总提取
    msg.fund = sfsObj:GetLong("fund")              --返佣余额

    msg.toUserId = sfsObj:GetInt("toUserId")        --

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId,toUserId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    if nil ~= clubId then
        sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    end
    if nil ~= toUserId then
        sfsObj:PutInt("toUserId",toUserId) -- 其他玩家的id 可以不传 传就是返回其他玩家的物品数据
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;