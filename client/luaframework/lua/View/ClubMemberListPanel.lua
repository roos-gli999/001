-- qun zhu  CE0D0DFF
-- guan li  4A7F05FF
-- pu tong  BF820CFF

---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"

local cmd_1108 = require "Network.cmd.1108"
local cmd_1110 = require "Network.cmd.1110"
local cmd_1112 = require "Network.cmd.1112"
local cmd_1114 = require "Network.cmd.1114"
local cmd_1129 = require "Network.cmd.1129"
local cmd_1130 = require "Network.cmd.1130"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Search_Input;
local MemberListScrollView;
local imageShangFen
local textOperationJiFen
local inputOPerationJiFen
local btnShangFenAdd
local btnShangFenReduce
local btnShangFenClose
local imageDaiLi
local inputOPerationDaiLi
local btnDaiLiSure
local btnDaiLiCancel
local btnDaiLiClose

local Total_Txt;

local Search_InputF;
local Search_Btn;

---------------------------------------------------------------------------
local clubMemberList = {};

ClubMemberListPanel = {};
local this = ClubMemberListPanel;

local clubId
local ScrollViewItem
local selfJurisdiction
local operationID
--启动事件--
function ClubMemberListPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubMemberListPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1108.cmd, this.Callback1108)
	Event.AddListener(cmd_1110.cmd, this.Callback1110)
	Event.AddListener(cmd_1112.cmd, this.Callback1112)
	Event.AddListener(cmd_1114.cmd, this.Callback1114)
	Event.AddListener(cmd_1129.cmd, this.Callback1129)
	Event.AddListener(cmd_1130.cmd, this.Callback1130)
end

function ClubMemberListPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubMemberListPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1108.cmd, this.Callback1108)
	Event.RemoveListener(cmd_1110.cmd, this.Callback1110)
	Event.RemoveListener(cmd_1112.cmd, this.Callback1112)
	Event.RemoveListener(cmd_1114.cmd, this.Callback1114)
	Event.RemoveListener(cmd_1129.cmd, this.Callback1129)
	Event.RemoveListener(cmd_1130.cmd, this.Callback1130)
end

function ClubMemberListPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	Search_Input = LuaHelper.FindComponent(transform, "Search_Input", "InputField")
	MemberListScrollView = LuaHelper.FindComponent(transform, "MemberListScrollView", "ScrollRect")
	
	imageShangFen = LuaHelper.FindComponent(transform, "Image_ShangFen", "Image")
	
	textOperationJiFen = LuaHelper.FindComponent(transform, "Image_ShangFen/Image_YuE/Text_YuE", "Text")
	
	inputOPerationJiFen = LuaHelper.FindComponent(transform, "Image_ShangFen/InputField_ShangFen", "InputField")
	
	btnShangFenAdd = LuaHelper.FindComponent(transform, "Image_ShangFen/Button_Add", "Button")
	listener = UIEventListener.Get(btnShangFenAdd.gameObject)
	listener.onClick = this.OnClickShangFenAdd
	
	btnShangFenReduce = LuaHelper.FindComponent(transform, "Image_ShangFen/Button_Reduce", "Button")
	listener = UIEventListener.Get(btnShangFenReduce.gameObject)
	listener.onClick = this.OnClickShangFenReduce
	
	btnShangFenClose = LuaHelper.FindComponent(transform, "Image_ShangFen/Button_CloseShangFen", "Button")
	listener = UIEventListener.Get(btnShangFenClose.gameObject)
	listener.onClick = this.OnClickShangFenClose
	
	imageDaiLi = LuaHelper.FindComponent(transform, "Image_DaiLi", "Image")
	
	inputOPerationDaiLi = LuaHelper.FindComponent(transform, "Image_DaiLi/InputField_FanYong", "InputField")
	
	btnDaiLiSure = LuaHelper.FindComponent(transform, "Image_DaiLi/Button_Sure", "Button")
	listener = UIEventListener.Get(btnDaiLiSure.gameObject)
	listener.onClick = this.OnClickDaiLiSure
	
	btnDaiLiCancel = LuaHelper.FindComponent(transform, "Image_DaiLi/Button_Cancel", "Button")
	listener = UIEventListener.Get(btnDaiLiCancel.gameObject)
	listener.onClick = this.OnClickDaiLiCancel
	
	btnDaiLiClose = LuaHelper.FindComponent(transform, "Image_DaiLi/Button_CloseDaiLi", "Button")
	listener = UIEventListener.Get(btnDaiLiClose.gameObject)
	listener.onClick = this.OnClickDaiLiClose

	Total_Txt = LuaHelper.FindComponent(transform, "Total_Txt", "Text");

	Search_InputF = LuaHelper.FindComponent(transform,"Search_InputF","InputField")
	Search_Btn= LuaHelper.FindComponent(transform, "Search_Btn", "Button")
	listener = UIEventListener.Get(Search_Btn.gameObject)
	listener.onClick = this.OnClickSearch
