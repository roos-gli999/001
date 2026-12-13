--
--- 确认更改俱乐部房间
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1125"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId,roomSoleId,bankerMinDou,bankerMaxDou,bankerWaterRate,roomMaxNum)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId)
    sfsObj:PutUtfString("roomSoleId", roomSoleId)
    sfsObj:PutInt("bankerMinDou",bankerMinDou)
    sfsObj:PutInt("bankerMaxDou",bankerMaxDou)
    sfsObj:PutDouble("bankerWaterRate",bankerWaterRate)
    sfsObj:PutInt("roomMaxNum",roomMaxNum)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;