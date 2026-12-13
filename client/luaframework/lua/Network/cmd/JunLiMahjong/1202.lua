--
--- 查询个人物品
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

local M = {}
M.cmd = "1202"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    local goodsInfo = sfsObj:GetUtfString("goodsInfo")
    UnityEditorLog(goodsInfo)
    msg.diamond = 0
    msg.roomCard = 0
    msg.gold = 0
    msg.niuDou = 0
    msg.maQuan = 0
    if (nil~=goodsInfo) and (""~=goodsInfo) then
        local temp = json.decode(goodsInfo)
        if nil ~= temp then
            for k,v in pairs(temp) do
                if k == "diamond" then 
                    msg.diamond = v
                elseif k == "belongings" then 
                    for p,t in pairs(v) do
                        if p == "1" then
                            msg.roomCard = t
                        elseif p == "2" then
                            msg.gold = t
                        elseif p == "3" then
                            msg.niuDou = t
                        elseif p == "4" then
                            msg.maQuan = t
                        end
                    end

                end
            end
        else
            log("temp 为nil")
        end
    else
        log("goodsInfo 为nil")
    end
    Event.Brocast(M.cmd,msg)
end


function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New() 
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj) 
    cmdHandler.Send(M.cmd,exRequest) 
end

return M