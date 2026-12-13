--加入房间
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1405"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    --UnityEditorLog("1405 listener 加入房间 >> "..sfsObj:ToJson())
    --UnityEditorLog("1405 listener 加入房间 >>"..sfsObj:ToJson())
    msg.inRoom = false
    -- 服务端"其他玩家加入"的广播带 code=-1 且含 userId/seat 等玩家字段;
    -- "自己加入"的响应是 code=0/301/303;"自己加入失败"是 code=-1 但不含 userId。
    -- 原来只用"是否含 code"区分,带 code=-1 的加入广播被误判成失败(弹"错误"且不渲染新玩家)
    -- → 先进房的人永远看不到后进的人(2人只看到1人)。改用"是否含 userId"判定是不是加入广播。
    if sfsObj:ContainsKey("userId") then
        msg.code = -1
        msg.userId = sfsObj:GetInt("userId")
        msg.nickName = sfsObj:GetUtfString("nickName")
        msg.icon = sfsObj:GetUtfString("icon")
        msg.score = tostring(sfsObj:GetLong("score"))
        msg.seat = sfsObj:GetInt("seat")
        msg.playerNum = sfsObj:GetInt("playerNum")
        UnityEditorLog("1405 listener 其他玩家加入房间成功 userId = " .. msg.userId .. " >> "..getTableString(msg))
        Event.Brocast(M.cmd,msg)
        return
    else
        msg.code = sfsObj:GetInt("code")
        if msg.code == 0 then
            UnityEditorLog("1405 listener 加入房间成功 code = " .. msg.code .. " >> "..getTableString(msg))
            Event.Brocast(M.cmd,msg)
            return
        elseif msg.code == 301 then
            Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = "积分不足，请联系管理员"})
        elseif msg.code == 303 then
            Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = "人数已满"})
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel",{content = "错误"})
        end
    end
    UnityEditorLog("1405 listener 加入房间失败 >> "..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end

function M.request(roomId,token,clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("roomId", roomId)
    if nil ~= token then
        sfsObj:PutUtfString("token",token)
    end
    if nil ~= clubId then
        sfsObj:PutInt("clubId",clubId);
    end
    print("~ 加入房间: 1405 >> ".. sfsObj:ToJson())
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
end
return M