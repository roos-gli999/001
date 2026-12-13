---
--- Created by Administrator.
--- DateTime: 2018/3/21 15:37
--- Info: 获取游戏信息 玩家进入到游戏大厅之后，请求游戏列表信息
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local cmdHandler = require "Network.CmdHandler"

local M = {};
M.cmd = "1008";
function M.listener(evt)
    --print("获取游戏信息");
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    local sfsArray = sfsObj:GetSFSArray("item");
    if nil ~= sfsArray then
        for i=0,sfsArray:Size()-1 do
            local gameServer = {};
            local arrayObj = sfsArray:GetSFSObject(i);
            gameServer.gameCode = arrayObj:GetInt("gameCode");
            gameServer.ip = arrayObj:GetUtfString("ip");
            gameServer.port = arrayObj:GetInt("port");
            gameServer.zone = arrayObj:GetUtfString("zone");
            gameServer.room_id_prefix = arrayObj:GetUtfString("room_id_prefix");
            msg[(i+1)] = gameServer;
            --print("gameCode:"..tostring(gameServer.gameCode)..",ip:"..gameServer.ip..",port:"..tostring(gameServer.ip)..",zone:"..gameServer.zone);
        end
    end
    local tableHelper = require "Util.TableHelper"
    print(string.format("cmd:%s, msg:%s", M.cmd, tableHelper.table_2_str(msg)))
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    print("1008 listener:"..getTableString(msg))
    Event.Brocast(M.cmd,msg);

end

function M.request()
    --print("cmd:"..M.cmd)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    --networkMgr:Send(extensionRequest);
    cmdHandler.Send(M.cmd,extensionRequest);

end
return M;