end

function ClubMemberListPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil and argTable.clubId ~= nil then 
    	cmd_1108.request(argTable.clubId)
    	clubId = argTable.clubId
    	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1108})
    end
end

function ClubMemberListPanel.OnDestroy()
  	transform = nil;
  	gameObject= nil;
  	luaBehaviour= nil;

  	Bg_Btn = nil 
  	Close_Btn = nil 
  	Search_Input = nil 
  	MemberListScrollView = nil 
  	imageShangFen = nil 
  	textOperationJiFen = nil 
  	inputOPerationJiFen = nil 
  	btnShangFenAdd = nil 
  	btnShangFenReduce = nil 
  	btnShangFenClose = nil 
  	imageDaiLi = nil 
  	inputOPerationDaiLi = nil 
  	btnDaiLiSure = nil 
  	btnDaiLiCancel = nil 
  	btnDaiLiClose = nil

	Total_Txt = nil

  	clubId = nil 
  	ScrollViewItem = {} 
  	selfJurisdiction = nil 
  	operationID = nil 
  	--logWarn("ClubMemberListPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubMemberListPanel.BgBtnEvent(go)
	UnityEditorLog("ClubMemberListPanel.BgBtnEvent(go) 点击")
end

function ClubMemberListPanel.CloseBtnEvent(go)
	UnityEditorLog("ClubMemberListPanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubMemberListPanel")
end

function ClubMemberListPanel.OnClickShangFenAdd(go)
	if tonumber(inputOPerationJiFen.text) > 0 then 
		cmd_1130.request(2,tonumber(inputOPerationJiFen.text),clubId,operationID)
	else
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="请输入正确分数"})
	end
	
end

function ClubMemberListPanel.OnClickShangFenReduce(go)
	if tonumber(inputOPerationJiFen.text) > 0 then 
		cmd_1130.request(2, tonumber(inputOPerationJiFen.text)*(-1),clubId,operationID)
	else
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="请输入正确分数"})
	end
end

function ClubMemberListPanel.OnClickShangFenClose(go)
	LuaHelper.SetActive(imageShangFen,false)
end

function ClubMemberListPanel.OnClickDaiLiSure(go)
	if tonumber(inputOPerationDaiLi.text) < 0 or tonumber(inputOPerationDaiLi.text) > 100 then 
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="请输入0到100之间的数值"})
		return 
	end
	cmd_1129.request(clubId, tonumber(inputOPerationDaiLi.text)/100,operationID)
end

function ClubMemberListPanel.OnClickDaiLiCancel(go)
	LuaHelper.SetActive(imageDaiLi,false)
end

function ClubMemberListPanel.OnClickDaiLiClose(go)
	LuaHelper.SetActive(imageDaiLi,false)
end

function ClubMemberListPanel.OnClickSearch(go)
	local search = Search_InputF.text
	if (nil == search) or ("" == search) then
		this.SetScrollViewData(MemberListScrollView,clubMemberList,this.SetScrollViewItem)
		return
	end
	---------------------------------------------------------------------------------
	local tab = {}

	for k,v in ipairs(clubMemberList) do
		if (nil ~= string.find(v.nickName,search)) then
			table.insert(tab,v)
		end
		local Id = tonumber(search)
		if (nil ~= Id) and (Id == v.playerId) then
			table.insert(tab, v)
		end
	end
	----------------------------------------------------------------------------------
	this.SetScrollViewData(MemberListScrollView,tab,this.SetScrollViewItem)
end

