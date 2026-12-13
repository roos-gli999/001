--
--- 房卡数量更新推送（后台充值房卡后，服务端主动下发，大厅实时刷新）
---
require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"

local M = {}
M.cmd = "1134"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.roomCard = sfsObj:GetInt("roomCard")
    userData.RoomCard = msg.roomCard
    Event.Brocast(M.cmd, msg)
end

return M;
