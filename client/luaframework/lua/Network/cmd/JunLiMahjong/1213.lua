---
--- Created by Administrator.
--- DateTime: 2018/3/21 13:51
--- Info:通知其他人,有人加入了房间(接收人为房间其他人)
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1213";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    msg.sitDownIndex = sfsObj:GetInt("sitDownIndex");
    msg.nickName = sfsObj:GetUtfString("nickName");
    msg.userId = sfsObj:GetInt("userId");
    msg.icon = sfsObj:GetUtfString("icon");
    msg.status = sfsObj:GetInt("status");
    msg.score = sfsObj:GetLong("score");
    msg.sex = sfsObj:GetInt("sex");
    msg.onlineStatus = sfsObj:GetInt("onlineStatus");

    msg.longitude = sfsObj:GetUtfString("longitude");
    msg.latitude = sfsObj:GetUtfString("latitude");

    msg.ip = sfsObj:GetUtfString("ip");

    msg.ip = sfsObj:GetUtfString("ip");
    msg.chahua = sfsObj:GetInt("chahua");
    msg.trusteeship = sfsObj:GetBool("trusteeship");
    msg.tingpai = sfsObj:GetBool("tingpai");
    msg.lianzhuangTimes = sfsObj:GetInt("lianzhuangTimes");
    
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errDefine.idToContent(msg.code)}) 
    end
    Event.Brocast(M.cmd, msg);

end
return M;