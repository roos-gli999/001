--
---修改俱乐房参数设置(十三水)
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "11551"
M.content = "修改十三水参数"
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
    gameUserNum,
    baseScore,
    payType,
    jokerNum,
    cardColor,
    bannedChat,
    sitDownRandow,
    horseCard,
    autoReady,
    shuffle,
    gameJoin,
    baiPaiTime,
    sitDownScore,
    faPaiScore,
    waterRate)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("clubId", clubId)
    if roomSoleId then
        sfsObj:PutUtfString("roomSoleId", roomSoleId)
    end
    sfsObj:PutUtfString("gameCode", gameCode)
    sfsObj:PutInt("canVoice", canVoice)
    sfsObj:PutInt("baNum", baNum)
    sfsObj:PutInt("gameUserNum", gameUserNum)
    sfsObj:PutInt("baseScore", baseScore)
    sfsObj:PutInt("payType", payType)
    sfsObj:PutInt("jokerNum", jokerNum)
    sfsObj:PutUtfString("cardColor", table.concat(cardColor, ","))
    if bannedChat then
        sfsObj:PutInt("bannedChat", bannedChat)
    end
    if sitDownRandow then
        sfsObj:PutInt("sitDownRandow", sitDownRandow)
    end
    if horseCard then
        sfsObj:PutInt("horseCard", horseCard)
    end
    if autoReady then
        sfsObj:PutInt("autoReady", autoReady)
    end
    if shuffle then
        sfsObj:PutInt("shuffle", shuffle)
    end
    if gameJoin then
        sfsObj:PutInt("gameJoin", gameJoin)
    end
    sfsObj:PutInt("baiPaiTime", baiPaiTime)
    if sitDownScore then
        sfsObj:PutInt("sitDownScore",sitDownScore)
    end
    if faPaiScore then
        sfsObj:PutInt("faPaiScore",faPaiScore)
    end
    if waterRate then
        sfsObj:PutDouble("waterRate",waterRate)
    end
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, M.content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end

return M
