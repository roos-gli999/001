--
---获取俱乐部房间默认游戏
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1158"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    msg.owner_id = sfsObj:GetInt("owner_id") --该创建人的id
    msg.defaultGameCode = sfsObj:GetBool("defaultGameCode") --false表示没有选择默认游戏 true表示已选择默认游戏
    msg.clubPost = sfsObj:GetInt("clubPost") --当前操作人的身份 0普通玩家 1 表示管理员  2表示群主
    msg.clubId = sfsObj:GetInt("clubId") --当前俱乐部id
    msg.gameCode = sfsObj:GetUtfString("gameCode") --选择了就有 没有选择则没有该字段
    msg.mergeFlag = sfsObj:GetInt("mergeFlag") --该字段可能没有 1表示副  2表示主

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;