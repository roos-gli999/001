---
--- Created by Tool
--- DateTime:
--- Des:
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local userData = require "Common.UserData"

local cmd_1101 = require "Network.cmd.1101"
local cmd_1103 = require "Network.cmd.1103"
local cmd_1113 = require "Network.cmd.1113"
local cmd_1500 = require "Network.cmd.1500"
local cmd_1158 = require "Network.cmd.1158"
local cmd_1155 = require "Network.cmd.1155"
local cmd_1155baozi = require "Network.cmd.1155BZ"
local cmd_1155MJ = require "Network.cmd.1155MJ"
local cmd_1155paodekuai = require "Network.cmd.1155PDK"
local cmd_1155shunzi = require "Network.cmd.1155SZ"
local cmd_1155SSZ = require "Network.cmd.1155SSZ"

local transform;
local gameObject;
local luaBehaviour;

local Create_Btn;
local Join_Btn;
local MyApply_Btn;
local imageTip
local textTip
local Exit_Btn;
local ClubViewScrollView;

local MyCreate_Btn;
local MyJoin_Btn;
local My_Btn;

----------------------------------------------------------------------
local joinClubList = {};	--加入的俱乐部
local createClibList = {}; 	--我的俱乐部

local viewIndex = 1;	--当前界面 1为：加入的俱乐部，2为：创建的俱乐部

ClubViewPanel = {};
local this = ClubViewPanel;

local ScrollViewItem = {}
--启动事件--
function ClubViewPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubViewPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1101.cmd, this.Callback1101)
	Event.AddListener(cmd_1103.cmd, this.Callback1103)
	Event.AddListener(cmd_1113.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1500.cmd, this.Callback1500)
	Event.AddListener(cmd_1155.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1155baozi.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1155MJ.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1155paodekuai.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1155shunzi.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1155SSZ.cmd, this.CallbackUpdateView)
	Event.AddListener(cmd_1158.cmd, this.Callback1158)
end

function ClubViewPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubViewPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1101.cmd, this.Callback1101)
	Event.RemoveListener(cmd_1103.cmd, this.Callback1103)
	Event.RemoveListener(cmd_1113.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1500.cmd, this.Callback1500)
	Event.RemoveListener(cmd_1155.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1155baozi.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1155MJ.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1155paodekuai.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1155shunzi.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1155SSZ.cmd, this.CallbackUpdateView)
	Event.RemoveListener(cmd_1158.cmd, this.Callback1158)
end

function ClubViewPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
	UnityEditorLog("ClubViewPanel.InitPanel() Start")
	local listener = nil;

	-- 自定义俱乐部列表背景：StreamingAssets/custom/club_bg.jpg
	uiUtils.SetLocalBg(transform, {"Bg_Img"}, "club_bg1.jpg")

	Create_Btn = LuaHelper.FindComponent(transform, "Create_Btn", "Button")
	listener = UIEventListener.Get(Create_Btn.gameObject)
	listener.onClick = this.CreateBtnEvent

	Join_Btn = LuaHelper.FindComponent(transform, "Join_Btn", "Button")
	listener = UIEventListener.Get(Join_Btn.gameObject)
	listener.onClick = this.OnClickJoinClub

	MyApply_Btn = LuaHelper.FindComponent(transform, "MyApply_Btn", "Button")
	listener = UIEventListener.Get(MyApply_Btn.gameObject)
	listener.onClick = this.MyApplyBtnEvent

	imageTip = LuaHelper.FindComponent(transform, "MyApply_Btn/Image_Tip", "Image")
	textTip = LuaHelper.FindComponent(transform, "MyApply_Btn/Image_Tip/Text_Tip", "Text")

	Exit_Btn = LuaHelper.FindComponent(transform, "Exit_Btn", "Button")
	listener = UIEventListener.Get(Exit_Btn.gameObject)
	listener.onClick = this.ExitBtnEvent

	ClubViewScrollView = LuaHelper.FindComponent(transform, "ClubViewScrollView", "ScrollRect")

	MyCreate_Btn = LuaHelper.FindComponent(transform, "MyCreate_Btn", "Button")
	listener = UIEventListener.Get(MyCreate_Btn.gameObject)
	listener.onClick = this.MyCreateBtnEvent

	MyJoin_Btn = LuaHelper.FindComponent(transform, "MyJoin_Btn", "Button")
	listener = UIEventListener.Get(MyJoin_Btn.gameObject)
	listener.onClick = this.MyJoinBtnEvent

	My_Btn = LuaHelper.FindComponent(transform, "My_Btn", "Button")
	listener = UIEventListener.Get(My_Btn.gameObject)
	listener.onClick = this.MyBtnEvent

	UnityEditorLog("ClubViewPanel.InitPanel() End")
