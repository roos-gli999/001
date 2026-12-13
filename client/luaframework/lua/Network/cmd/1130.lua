--
---给俱乐部成员上金币
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1130"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        -- 优先显示服务端返回的具体原因(如"不能给自己上分"/"您的分数不足")
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    msg.selfGold = sfsObj:GetInt("selfGold")   -- 操作者(自己)上下分后的最新积分

    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(goodsType,goodsNum,clubId,userId,isSupClubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("goodsType",goodsType)
    sfsObj:PutInt("goodsNum",goodsNum)
    sfsObj:PutInt("clubId",clubId)
    sfsObj:PutInt("userId",userId)
    sfsObj:PutInt("isSupClubId",isSupClubId)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;