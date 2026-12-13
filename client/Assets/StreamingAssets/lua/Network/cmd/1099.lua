---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 踢下线(用户被踢下线)
---
require "Common.define"
local Event = require "events"
local localDataUtils =  require "Util.LocalDataUtils"

local M = {}
M.cmd = "1099"
function M.listener(evt)
    --print("踢下线(用户被踢下线)")
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.msgCode = sfsObj:GetUtfString("msgCode")--踢线码: OTHER_DEVICE_LOGIN:该账号在其他设备上登陆了  FORCED_OFFLINE：强制下线
    msg.ip = sfsObj:GetUtfString("ip")
    msg.message = sfsObj:GetUtfString("message")
    print(string.format("----用户被踢下线---->:%s",getTableString(msg)))
    if msg.msgCode == "OTHER_DEVICE_LOGIN" then
        localDataUtils.SavePhone("","",2)
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "您的账号已在其他设备登录",time = 120})
    elseif msg.msgCode == "FORCED_OFFLINE" then
    	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "强制下线",time = 120})
    end
end
return M