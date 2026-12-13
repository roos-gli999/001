---
--- Created by Tool
--- DateTime: 
--- Des: Main 
---

require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local Event = require "events"
local json = require "cjson"
local userData = require "Common.UserData"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local JunLiMahjongData = require "Logic.JunLiMahjong.JunLiMahjongData"
local uiUtils = require "Util.UiUtils"
local luaAppConfig = require "Common.LuaAppConfig"

local cmd_login = require "Network.cmd.login"

local cmd_1202 = require "Network.cmd.JunLiMahjong.1202"
local cmd_1209 = require "Network.cmd.JunLiMahjong.1209"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongMainPanel = {};
local this = JunLiMahjongMainPanel;


local variable = {}


--启动事件--
function JunLiMahjongMainPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongMainPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);

    Event.AddListener(cmd_login.cmd, this.CallbackLogin)

    Event.AddListener(cmd_1202.cmd,this.Callback_1202)
    Event.AddListener(cmd_1209.cmd,this.Callback_1209)
end

function JunLiMahjongMainPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongMainPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);

    Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)

    Event.RemoveListener(cmd_1202.cmd,this.Callback_1202)
    Event.RemoveListener(cmd_1209.cmd,this.Callback_1209)
end

function JunLiMahjongMainPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 
    variable.mainView = LuaHelper.FindRectTransform(transform,"Main")

    variable.textDiamond = LuaHelper.FindComponent(variable.mainView, "Text_Diamond", "Text")
	variable.textRoomCard = LuaHelper.FindComponent(variable.mainView, "Text_FangKa", "Text")
	variable.textMaQuan = LuaHelper.FindComponent(variable.mainView, "Text_MaQuan", "Text")

	variable.btnEnter = LuaHelper.FindComponent(variable.mainView,"Button_Join","Button")
	listener = UIEventListener.Get(variable.btnEnter.gameObject)
	listener.onClick = this.OnClickEnter

	variable.btnCreate = LuaHelper.FindComponent(variable.mainView,"Button_Create","Button")
	listener = UIEventListener.Get(variable.btnCreate.gameObject)
	listener.onClick = this.OnClickCreate

	variable.btnGoldRoom = LuaHelper.FindComponent(variable.mainView,"Button_GoldRoom","Button")
	listener = UIEventListener.Get(variable.btnGoldRoom.gameObject)
	listener.onClick = this.OnClickGoldRoom

	variable.btnCompetitionRoom = LuaHelper.FindComponent(variable.mainView,"Button_CompetitionRoom","Button")
	listener = UIEventListener.Get(variable.btnCompetitionRoom.gameObject)
	listener.onClick = this.OnClickCompetitionRoom

	variable.btnExit = LuaHelper.FindComponent(variable.mainView, "Button_Exit", "Button")
	listener = UIEventListener.Get(variable.btnExit.gameObject)
	listener.onClick = this.OnClickExit

	variable.btnHistory = LuaHelper.FindComponent(variable.mainView, "Button_History", "Button")
	listener = UIEventListener.Get(variable.btnHistory.gameObject)
	listener.onClick = this.OnClickHistory


	variable.goldView = LuaHelper.FindRectTransform(transform,"Gold")

	variable.btnChuji = LuaHelper.FindComponent(variable.goldView,"Button_ChuJi","Button")
	listener = UIEventListener.Get(variable.btnChuji.gameObject)
	listener.onClick = this.OnClickChuji

	variable.btnZhongji = LuaHelper.FindComponent(variable.goldView,"Button_ZhongJi","Button")
	listener = UIEventListener.Get(variable.btnZhongji.gameObject)
	listener.onClick = this.OnClickZhongji

	variable.btnGaoji = LuaHelper.FindComponent(variable.goldView,"Button_GaoJi","Button")
	listener = UIEventListener.Get(variable.btnGaoji.gameObject)
	listener.onClick = this.OnClickGaoji

    variable.renShuItem = {}
    variable.renShuItem[1] =  LuaHelper.FindComponent(variable.goldView, "Button_ChuJi/Image_RenShu/Text_RenShu", "Text")
    variable.renShuItem[2] =  LuaHelper.FindComponent(variable.goldView, "Button_ZhongJi/Image_RenShu/Text_RenShu", "Text")
    variable.renShuItem[3] =  LuaHelper.FindComponent(variable.goldView, "Button_GaoJi/Image_RenShu/Text_RenShu", "Text")

	variable.btnReturn = LuaHelper.FindComponent(variable.goldView, "Button_Exit", "Button")
	listener = UIEventListener.Get(variable.btnReturn.gameObject)
	listener.onClick = this.OnClickReturnMain


	variable.matching = LuaHelper.FindRectTransform(transform,"Matching")

	variable.btnCancel = LuaHelper.FindComponent(variable.matching, "Button_Cancel", "Button")
	listener = UIEventListener.Get(variable.btnCancel.gameObject)
	listener.onClick = this.OnClickCancel

    variable.textCancel = LuaHelper.FindComponent(variable.matching, "Button_Cancel/Text", "Text")

    variable.textMatch = LuaHelper.FindComponent(variable.matching, "Text", "Text")
    variable.textMatchTips = LuaHelper.FindComponent(variable.matching, "Text_Tips", "Text")


    variable.matchView = LuaHelper.FindRectTransform(transform,"Match")

    variable.btnReturnFromMatch = LuaHelper.FindComponent(variable.matchView, "Button_Exit", "Button")
    listener = UIEventListener.Get(variable.btnReturnFromMatch.gameObject)
    listener.onClick = this.OnClickReturnMain

    variable.matchItems = {}
    for i=1,3 do
        local tmp = {}
        tmp.imageBG = LuaHelper.FindComponent(variable.matchView,  string.format("Image_Match%d/%d",i,(i+10)), "Image")
        listener = UIEventListener.Get(tmp.imageBG.gameObject)
        listener.onClick = this.OnClickInfo
        tmp.textZhuangtai = LuaHelper.FindComponent(variable.matchView,  string.format("Image_Match%d/Text_Zhuangtai",i), "Text")
        tmp.textBaomingrenshu = LuaHelper.FindComponent(variable.matchView,  string.format("Image_Match%d/Text_Baomingrenshu",i), "Text")
        tmp.textZongrenshu = LuaHelper.FindComponent(variable.matchView,  string.format("Image_Match%d/Text_Zongrenshu",i), "Text")
        tmp.textReward = LuaHelper.FindComponent(variable.matchView,  string.format("Image_Match%d/Reward/Viewport/Content",i), "Text")
        tmp.btnSignup = LuaHelper.FindComponent(variable.matchView,  string.format("Image_Match%d/%d",i,i), "Image")
        listener = UIEventListener.Get(tmp.btnSignup.gameObject)
        listener.onClick = this.OnClickSignup

        table.insert(variable.matchItems , tmp)
    end

    variable.imageInfo = LuaHelper.FindComponent(variable.matchView,"Image_Info", "Image")
    variable.textMS = LuaHelper.FindComponent(variable.matchView, "Image_Info/Text_ms", "Text")
    variable.textRS = LuaHelper.FindComponent(variable.matchView, "Image_Info/Text_rs", "Text")
    variable.textJF = LuaHelper.FindComponent(variable.matchView, "Image_Info/Text_jf", "Text")
    variable.textTTGZ = LuaHelper.FindComponent(variable.matchView, "Image_Info/Text_ttgz", "Text")

    variable.btnCloseInfo = LuaHelper.FindComponent(variable.matchView, "Image_Info/Button_Close", "Button")
    listener = UIEventListener.Get(variable.btnCloseInfo.gameObject)
    listener.onClick = this.OnClickCloseInfo


