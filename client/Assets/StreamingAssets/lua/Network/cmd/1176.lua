--
---修改合并比率
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1176"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    Event.Brocast(M.cmd,msg)
end

function M.request(clubMergeId, sup_clubId,sub_clubId, is_delegate)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubMergeId", clubMergeId) -- 当前俱乐部的id
    sfsObj:PutInt("sup_clubId", sup_clubId)--主俱乐部
    sfsObj:PutInt("sub_clubId", sub_clubId)--副俱乐部
    sfsObj:PutInt("is_delegate", is_delegate)--0代表关闭 1代表开启
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd, extensionRequest);
end

return M;