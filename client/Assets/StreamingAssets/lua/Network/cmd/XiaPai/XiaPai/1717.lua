---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:推送当前叫牌人
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1717"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end
    
    msg.callUserId = sfsObj:GetInt("callUserId")              --叫牌人id
    msg.currenNo = sfsObj:GetInt("currenNo")              --当前第几轮

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1717 listener 推送当前叫牌人"..getTableString(msg))
end

return M 