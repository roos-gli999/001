--创建房间
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1404"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    msg.code = sfsObj:GetInt("code") --0代表成功，其他皆失败，参考错误码说明

    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    msg.roomId = sfsObj:GetUtfString("roomId") --房间号(成功时返回此字段，客户端取到房间号进行加入房间操作)
    Event.Brocast(M.cmd, msg)
    UnityEditorLog("1404 listener 创建房间 >>" .. getTableString(msg))
end

function M.request(
    maxRound,
    roomCardType,
    minPlayerNum,
    maxPlayerNum,
    bankerMode,
    baseScore,
    clubId,
    joinScore,
    bankerScore,
    voice,
    water,
    minScore,
    banker0win,
    canQuit,
    emoji,
    chat)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("maxRound", maxRound)
    sfsObj:PutInt("roomCardType", roomCardType)
    sfsObj:PutInt("minPlayerNum", minPlayerNum)
    sfsObj:PutInt("maxPlayerNum", maxPlayerNum)
    sfsObj:PutInt("bankerMode", bankerMode)
    sfsObj:PutInt("baseScore", baseScore)
    sfsObj:PutBool("voice", voice)
    sfsObj:PutInt("water", water)
    sfsObj:PutInt("minScore", minScore)
    if clubId and clubId > 0 then
        sfsObj:PutInt("clubId", clubId)
        sfsObj:PutInt("joinScore", joinScore)
    end
    if bankerMode == 1 then --1为固定庄，固定庄需要bankerScore
        sfsObj:PutInt("bankerScore", bankerScore)
    end
    sfsObj:PutBool("banker0win", banker0win)
    sfsObj:PutBool("canQuit", canQuit)
    sfsObj:PutBool("emoji", emoji)
    sfsObj:PutBool("chat", chat)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
