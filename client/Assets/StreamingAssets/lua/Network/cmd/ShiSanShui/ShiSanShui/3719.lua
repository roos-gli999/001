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
    --0代表成功，其他皆失败
    if msg.code ~= 0 then
        -- 优先使用服务端返回的 error 文本（如"倒水"），回退到错误码表
        local tip = msg.error
        if not tip or tip == "" then
            tip = errDefine.idToContent(msg.code)
        end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = tip})
    end
    Event.Brocast(M.cmd, msg)
    UnityEditorLog(M.cmd .. " listener 提交比牌 >>" .. getTableString(msg))
end

function M.request(cardIdStr1, cardIdStr2, cardIdStr3,speCardType)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutIntArray("cardIdStr1", cardIdStr1)
    sfsObj:PutIntArray("cardIdStr2", cardIdStr2)
    sfsObj:PutIntArray("cardIdStr3", cardIdStr3)
	if speCardType then
		sfsObj:PutInt("speCardType", speCardType)
	end
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
end
return M
