---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 邮件列表
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

local M = {};
M.cmd = "1013";
function M.listener(evt)
    -- print("邮件列表");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    local sfsArray = sfsObj:GetSFSArray("items");
    msg.items = {}
    if nil ~= sfsArray then
        for i = 0, sfsArray:Size() - 1 do
            local item = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            item.id = arrayObj:GetInt("id");  --邮件id
            item.title = arrayObj:GetUtfString("title");  --邮件标题
            item.content = arrayObj:GetUtfString("content");  --邮件内容
            item.status = arrayObj:GetInt("status");    --0未读,1已读
            item.receive = arrayObj:GetInt("receive");  --附件（奖励）0-未领取，1-已领取
            item.times = arrayObj:GetUtfString("times");  --日期：2018-05-04
            item.term = arrayObj:GetUtfString("invalidTimes");  --失效日期：2018-05-04

            local annex = arrayObj:GetUtfString("annex")
            
            print(annex)
            if (nil~=annex) and (""~=annex) then
                local temp = json.decode(annex)
                if nil ~= temp then
                    item.annex = {}
                    item.annex.diamond = 0
                    -- item.annex.roomCard = 0
                    -- item.annex.gold = 0
                    -- item.annex.niudou = 0
                    -- item.annex.maquan = 0
                    item.annex.huafei = 0
                    item.annex.hongbao = 0
                    item.annex.rongyaoten = 0
                    for k,v in pairs(temp) do
                        if k == "0" then 
                            item.annex.diamond = tonumber(v)
                        -- elseif k == "1" then 
                        --     item.annex.roomCard = tonumber(v)
                        -- elseif k == "2" then 
                        --     item.annex.gold = tonumber(v)
                        -- elseif k == "3" then 
                        --     item.annex.niudou = tonumber(v)
                        -- elseif k == "4" then 
                        --     item.annex.maquan = tonumber(v)
                        elseif k == "21" then 
                            item.annex.huafei = tonumber(v)
                        elseif k == "31" then 
                            item.annex.hongbao = tonumber(v)
                        elseif k == "2199" then 
                            item.annex.rongyaoten = tonumber(v)
                        end
                    end
                else
                    print("temp 为nil")
                end
            else
                print("annex 为nil")
            end

            -- local sfsArrayAnnex = arrayObj:GetSFSArray("annex");
            -- item.annex = {};
            -- for j = 0, sfsArrayAnnex:Size() - 1 do
            --     local annex = {};
            --     local arrayAnnexObj = sfsArrayAnnex:GetSFSObject(j);
            --     annex.id = arrayAnnexObj:GetInt("id");  --附件id  2199 荣耀10 ， 31 红包,21 话费 ，0房卡 ， 1房卡 ， 2金币 ， 3牛豆， 4麻券
            --     annex.count = arrayAnnexObj:GetInt("count");  --奖励数量
            --     table.insert(item.annex, annex);
            -- end

            table.insert(msg.items, item);
        end
    end
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    --local tableHelper = require "Util.TableHelper";
    --print(tableHelper.table_2_str(msg));
    --print(string.format("cmd:%s,msg:%s",M.cmd,tblHelper.table_2_str(msg)));
    --print(string.format("cmd:%s code:%d",M.cmd,msg.code));
    Event.Brocast(M.cmd,msg);
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    print("mail Request")
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
    --print(string.format("cmd:%s request",M.cmd));
end
return M;