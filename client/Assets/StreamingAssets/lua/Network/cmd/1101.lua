--
--- Info: creat club
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1101"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        -- 优先显示服务端返回的具体原因(如"房卡不足，创建俱乐部需要1000张房卡")，否则回退错误码表
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    msg.clubId = sfsObj:GetInt("clubId") -- 当前创建好的俱乐部id
    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubName)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("clubName",clubName); -- club name
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
    UnityEditorLog("cmd1101 . request  ---  clubName -->" .. clubName)
end
return M;