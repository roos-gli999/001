---
--- Created by Administrator.
--- DateTime: 2018/3/21 10:54
--- Info: 登陆
---
require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local errDefine = require "Common.ErrDefine"
local json = require "cjson"

local M = {}
M.cmd = Sfs2X.Core.SFSEvent.LOGIN
function M.listener(evt)
    --Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
    --print("login callback")
    local sfsObj = LuaHelper.GetBaseEventParam(evt, "data")
    local msg = {}
    msg.code = sfsObj:GetInt("code")               --错误码 0:正常 1：用户被停用 2：账密错误（试玩账号提示无效邀请码）3:系统异常，请联系客服
    msg.uid  = sfsObj:GetInt("uid")                --玩家ID
    msg.nickName = sfsObj:GetUtfString("nickName") --昵称
    msg.head = sfsObj:GetUtfString("head")
    msg.sex = sfsObj:GetInt("sex")
    msg.clientIP = sfsObj:GetUtfString("clientIP") --client IP

    msg.diamond = sfsObj:GetInt("diamond")
    local belongings = sfsObj:GetUtfString("belongings")
    log("belongings:"..tostring(belongings))
    msg.roomCard = 0
    msg.gold = 0
    msg.niuDou = 0
    msg.maQuan = 0
    if (nil~=belongings) and (""~=belongings) then
        local temp = json.decode(belongings)
        if nil ~= temp then
            for k,v in pairs(temp) do
                if k == "1" then
                    msg.roomCard = v
                elseif k == "2" then
                    msg.gold = v
                elseif k == "3" then
                    msg.niuDou = v
                elseif k == "4" then
                    msg.maQuan = v
                end
            end
        end
    else
        log("belongings 为nil")
    end

    msg.inviteCode = sfsObj:GetInt("inviteCode")
    msg.roomId = sfsObj:GetUtfString("roomId") --重连房间用
    msg.groupId = sfsObj:GetUtfString("groupId") --重连房间用
    msg.gameId = sfsObj:GetInt("gameId")       --重连房间用
    msg.ip = sfsObj:GetUtfString("ip")         --重连房间用
    msg.port = sfsObj:GetInt("port")           --重连房间用
    msg.zone = sfsObj:GetUtfString("zone")     --重连房间用
    msg.clubId = sfsObj:GetUtfString("clubId")     --重连房间用

    msg.loginToken = sfsObj:GetUtfString("loginToken")
    msg.tokenValidTime = sfsObj:GetInt("tokenValidTime")
    -- 房间会话(可选字段;C# WebSocketNetworkManager 也会自动捕获)
    if sfsObj:ContainsKey("reconnectToken") then
        msg.reconnectToken = sfsObj:GetUtfString("reconnectToken")
    end
    if sfsObj:ContainsKey("sessionVer") then
        msg.sessionVer = sfsObj:GetInt("sessionVer")
    end

    if msg.code ~= 0 then
        local errMsg = sfsObj:GetUtfString("error")
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errMsg});
    end
    local tableHelper = require "Util.TableHelper"
    print(string.format("cmd:%s -> msg:%s",M.cmd,tableHelper.table_2_str(msg)))
    Event.Brocast(M.cmd,msg)
    if msg.code == 0 then
        Event.Brocast(GameEvent.StartBeat, {})

        -- 登录成功：保存用户数据并跳转到主界面
        local userData = require "Common.UserData"
        userData.Reset()
        userData.ID = msg.uid
        userData.NickName = msg.nickName
        userData.Head = msg.head
        userData.Sex = msg.sex
        userData.Diamond = msg.diamond
        userData.Gold = msg.gold
        userData.NiuDou = msg.niuDou
        userData.RoomCard = msg.roomCard
        userData.MaQuan = msg.maQuan
        userData.InviteCode = msg.inviteCode
        userData.clientIP = msg.clientIP
        if msg.loginToken and msg.loginToken ~= "" then
            userData.loginToken = msg.loginToken
        end

        logWarn("=== 登录成功! 打开MainPanel === roomId="..tostring(msg.roomId).." gameId="..tostring(msg.gameId))
        -- 断线重连：服务端登录时返回未结束的房间号(非空且非"0")，带着 roomId 进 MainPanel 触发自动回桌
        -- (MainPanel.ShowViewByArgs 会注册该游戏的WS协议处理器并打开游戏面板发1726)。否则普通登录进大厅/俱乐部。
        if msg.roomId ~= nil and msg.roomId ~= "" and msg.roomId ~= "0" then
            Event.Brocast(GameEvent.ShowUI, "MainPanel", {roomId = msg.roomId, gameId = msg.gameId, ip = msg.ip, port = msg.port, zone = msg.zone})
        else
            Event.Brocast(GameEvent.ShowUI, "MainPanel")
        end
        Event.Brocast(GameEvent.CloseUI, "LoginPanel")
    end
    if IsPanelActive("RequestingPanel") then
        UnityEditorLog("Sfs2X.Core.SFSEvent.LOGIN CloseUI RequestingPanel")
        Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
    end
end

---@param userName string 手机版账号（试玩时输入邀请码）
---@param language string 语言ID
---@param loginPwd string 密码（试玩账号留空）
---@param type number 0:试玩帐号，1:正式账号
---@param zone string 服务器zone
---@param loginType number 登陆类型，0:手机登陆，1:微信登陆,2验证码
---@param nickName string 微信昵称
---@param head string 微信头像url
---@param sex number 微信性别，0:男 1:女
function M.request(userName, language, loginPwd, type, zone, loginType, nickName, head, sex ,verifyCode,loginToken,isReconnect)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New()
    sfsObj:PutUtfString("language",language)
    sfsObj:PutInt("type", type)
    local pwd = Util.md5(loginPwd)
    sfsObj:PutUtfString("loginPwd", pwd)
    sfsObj:PutInt("loginType",loginType)
    sfsObj:PutUtfString("nickName", nickName)
    sfsObj:PutUtfString("head", head)
    sfsObj:PutInt("sex", sex)
    if verifyCode ~= nil then 
        sfsObj:PutUtfString("verifyCode", verifyCode)
    end
    if loginToken ~= nil then
        sfsObj:PutUtfString("loginToken", loginToken)
    end
    sfsObj:PutBool("isReconnect", isReconnect == true)
    -- print(string.format("----loginType---->%s",loginType))
    local loginRequest = Sfs2X.Requests.LoginRequest.New(userName, pwd, zone, sfsObj)
    networkMgr:Send(loginRequest)
    UnityEditorLog("Sfs2X.Core.SFSEvent.LOGIN ShowUI RequestingPanel")
    Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    --Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    print(string.format("request cmd:%s,userName:%s,language:%s,loginPwd:%s,type:%d,zone:%s,loginType:%d,nickName:%s,head:%s,sex:%d",M.cmd,userName,language,loginPwd,type,zone,loginType,nickName,head,sex))
end
return M