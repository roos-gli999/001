--
---获取玩家在俱乐部的相关分数通知
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1153"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    msg.size = sfsObj:GetInt("size") --大概多少条

    local RESULT = sfsObj:GetUtfString("RESULT")
    if nil ~= RESULT then
        --RESULT【
        --{
        --    modifyInfo ： int >=0 为上分  为下分
        --    beanId ：int  这个玩家
        --    modifyUserId   ： int 操作人的id  如果是0则为系统操作
        --    modifyNickName ： String  操作人的名字 SYSTEM 为系统操作
        --    modifyTime ： String 具体操作的时间 2020-20-20 14:20:59
        --    beforeModify  : int 被操作之前的 分数
        --    afterModify ： int  被操作之后的 分数
        --    }，{，，，}
        --】
        msg.RESULT = json.decode(RESULT)
    end
    Event.Brocast(M.cmd,msg)
end

function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;