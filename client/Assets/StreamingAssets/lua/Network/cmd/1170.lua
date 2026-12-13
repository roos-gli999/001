--
---合并申请
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1170"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg ~= nil and errMsg ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
        else
            local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
        end
    end

    Event.Brocast(M.cmd,msg)
end

function M.request(currentClubId, otherClubId, applyType)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("currentClubId", currentClubId) -- 当前的俱乐部id
    sfsObj:PutInt("otherClubId", otherClubId) -- 其他俱乐部的id
    sfsObj:PutInt("applyType", applyType) -- 申请类型  0表示申请加入 1表示申请解散
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd, extensionRequest);
end
return M;