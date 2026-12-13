--
---7俱乐部代理提取记录
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1142"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local extractRecord = sfsObj:GetUtfString("extractRecord")
    if extractRecord ~= nil and extractRecord ~= "" then
        local ok, dec = pcall(json.decode, extractRecord)
        if ok then msg.extractRecord = dec end
    end
    -- 返佣统计(近7天)：每日返佣入账明细 + 近7天合计
    -- 注意：GetUtfString 在字段缺失时返回空串 "" 而非 nil，故要同时判空串
    local dailyRebate = sfsObj:GetUtfString("dailyRebate")
    if dailyRebate ~= nil and dailyRebate ~= "" then
        local ok, dec = pcall(json.decode, dailyRebate)
        if ok then msg.dailyRebate = dec end
    end
    msg.totalRebate7d = sfsObj:GetLong("totalRebate7d")
    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId)
    --sfsObj:PutInt("proxyId",proxyId)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;