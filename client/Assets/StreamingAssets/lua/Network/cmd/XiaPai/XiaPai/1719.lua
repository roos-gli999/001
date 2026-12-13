---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:推送玩家弃牌
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1719"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end
    
    msg.betScore = sfsObj:GetInt("betScore")              --玩家跟注分数
    msg.betUserId = sfsObj:GetInt("betUserId")              --当前下注玩家
    msg.doUserId = sfsObj:GetInt("doUserId")              --下一个操作人
    msg.myScore = sfsObj:GetInt("myScore")              --还剩余多少分
    msg.isBet = sfsObj:GetBool("isBet")                  --false = 不进行，等待1714
    msg.totalBetNum = sfsObj:GetInt("totalBetNum") --该小局的总投注
    msg.advanceDirCard = sfsObj:GetInt("advanceDirCard") --下一个操作人是否已经申请提前弃牌 true 表示该重连玩家已申请提前弃牌 不要显示弃牌和投注选项   false表示没有申请 一切照旧  具体参照1733协议


    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1719 listener 推送玩家跟注"..getTableString(msg))
end

return M 