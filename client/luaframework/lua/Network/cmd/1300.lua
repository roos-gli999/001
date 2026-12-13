--
--- Info:club room list
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1300"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    local customerServiceList = sfsObj:GetSFSArray("customerServiceList")
    msg.customerServiceList = {}
    if nil ~= customerServiceList then
        for i = 0, customerServiceList:Size()-1 do
            local tab = {}
            local arrayObj = customerServiceList:GetSFSObject(i);
            tab.serviceNumber = arrayObj:GetUtfString("serviceNumber")
            tab.servicerType = arrayObj:GetInt("servicerType")
            table.insert(msg.customerServiceList,tab)
        end
    end

    Event.Brocast(M.cmd,msg)
end


function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M 