end

function JunLiMahjongMainPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    variable.textDiamond.text = tostring(userData.Diamond)
	variable.textRoomCard.text = tostring(userData.RoomCard)
	variable.textMaQuan.text = tostring(userData.MaQuan)
    cmd_1202.request()

    if nil ~= argTable and nil ~= argTable.roomId and argTable.roomId ~= "" then 
        local tmp = {}
        tmp.reconnectRoomId = argTable.roomId
        if not IsPanelActive("JunLiMahjongGamePanel") then 
            Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGamePanel",tmp) 
        end
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel")
        return
    end

    if gameData.clubId ~= nil and gameData.clubId ~= 0 then 
        Event.Brocast(GameEvent.ShowUI,"MainPanel", {from = "JunLiMahjong",clubId = gameData.clubId})
        Event.Brocast(GameEvent.PlayBGM,1)
        gameData.clubId = 0 
        if IsPanelActive("JunLiMahjongMainPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel") 
        end
        return
    end

    coroutine.start(this.Http_coroutine)

    this.GetGPS()
end

function JunLiMahjongMainPanel.GetGPS()
    if Application.platform == RuntimePlatform.WindowsEditor or Application.platform == RuntimePlatform.WindowsPlayer then 
        local longitude = 38.897826
        local latitude = -77.036427
        -- 38.897826, -77.036427
        userData.longitude = longitude
        userData.latitude = latitude
        cmd_1209.request(tostring(longitude),tostring(latitude))
        return
    end
    local func = function(status , latitude , longitude , timestamp , altitude , horizontalAccuracy , verticalAccuracy)
        -- status   0-成功，1-未开启定位权限，2-获取位置信息超时，3-无法确定设备位置
        UnityEditorLog("status:   " .. status)
        UnityEditorLog("latitude:   " .. latitude)
        UnityEditorLog("longitude:   " .. longitude)
        -- UnityEditorLog("timestamp:   " .. timestamp)
        -- UnityEditorLog("altitude:   " .. altitude)
        -- UnityEditorLog("horizontalAccuracy:   " .. horizontalAccuracy)
        -- UnityEditorLog("verticalAccuracy:   " .. verticalAccuracy)
        if status == 0 then 
            -- local str = string.format("N:%s,E:%s",latitude,longitude)
            -- Event.Brocast(GameEvent.ShowUI,"TipPanel",{content=str})
            userData.longitude = longitude
            userData.latitude = latitude
            cmd_1209.request(tostring(longitude),tostring(latitude))
        elseif status == 1 then 
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="未开启定位权限"})
        elseif status == 2 then 
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取位置信息超时"})
        elseif status == 3 then 
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="无法确定设备位置"})
        end
    end
    LuaHelper.GetGps(func)
