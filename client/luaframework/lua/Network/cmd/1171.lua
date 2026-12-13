--
---合并审核
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1171"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg ~= nil and errMsg ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
        else
            local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
        end
    end

    local repeatMember = sfsObj:GetUtfString("repeatMember") --  重复成员的id组    该字段可能不返回
    if nil ~= repeatMember and "" ~= repeatMember then -- 桥接层缺字段返回""，需排除空串防 json.decode 崩溃
        --repeatMember 数据示列[
        --{
        --    userId: int 冲突成员id
        --},{...}
        --]
        msg.repeatMember = json.decode(repeatMember)
    end
    Event.Brocast(M.cmd,msg)
end

function M.request(clubMergeApplyId,sup_clubId,sub_clubId,status)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubMergeApplyId",clubMergeApplyId) -- 合并申请表id
    sfsObj:PutInt("sup_clubId",sup_clubId) -- 主俱乐部
    sfsObj:PutInt("sub_clubId",sub_clubId) -- 副俱乐部
    sfsObj:PutInt("status",status) -- 状态 1  同意 2拒绝
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end

return M;