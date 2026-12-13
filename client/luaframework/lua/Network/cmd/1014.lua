---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Des: 任务列表
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1014";
function M.listener(evt)
    --print("任务列表");
    local tblHelper = require "Util.TableHelper";
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    local sfsArray = sfsObj:GetSFSArray("items");
    msg.items = {}
    if nil ~= sfsArray then
        for i=0,sfsArray:Size()-1 do
            local item = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            item.id = arrayObj:GetInt("id");  --任务id
            item.title = arrayObj:GetUtfString("title");  --任务标题
            item.content = arrayObj:GetUtfString("content");  --任务内容
            item.type = arrayObj:GetInt("type"); --任务类型，1主线任务，2支线任务，3日常任务，4周任务，5公会/俱乐部任务
            item.status = arrayObj:GetInt("status");    --任务状态，0--未完成，1-已完成
            item.receive = arrayObj:GetInt("receive");  --附件（奖励）0未领取，1已领取
            item.progressBar = arrayObj:GetUtfString("progressBar");  --进度，例如：0/5，2/5，1/1
            --local sfsArrayAnnex = arrayObj:GetSFSArray("annex");
            item.annex = {};
            --for j=0,sfsArrayAnnex:Size()-1 do
            --    local annex = {};
            --    local arrayAnnexObj = sfsArrayAnnex:GetSFSObject(j);
            --    annex.id = arrayAnnexObj:GetInt("id");  --附件id 1房卡,2金币,3房卡
            --    annex.count = arrayAnnexObj:GetInt("count");  --奖励数量
            --    table.insert(item.annex, annex);
            --end
            table.insert(msg.items, item);
        end
    end
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    --print(string.format("cmd:%s,msg:%s",M.cmd,tblHelper.table_2_str(msg)));
    --print(string.format("cmd:%s code:%d",M.cmd,msg.code));
    Event.Brocast(M.cmd,msg);
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s request",M.cmd));
end
return M;