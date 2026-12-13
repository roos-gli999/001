--
--- 获取房间号 获取房间编号和令牌
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1126"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg ~= nil and errMsg ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg})
        else
            local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
        end
    end
    msg.roomId = sfsObj:GetUtfString("roomId");
    msg.roomToken = sfsObj:GetUtfString("roomToken");
    if sfsObj:ContainsKey("gameCode") then
        msg.gameCode = sfsObj:GetUtfString("gameCode")
    end
    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId,roomSoleId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId)
    sfsObj:PutUtfString("roomSoleId", roomSoleId)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;