end

function ClubViewPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    cmd_1103.request()
    --this.SetViewIndex(2)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1103})
    --cmd_1500.request()
    --if argTable ~= nil and argTable.clubId ~= nil then
    --	local tbl = {}
		--tbl.clubInfo = tostring(argTable.clubId) .. ", "
		--Event.Brocast(GameEvent.ShowUI,"ClubRoomPanel",tbl)
    --end
	if argTable ~= nil and argTable.clubId ~= nil then
    	local tbl = {}
		tbl.clubId = argTable.clubId
		Event.Brocast(GameEvent.ShowUI,"ClubRoomPanel",tbl)
    end
end

function ClubViewPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    Create_Btn = nil
    Join_Btn = nil
    MyApply_Btn = nil
    imageTip = nil
    textTip = nil
    Exit_Btn = nil
    ClubViewScrollView = nil

    ScrollViewItem = {}

	MyCreate_Btn = nil
	MyJoin_Btn = nil

	----------------------------------------------------------------------
	joinClubList = {};	--加入的俱乐部
	createClibList = {}; 	--我的俱乐部

	viewIndex = 1;	--当前界面 1为：加入的俱乐部，2为：创建的俱乐部
    --logWarn("ClubViewPanel.OnDestroy---->>>");
end

------------------------------------------内部事件----------------------------------------------
function ClubViewPanel.SetViewIndex(index)
	if nil ~= index then
		if 1 == index then
			viewIndex = index
			MyJoin_Btn.interactable = false
			MyCreate_Btn.interactable = true
			cmd_1103.request()
		elseif 2 == index then
			viewIndex = index
			MyJoin_Btn.interactable = true
			MyCreate_Btn.interactable = false
			cmd_1103.request()
		end
	end
end

-----------------------------------------点击事件------------------------------------------------

