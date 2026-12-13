---
--- Created by Tool
--- DateTime: 
--- Des: Join 
---

require "Common.define"
local Event = require "events"
local List = require "Util.CSharpList"
local Event = require "events"
local json = require "cjson"
local luaAppConfig = require "Common.LuaAppConfig"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local userData = require "Common.UserData"

local cmd_1212 = require "Network.cmd.JunLiMahjong.1212"
local cmd_1209 = require "Network.cmd.JunLiMahjong.1209"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongJoinPanel = {};
local this = JunLiMahjongJoinPanel;

local imageJoin
local btnClear
local btnDelete
local btnCommit
local btnClose
local anyKeyboarBtn
local roomIdTxts= {}
local imageWaiting

local keyboardValueList = List:New()

local clubId
local roomId
local token

--启动事件--
function JunLiMahjongJoinPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongJoinPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1212.cmd,this.Callback_Join)
    Event.AddListener(cmd_1209.cmd,this.Callback_1209)
end

function JunLiMahjongJoinPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongJoinPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1212.cmd,this.Callback_Join)
    Event.RemoveListener(cmd_1209.cmd,this.Callback_1209)
end

function JunLiMahjongJoinPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 
    imageJoin = LuaHelper.FindComponent(transform,"Join","RectTransform")

    btnClear = LuaHelper.FindComponent(transform,"Join/Button_Clear","Button")
    listener = UIEventListener.Get(btnClear.gameObject)
    listener.onClick = this.OnClickClear
    btnDelete = LuaHelper.FindComponent(transform,"Join/Button_Delete","Button")
    listener = UIEventListener.Get(btnDelete.gameObject)
    listener.onClick = this.OnClickDelete
    btnClose = LuaHelper.FindComponent(transform,"Join/Button_Close","Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    imageWaiting = LuaHelper.FindComponent(transform,"Image_Waiting","Image")

    for i = 0,9 do
        anyKeyboarBtn = LuaHelper.FindComponent(transform,string.format("Join/%d",i),"Button") 
        listener = UIEventListener.Get(anyKeyboarBtn.gameObject) 
        listener.onClick = this.OnClickKeyboard 
    end

    roomIdTxts = {}
    for i = 0,5 do
        roomIdTxts[i] = LuaHelper.FindComponent(transform, string.format("Join/Text_Result%d",i),"Text")
        roomIdTxts[i].text = ""
    end
    listener = nil 
end

function JunLiMahjongJoinPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if (nil ~= argTable) and (nil ~= argTable.roomId) then
        roomId = argTable.roomId
        token = argTable.token
    end
    this:Clear()
    LuaHelper.SetActive(imageJoin, true)
    LuaHelper.SetActive(imageWaiting, false)
    if gameData.roomData ~= nil and next(gameData.roomData) ~= nil then 
        if argTable ~= nil and argTable.roomId ~= nil and argTable.clubId ~= nil and argTable.token ~= nil then
            LuaHelper.SetActive(imageJoin, false)
            LuaHelper.SetActive(imageWaiting, true)
            this.GetGPS(argTable)
            return
        end
        this.GetGPS()
    else
        if argTable ~= nil and argTable.roomId ~= nil and argTable.clubId ~= nil and argTable.token ~= nil then
            LuaHelper.SetActive(imageJoin, false)
        end
        LuaHelper.SetActive(imageWaiting, true)
        -- Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 60, cmd = cmd_1212})
        coroutine.start(this.Http_coroutine,argTable)
    end
end

function JunLiMahjongJoinPanel.Http_coroutine(argTable)
    local url = string.format("http://%s:7705/mahjong.room.GetGameInfo_createRoomSetting.shtml",luaAppConfig.HallHost)
    local www = WWW(url)--,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))

        gameData.roomData = msg

        if argTable ~= nil then 
            this.GetGPS(argTable)
        else
            this.GetGPS()
            LuaHelper.SetActive(imageWaiting, false)
        end
    end
end