function ClubMemberListPanel.Callback1108(msg)
	UnityEditorLog(string.format("-----s2c----1108msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	for k,v in pairs(msg.itemList) do
		if userData.ID == v.playerId then
			selfJurisdiction = 2
		end
	end
	clubMemberList = msg.itemList
	this.SetScrollViewData(MemberListScrollView,clubMemberList,this.SetScrollViewItem)

	if (nil ~= msg.applyUpScore) and (nil ~= msg.applyDownScore)and (nil ~= msg.totalGoods)and (nil ~= msg.size) then
		local str = "总人数：%d     总上分：%d     总下分：%d     总余额：%d"
		Total_Txt.text = string.format(str, tonumber(tostring(msg.size)), tonumber(tostring(msg.applyUpScore)), tonumber(tostring(msg.applyDownScore)), tonumber(tostring(msg.totalGoods)))
	else
		Total_Txt.text = ""
	end
end


function ClubMemberListPanel.SetScrollViewData(go, data, fun)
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

function ClubMemberListPanel.SetScrollViewItem(go, data)
	-- Head_RImg Name_Txt
	
	local listener = nil 
	
	local textInfo = LuaHelper.FindComponent(go.transform,"Text_Info","Text")
	local imageHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
	local textName = LuaHelper.FindComponent(go.transform,"Name_Txt","Text")
	local textId = LuaHelper.FindComponent(go.transform,"ID_Txt","Text")
	local textPost = LuaHelper.FindComponent(go.transform,"Post_Txt","Text")
	local textCard = LuaHelper.FindComponent(go.transform,"Card_Txt","Text")
	-- local btnShangFen = LuaHelper.FindComponent(go.transform, "Seting_Btn", "Button")
	-- listener = UIEventListener.Get(btnSetting.gameObject)
	-- listener.onClick = this.OnClickSetting
	local btnAdministrator = LuaHelper.FindComponent(go.transform, "Administrator_Btn", "Button")
	listener = UIEventListener.Get(btnAdministrator.gameObject)
	listener.onClick = this.OnClickAdministrator
	local btnAdministratorNo = LuaHelper.FindComponent(go.transform, "NoAdministrator_Btn", "Button")
	listener = UIEventListener.Get(btnAdministratorNo.gameObject)
	listener.onClick = this.OnClickAdministratorNo
	local btnRemoved = LuaHelper.FindComponent(go.transform, "Removed_Btn", "Button")
	listener = UIEventListener.Get(btnRemoved.gameObject)
	listener.onClick = this.OnClickRemoved
	-- local btnChange = LuaHelper.FindComponent(go.transform, "Change_Btn", "Button")
	-- listener = UIEventListener.Get(btnChange.gameObject)
	-- listener.onClick = this.OnClickChange
	-- local textChange = LuaHelper.FindComponent(go.transform, "Change_Btn/Text", "Text")
	local btnShangFen = LuaHelper.FindComponent(go.transform, "Seting_Btn", "Button")
	local btnDaiLi = LuaHelper.FindComponent(go.transform, "DaiLi_Btn", "Button")
	local btnDaiLi1 = LuaHelper.FindComponent(go.transform, "DaiLi1_Btn", "Button")
	local textDaiLi = LuaHelper.FindComponent(go.transform, "DaiLi1_Btn/Text", "Text")
	local imageInviteCode = LuaHelper.FindComponent(go.transform, "Image_InviteCode", "Image")
	local textInviteCode = LuaHelper.FindComponent(go.transform, "Image_InviteCode/Text", "Text")
	LuaHelper.SetActive(textCard, false)
	LuaHelper.SetActive(btnAdministrator, false)
	LuaHelper.SetActive(btnAdministratorNo, false)
	LuaHelper.SetActive(btnRemoved, false)
	-- LuaHelper.SetActive(btnChange, false)
	LuaHelper.SetActive(btnShangFen, false)
	LuaHelper.SetActive(btnDaiLi, false)
	LuaHelper.SetActive(btnDaiLi1, false)
	LuaHelper.SetActive(imageInviteCode, false)
    if nil ~= data then
    	uiUtils.UpdateRawHead(data.head, imageHead)
    	textName.text = data.nickName
    	textId.text = string.format("ID:%s" , tostring(data.playerId))
    	textCard.text = tostring(data.gold)
    	textInviteCode.text = tostring(data.inviteCode)
    	textDaiLi.text = tostring(tonumber(data.waterRate) * 100 ) .. "%"
    	if data.position == 2 then 
    		textPost.text = "群主" -- string.format("<color=#CE0D0DFF>%s</color>","群主") --  "群主"
    	elseif data.position == 1 then 
    		textPost.text = "管理员" -- string.format("<color=#4A7F05FF>%s</color>","管理员") -- "管理员"
    	elseif data.position == 0 then 
    		textPost.text = "成员" -- string.format("<color=#BF820CFF>%s</color>","成员") --"成员"
    	else
    		textPost.text = ""
    	end
    	textInfo.text = tostring(data.clubMemberId)  -- string.format("%s,%s",tostring(data.playerId),tostring(data.clubMemberId))
    	-- textChange.text = tostring(data.playerId)
    	UnityEditorLog(selfJurisdiction)
    	if true then
    		if true then
    			LuaHelper.SetActive(btnShangFen, true)
    			LuaHelper.SetActive(textCard, true)
    			if data.waterRate > 0 then 
    				LuaHelper.SetActive(imageInviteCode,true)
    				LuaHelper.SetActive(btnDaiLi1,true)
    				LuaHelper.SetActive(btnDaiLi,false)
    			else
    				LuaHelper.SetActive(imageInviteCode,false)
    				LuaHelper.SetActive(btnDaiLi1,false)
    				LuaHelper.SetActive(btnDaiLi,true)
    			end
    			if data.position == 2 then 
    				
    			elseif data.position == 1 then 
    				
    				LuaHelper.SetActive(btnRemoved, true)
					-- LuaHelper.SetActive(btnChange, true)
					LuaHelper.SetActive(btnAdministratorNo, true)
    				LuaHelper.SetActive(btnAdministrator, false)
    			else
    				LuaHelper.SetActive(btnAdministratorNo, false)
    				LuaHelper.SetActive(btnAdministrator, true)
    				LuaHelper.SetActive(btnRemoved, true)
					-- LuaHelper.SetActive(btnChange, true)
    			end
    		elseif selfJurisdiction == 1 then 
    			LuaHelper.SetActive(btnShangFen, true)
    			LuaHelper.SetActive(textCard, true)
    			if data.waterRate > 0 then 
    				LuaHelper.SetActive(imageInviteCode,true)
    				LuaHelper.SetActive(btnDaiLi1,true)
    				LuaHelper.SetActive(btnDaiLi,false)
    			else
    				LuaHelper.SetActive(imageInviteCode,false)
    				LuaHelper.SetActive(btnDaiLi1,false)
    				LuaHelper.SetActive(btnDaiLi,true)
    			end
    			if data.position == 2 then 

    			elseif data.position == 1 then 
    				
    			else
    				LuaHelper.SetActive(btnRemoved, true)
    			end
    		end
    	end
    	if userData.ID == data.playerId then 
    		LuaHelper.SetActive(textCard, true)
    		if data.waterRate > 0 then 
    			LuaHelper.SetActive(imageInviteCode,true)
    			LuaHelper.SetActive(btnDaiLi1,true)
    			LuaHelper.SetActive(btnDaiLi,false)
    		else

    		end
    	end
    	local funShangFen = function()
    		operationID = data.playerId
    		textOperationJiFen.text = tostring(data.gold)
    		inputOPerationJiFen.text = 0
    		LuaHelper.SetActive(imageShangFen,true)
    	end
    	listener = UIEventListener.Get(btnShangFen.gameObject)
		listener.onClick = funShangFen
		local funDaiLi = function()
			operationID = data.playerId
			inputOPerationDaiLi.text = 0
			LuaHelper.SetActive(imageDaiLi,true)
		end
		listener = UIEventListener.Get(btnDaiLi.gameObject)
		listener.onClick = funDaiLi
		listener = UIEventListener.Get(btnDaiLi1.gameObject)
		listener.onClick = funDaiLi
    end
    listener = nil 
    LuaHelper.SetActive(go, true)
end

function ClubMemberListPanel.OnClickSetting(go)
	UnityEditorLog("ClubMemberListPanel.OnClickSetting(go)")

end

function ClubMemberListPanel.OnClickAdministrator(go)
	UnityEditorLog("ClubMemberListPanel.OnClickAdministrator(go)")
	local textInfo = LuaHelper.FindComponent(go.transform.parent,"Text_Info","Text")
	if textInfo == nil or textInfo.text == "" then 
		UnityEditorLog("textInfo Id is nil")
		return
	end
	Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否设置为管理员？",
                                                    funcCommit = function()
                                                        cmd_1110.request(1,tonumber(textInfo.text))
                                                        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1110})
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
	-- local fun = function()
 --        cmd_1110.request(1,tonumber(textInfo.text))
 --        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1110})
 --    end
	-- local tbl = {}
	-- -- tbl.clubMemberId = tonumber(textInfo.text)
	-- -- tbl.clubId = clubId
	-- tbl.type = 1
	-- tbl.fun = fun
	-- Event.Brocast(GameEvent.ShowUI,"BaccaratClubDisposePanel",tbl)
