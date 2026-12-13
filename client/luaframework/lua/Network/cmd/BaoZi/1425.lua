---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:获取俱乐部在线成员信息
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1425"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end
    if sfsObj:ContainsKey("clubManberInfos") then
        local clubManberInfos = sfsObj:GetUtfString("clubManberInfos")
        --clubManberInfos{
        --    code: int 0;
        --    clubId :  int 俱乐部id
        --    userArr[   JSONArray    当前在线的俱乐部id和名字
        --    {
        --        userId :int id  玩家id
        --        nickName: String 玩家名字
        --    },{......}
        --    ]
        --}
        if "" ~= clubManberInfos then
            msg.clubManberInfos = json.decode(clubManberInfos)
        end
    end
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1425 listener 获取俱乐部在线成员信息"..getTableString(msg))
end

function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1425 request 获取俱乐部在线成员信息")
end
return M 