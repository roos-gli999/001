---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 获取充值列表信息
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"


local M = {};
M.cmd = "1009";
function M.listener(evt)
    --print("获取充值列表信息");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    local sfsArray = sfsObj:GetSFSArray("items");
    if nil ~= sfsArray then
        for i=0,sfsArray:Size()-1 do
            local item = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            item.typeId = arrayObj:GetInt("typeId");
            item.money = arrayObj:GetInt("money");
            item.card = arrayObj:GetInt("card");
            item.presenter = arrayObj:GetInt("presenter");
            table.insert(msg, item);
            --print(string.format("cmd:%s,typeId:%d,money:%d,card:%d,presenter:%d",M.cmd,item.typeId,item.money,item.card,item.presenter));
        end
    end
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd,msg);
end

function M.request()
    --print("cmd:"..M.cmd)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s request",M.cmd));

end
return M;