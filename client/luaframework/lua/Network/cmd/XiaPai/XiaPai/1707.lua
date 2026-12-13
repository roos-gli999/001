---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:加入房间
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1707"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end

    msg.userId = sfsObj:GetInt("userId")                    --新加入者的userId
    msg.nickName = sfsObj:GetUtfString("nickName")          --昵称
    msg.icon = sfsObj:GetUtfString("icon")          --玩家的头像url
    msg.score = sfsObj:GetInt("score")            --分数
    msg.status = sfsObj:GetInt("status")            --玩家的状态：0初始化,1准备,2战斗中
    msg.onlineStatus = sfsObj:GetInt("onlineStatus")            --在线状态：0-在线，1-离线
    msg.sitDownIndex = sfsObj:GetInt("sitDownIndex")            --玩家位置下标
   
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1707 listener 加入房间"..getTableString(msg))
end

return M 