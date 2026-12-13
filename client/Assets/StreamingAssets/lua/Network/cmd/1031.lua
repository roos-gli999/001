--
--兑换货币

require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

local M = {}
M.cmd = "1031"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")
    msg.diamond = sfsObj:GetInt("diamond")
    -- msg.belongings = json.decode(sfsObj:GetUtfString("belongings")) 
    -- msg.scoreInfo = {}
    -- local temp = json.decode(sfsObj:GetUtfString("scoreInfo")) 
    -- if nil ~= temp then 
    --     for k,v in pairs(temp) do
    --         if k == 1 then 
    --         	msg.roomCard = v
    --         elseif k == 2 then 
    --         	msg.gold = v
    --         elseif k == 3 then 
    --         	msg.niuDou = v
    --         elseif k == 4 then 
    --         	msg.maQuan = v
    --         end
    --     end
    -- end
    print(string.format("----1031---->%s",getTableString(msg)))
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="兑换成功"})
    else
    	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="兑换失败"})
    end
    Event.Brocast(M.cmd,msg)
end

function M.request(currId,currNum)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("currId",currId)   --
    sfsObj:PutInt("currNum",currNum)
    sfsObj:PutInt("costCurrId",0)
    print("----send1031---->")
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,extensionRequest)
    --print(string.format("cmd:%s request",M.cmd))
end
return M