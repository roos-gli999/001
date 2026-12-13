require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "6711"
local content = "创建房间"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

function M.request(
    baNum,
    difen,
    cardNum,
    playerNum,
    playTypes,
    firstOut,
    isShowCardNum,
    callPoliceNum,
    defineScore,
    canVoice,
    bombScore)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("baNum", baNum)
    if difen then
        sfsObj:PutInt("difen", difen)
    else
        sfsObj:PutInt("difen", 0)
    end
    sfsObj:PutInt("cardNum", cardNum)
    sfsObj:PutInt("playerNum", playerNum)
    sfsObj:PutUtfString("playTypes", playTypes)
    sfsObj:PutInt("firstOut", firstOut)
    sfsObj:PutInt("isShowCardNum", isShowCardNum)
    sfsObj:PutInt("callPoliceNum", callPoliceNum)
    if defineScore and defineScore ~= "" then
        sfsObj:PutUtfString("defineScore", defineScore)
    end
    if canVoice then
        sfsObj:PutInt("canVoice", canVoice)
    end
    if bombScore then
        sfsObj:PutInt("bombScore", bombScore)
    end
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end

return M
