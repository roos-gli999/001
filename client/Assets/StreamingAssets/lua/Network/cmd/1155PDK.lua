--
---修改俱乐房参数设置(豹子)
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "11552"
M.content = "修改跑得快参数"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, M.content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request(
    clubId,
    roomSoleId,
    gameCode,
    canVoice,
    baNum,
    cardNum,
    playerNum,
    isShowCardNum,
    callPoliceNum,
    firstOut,
    difen,
    gameScore,
    commissionRate,
    playTypes,
    defineScore,
    limitFapai,
    bombScore)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("clubId", clubId)
    if roomSoleId then
        sfsObj:PutUtfString("roomSoleId", roomSoleId)
    end
    sfsObj:PutUtfString("gameCode", gameCode)
    sfsObj:PutInt("canVoice", canVoice)
    sfsObj:PutInt("baNum", baNum)
    sfsObj:PutInt("cardNum", cardNum)
    sfsObj:PutInt("playerNum", playerNum)
    sfsObj:PutInt("isShowCardNum", isShowCardNum)
    sfsObj:PutInt("callPoliceNum", callPoliceNum)
    sfsObj:PutInt("firstOut", firstOut)
    sfsObj:PutInt("difen", difen)
    sfsObj:PutInt("gameScore", gameScore)
    sfsObj:PutDouble("commissionRate", commissionRate)
    sfsObj:PutUtfString("playTypes", playTypes)
    if defineScore then
        sfsObj:PutUtfString("defineScore", defineScore)
    end
    if limitFapai then
        sfsObj:PutInt("limitFapai", limitFapai)
    end
    if bombScore then
        sfsObj:PutInt("bombScore", bombScore)
    end
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, M.content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end

return M
