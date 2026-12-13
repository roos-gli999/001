--
--- Info:club info
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1105"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    msg.size = sfsObj:GetInt("size")       --俱乐部成员的数量
    msg.clubName = sfsObj:GetUtfString("clubName");   --俱乐部名称
    msg.clubId = sfsObj:GetInt("clubId")       --俱乐部id
    msg.ownerName = sfsObj:GetUtfString("ownerName");   --群主
    msg.ownerNickName = sfsObj:GetUtfString("ownerNickName");   --创建者的昵称
    msg.clubInfo = sfsObj:GetUtfString("clubInfo");   --俱乐部介绍
    msg.ownerId = sfsObj:GetInt("ownerId")       --群主id
    --msg.clubDiamond = sfsObj:GetLong("clubDiamond")       --俱乐部房卡

    msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    msg.mergeFlag = sfsObj:GetInt("mergeFlag")       --该字段可能没有 1表示副  2表示主
    msg.clubPost = sfsObj:GetInt("clubPost")         --当前用户在本俱乐部的职位(2群主/1管理员/0成员)，服务端权威值

    local memberList = sfsObj:GetSFSArray("items")       --member list
    msg.memberList = {}
    if nil ~= memberList then
        UnityEditorLog(string.format("-----1105  memberList---->>:%s",getTableString(memberList)))
        for i = 0, memberList:Size()-1 do
            local tab = {}
            local arrayObj = memberList:GetSFSObject(i);
            tab.id = arrayObj:GetInt("id")              --俱乐部成员玩家id
            tab.head = arrayObj:GetUtfString("head")    --俱乐部成员玩家头像
            tab.nickName = arrayObj:GetUtfString("nickName")    --俱乐部成员玩家昵称
            tab.cmid = arrayObj:GetInt("cmid")              --俱乐部成员表id
            tab.position = arrayObj:GetInt("position")              --俱乐部成员在俱乐部位置(2:群主，1.管理员，0.普通成员)s
            tab.gold = arrayObj:GetLong("gold")    --long 俱乐部成员金币
            table.insert(msg.memberList,tab)
        end
    end

    msg.defaultGameCode = sfsObj:GetBool("defaultGameCode")       -- 当前默认选择的游戏 false 如果没有弹出选择框 无法进入俱乐部  true 说明已经选择了
    Event.Brocast(M.cmd,msg)
end


function M.request(clubId,pageNo)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId); -- 俱乐部id
    sfsObj:PutInt("pageNo",pageNo); -- 第几页的数据
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M 