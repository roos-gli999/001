---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 充值
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1020";
function M.listener(evt)
    --print("充值");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    msg.orderId = sfsObj:GetUtfString("orderId");
    msg.ip = sfsObj:GetUtfString("ip");
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local tableHelper = require "Util.TableHelper";
    print(string.format("cmd:%s,msg:%s",M.cmd,tableHelper.table_2_str(msg)));
    --print(string.format("cmd:%s, code:%d, orderId:%s",M.cmd,msg.code,msg.orderId));
    Event.Brocast(M.cmd,msg);
end


---@param tradeType number
---@param itemId number
function M.request(tradeType, itemId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("tradeType",tradeType);   --交易类型，0->充值卡，1->微信，2->支付宝...
    sfsObj:PutInt("itemId",itemId); --商品Id
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s request, tradeType:%d, itemId:%s",M.cmd,tradeType,itemId));
end
return M;