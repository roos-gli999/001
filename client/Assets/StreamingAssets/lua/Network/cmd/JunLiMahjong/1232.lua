---
--- 房间所有人收到出牌人打出的行为。

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1232";

function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.cardNo = sfsObj:GetInt("cardNo");
    msg.fromUserId = sfsObj:GetInt("fromUserId");
    msg.actionId = sfsObj:GetInt("actionId");
    msg.actionType = sfsObj:GetInt("actionType");
    msg.playerUserId = sfsObj:GetInt("playerUserId");
    msg.tobeCardIds = sfsObj:GetUtfString("tobeCardIds");
    msg.tobeCards = sfsObj:GetUtfString("tobeCards");
    msg.cardId = sfsObj:GetInt("cardId");
    msg.autoRun = sfsObj:GetBool("autoRun");
    msg.isZimo = sfsObj:GetBool("isZimo");
    msg.gangKaiHua = sfsObj:GetBool("gangKaiHua");
    msg.huaShangKaiHua = sfsObj:GetBool("huaShangKaiHua");
    msg.haiDiLaoYue = sfsObj:GetBool("haiDiLaoYue");
    Event.Brocast(M.cmd,msg);
end
return M;