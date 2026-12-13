---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 充值记录
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1010";
function M.listener(evt)
    --print("充值记录");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    local sfsArray = sfsObj:GetSFSArray("items");
    msg.items = {}
    if nil ~= sfsArray then
        for i=0,sfsArray:Size()-1 do
            local item = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            item.orderId = arrayObj:GetUtfString("orderId");  --订单号
            item.tradeType = arrayObj:GetInt("tradeType");  --交易类型，0->充值卡，1->微信，2->支付宝...
            item.money = arrayObj:GetInt("money");  --充值金额
            item.card = arrayObj:GetInt("card");    --获得房卡
            item.presenter = arrayObj:GetInt("presenter");  --赠送房卡
            item.time = arrayObj:GetUtfString("time");  --充值时间
            item.inviteCode = arrayObj:GetInt("inviteCode");    --邀请码
            item.status = arrayObj:GetInt("status");    --状态，0->成功，1->失败
            table.insert(msg.items, item);
            --print(string.format("cmd:%s,orderId:%s,tradeType:%d,money:%d,card:%d,presenter:%d,time:%s,inviteCode:%d,status:%d",M.cmd,item.orderId,item.tradeType,item.money,item.card,item.presenter,item.time,item.inviteCode,item.status));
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