end

function ClubMemberListPanel.OnClickAdministratorNo(go)
	UnityEditorLog("ClubMemberListPanel.OnClickAdministratorNo(go)")
	local textInfo = LuaHelper.FindComponent(go.transform.parent,"Text_Info","Text")
	if textInfo == nil or textInfo.text == "" then 
		UnityEditorLog("textInfo Id is nil")
		return
	end
	Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否取消该管理员？",
                                                    funcCommit = function()
                                                        cmd_1110.request(0,tonumber(textInfo.text))
                                                        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1110})
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
	-- local fun = function()
 --        cmd_1110.request(0,tonumber(textInfo.text))
 --        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1110})
 --    end
	-- local tbl = {}
	-- -- tbl.clubMemberId = tonumber(textInfo.text)
	-- -- tbl.clubId = clubId
	-- tbl.type = 0
	-- tbl.fun = fun
	-- Event.Brocast(GameEvent.ShowUI,"BaccaratClubDisposePanel",tbl)
end

function ClubMemberListPanel.OnClickRemoved(go)
	UnityEditorLog("ClubMemberListPanel.OnClickRemoved(go)")
	local textInfo = LuaHelper.FindComponent(go.transform.parent,"Text_Info","Text")
	if textInfo == nil or textInfo.text == "" then 
		UnityEditorLog("textInfo Id is nil")
		return
	end
	Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否剔除该成员？",
                                                    funcCommit = function()
                                                        cmd_1112.request(tonumber(textInfo.text))
                                                        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1112})
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
	-- local fun = function()
 --        cmd_1112.request(tonumber(textInfo.text))
 --        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1112})
 --    end
	-- local tbl = {}
	-- -- tbl.clubMemberId = tonumber(textInfo.text)
	-- -- tbl.clubId = clubId
	-- tbl.type = 2
	-- tbl.fun = fun
	-- Event.Brocast(GameEvent.ShowUI,"BaccaratClubDisposePanel",tbl)
