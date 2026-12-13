---
--- Created by Administrator.
--- DateTime: 2018/10/26 10:29
--- Info:加入房间
---

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1706"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        -- 加入失败时显示服务端返回的错误信息
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg ~= nil and errMsg ~= "" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg})
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
        end
        Event.Brocast(M.cmd, msg)
        return
    end

    msg.roomId = sfsObj:GetUtfString("roomId")              --房间号
    msg.roomToken = sfsObj:GetUtfString("roomToken")              --房间令牌
    msg.displayRoomId = sfsObj:GetUtfString("displayRoomId")      --显示用房间号(6位纯数字)
    msg.roomType = sfsObj:GetInt("roomType")          --房间类型：0-大厅，1-俱乐部房间
    msg.roomStatus = sfsObj:GetInt("roomStatus")            --房间状态：0-初始化，1-准备，2-游戏中，3-结算，4-结束
    msg.owner = sfsObj:GetInt("owner")          --房主的ID
    msg.currentBaNo = sfsObj:GetInt("currentBaNo")          --当前把数

    msg.playerInfo = {}
    local playerInfo = sfsObj:GetSFSArray("playerInfo");
    if nil ~= playerInfo then
        for i=0,playerInfo:Size()-1 do
            local items = {};
            local arrayObj = playerInfo:GetSFSObject(i);
            items.nickName = arrayObj:GetUtfString("nickName");--昵称,
            items.userId = arrayObj:GetInt("userId");--玩家id
            items.icon = arrayObj:GetUtfString("icon");--玩家头像url
            items.sitDownIndex = arrayObj:GetInt("sitDownIndex");--坐标下标
            -- items.identity = arrayObj:GetInt("identity");--0未定义，1庄家
            -- items.score = arrayObj:GetLong("score");--分数
            items.score = arrayObj:GetInt("score");--分数
            items.status = arrayObj:GetInt("status");--玩家状态：0初始化，1准备，2战斗中
            items.onlineStatus = arrayObj:GetInt("onlineStatus");--在线状态:0在线,1离线
            items.sitDownIndex = arrayObj:GetInt("sitDownIndex")            --玩家位置下标
            table.insert(msg.playerInfo,items)
       end
    end

    local ruleInfo = sfsObj:GetUtfString("ruleInfo")
    if nil ~= ruleInfo then
        --ruleInfo示例：
        --{
        --    startScore :  int 1000; 当前房间的准入分数
        --    payType ： int  支付方式
        --    difen : int  房间每局要下的低分
        --    baNum:  int 房间总把数
        --    startNum : int y游戏开始人数
        --    maxUserNum ：int 房间最大人数
        --    maxBetNum : int 房间最大下注人数
        --    minBetNum: int  房间最小下注人数
        --    isGuipai :  boolean    true 需要鬼牌   false 不需要鬼牌
        --    twoIstwenty :boolean true  二当二十  false二不当二十
        --    yingCall:boolean true 硬叫房  false 非硬叫
        --    zhadanMax:boolean true 炸弹最大 false 非炸弹最大
        --    notSamllCard  ：int  0表示需要小牌  1表示不要小牌
        --
        --    canVoice  :  int  是否开启语音  0 表示开启  1表示关闭语音
        --
        --}
        msg.ruleInfo = json.decode(ruleInfo)
    end

    msg.clubId = sfsObj:GetInt("clubId") --俱乐部id  0代表没有
    msg.roomClubId = sfsObj:GetInt("roomClubId")              --当前房间的俱乐部
    
    Event.Brocast(M.cmd,msg)
    UnityEditorLog("1706 listener 加入房间"..getTableString(msg))
end

---@param roomId string 房间号     --必填
---@param token string 俱乐部房间时 用到该判断  大厅房间可以不传
function M.request(roomId,token,clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("roomId",roomId)
    if token ~= nil then 
        sfsObj:PutUtfString("token",token)
    end
    if nil ~= clubId then
        sfsObj:PutInt("clubId",clubId);
    end
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj)
    cmdHandler.Send(M.cmd,exRequest)
    UnityEditorLog("1706 request 加入房间")
end
return M 