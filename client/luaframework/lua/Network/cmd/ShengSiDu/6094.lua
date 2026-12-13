require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "6094"
local content = "位置信息"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end
---@param longitude string 经度
---@param latitude string 纬度
---@param lsbInfo string lbs位置信息(辅助定位的信息,内容格式自定义)（非必传）
function M.request(longitude, latitude, lsbInfo)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("longitude", longitude)
    sfsObj:PutUtfString("latitude", latitude)
    if lsbInfo then
        sfsObj:PutUtfString("lsbInfo", lsbInfo)
    end
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end
return M
