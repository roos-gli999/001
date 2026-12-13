---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:房间结束----总结算
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1724"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    -- msg.userId = sfsObj:GetInt("userId")                    --新加入者的userId
    -- msg.score = sfsObj:GetInt("score")            --分数
    -- msg.head = sfsObj:GetUtfString("head")              --玩家头像
    

    local playerInfo = sfsObj:GetUtfString("playerInfo")
    if nil ~= playerInfo then
        -- playerInfo 数据示列【
        -- `{
        --     usreId : int 玩家id
        --     score :int 玩家输赢分数
        --     head String 玩家头像
        --     isBinWinner  int    0不是大赢家 可能有多个   1大赢家可能也有多个
        --     },{....}
        -- 】
        msg.playerInfo = json.decode(playerInfo)
    end
       
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1724 listener 房间结束----总结算"..getTableString(msg))
end

return M 