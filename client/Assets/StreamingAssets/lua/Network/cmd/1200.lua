--
--- Info:club room list
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1200"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local clubRooms = sfsObj:GetUtfString("clubRooms")
    -- msg.clubRooms = {}
    if nil ~= clubRooms then
        msg.clubRooms = json.decode(clubRooms)
        -- local temp = json.decode(clubRooms)
        -- UnityEditorLog(string.format("-----1200  clubRooms---->>:%s",getTableString(temp)))
        -- for k,v in pairs(temp.clubRooms) do
        --     local item = {}
        --     if v.roomId ~= nil then 
        --         item.roomId = v.roomId
        --         item.start = v.start
        --         item.maxPlayer = v.maxPlayer
        --         item.currentPlayers = v.currentPlayers
        --         item.createUserName = v.createUserName
        --         item.token = v.token
        --         item.level = v.level
        --         table.insert(msg.clubRooms,item)
        --     end
        -- end
        for k,v in ipairs(msg.clubRooms) do
            if nil ~= v.ruleInfo then
                v.ruleInfo = json.decode(v.ruleInfo)
            end
        end
    end
    Event.Brocast(M.cmd,msg)
end


function M.request(clubId,zone)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId); -- club id
    if nil ~= zone then
        sfsObj:PutUtfString("zone",zone);
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M 