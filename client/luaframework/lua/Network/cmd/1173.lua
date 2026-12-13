--
---合并列表
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1173"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    local mergeInfo = sfsObj:GetUtfString("mergeInfo")
    if nil ~= mergeInfo then
        --mergeInfo[
        --{
        --    ownerId:  int 群主id
        --    roomSize : int  房间数量
        --    clubId  :int 俱乐部id
        --    nickName : String 群主名字
        --    club_name  :String 俱乐部名字
        --    club_icon :String  俱乐部头像
        --    commissionRrate : double 返水比列
        --    clubMergeId  :  int 合并表的id
        --    count int  人数
        --    sup_clubId int  主俱乐部
        --    sub_clubId int  副俱乐部
        --    disapply_clubId  ： 提出解散的俱乐部id  当该id》0时  如果当前俱乐部id 不符合该id  该俱乐部有审核权
        --},{...}
        msg.mergeInfo = json.decode(mergeInfo)
    end

    local mergeApplyInfo = sfsObj:GetUtfString("mergeApplyInfo")
    if nil ~= mergeApplyInfo then
        --mergeApplyInfo[
        --{
        --    ownerId:  int 群主id
        --    roomSize : int  房间数量
        --    clubId  :int 俱乐部id
        --    nickName : String 群主名字
        --    club_name  :String 俱乐部名字
        --    club_icon :String  俱乐部头像
        --
        --    clubMergeApplyId  :int 申请表id
        --    sup_clubId int  主俱乐部
        --    sub_clubId int  副俱乐部
        --    count int  人数
        --
        --},{...}
        msg.mergeApplyInfo = json.decode(mergeApplyInfo)
    end

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 当前俱乐部的id
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end

return M;