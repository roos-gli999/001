--
---获取俱乐房参数设置
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1156"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    local roomRuleInfo = sfsObj:GetUtfString("roomRuleInfo")
    if nil ~= roomRuleInfo then
        --roomRuleInfo 数据实例{
        --    "baShu":8,  int  把数
        --    "payType":0,  int 0 支付方式 已默认群主支付
        --    "maxUserNum":10,  int 最大人数
        --    "twoInTwenty":0,  int  0不二当二十   1  二当二十
        --    "isGuiPai":0,   int  0 表示有鬼牌
        --    "minBetNum":1, int 房间最小下注
        --    "startNum":2,  int  开始人数
        --    "difen":1,  int  底分
        --    "isZhaMax":0, int 0 炸弹最大   1炸弹80分
        --    "yingCall":0,  int  0 不硬叫  1 硬叫
        --    "maxBetNum":300  int房间最大投注额度
        --}
        msg.roomRuleInfo = json.decode(roomRuleInfo)
    end

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId,roomSoleId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    sfsObj:PutUtfString("roomSoleId",roomSoleId) --房间号
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;