end

function JunLiMahjongMainPanel.Http_coroutine()
    local url = string.format("http://%s:7706/mahjong.room.GetGameInfo_createRoomSetting.shtml",luaAppConfig.HallHost)
    local www = WWW(url)--,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        gameData.roomData = msg
    end
end

--[[
    {
        "roomFeeType":1,
        "enterMinCoin":0,
        "playerNum":4,
        "initScore":0,
        "payType":0,
        "enterMaxCoin":0,
        "roomFee":2,
        "baNum":0,
        "name":"",
        "id":1,
        "roomType":1
    },
    {
        "roomFeeType":1,
        "enterMinCoin":0,
        "playerNum":4,
        "initScore":0,
        "payType":0,
        "enterMaxCoin":0,
        "roomFee":4,
        "baNum":0,
        "name":"",
        "id":2,
        "roomType":1
    },
--]]

function JunLiMahjongMainPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;
    --logWarn("JunLiMahjongMainPanel.OnDestroy---->>>");
end


function JunLiMahjongMainPanel.OnClickHistory(go)
    -- 走统一战绩面板 RecordPanel(WS 1301/1302)，直达麻将战绩。旧 JunLiMahjongRecordPanel 仍指向
    -- 退役的 SFS2X 1107 + 7707/7708 端口 + 转转/红中宝游戏码，已废弃。
    if not IsPanelActive("RecordPanel") then
        Event.Brocast(GameEvent.ShowUI,"RecordPanel", {gameCode = "mahjong"})
    end
end

function JunLiMahjongMainPanel.OnClickExit(go)
	Event.Brocast(GameEvent.ShowUI,"MainPanel", {from = "JunLiMahjong"})
	Event.Brocast(GameEvent.PlayBGM,1)
	if IsPanelActive("JunLiMahjongMainPanel") then 
    	Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel") 
    end
end

function JunLiMahjongMainPanel.OnClickEnter(go)
	Event.Brocast(GameEvent.ShowUI,"JunLiMahjongJoinPanel")
end

function JunLiMahjongMainPanel.OnClickCreate(go)
	Event.Brocast(GameEvent.ShowUI,"JunLiMahjongCreatPanel")
end

function JunLiMahjongMainPanel.OnClickGoldRoom(go)
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "暂未开放", time = 5})
    -- if userData.Gold < 1000 then 
    --     Cmd_1795.request()
    -- else
	   -- LuaHelper.SetActive(variable.mainView, false)
	   -- LuaHelper.SetActive(variable.matching, false)
    --    LuaHelper.SetActive(variable.matchView, false)
    --    LuaHelper.SetActive(variable.imageInfo, false)
    --    LuaHelper.SetActive(variable.goldView, true)
    --    Cmd_1796.request(0)
    --    if nil ~= timer1796 then
    --        timer1796:Stop()
    --    end
    -- end
end

function JunLiMahjongMainPanel.OnClickCompetitionRoom(go)
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "暂未开放", time = 5})
 --    LuaHelper.SetActive(variable.mainView, false)
 --    LuaHelper.SetActive(variable.matching, false)
 --    LuaHelper.SetActive(variable.matchView, true)
 --    LuaHelper.SetActive(variable.imageInfo, false)
 --    LuaHelper.SetActive(variable.goldView, false)
 --    Cmd_1796.request(2)
 --    if nil ~= timer1796 then
 --        timer1796:Stop()
 --    end
 --    timer1796 = Timer.New(
 --        function()
 --            Cmd_1796.request(2)
 --        end,
 --        5,
 --        -1,
 --        false)
 --    timer1796:Start()
end

function JunLiMahjongMainPanel.OnClickChuji(go)
	-- if userData.Gold < 1000  then 
	-- 	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "金币不足", time = 3})
	-- elseif userData.Gold > 50000 then 
	-- 	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "金币过多", time = 3})
	-- else
		Cmd_1791.request(1)
        matchType = 1
	-- end
end

