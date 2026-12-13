---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:推送房间叫牌分数
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1716"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end

    msg.callCardScore = sfsObj:GetInt("callCardScore") --玩家叫牌选择的分数（）
    msg.callUserId = sfsObj:GetInt("callUserId") --当前叫牌的玩家
    msg.myScore = sfsObj:GetInt("myScore")              --还剩余多少分
    msg.doUserId = sfsObj:GetInt("doUserId") --下一个跟注操作人
    msg.totalBetNum = sfsObj:GetInt("totalBetNum") --该小局的总投注
    msg.advanceDirCard = sfsObj:GetInt("advanceDirCard") --下一个操作人是否已经申请提前弃牌 true 表示该重连玩家已申请提前弃牌 不要显示弃牌和投注选项   false表示没有申请 一切照旧  具体参照1733协议

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1716 listener 推送房间叫牌分数"..getTableString(msg))
end

return M 