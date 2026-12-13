
--
--- Info:获取玩家战绩详情
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1302"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local RESULT = sfsObj:GetUtfString("RESULT")
    if nil ~= RESULT then
        --RESULT【 SFSArray
        --{
        --    id  int  该小局的ID
        --    currentBaNo int  第几局
        --
        --    videoContent 视频链接字段  https oss的链接
        --
        --}

        msg.RESULT = json.decode(RESULT)
        for k,v in ipairs(msg.RESULT) do
            if nil ~= v.resultInfo then
                v.resultInfo =  json.decode(v.resultInfo)
            end
        end
    end

    --msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    --msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    --msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    UnityEditorLog("1108 listener 俱乐部成员列表"..getTableString(msg))
    Event.Brocast(M.cmd,msg)
end


function M.request(uniqueCode,gameCode)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("uniqueCode",uniqueCode); --房间code  必需传
    sfsObj:PutUtfString("gameCode",gameCode); --那个游戏的
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M 