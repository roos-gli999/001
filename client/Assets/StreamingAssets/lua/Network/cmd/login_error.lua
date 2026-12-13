---
--- Created by Administrator.
--- DateTime: 2018/3/21 10:54
--- Des: 登陆失败
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local localDataUtils =  require "Util.LocalDataUtils"

local M = {}
M.cmd = Sfs2X.Core.SFSEvent.LOGIN_ERROR

function M.listener(evt)
    local code = LuaHelper.GetBaseEventParam(evt,"errCode")
    local msg = {}
    msg.code = code --错误码 0:正常 1：用户被停用 2：账密错误（试玩账号提示无效邀请码）3:系统异常，请联系客服
    local content = "登陆未知错误"
    if nil ~= msg.code then
        content = errDefine.idToContent(msg.code)
    end
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = content})
    end
    -- 登录失败时关闭RequestingPanel
    if IsPanelActive("RequestingPanel") then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
    end
    localDataUtils.SavePhone("","",2)
    local tableHelper = require "Util.TableHelper"
    print(string.format("cmd:%s -> msg:%s",M.cmd,getTableString(msg)))
    Event.Brocast(M.cmd, msg)
end

return M