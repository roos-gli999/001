
--
--- Info:member info
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1108"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local itemList = sfsObj:GetSFSArray("items")       --member list
    msg.itemList = {}
    if nil ~= itemList then
        for i = 0, itemList:Size()-1 do
            local tab = {}
            local arrayObj = itemList:GetSFSObject(i);
            tab.clubMemberId = arrayObj:GetInt("clubMemberId")              --俱乐部成员Id
            tab.position = arrayObj:GetInt("position")              --职位 2:群主,1:管理员,0:成员
            tab.card = arrayObj:GetInt("card")              --玩家房卡
            tab.playerId = arrayObj:GetInt("playerId")              --玩家Id
            tab.nickName = arrayObj:GetUtfString("nickName")    -- 昵称
            tab.head = arrayObj:GetUtfString("head")    -- 头像地址
            tab.gold = arrayObj:GetLong("gold")    -- 金币信息
            tab.waterRate = arrayObj:GetDouble("waterRate")    -- 抽水比列  (没有或者等小于于0)都不是代理
            tab.inviteCode = arrayObj:GetInt("inviteCode")    -- 代理邀请码  等小于0就是没有
            table.insert(msg.itemList,tab)
        end
    end

    --msg.applyUpScore = sfsObj:GetLong("applyUpScore") --总上分
    --msg.applyDownScore = sfsObj:GetLong("applyDownScore") --总下分
    --msg.totalGoods = sfsObj:GetLong("totalGoods") --总余额
    msg.size = sfsObj:GetInt("size") --俱乐部成员的数量

    msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    UnityEditorLog("1108 listener 俱乐部成员列表"..getTableString(msg))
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