--
--record details

require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local List = require "Util.CSharpList"
local Event = require "events"
local uiUtils = require "Util.UiUtils"



local cmd_1124 = require "Network.cmd.1124"

local transform;
local gameObject;
local luaBehaviour;

ClubResultDetailsPanel = {};
local this = ClubResultDetailsPanel;


local btnExit
local DetailsScrollView

local ScrollViewItem
--启动事件--
function ClubResultDetailsPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubResultDetailsPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1124.cmd,this.CallBack1124)
end

function ClubResultDetailsPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubResultDetailsPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1124.cmd,this.CallBack1124)
end

function ClubResultDetailsPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnExit = nil 
	DetailsScrollView = nil 


    ScrollViewItem = nil 
    --logWarn("ClubResultDetailsPanel.OnDestroy---->>>");
end

function ClubResultDetailsPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil;
    btnExit = LuaHelper.FindComponent(transform, "Exit_Btn", "Button")
	listener = UIEventListener.Get(btnExit.gameObject)
	listener.onClick = this.OnClickExit

	DetailsScrollView = LuaHelper.FindComponent(transform, "DetailsScrollView", "ScrollRect")

    listener = nil 
end

function ClubResultDetailsPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil and argTable.roomSign ~= nil  then
        UnityEditorLog("ClubResultDetailsPanel.ShowViewByArgs(msg) msg:" .. getTableString(argTable))
        cmd_1124.request(argTable.roomSign)
    end
    
end

function ClubResultDetailsPanel.OnClickExit(go)
    Event.Brocast(GameEvent.CloseUI,"ClubResultDetailsPanel")
end

function ClubResultDetailsPanel.CallBack1124(msg)
	UnityEditorLog("ClubResultDetailsPanel.CallBack1124(msg) msg:"..getTableString(msg))
	if msg.code ~= 0 then 
		return 
	end
	if (nil ~= msg.detailsInfo) and (nil ~= next(msg.detailsInfo)) then
		this.SetScrollViewData(DetailsScrollView,msg.detailsInfo,this.SetScrollViewRecord)
	end
end


function ClubResultDetailsPanel.SetScrollViewData(go, data, fun)
    if ScrollViewItem == nil then
        ScrollViewItem = {}
    end
    local name = go.name
    if ScrollViewItem[name] == nil then
        ScrollViewItem[name] = {}
    end
    local Item = go.transform:Find("Viewport/Content/Item")
    local Content = go.transform:Find("Viewport/Content")
    if Item ~= nil then
        local count = #data
        if #ScrollViewItem[name] >= count then
            for i = #ScrollViewItem[name], 1, -1 do
                LuaHelper.SetActive(ScrollViewItem[name][i], false)
            end
        else
            for i = #ScrollViewItem[name]+1, count do
                local obj = LuaHelper.CloneRectTransform(Item,Content)
                table.insert(ScrollViewItem[name], obj)
            end
        end
        if count > 0 then
            for i = 1, count do
                fun(ScrollViewItem[name][i],data[i])
            end
        end
    else
        UnityEditorLog("SetScrollViewData Item 为空")
    end
end

function ClubResultDetailsPanel.SetScrollViewRecord(go, data)
    -- userId
    -- currRound
    -- roomId
    -- createTime
    -- totalScore
    -- cards
    -- pattern
    -- bets
    -- score
	local textRoomId = LuaHelper.FindComponent(go.transform,"Image_RoomId/Text_RoomId","Text")
    local textTimer = LuaHelper.FindComponent(go.transform,"Text_Timer","Text")
    local textRound = LuaHelper.FindComponent(go.transform,"Text_Round","Text")
    local textTotalScore = LuaHelper.FindComponent(go.transform,"Text_TotalScore","Text")
    -- local textConsume = LuaHelper.FindComponent(go.transform,"Consume_Txt","Text")
    local info = {}
	for i=1,5 do
        local tmp = {}
        tmp.card1 = LuaHelper.FindComponent(go.transform, string.format("cardGroup%d/Image_Card1", i), "Image");
        tmp.card2 = LuaHelper.FindComponent(go.transform, string.format("cardGroup%d/Image_Card2", i), "Image");
        tmp.helpImage = LuaHelper.FindComponent(go.transform, string.format("cardGroup%d/Image_HelpMask/Image_Help", i), "Image");
        tmp.textScore = LuaHelper.FindComponent(go.transform, string.format("cardGroup%d/Text_Score", i), "Text");
        table.insert(info,tmp)

    end
    if nil ~= data then
    	textRoomId.text = "房号：".. tostring(data.roomId)
    	textTimer.text = data.createTime -- os.date("%Y-%m-%d %H:%M:%S",(tonumber(data.createTime)/1000))
        textRound.text = "第" .. tostring(data.currRound) .. "局"
        textTotalScore.text = tostring(data.totalScore)
        for k,v in pairs(data.score) do
            local index = tonumber(k)
            if index == 0 then 
                info[5].textScore.text = tostring(v)
            else
                info[index].textScore.text = tostring(v)
            end 
        end

        for k,v in pairs(data.cards) do
            local index = tonumber(k)
            if index == 0 then 
                uiUtils.UpdatePokerSprite(v[1],info[5].card1,uiUtils.PaiJiuTiles)
                uiUtils.UpdatePokerSprite(v[2],info[5].card2,uiUtils.PaiJiuTiles)
            else
                uiUtils.UpdatePokerSprite(v[1],info[index].card1,uiUtils.PaiJiuTiles)
                uiUtils.UpdatePokerSprite(v[2],info[index].card2,uiUtils.PaiJiuTiles)
            end 
        end

        for k,v in pairs(data.pattern) do
            local index = tonumber(k)
            if index == 0 then 
                uiUtils.UpdatePokerSprite(string.format("dianshuana-0%s",v),info[5].helpImage,uiUtils.PaiJiuTips)
            else
                uiUtils.UpdatePokerSprite(string.format("dianshuana-0%s",v),info[index].helpImage,uiUtils.PaiJiuTips)
            end 
        end

    end
    LuaHelper.SetActive(go, true)
end

