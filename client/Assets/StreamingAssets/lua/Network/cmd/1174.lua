--
---关联成员信息
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1174"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    local items = sfsObj:GetUtfString("items")
    if nil ~= items then
        --[
        --{
        --“id”:id   //俱乐部成员玩家id
        --“head”:head  //俱乐部成员玩家头像
        --“nickName”:tom  //俱乐部成员玩家昵称
        --“cmid”:100 //俱乐部成员表id
        --“position”: 2  //俱乐部成员在俱乐部位置(2:群主，1.管理员，0.普通成员)s
        --gold  : long 俱乐部成员金币
        --},
        --{}..]
        msg.items = json.decode(items)
    end

    msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId, toUserId, pageNo,sub_clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId", clubId) -- 当前俱乐部的id
    if nil ~= toUserId then
        sfsObj:PutInt("toUserId", toUserId)
    end
    sfsObj:PutInt("pageNo", pageNo)
    sfsObj:PutInt("sub_clubId", sub_clubId)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end

return M;