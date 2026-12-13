---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 聊天
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1017";
function M.listener(evt)
    --print("聊天");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd,msg);
end

---@param type number
---@param content string
function M.request(type, content)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("msgType",type); -- 1->固定聊天内容，2->自定义聊天内容，3->表情，4->语音，5->正在说话
    sfsObj:PutUtfString("msg",content); -- 聊天内容，客户端传什么，服务器就转发什么
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s, type:%d, content:%s",M.cmd,type,content));
end
return M;