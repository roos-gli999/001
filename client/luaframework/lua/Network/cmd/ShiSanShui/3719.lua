--提交比牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "3719"
function M.listener(evt)
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "params")
    local msg = json.decode(sfsObj:ToJson())
    --0代表成功，其他皆失败。优先显示服务端给的具体文案(如"倒水啦！请重新摆牌！")，没有才用错误码
    if msg.code ~= 0 then
        local content = (msg.error and msg.error ~= "") and msg.error or errDefine.idToContent(msg.code)
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = content})
    end
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 提交比牌 >>" .. getTableString(msg))
end

---@param actionId string|nil 逻辑动作幂等id(可选,放最后以兼容旧调用)
function M.request(cardIdStr1, cardIdStr2, cardIdStr3, speCardType, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutIntArray("cardIdStr1", cardIdStr1)
    sfsObj:PutIntArray("cardIdStr2", cardIdStr2)
    sfsObj:PutIntArray("cardIdStr3", cardIdStr3)
	if speCardType then
		sfsObj:PutInt("speCardType", speCardType)
	end
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
