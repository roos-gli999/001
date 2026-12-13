--
--- Info: club apply info
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1500"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- msg.status = sfsObj:GetInt("status")                        --0代表无，1代表有
    --msg.countMumber = sfsObj:GetInt("countMumber")
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    --local enentSet = sfsObj:GetUtfString("enentSet")
    --if nil ~= enentSet then
    --    --CLUB_MANGE_MESSAGE  :String  俱乐部申请通知 一般管理员才会有
    --    --CLUB_USER_SCORE_MESSAGAE  : string 俱乐部玩家的分数通知 俱乐部玩家会有
    --    msg.enentSet = json.decode(enentSet)
    --end

    local sfsArray = sfsObj:GetSFSArray("enentSet");
    msg.enentSet = {}
    if nil ~= sfsArray then
        for i=0,sfsArray:Size()-1 do
            local item = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            item.event = arrayObj:GetUtfString("event");
            table.insert(msg.enentSet, item);
          end
    end

    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;