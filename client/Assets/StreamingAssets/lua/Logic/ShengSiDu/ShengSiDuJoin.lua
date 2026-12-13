-- 生死堵加入房间
local Event = require "events"
local cmd_1712 = require "Network.cmd.ShengSiDu.6712"
local ShengSiDuJoin = {}
local this = ShengSiDuJoin
local clubId
-- 加入房间，在进入游戏服后直接调用
function ShengSiDuJoin.Join(msg)
    Event.AddListener(cmd_1712.cmd, this.Callback1712)
    cmd_1712.request(msg.roomId, msg.token, msg.clubId)
    if msg.clubId then
        clubId = msg.clubId
    end
end
-- 加入房间
function ShengSiDuJoin.Callback1712(msg)
    Event.RemoveListener(cmd_1712.cmd, this.Callback1712)
    if IsPanelActive("ShengSiDuJoinPanel") then
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuJoinPanel")
    end
    if IsPanelActive("MainPanel") then
        Event.Brocast(GameEvent.CloseUI, "MainPanel")
    end
    if IsPanelActive("ClubViewPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
    end
    if IsPanelActive("ClubRoomPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
    end
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", {msg = msg})
    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = clubId})
    end
end
return ShengSiDuJoin
