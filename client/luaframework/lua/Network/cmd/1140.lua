--
---给俱乐部成员上金币
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1140"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local RESULT = sfsObj:GetUtfString("RESULT")
    if nil ~= RESULT then
        --RESULT 数据示列[
        --    {
        --        modifyInfo :  long 修改的额度
        --        beanId :   int  修改的玩家
        --        toUserName：String  修改玩家的名字
        --    modifyUserId  ： 操作人 int
        --    modifyNickName ： 操作人的名字 string
        --        modifyTime  :  操作时间 String
        --        beforeModify  :  long  修改前的额度
        --
        --        },{
        --    ......
        --    }
        --]
        msg.recordList = json.decode(RESULT)
    end

    msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(goodsType,clubId,isUpScore,pageNo,isSubClub)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("goodsType",goodsType)
    sfsObj:PutInt("clubId",clubId)
    sfsObj:PutInt("isUpScore",isUpScore)
    sfsObj:PutInt("pageNo",pageNo)
    if nil ~= isSubClub then --是否查看副俱乐部上下分记录  不传或者0 表示查看自己俱乐部的    其他值表示所有副俱乐部的上下分记录
        sfsObj:PutInt("isSubClub", isSubClub)
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;