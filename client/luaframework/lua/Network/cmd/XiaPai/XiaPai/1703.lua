---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:用户离线/上线
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1703"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    -- msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    -- if msg.code ~= 0 then
    --     Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    -- end
    
    msg.userId = sfsObj:GetInt("userId")	--离线用户的userId
    msg.onlineStatus = sfsObj:GetInt("onlineStatus")	--0:在线 1:离线 
       
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1703 listener 用户离线/上线"..getTableString(msg))
end

return M 