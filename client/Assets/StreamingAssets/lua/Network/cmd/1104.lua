--
--- Info:club apply
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1104"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local applyList = sfsObj:GetSFSArray("items")       
    msg.applyList = {}
    if nil ~= applyList then
        for i = 0, applyList:Size()-1 do
            local tab = {}
            local arrayObj = applyList:GetSFSObject(i);
            tab.status = arrayObj:GetInt("status")              --status申请状态(0申请中,1申请通过,2申请被拒绝)
            tab.nickName = arrayObj:GetUtfString("nickName")    
            tab.clubName = arrayObj:GetUtfString("clubName")    
            tab.createTime = arrayObj:GetUtfString("createTime") 
            tab.applyId = arrayObj:GetInt("applyId")
            tab.clubId = arrayObj:GetInt("clubId")   
            tab.playerId = arrayObj:GetInt("playerId") 
            tab.messageType = arrayObj:GetInt("messageType")
            table.insert(msg.applyList,tab)
        end
    end
    Event.Brocast(M.cmd,msg)
end

function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M 