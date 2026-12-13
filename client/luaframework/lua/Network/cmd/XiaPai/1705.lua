---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:创建房间
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1705"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)});
    end
    msg.roomId = sfsObj:GetUtfString("roomId")              --房间号(成功时返回此字段，客户端取到房间号进行加入房间操作)
    msg.token = sfsObj:GetUtfString("token")              --房间令牌,如果有值，则加入房间带入,如果没有则不用带入
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1705 listener 创建房间"..getTableString(msg))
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
---@param notSmallCard int 不要小牌   0  要  1  不要    不要小牌的时候房间最大人数必须不能大于5个人     --必填
function M.request(minBetNum,maxBetNum,isGuiPai,isZhaDanMax,yingCall,twoIsTwenty,baShu,payType,startNum,maxUserNum,difen,notSmallCard)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutInt("minBetNum", minBetNum)
    sfsObj:PutInt("maxBetNum", maxBetNum)
    sfsObj:PutBool("isGuiPai", isGuiPai)
    sfsObj:PutBool("isZhaDanMax", isZhaDanMax)
    sfsObj:PutBool("yingCall", yingCall)
    sfsObj:PutBool("twoIsTwenty", twoIsTwenty)
    sfsObj:PutInt("baShu", baShu)
    sfsObj:PutInt("payType", payType)
    sfsObj:PutInt("startNum", startNum)
    sfsObj:PutInt("maxUserNum", maxUserNum)
    sfsObj:PutInt("difen", difen)
    sfsObj:PutInt("notSmallCard", notSmallCard)
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd, exRequest)
    UnityEditorLog("1705 request 创建房间")
end
return M 