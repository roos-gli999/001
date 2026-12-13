-- 亮牌
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {}
M.cmd = "1424"
function M.listener(evt)
    local msg = {}
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params")
    -- code	int	0成功
    -- toUserIp	String	玩家ip
    -- toUserHead	String	玩家头像
    -- toUserNickName	String	玩家昵称
    -- toUserLocation	String	目标玩家地址（服务端暂未获取到先不接）

    msg = json.decode(sfsObj:ToJson())                        --0代表成功，其他皆失败，参考错误码说明
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1424 listener 获取玩家信息 >>\n"..getTableString(msg))
end

function M.request(userId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("userId",userId)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
end
return M