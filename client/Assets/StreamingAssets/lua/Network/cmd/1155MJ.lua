--
---修改俱乐房参数设置(豹子)
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "11553"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    Event.Brocast(M.cmd,msg)
end

function M.request(clubId,roomSoleId,id,playType,mapaiNum,difen,zhangfen,baNum,chahua,tanpai,sxe,rate,limitEnter,autoReady,canVoice,limitFapai,commissionsMode,commissions,isDissolve)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("clubId",clubId)
    if nil ~= roomSoleId then
        sfsObj:PutUtfString("roomSoleId",roomSoleId)
    end
    sfsObj:PutUtfString("gameCode","mahjong")
    sfsObj:PutInt("id",id)
    sfsObj:PutUtfString("playType",playType)
    sfsObj:PutInt("mapaiNum",mapaiNum)
    sfsObj:PutInt("difen",difen)
    sfsObj:PutInt("zhangfen",zhangfen)
    sfsObj:PutInt("baNum",baNum)
    sfsObj:PutInt("chahua",chahua)
    sfsObj:PutBool("tanpai",tanpai)
    sfsObj:PutBool("sxe", sxe)
    sfsObj:PutDouble("rate",rate)
    sfsObj:PutInt("limitEnter",limitEnter)
    sfsObj:PutInt("canVoice",canVoice)
    if nil ~= limitFapai then
        sfsObj:PutInt("limitFapai",limitFapai)
    end
    if nil ~= commissionsMode then
        sfsObj:PutInt("commissionsMode",commissionsMode)
    end
    if nil ~= commissions then
        sfsObj:PutUtfString("commissions",commissions)
    end
    if nil ~= autoReady then
        sfsObj:PutInt("autoReady",autoReady)
    end
    if nil ~= isDissolve then
        sfsObj:PutInt("isDissolve",isDissolve)
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,extensionRequest)
end

return M;