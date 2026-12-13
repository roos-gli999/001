---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:查看房间内其他玩家的信息
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1730"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    msg.toUserIp = sfsObj:GetUtfString("toUserIp")    --玩家ip
    msg.toUserHead = sfsObj:GetUtfString("toUserHead")    --玩家头像
    msg.toUserNickName = sfsObj:GetUtfString("toUserNickName")    --玩家昵称
    msg.toUserLocation = sfsObj:GetUtfString("toUserLocation")    --目标玩家地址（服务端暂未获取到先不接

    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1730 listener 查看房间内其他玩家的信息"..getTableString(msg))
end

---@param toUserId int 哪个玩家的信息     --必填
function M.request(toUserId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("toUserId",toUserId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1730 request 查看房间内其他玩家的信息")
end
return M 