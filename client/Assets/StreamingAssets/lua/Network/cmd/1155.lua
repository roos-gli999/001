--
---修改俱乐房参数设置
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1155"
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

---@param minBetNum int 最小投注数     --必填
---@param maxBetNum int 最大投注数     --必填
---@param isGuiPai bool 是否需要鬼牌     --必填
---@param isZhaDanMax bool 是否是炸弹最大     --必填
---@param yingCall bool 是否硬叫     --必填
---@param twoIsTwenty bool 是否二当二十     --必填
---@param baShu int 把数     --必填
---@param payType int 房卡支付方式     --必填
---@param startNum int 开始人数     --必填
---@param maxUserNum int 房间上限人数     --必填
---@param difen int 低分额度     --必填
---@param notSmallCard int 0表示不要小牌   1表示要  选择1 最大人数为5个     --必填
---@param canVoice int 0 表示开启语音  1  表示不开启      --必填
function M.request(clubId,roomSoleId,gameCode,minBetNum,maxBetNum,isGuiPai,isZhaDanMax,yingCall,twoIsTwenty,baShu,payType,startNum,maxUserNum,difen,rate,notSmallCard,canVoice,gameScore,joinGameScore)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId)
    if nil ~= roomSoleId then
        sfsObj:PutUtfString("roomSoleId",roomSoleId)
    end
    sfsObj:PutUtfString("gameCode",gameCode)
    sfsObj:PutInt("minBetNum",minBetNum)
    sfsObj:PutInt("maxBetNum",maxBetNum)
    sfsObj:PutBool("isGuiPai",isGuiPai)
    sfsObj:PutBool("isZhaDanMax",isZhaDanMax)
    sfsObj:PutBool("yingCall",yingCall)
    sfsObj:PutBool("twoIsTwenty",twoIsTwenty)
    sfsObj:PutInt("baShu",baShu)
    sfsObj:PutInt("payType",payType)
    sfsObj:PutInt("startNum",startNum)
    sfsObj:PutInt("maxUserNum",maxUserNum)
    sfsObj:PutInt("difen",difen)
    sfsObj:PutDouble("rate",rate)
    sfsObj:PutInt("notSmallCard",notSmallCard)
    sfsObj:PutInt("canVoice",canVoice)
    if nil ~= gameScore then
        sfsObj:PutInt("gameScore",gameScore)
    end
    if nil ~= joinGameScore then
        sfsObj:PutInt("joinGameScore",joinGameScore)
    end
    if canVoice >= 8 then
        --控制是否能退出房间的，原来canVoice有这个标记的
        sfsObj:PutInt("quitRoom",1)
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end

return M;