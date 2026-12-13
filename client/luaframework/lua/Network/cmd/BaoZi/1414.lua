--重新连接

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1414"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    msg.code = sfsObj:GetInt("code") --0代表成功，其他皆失败，参考错误码说明
    if 0 ~= msg.code then
        if msg.code == 105 then
            UnityEditorLog("1414 listener 房间不存在 >>\n" .. getTableString(msg))
            Event.Brocast(M.cmd, msg)
            return
        end
        Event.Brocast(M.cmd, msg)
        UnityEditorLog("1414 listener 重新连接出错 >>\n" .. getTableString(msg))
        return
    end
    msg.playerNum = sfsObj:GetInt("playerNum")
    msg.bankerMode = sfsObj:GetInt("bankerMode")
    msg.roomId = sfsObj:GetUtfString("roomId")
    msg.baseScore = sfsObj:GetInt("baseScore")
    msg.minPlayerNum = sfsObj:GetInt("minPlayerNum")
    msg.maxPlayerNum = sfsObj:GetInt("maxPlayerNum")
    msg.maxRound = sfsObj:GetInt("maxRound")
    msg.robBanker = sfsObj:GetInt("robBanker")
    msg.roomCardType = sfsObj:GetInt("roomCardType")
    msg.water = sfsObj:GetInt("water")
    msg.minScore = sfsObj:GetInt("minScore")
    msg.clubId = sfsObj:GetInt("clubId")
    msg.roomStatus = sfsObj:GetInt("roomStatus")
    msg.currRound = sfsObj:GetInt("currRound")
    msg.roundStage = sfsObj:GetInt("roundStage")
    msg.countdown = sfsObj:GetInt("countdown")
    msg.seat = sfsObj:GetInt("seat")
    msg.bankerScore = sfsObj:GetInt("bankerScore")
    msg.voice = sfsObj:GetBool("voice")
    msg.emoji = sfsObj:GetBool("emoji")
    msg.chat = sfsObj:GetBool("chat")
    msg.gameClubId = sfsObj:GetInt("gameClubId")
    msg.roomClubId = sfsObj:GetInt("roomClubId")
    if sfsObj:ContainsKey("displayRoomId") then msg.displayRoomId = sfsObj:GetUtfString("displayRoomId") end
    if sfsObj:ContainsKey("serverTime") then msg.serverTime = sfsObj:GetLong("serverTime") end -- 服务器当前时间(毫秒)
    if sfsObj:ContainsKey("settleSeat") then msg.settleSeat = sfsObj:GetInt("settleSeat") end -- 结算阶段最终比牌/庄家座位
    if sfsObj:ContainsKey("token") then
        msg.token = sfsObj:GetUtfString("token")
    end
    msg.playerInfo = {}
    local playerInfoTemps = sfsObj:GetSFSArray("playerInfo")
    if nil ~= playerInfoTemps then
        for i = 0, playerInfoTemps:Size() - 1 do
            local playerInfoTemp = playerInfoTemps:GetSFSObject(i)
            local temp = {}
            temp.userId = playerInfoTemp:GetInt("userId")
            temp.nickName = playerInfoTemp:GetUtfString("nickName")
            temp.icon = playerInfoTemp:GetUtfString("icon")
            temp.score = tostring(playerInfoTemp:GetLong("score"))
            temp.seat = playerInfoTemp:GetInt("seat")
            temp.sex = playerInfoTemp:GetInt("sex")
            temp.index = playerInfoTemp:GetInt("index")
            temp.banker = playerInfoTemp:GetInt("banker")
            temp.robBanker = playerInfoTemp:GetInt("robBanker")
            temp.havePoker = playerInfoTemp:GetBool("havePoker")
            temp.showPoker = playerInfoTemp:GetBool("showPoker")
            temp.rubCard = playerInfoTemp:GetBool("rubCard")
            -- 始终读取 poker1/poker2(不存在时 GetInt 返回 0),否则 CallBack_1414 的 showCard nil 守卫会跳过渲染导致牌面空白。
            -- 旧版代码也始终 GetInt → 0 → 非 nil → 正常校验通过。
            temp.poker1 = playerInfoTemp:GetInt("poker1")
            temp.poker2 = playerInfoTemp:GetInt("poker2")
            temp.calculate = playerInfoTemp:GetBool("calculate")
            if temp.calculate then
                temp.winScore = playerInfoTemp:GetInt("winScore")
            end
            temp.onlineStatus = playerInfoTemp:GetInt("onlineStatus")
            table.insert(msg.playerInfo, temp)
        end
    end
    UnityEditorLog("1414 listener 重新连接 >>\n" .. getTableString(msg))
    -- UnityEditorLog("1414 listener [重新连接] >>\n" .. GetTableCode(json.decode(sfsObj:ToJson())))
    Event.Brocast(M.cmd, msg)
end

function M.request(roomId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    if roomId ~= nil and tostring(roomId) ~= "" then
        sfsObj:PutUtfString("roomId", tostring(roomId))
    end
    print("~ 重新连接: 1414 >> " .. sfsObj:ToJson())
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
