---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 更新玩家信息
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

local M = {};
M.cmd = "1015";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    --if msg.code ~= 0 then
    --    local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    --end

    local userInfo = sfsObj:GetUtfString("userInfo")
    if nil ~= userInfo then
        --userInfo { 数据实例
        --           userName:用户账号
        --           nickName:用户昵称
        --           head:用户头像
        --           userId:用户id
        --}
        msg.userInfo = json.decode(userInfo)
    end
    Event.Brocast(M.cmd,msg);
end

function M.request(userId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("userId", userId) -- 具体用户的信息
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;