function JunLiMahjongMainPanel.OnClickZhongji(go)
	-- if userData.Gold < 30000  then 
	-- 	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "金币不足", time = 3})
	-- elseif userData.Gold > 300000 then 
	-- 	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "金币过多", time = 3})
	-- else
		Cmd_1791.request(2)
        matchType = 2
	-- end
end

function JunLiMahjongMainPanel.OnClickGaoji(go)
	-- if userData.Gold < 200000  then 
	-- 	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "金币不足", time = 3})
	-- else
		Cmd_1791.request(3)
        matchType = 3
	-- end
end

function JunLiMahjongMainPanel.OnClickReturnMain(go)
	LuaHelper.SetActive(variable.mainView, true)
    LuaHelper.SetActive(variable.goldView, false)
    LuaHelper.SetActive(variable.matching, false)
    LuaHelper.SetActive(variable.matchView, false)
    LuaHelper.SetActive(variable.imageInfo, false)
    -- if nil ~= timer1796 then
    --     timer1796:Stop()
    -- end
end

function JunLiMahjongMainPanel.OnClickCancel(go)
	Cmd_1792.request()
end


function JunLiMahjongMainPanel.OnClickSignup(go)
    local index = tonumber(go.name)
    if index == 1 then 
        if userData.Diamond >= 2 then 
            Cmd_1791.request(7)
            matchType = 7
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "钻石不足", time = 3})
        end
    elseif index == 2 then 
        if userData.Diamond >= 3 then 
            Cmd_1791.request(8)
            matchType = 8
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "钻石不足", time = 3})
        end
    elseif index == 3 then 
        if userData.Diamond >= 5 then 
            Cmd_1791.request(9)
            matchType = 9
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "钻石不足", time = 3})
        end
        -- Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "暂未开放", time = 5})
    end
end

function JunLiMahjongMainPanel.OnClickInfo(go)
    local index = tonumber(go.name)
    if index == 11 then 
        this.ShowInfoPanle(7)
    elseif index == 12 then 
        this.ShowInfoPanle(8)
    elseif index == 13 then 
        this.ShowInfoPanle(9)
    end
end

function JunLiMahjongMainPanel.OnClickCloseInfo(go)
    LuaHelper.SetActive(variable.imageInfo, false)
end

function JunLiMahjongMainPanel.ShowInfoPanle(num)
    if nil == JunLiMahjongData.GameRule[num] then 
        return
    end
    textMS.text = JunLiMahjongData.GameRule[num].ms
    textRS.text = JunLiMahjongData.GameRule[num].rs
    textJF.text = JunLiMahjongData.GameRule[num].jf
    textTTGZ.text = JunLiMahjongData.GameRule[num].ttgz
    LuaHelper.SetActive(variable.imageInfo, true)
end



function JunLiMahjongMainPanel.Callback_1202(msg)
    UnityEditorLog(string.format("-----s2c----1202msg---->>:%s",getTableString(msg)))
    -- if msg.code ~= 0 then 
    --     return 
    -- end
    variable.textDiamond.text = tostring(msg.diamond)
    variable.textRoomCard.text = tostring(msg.roomCard)
    variable.textMaQuan.text = tostring(msg.maQuan)
    userData.Diamond = msg.diamond
    userData.RoomCard = msg.roomCard
    userData.MaQuan = msg.maQuan
end

function JunLiMahjongMainPanel.Callback_1209(msg)
    UnityEditorLog(string.format("-----s2c----1209msg---->>:%s",getTableString(msg)))
end

function JunLiMahjongMainPanel.CallbackLogin(msg)
    UnityEditorLog(string.format("-----JunLiMahjongMainPanel..CallbackLogin---->>:%s",getTableString(msg)))
    if msg.roomId ~= nil and msg.roomId ~= "" then
        local tmp = {}
        tmp.reconnectRoomId = msg.roomId
        if not IsPanelActive("JunLiMahjongGamePanel") then 
            Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGamePanel",tmp) 
        end
        if IsPanelActive("JunLiMahjongMainPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel")
        end
    else
        if IsPanelActive("JunLiMahjongGameEndPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGameEndPanel")
        end
        if IsPanelActive("JunLiMahjongRoundEndPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
        end
        if IsPanelActive("JunLiMahjongVoteDissolvePanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongVoteDissolvePanel")
        end
        if IsPanelActive("JunLiMahjongRoomRulePanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoomRulePanel")
        end
        if IsPanelActive("JunLiMahjongChatPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongChatPanel")
        end
        if IsPanelActive("SettingPanel") then 
            Event.Brocast(GameEvent.CloseUI,"SettingPanel")
        end
        if IsPanelActive("JunLiMahjongDeskPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongDeskPanel")
        end
        if IsPanelActive("JunLiMahjongGamePanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGamePanel")
        end
    end
end