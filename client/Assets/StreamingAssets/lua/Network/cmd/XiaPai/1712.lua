---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:广播房间游戏开始
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1712"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end

    -- handCardsInfo{ 数据结构示列
    --     handCardsInfo：401,402 String  以逗号分开的牌唯一id 参考上面扑克牌协议

    -- }
    msg.handCardsInfo = sfsObj:GetUtfString("handCardsInfo")              --牌的所有信息 (自己可见)
    msg.point = sfsObj:GetInt("point") --自己手牌的总点数

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1712 listener 广播房间游戏开始"..getTableString(msg))
end

return M 