---
--- Created by Administrator.
--- DateTime: 2018/3/21 13:51
--- Info:
--- 扣分/罚分
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

local M = {};
M.cmd = "1275";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.cancel = sfsObj:GetBool("cancel");
    msg.kouFenType = sfsObj:GetUtfString("kouFenType");
    UnityEditorLog("1275:"..getTableString(msg))
    local koufenInfo = sfsObj:GetSFSArray("koufenInfo");
    if nil ~= koufenInfo then
        msg.koufenInfo = {}
        for i = 0, koufenInfo:Size()-1 do
            local tab={}
            local temp = koufenInfo:GetSFSObject(i)
            tab.userId = temp:GetInt("userId")
            tab.addScore = temp:GetInt("addScore")
            tab.score = temp:GetLong("score")
            table.insert(msg.koufenInfo,tab)
        end
    else
        UnityEditorLog("1275 koufenInfo 为空")
    end
    UnityEditorLog("1275 listener 扣分/罚分"..getTableString(msg))
    Event.Brocast(M.cmd, msg);
end

return M;