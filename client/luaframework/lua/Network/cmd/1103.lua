--
--- Info:club list
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1103"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local clubList = sfsObj:GetSFSArray("items")       --club list
    msg.clubList = {}
    if nil ~= clubList then
        for i = 0, clubList:Size()-1 do
            local tab = {}
            local arrayObj = clubList:GetSFSObject(i);
            tab.id = arrayObj:GetInt("id")              --id
            tab.clubName = arrayObj:GetUtfString("clubName")    --name
            tab.clubIcon = arrayObj:GetUtfString("clubIcon")    --head
            tab.playerNum = arrayObj:GetInt("playerNum")        --num
            tab.roomSize = arrayObj:GetInt("roomSize")        --int  房间数量
            tab.ownerId = arrayObj:GetInt("ownerId")        --int 群主id
            tab.ownerName = arrayObj:GetUtfString("ownerName")        --Stirng 群主名字
            tab.ownerHead = arrayObj:GetUtfString("ownerHead")        --群主头像
            tab.mergeFlag = arrayObj:GetInt("mergeFlag")        --合并标识  1 表示副  2表示主  可能没有该字段
            table.insert(msg.clubList,tab)
        end
    end
    Event.Brocast(M.cmd,msg)
end


function M.request()
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M