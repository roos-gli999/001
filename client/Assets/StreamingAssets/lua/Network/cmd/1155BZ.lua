--
---修改俱乐房参数设置(豹子)
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "11550"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    msg.code = sfsObj:GetInt("code") --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd, msg)
end

function M.request(
    clubId,
    roomSoleId,
    gameCode,
    maxRound,
    roomCardType,
    minPlayerNum,
    maxPlayerNum,
    bankerMode,
    baseScore,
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
    sfsObj:PutInt("clubId", clubId)
    if roomSoleId then
        sfsObj:PutUtfString("roomSoleId", roomSoleId)
    end
    sfsObj:PutUtfString("gameCode", gameCode)
    sfsObj:PutInt("maxRound", maxRound)
    sfsObj:PutInt("roomCardType", roomCardType)
    sfsObj:PutInt("minPlayerNum", minPlayerNum)
    sfsObj:PutInt("maxPlayerNum", maxPlayerNum)
    sfsObj:PutInt("bankerMode", bankerMode)
    sfsObj:PutInt("baseScore", baseScore)
    sfsObj:PutInt("joinScore", joinScore)
    sfsObj:PutInt("bankerScore", bankerScore)
    sfsObj:PutBool("voice", voice)
    sfsObj:PutInt("water", water)
    sfsObj:PutInt("minScore", minScore)
    sfsObj:PutBool("banker0win", banker0win)
    sfsObj:PutBool("canQuit", canQuit)
    sfsObj:PutBool("emoji", emoji)
    sfsObj:PutBool("chat", chat)
    UnityEditorLog(string.format("%s listener 修改俱乐房参数设置(豹子)", M.cmd))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end

return M
