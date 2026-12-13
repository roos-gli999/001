--
---4俱乐部代理返水统计
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1133"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    msg.totalProfit = sfsObj:GetLong("totalProfit") --总盈利
    msg.notExtract = sfsObj:GetLong("notExtract") --未提取
    msg.totalCommission = sfsObj:GetLong("totalCommission") --总返佣
    msg.totalWaterFee = sfsObj:GetLong("totalWaterFee") --总抽水
    msg.totalExtract = sfsObj:GetLong("totalExtract") --总提取

    local clubProxyWaterList = sfsObj:GetUtfString("clubProxyWaterList")
    if nil ~= clubProxyWaterList then
        msg.clubProxyWaterList = json.decode(clubProxyWaterList)
    end
    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;