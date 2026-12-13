--创建房间
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3705"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 创建房间 >>" .. getTableString(msg))
end

function M.request(
    baNum,
    gameUserNum,
    baseScore,
    payType,
    jokerNum,
    cardColor,
    sitDownRandown,
    horseCard,
    autoReady,
    shuffle,
    gameJoin,
    baiPaiTime,
    canVoice)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("baNum", baNum)
    sfsObj:PutInt("gameUserNum", gameUserNum)
    sfsObj:PutInt("baseScore", baseScore)
    sfsObj:PutInt("payType", payType)
    sfsObj:PutInt("jokerNum", jokerNum)
    sfsObj:PutIntArray("cardColor", cardColor)
    if sitDownRandown then
        sfsObj:PutInt("sitDownRandown", sitDownRandown)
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
    if canVoice then
        sfsObj:PutInt("canVoice", canVoice)
    end
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
