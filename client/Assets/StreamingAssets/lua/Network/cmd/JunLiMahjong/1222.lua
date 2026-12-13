---
--- 通知所有人有人准备
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1222"

function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    msg.readyInfo = {};
    local sfsArray = sfsObj:GetSFSArray("readyInfo");
    if nil ~= sfsArray then
        for i = 0,sfsArray:Size()-1 do
            local item = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            item.userId = arrayObj:GetInt("userId");
            item.status = arrayObj:GetInt("status");
            item.onlineStatus = arrayObj:GetInt("onlineStatus");
            table.insert(msg.readyInfo,item);
        end
    end
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errDefine.idToContent(msg.code)}) 
    end
    Event.Brocast(M.cmd,msg);
end
return M;