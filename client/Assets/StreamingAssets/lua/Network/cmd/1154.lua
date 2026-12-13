--
---获取玩家在俱乐部的战绩信息
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {} 
M.cmd = "1154"
function M.listener(evt)
    local msg = {} 
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params") 
    msg.code = sfsObj:GetInt("code")                        --0代表成功，其他皆失败，参考错误码说明
    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end

    --local RESULT = sfsObj:GetSFSArray("RESULT")       --战绩数据结构
    --msg.RESULT = {}
    --if nil ~= RESULT then
    --    for i = 0, RESULT:Size()-1 do
    --        local tab = {}
    --        local arrayObj = RESULT:GetSFSObject(i);
    --        tab.roomId = arrayObj:GetUtfString("roomId")    -- Stinrg 房间号
    --        tab.gameCode = arrayObj:GetUtfString("gameCode")    -- String 游戏 那个游戏  对应游戏的zone
    --        tab.roomSoleId = arrayObj:GetUtfString("roomSoleId")    -- Striong 房间唯一id
    --        tab.uniqueCode = arrayObj:GetUtfString("uniqueCode")    -- String 房间code
    --        tab.roomType = arrayObj:GetInt("roomType")              --int 房间类型
    --        tab.baNum = arrayObj:GetInt("baNum")              --int  房间的局数
    --        tab.createTime = arrayObj:GetLong("createTime")              --long 战绩的时间戳
    --        tab.playerArrInfo = {}
    --        local playerArrInfo = arrayObj:GetSFSArray("playerArrInfo")
    --        if nil ~= playerArrInfo then
    --            for i = 0, playerArrInfo:Size()-1 do
    --                local tab1 = {}
    --                local arrayObj1 = playerArrInfo:GetSFSObject(i);
    --                tab1.playerId = arrayObj1:GetInt("playerId")    -- int 玩家id
    --                tab1.playerName = arrayObj1:GetUtfString("playerName")    -- String 玩家昵称
    --                tab1.gameScore = arrayObj1:GetInt("gameScore")    -- int  玩家最后分数
    --                table.insert(tab.playerArrInfo,tab1)
    --            end
    --        end
    --        table.insert(msg.RESULT,tab)
    --    end
    --end

    local RESULT = sfsObj:GetUtfString("RESULT") --  战绩数据结构
    if nil ~= RESULT then
        --RESULT数据结构示列【
        --{
        --roomId：Stinrg 房间号
        --gameCode ： String 游戏 那个游戏  对应游戏的zone
        --roomType ： int 房间类型
        --baNum ： int  房间的局数
        --createTime  ： long 战绩的时间戳
        --playerArrInfo ：SFSArray  玩家输赢信息
        --【
        --    {
        --    playerId ： int 玩家id
        --    playerName ：String 玩家昵称
        --    gameScore ： int  玩家最后分数
        --    }，{。。。。。。}
        --
        --】
        --}，{。。。。}
        --】
        msg.RESULT = json.decode(RESULT)
    end

    msg.pageSize = sfsObj:GetInt("pageSize")       --每页大小
    msg.pageNo = sfsObj:GetInt("pageNo")       --当前页
    msg.totalPage = sfsObj:GetInt("totalPage")       --总页数

    Event.Brocast(M.cmd,msg)
end

function M.request(clubId,toUserId,strartTime,endTime,pageNo,isSubClub,gameCode)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("clubId",clubId) -- 俱乐部号
    if nil ~= toUserId then
        sfsObj:PutInt("toUserId",toUserId) -- 俱乐部那个玩家 可以不传
    end
    if nil ~= strartTime then
        sfsObj:PutLong("strartTime",strartTime) -- 十三位时间戳开始时间  可以不传
    end
    if nil ~= endTime then
        sfsObj:PutLong("endTime",endTime) -- 十三位时间戳  结束的时间  可以不传
    end
    sfsObj:PutInt("pageNo",pageNo) -- 第几页的数据  0为第一页
    if nil ~= isSubClub then
        sfsObj:PutInt("isSubClub",isSubClub) -- 不传或者0 表示查看本俱乐部的所有人战绩 其他表示所有副俱乐部的战绩
    end
    sfsObj:PutUtfString("gameCode",gameCode); --那个游戏的
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
end
return M;