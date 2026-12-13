---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 已签到
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1022";
function M.listener(evt)
    --print("已签到");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    local sfsArray = sfsObj:GetSFSArray("items");
    msg.items = {}
    if nil ~= sfsArray then
        for i=0,sfsArray:Size()-1 do
            local time = tonumber(sfsArray:GetUtfString(i));
            table.insert(msg.items, time);
            --print(string.format("cmd:%s,time:%d",M.cmd,time));
        end
    end
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    --print(string.format("cmd:%s, code:%d",M.cmd,msg.code));
    Event.Brocast(M.cmd,msg);
end


---@param tradeType number
---@param itemId number
function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s request",M.cmd));
end
return M;