function JunLiMahjongJoinPanel.GetGPS(argTable)
    if (nil ~= argTable.sxe) and (not argTable.sxe) then --不开启防作弊的情况
        if argTable ~= nil and argTable.roomId ~= nil and argTable.clubId ~= nil and argTable.token ~= nil then
            clubId = argTable.clubId
            cmd_1212.request(tostring(argTable.roomId),argTable.token,clubId)--,tonumber(argTable.clubId))
        end
        return
    end
    if Application.platform == RuntimePlatform.WindowsEditor or Application.platform == RuntimePlatform.WindowsPlayer then 
        local longitude = 38.897826
        local latitude = -77.036427
        -- 38.897826, -77.036427
        userData.longitude = longitude
        userData.latitude = latitude
        cmd_1209.request(tostring(longitude),tostring(latitude))
        if argTable ~= nil and argTable.roomId ~= nil and argTable.clubId ~= nil and argTable.token ~= nil then
            clubId = argTable.clubId
            cmd_1212.request(tostring(argTable.roomId),argTable.token,clubId)--,tonumber(argTable.clubId))
        end
        return
    end
    local func = function(status , latitude , longitude , timestamp , altitude , horizontalAccuracy , verticalAccuracy)
        -- status   0-成功，1-未开启定位权限，2-获取位置信息超时，3-无法确定设备位置

        if status == 0 then
            userData.longitude = longitude
            userData.latitude = latitude
            cmd_1209.request(tostring(longitude),tostring(latitude))
            if argTable ~= nil and argTable.roomId ~= nil and argTable.clubId ~= nil and argTable.token ~= nil then
                clubId = argTable.clubId
                cmd_1212.request(tostring(argTable.roomId),argTable.token,clubId)--,tonumber(argTable.clubId))
            end
        elseif status == 1 then 
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="未开启定位权限"})
            if nil ~= roomId then
                this.OnClickClose()
            end
        elseif status == 2 then 
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取位置信息超时"})
            if nil ~= roomId then
                this.OnClickClose()
            end
        elseif status == 3 then 
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="无法确定设备位置"})
            if nil ~= roomId then
                this.OnClickClose()
            end
        end
    end
    LuaHelper.GetGps(func)
end

function JunLiMahjongJoinPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    imageJoin = nil 
    btnClear = nil
    btnDelete = nil
    btnCommit = nil
    btnClose = nil
    anyKeyboarBtn = nil
    roomIdTxts = nil
    clubId = nil
    roomId = nil
    imageWaiting = nil
    --logWarn("JunLiMahjongJoinPanel.OnDestroy---->>>");
end

function JunLiMahjongJoinPanel.OnClickClear(go)
    keyboardValueList:Clear() 
    for i = 0,#roomIdTxts do
        roomIdTxts[i].text = "" 
    end
end

function JunLiMahjongJoinPanel.OnClickDelete(go)
    if  keyboardValueList:Count() > 0 then
        keyboardValueList:RemoveAt(keyboardValueList:Count()) 
        this:ShowRoomId() 
    end
end


function JunLiMahjongJoinPanel.OnClickClose(go)
    --if clubId ~= nil then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "JunLiMahjong" })
    --end
    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongJoinPanel")
end

function JunLiMahjongJoinPanel.OnClickKeyboard(go)
    -- log(tostring(go.name))
    if userData.longitude == 0 and userData.latitude == 0 then 
        this.GetGPS()
        return 
    end
    local item = go.name 
    if keyboardValueList:Count() < 6 then
        keyboardValueList:Add(item) 
        this:ShowRoomId() 
    end
end

function JunLiMahjongJoinPanel:ShowRoomId()
    local count = keyboardValueList:Count() 
    for i = 1 , count do
        roomIdTxts[i-1].text = keyboardValueList[i] 
    end

    for i = count , table.getn(roomIdTxts) do
        roomIdTxts[count].text = "" 
    end

    this:TriggerEnterEvent(count) 
end

function JunLiMahjongJoinPanel:TriggerEnterEvent(count)
    if count == 6 then
        local number = "" 
        for i = 1, keyboardValueList:Count()  do
            number = number..keyboardValueList[i] 
        end
        cmd_1212.request(number,nil,clubId)
    end
end

function JunLiMahjongJoinPanel:Clear()
    UnityEditorLog("clear")
    keyboardValueList:Clear() 
    for i = 0,#roomIdTxts do
        roomIdTxts[i].text = "" 
    end
end

function JunLiMahjongJoinPanel.Callback_Join(msg)
    UnityEditorLog(string.format("-----s2c----1212msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then 
        gameData.clubId = msg.clubId or 0
        gameData.roomClubId = msg.roomClubId or 0          --当前房间的俱乐部
        gameData.roomId = msg.roomId
        gameData.timeout = msg.timeout 
        gameData.SetRuleInfo(msg.ruleInfo)
        -- gameData.ruleInfo = msg.ruleInfo 
        gameData.roomType = msg.roomType
        for key,v in ipairs(msg.playerInfo) do
            local player = {SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status , Sex = v.sex ,Score = v.score ,OnlineStatus = v.onlineStatus}
            gameData.playerInfoByUserId[tostring(v.userId)] = player 
            gameData.playerInfoBySeatId[tostring(v.sitDownIndex)] = player 
        end
        gameData.IsOnRoom = true
        if IsPanelActive("ClubViewPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubViewPanel");
        end
        if IsPanelActive("ClubRoomPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel");
        end
        if not IsPanelActive("JunLiMahjongGamePanel") then 
            msg.token = token
            Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGamePanel",msg) 
        end
        if IsPanelActive("JunLiMahjongMainPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel") 
        end
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongJoinPanel")
    else
        if nil ~= roomId then
            this.OnClickClose()
        end
    end
end

function JunLiMahjongJoinPanel.Callback_1209(msg)
    UnityEditorLog(string.format("-----s2c----1209msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then 
        
    end
end

