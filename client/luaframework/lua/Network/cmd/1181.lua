--
---获取俱乐部合并的俱乐部id
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1181"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    --msg.subClubIds = {}
    --local subClubIds = sfsObj:GetIntArray("subClubIds")
    --if nil ~= subClubIds then
    --    for i = 0,subClubIds.Length - 1 do
    --        table.insert(msg.subClubIds,subClubIds[i])
    --    end
    --end

    msg.result = {}
    local result = sfsObj:GetUtfString("result")
    if nil ~= result then
        msg.result = json.decode(result)
    end

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId, toUserId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId", clubId) -- 当前俱乐部的id
    if nil ~= toUserId then
        sfsObj:PutInt("toUserId", toUserId)
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end

return M;