function ClubViewPanel.CreateBtnEvent(go)
	UnityEditorLog("ClubViewPanel.CreateBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI,"ClubCreatePanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubViewPanel.MyApplyBtnEvent(go)
	UnityEditorLog("ClubViewPanel.MyApplyBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI,"ClubApplyPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubViewPanel.ExitBtnEvent(go)
	UnityEditorLog("ClubViewPanel.ExitBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubViewPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubViewPanel.MyCreateBtnEvent(go)
	UnityEditorLog("ClubViewPanel.MyCreateBtnEvent(go) 点击")
	this.SetViewIndex(2)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubViewPanel.MyJoinBtnEvent(go)
	UnityEditorLog("ClubViewPanel.MyJoinBtnEvent(go) 点击")
	this.SetViewIndex(1)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubViewPanel.MyBtnEvent(go)
	UnityEditorLog("ClubViewPanel.MyBtnEvent(go) 点击")
	--this.SetViewIndex(1)
	cmd_1103.request()
	Event.Brocast(GameEvent.PlaySFX,10)
end


function ClubViewPanel.OnClickJoinClub(go)
	Event.Brocast(GameEvent.ShowUI,"ClubJoinPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubViewPanel.Callback1101(msg)
	if msg.code ~= 0 then
		return
	end
	cmd_1103.request()
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1103})

	-- 创建成功，直接进入牌桌列表（服务端已自动创建15桌欢乐吓牌）
	if (nil ~= msg.clubId) then
		Event.Brocast(GameEvent.ShowUI, "ClubRoomPanel", { clubId = msg.clubId })
	end
end

function ClubViewPanel.Callback1103(msg)
	UnityEditorLog(string.format("-----s2c----1103msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then
		return
	end
	--local tbl = msg.clubList
	-- local item = {}
	-- item.id = 0
	-- item.clubName = ""
	-- table.insert(tbl,item)
	this.SetScrollViewData(ClubViewScrollView,msg.clubList,this.SetScrollViewItem)

	--joinClubList = {}
	--createClibList = {}
	--for k,v in ipairs(msg.clubList) do
	--	if v.ownerId == userData.ID then
	--		table.insert(createClibList,v)
	--	else
	--		table.insert(joinClubList,v)
	--	end
	--end
	--if viewIndex == 1 then
	--	this.SetScrollViewData(ClubViewScrollView,joinClubList,this.SetScrollViewItem)
	--elseif viewIndex == 2 then
	--	this.SetScrollViewData(ClubViewScrollView,createClibList,this.SetScrollViewItem)
	--end
end


function ClubViewPanel.SetScrollViewData(go, data, fun)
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

function ClubViewPanel.SetScrollViewItem(go, data)

	--local imageId = LuaHelper.FindComponent(go.transform,"ID_Img","Image")
	--local textId = LuaHelper.FindComponent(go.transform,"ID_Img/ID_Txt","Text")
    --

    --
	--local btnInfo = LuaHelper.FindComponent(go.transform, "Info_Btn", "Button")
	----local listener = UIEventListener.Get(btnInfo.gameObject)
	----listener.onClick = this.OnClickClubInfo
	--local textInfo = LuaHelper.FindComponent(go.transform,"Info_Btn/Text","Text")
    --
	--local btnJoin = LuaHelper.FindComponent(go.transform, "Join_Btn", "Button")
	----listener = UIEventListener.Get(btnJoin.gameObject)
	----listener.onClick = this.OnClickJoinClub

	local imageHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")

	local imagePlayerName = LuaHelper.FindComponent(go.transform,"PlayerName_Img","Image")
	local textPlayerName = LuaHelper.FindComponent(go.transform,"PlayerName_Img/PlayerName_Txt","Text")

	local imagePlayerID = LuaHelper.FindComponent(go.transform,"PlayerID_Img","Image")
	local textPlayerID = LuaHelper.FindComponent(go.transform,"PlayerID_Img/PlayerID_Txt","Text")

	local imageName = LuaHelper.FindComponent(go.transform,"Name_Img","Image")
	local textName = LuaHelper.FindComponent(go.transform,"Name_Img/Name_Txt","Text")

	local imageId = LuaHelper.FindComponent(go.transform,"ID_Img","Image")
	local textId = LuaHelper.FindComponent(go.transform,"ID_Img/ID_Txt","Text")

	local imageNum = LuaHelper.FindComponent(go.transform,"Num_Img","Image")
	local textNum = LuaHelper.FindComponent(go.transform,"Num_Img/Num_Txt","Text")

	local imageCount = LuaHelper.FindComponent(go.transform,"Count_Img","Image")
	local textCount = LuaHelper.FindComponent(go.transform,"Count_Img/Count_Txt","Text")

	local btnInfo = LuaHelper.FindComponent(go.transform, "Info_Btn", "Button")
	local btnJoin = LuaHelper.FindComponent(go.transform, "Join_Btn", "Button")

	local MergeFlags = {}
	for i = 1, 2 do
		local temp = LuaHelper.FindComponent(go.transform,string.format("MergeFlags/MergeFlag%d_Img",i),"Image")
		table.insert(MergeFlags,temp)
	end

    if nil ~= data then
		local listener = nil
    	if data.id == 0 then
			LuaHelper.SetActive(imagePlayerName,false)
			LuaHelper.SetActive(imagePlayerID,false)
    		LuaHelper.SetActive(imageId, false)
    		LuaHelper.SetActive(imageName, false)
    		LuaHelper.SetActive(imageNum, false)
			LuaHelper.SetActive(imageCount, false)
    		LuaHelper.SetActive(btnInfo, false)
			local btnJoinFun = function()
				Event.Brocast(GameEvent.ShowUI,"ClubJoinPanel")
			end
			listener = UIEventListener.Get(btnJoin.gameObject)
			listener.onClick = btnJoinFun
    		LuaHelper.SetActive(btnJoin, true)
    	else
			uiUtils.UpdateRawHead(data.ownerHead or data.clubIcon, imageHead)
    		textId.text = "ID:"..tostring(data.id)
    		textName.text = data.clubName
    		textNum.text = data.playerNum
			textPlayerName.text = data.ownerName
			textPlayerID.text = data.ownerId
    		--textInfo.text = string.format("%s,%s",tostring(data.id),data.clubName)
			textCount.text = data.roomSize
			LuaHelper.SetActive(imagePlayerName,true)
			LuaHelper.SetActive(imagePlayerID,true)
    		LuaHelper.SetActive(imageId, true)
    		LuaHelper.SetActive(imageName, true)
    		LuaHelper.SetActive(imageNum, true)
			LuaHelper.SetActive(imageCount, true)
			local btnInfoFun = function()
				--local tbl = {}
				--tbl.clubInfo = string.format("%s,%s",tostring(data.id),data.clubName)
				--Event.Brocast(GameEvent.ShowUI,"ClubRoomPanel",tbl)
				if nil ~= data.id then
					cmd_1158.request(data.id)
					Event.Brocast(GameEvent.PlaySFX,10)
				end
			end
			listener = UIEventListener.Get(btnInfo.gameObject)
			listener.onClick = btnInfoFun
    		LuaHelper.SetActive(btnInfo, true)
    		LuaHelper.SetActive(btnJoin, false)

			if nil ~= data.mergeFlag then
				if 2 == data.mergeFlag then
					LuaHelper.SetActive(MergeFlags[1],false)
					LuaHelper.SetActive(MergeFlags[2],true)
				elseif 1 == data.mergeFlag or 3 == data.mergeFlag then
					LuaHelper.SetActive(MergeFlags[1],true)
					LuaHelper.SetActive(MergeFlags[2],false)
				else
					LuaHelper.SetActive(MergeFlags[1],false)
					LuaHelper.SetActive(MergeFlags[2],false)
				end
			else
				LuaHelper.SetActive(MergeFlags[1],false)
				LuaHelper.SetActive(MergeFlags[2],false)
			end
    	end
    end
    LuaHelper.SetActive(go, true)
end

--function ClubViewPanel.OnClickClubInfo(go)
--	local textInfo = LuaHelper.FindComponent(go.transform,"Text","Text")
--	if textInfo == nil or textInfo.text == "" then
--		UnityEditorLog("club Id is nil")
--		return
--	end
--	local tbl = {}
--	tbl.clubInfo = textInfo.text
--	Event.Brocast(GameEvent.ShowUI,"ClubRoomPanel",tbl)
--end

function ClubViewPanel.Callback1500(msg)
	UnityEditorLog(string.format("-----s2c----1500msg---->>:%s",getTableString(msg)))
	if msg.code ~= 0 then
		return
	end
	if msg.countMumber ~= nil then
		if msg.countMumber > 0 then
			LuaHelper.SetActive(imageTip, true)
			textTip.text = msg.countMumber
		else
			LuaHelper.SetActive(imageTip, false)
		end
	end
end
function ClubViewPanel.CallbackUpdateView(msg)
	cmd_1103.request()
end
function ClubViewPanel.Callback1158(msg)
	UnityEditorLog(string.format("-----s2c----1158msg---->>:%s",getTableString(msg)))
	if msg.code ~= 0 then
		return
	end
	if nil ~= msg.clubId then
		if (nil ~= msg.defaultGameCode) and (msg.defaultGameCode) then
			Event.Brocast(GameEvent.ShowUI, "ClubRoomPanel", { clubId = msg.clubId })
		else
			if (nil ~= msg.clubPost) and (2 == msg.clubPost) then
				local callFun = function(gameCode)
					if (nil ~= gameCode) then
						local tab = {}
						tab.gameCode = gameCode
						tab.clubId = msg.clubId
						if 'xiapai' == gameCode then
							Event.Brocast(GameEvent.ShowUI,"XiaPaiCreatePanel",tab);
						elseif 'baozi' == gameCode then
							Event.Brocast(GameEvent.ShowUI,"BaoZiCreatePanel",tab);
						elseif 'mahjong' == gameCode then
							Event.Brocast(GameEvent.ShowUI,"JunLiMahjongCreatPanel",tab);
						elseif 'shisanshui' == gameCode then
							Event.Brocast(GameEvent.ShowUI,"ShiSanShuiCreatePanel",tab);
						elseif 'paodekuai' == gameCode then
							Event.Brocast(GameEvent.ShowUI,"ShengSiDuCreatePanel",tab);
						end
					end
				end
				local tab = {}
				tab.gameCode = msg.gameCode
				tab.clubId = msg.clubId
				tab.callFun = callFun
				tab.canManage = true--已确认 clubPost==2 群主,允许在此新增牌桌
				Event.Brocast(GameEvent.ShowUI,"ClubWhichGamePanel",tab);
			end
		end
	end
end