end

function ClubMemberListPanel.OnClickChange(go)
	UnityEditorLog("ClubMemberListPanel.OnClickChange(go)")
	local textInfo = LuaHelper.FindComponent(go.transform.parent,"Text_Info","Text")
	if textInfo == nil or textInfo.text == "" then 
		UnityEditorLog("textInfo Id is nil")
		return
	end
	local textID = LuaHelper.FindComponent(go.transform,"Text","Text")
	if textID == nil or textID.text == "" then 
		UnityEditorLog("textID Id is nil")
		return
	end
	Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否转让俱乐部？",
                                                    funcCommit = function()
                                                        cmd_1114.request(tonumber(textID.text),tonumber(textInfo.text),clubId)
                                                        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1114})
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
	-- transferId 转让玩家Id
    -- clubManId 俱乐部成员Id
    -- clubId 俱乐部Id
	-- local fun = function(userId)
 --        cmd_1114.request(userId,tonumber(textInfo.text),clubId)
 --        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1114})
 --    end
	-- local tbl = {}
	-- -- tbl.clubMemberId = tonumber(textInfo.text)
	-- -- tbl.clubId = clubId
	-- tbl.type = 3
	-- tbl.fun = fun
	-- Event.Brocast(GameEvent.ShowUI,"BaccaratClubDisposePanel",tbl)
end

function ClubMemberListPanel.Callback1110(msg)
	UnityEditorLog(string.format("-----s2c----1110msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="修改成功"})
	cmd_1108.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1108})
end

function ClubMemberListPanel.Callback1112(msg)
	UnityEditorLog(string.format("-----s2c----1112msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="修改成功"})
	cmd_1108.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1108})
end

function ClubMemberListPanel.Callback1114(msg)
	UnityEditorLog(string.format("-----s2c----1114msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="修改成功"})
	cmd_1108.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1108})
end

function ClubMemberListPanel.Callback1129(msg)
	UnityEditorLog(string.format("-----s2c----1129msg---->>:%s",getTableString(msg)))
	if msg.code ~= 0 then 
		return 
	end
	LuaHelper.SetActive(imageShangFen,false)
	LuaHelper.SetActive(imageDaiLi,false)
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="修改成功"})
	cmd_1108.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1108})
end

function ClubMemberListPanel.Callback1130(msg)
	UnityEditorLog(string.format("-----s2c----1130msg---->>:%s",getTableString(msg)))
	if msg.code ~= 0 then 
		return 
	end
	LuaHelper.SetActive(imageShangFen,false)
	LuaHelper.SetActive(imageDaiLi,false)
	Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="修改成功"})
	cmd_1108.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1108})
end