-- 买牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1418"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code == 301 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "分数不足"})
        return
    elseif msg.code == 303 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "位置不够"})
    elseif msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "失败"})
    else
        msg.userId = sfsObj:GetInt("userId")
        msg.playerNum = sfsObj:GetInt("playerNum")
        msg.info = {}
        local infos = sfsObj:GetSFSArray("info")
        print("infos",getTableString(json.decode(infos:ToJson())))
        for i = 0,infos:Size() - 1 do
            local info = infos:GetSFSObject(i)
            local temp = {}
            temp.seat = info:GetInt("seat")
            temp.userId = info:GetInt("userId")
            temp.index = info:GetInt("index")
            temp.score = info:GetInt("score")
            temp.icon = info:GetUtfString("icon")
            temp.nickName = info:GetUtfString("nickName")
            temp.status = info:GetInt("status")
            temp.banker = info:GetInt("banker")
            temp.sex = info:GetInt("sex")
            table.insert(msg.info,temp)
        end
    end
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1418 listener 买牌 >>\n"..getTableString(msg))
end

---@param num int
---@param actionId string|nil
function M.request(num, actionId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("num",num)
    require("Common.ActionId").Put(sfsObj, actionId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
end
return M
