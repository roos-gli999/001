-- 亮牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1417"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.info = {}
    local temps = sfsObj:GetSFSArray("info")
    for i = 0, temps:Size() -1 do
        local temp = temps:GetSFSObject(i)
        local info = {}
        info.userId = temp:GetInt("userId")
        info.score = temp:GetInt("winScore")
        info.nickName = temp:GetUtfString("nickName")
        info.head = temp:GetUtfString("icon")
        info.isBinWinner = temp:GetInt("isBinWinner")
        table.insert(msg.info,info)
    end
    msg.winScore = sfsObj:GetInt("winScore")
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1417 listener 总结算 >>\n"..getTableString(msg))
end
return M