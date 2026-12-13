--
---获取俱乐部抽水记录
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1159"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    msg.clubId = sfsObj:GetInt("clubId") --俱乐部 id

    local RESULT = sfsObj:GetUtfString("RESULT") --  抽水
    if nil ~= RESULT then
        --RESULT[
        --{
        --    modifyInfo : int  抽水额度
        --    beanId :   int   被抽水玩家id
        --    nickName  : String  被抽水玩家名称
        --    modifyUserId ：  int  操作人id  0为系统
        --    modifyNickName : String 操作人名字
        --    beforeModify ： long  之前的分数
        --    afterModify  :  long  之后的分数
        --    modifyTime ：  String 具体时间
        --    roomId : Stirng  房间号
        --},{.....}
        --]
        msg.RESULT = json.decode(RESULT)
    end

    msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId,pageNo)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    sfsObj:PutInt("pageNo",pageNo) -- 第几页的数据  0为第一页
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;