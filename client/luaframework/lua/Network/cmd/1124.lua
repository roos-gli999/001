--
--- 确认更改俱乐部房间
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1124"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    -- msg.detailsInfo = {}
    -- local detailsInfo = sfsObj:GetSFSArray("calculate");
    -- if nil ~= detailsInfo then
    --     for i=0,detailsInfo:Size()-1 do
    --         local item = {};
    --         local detailsObj = detailsInfo:GetSFSObject(i);
    --         item.userId = detailsObj:GetInt("userId");
    --         item.currRound = detailsObj:GetInt("currRound");
    --         item.roomId = detailsObj:GetInt("roomId");
    --         item.createTime = detailsObj:GetUtfString("createTime");
    --         item.totalScore = detailsObj:GetInt("totalScore");
            
    --         local cards = detailsObj:GetUtfString("cards")
    --         if nil ~= cards then
    --             item.cards = json.decode(cards)
    --         end

    --         local pattern = detailsObj:GetUtfString("pattern")
    --         if nil ~= pattern then
    --             item.pattern = json.decode(pattern)
    --         end

    --         local bets = detailsObj:GetUtfString("bets")
    --         if nil ~= bets then
    --             item.bets = json.decode(bets)
    --         end

    --         local score = detailsObj:GetUtfString("score")
    --         if nil ~= score then
    --             item.score = json.decode(score)
    --         end
    --         -- item.consume = detailsObj:GetInt("consume");
    --         -- item.ownerId = detailsObj:GetInt("ownerId");
    --         -- item.ownerName = detailsObj:GetUtfString("ownerName");
    --         table.insert(msg.detailsInfo,item)
    --     end
    -- end
    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId,roomSoleId,roomType)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId)
    sfsObj:PutUtfString("roomSoleId", roomSoleId)
    sfsObj:PutInt("roomType",roomType)
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;