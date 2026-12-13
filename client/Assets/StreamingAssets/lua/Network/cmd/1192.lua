--
---添加牌桌(俱乐部创建人/群主)
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1192"
M.content = "添加牌桌"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    if msg.code and msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg})
    end
    UnityEditorLog(string.format("%s listener %s%s", M.cmd, M.content, getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

---@param clubId int 俱乐部号
---@param gameCode string 玩法类别(xiapai/baozi/paodekuai/mahjong/shisanshui)
---@param roomSoleId string 传了就表示恢复这张已删除的牌桌,不传表示新增一张
function M.request(clubId, gameCode, roomSoleId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("clubId", clubId)
    sfsObj:PutUtfString("gameCode", gameCode)
    if roomSoleId then
        sfsObj:PutUtfString("roomSoleId", roomSoleId)
    end
    local msg = json.decode(sfsObj:ToJson())
    UnityEditorLog(string.format("%s request %s%s", M.cmd, M.content, getTableString(msg)))
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, extensionRequest)
end

return M
