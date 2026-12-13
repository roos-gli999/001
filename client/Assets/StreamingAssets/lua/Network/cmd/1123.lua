--
--- 战绩
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1123"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    msg.recordInfo = {}
    local recordInfo = sfsObj:GetSFSArray("recordInfo");
    if nil ~= recordInfo then
        for i=0,recordInfo:Size()-1 do
            local item = {};
            local recordObj = recordInfo:GetSFSObject(i);
            item.bankerId = recordObj:GetInt("bankerId");
            item.bankerNickName = recordObj:GetUtfString("bankerNickName");
            item.betUsreId = recordObj:GetInt("betUsreId");
            item.betUserName = recordObj:GetUtfString("betUserName");
            item.totalBetNum = recordObj:GetInt("totalBetNum");
            item.winScore = recordObj:GetInt("winScore");
            item.loseScore = recordObj:GetInt("loseScore");
            item.totalScore = recordObj:GetInt("totalScore");
            item.userThisScore = recordObj:GetInt("userThisScore");
            item.createTime = recordObj:GetUtfString("createTime");
            -- item.roomSign = recordObj:GetInt("roomSign");
            -- item.clubId = recordObj:GetInt("clubId");
            -- item.roomId = recordObj:GetInt("roomId");
            -- item.timer = recordObj:GetUtfString("timer");
            -- item.consume = recordObj:GetInt("consume");
            -- item.ownerId = recordObj:GetInt("ownerId");
            -- item.ownerName = recordObj:GetUtfString("ownerName");
            -- item.userInfo = {};
            -- local userInfo = recordObj:GetSFSArray("userInfo");
            -- if nil ~= userInfo then 
            --     for j=0,userInfo:Size()-1 do
            --         local tmp = {}
            --         local userObj = userInfo:GetSFSObject(j);
            --         tmp.userId = userObj:GetInt("userId");
            --         tmp.name = userObj:GetUtfString("name");
            --         tmp.score = userObj:GetInt("score");
            --         tmp.icon = userObj:GetUtfString("icon");
            --         table.insert(item.userInfo,tmp)
            --     end
            -- end
            table.insert(msg.recordInfo,item)
        end
    end

    Event.Brocast(M.cmd,msg)
end

---@param content string
function M.request(clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    if clubId ~= nil then 
        sfsObj:PutInt("clubId",clubId); -- clubId
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;