---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"

--local cmd_1104 = require "Network.cmd.1104"
--local cmd_1106 = require "Network.cmd.1106"
--local cmd_1500 = require "Network.cmd.1500"
--local cmd_1153 = require "Network.cmd.1153"
local cmd_1157 = require "Network.cmd.1157"
local cmd_1159 = require "Network.cmd.1159"
local cmd_1177 = require "Network.cmd.1177"
local cmd_1178 = require "Network.cmd.1178"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Main;
local MainClose_Btn;
local MainScrollView;
local TotalBalance_Txt;
local TotalScore_Txt;
local TotalNegativeScore_Txt;
local MainKouShui_Btn;
local MainAllowWatch_Tog

local KouShui;
local KouShuiClose_Btn;
local KouShuiScrollView;
local KouShuiNum_Txt;
local KouShuiNext_Btn;
local KouShuiPrevious_Btn;
---------------------------------------------------------------
local ScrollViewItem = {}
local clubId;
local pageNo = 1;
local totalPage = 1;
local position
--------------------------------------------------------------


ClubStatisticalPanel = {};
local this = ClubStatisticalPanel;

--启动事件--
function ClubStatisticalPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubStatisticalPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	--Event.AddListener(cmd_1104.cmd, this.Callback1104)
	--Event.AddListener(cmd_1106.cmd, this.Callback1106)
	--Event.AddListener(cmd_1153.cmd, this.Callback1153)
	Event.AddListener(cmd_1157.cmd, this.Callback1157)
	Event.AddListener(cmd_1159.cmd, this.Callback1159)
	Event.AddListener(cmd_1177.cmd, this.Callback1177)
	Event.AddListener(cmd_1178.cmd, this.Callback1178)
end

function ClubStatisticalPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubStatisticalPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	--Event.RemoveListener(cmd_1104.cmd, this.Callback1104)
	--Event.RemoveListener(cmd_1106.cmd, this.Callback1106)
	--Event.RemoveListener(cmd_1153.cmd, this.Callback1153)
	Event.RemoveListener(cmd_1157.cmd, this.Callback1157)
	Event.RemoveListener(cmd_1159.cmd, this.Callback1159)
	Event.RemoveListener(cmd_1177.cmd, this.Callback1177)
	Event.RemoveListener(cmd_1178.cmd, this.Callback1178)
end

function ClubStatisticalPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Main = LuaHelper.FindComponent(transform, "Main", "RectTransform")

	MainClose_Btn = LuaHelper.FindComponent(transform, "Main/MainClose_Btn", "Button")
	listener = UIEventListener.Get(MainClose_Btn.gameObject)
	listener.onClick = this.MainCloseBtnEvent

	MainScrollView = LuaHelper.FindComponent(transform, "Main/MainScrollView", "ScrollRect")
	TotalBalance_Txt = LuaHelper.FindComponent(transform, "Main/TotalBalance_Txt", "Text")
	TotalScore_Txt = LuaHelper.FindComponent(transform, "Main/TotalScore_Txt", "Text")
	TotalNegativeScore_Txt = LuaHelper.FindComponent(transform, "Main/TotalNegativeScore_Txt", "Text")

	MainKouShui_Btn = LuaHelper.FindComponent(transform, "Main/MainKouShui_Btn", "Button")
	listener = UIEventListener.Get(MainKouShui_Btn.gameObject)
	listener.onClick = this.MainKouShuiBtnEvent

	MainAllowWatch_Tog = LuaHelper.FindComponent(transform, "Main/AllowWatch_Tog", "Toggle")
	listener = UIEventListener.Get(MainAllowWatch_Tog.gameObject)
	listener.onClick = this.MainAllowWatchTogEvent

	KouShui = LuaHelper.FindComponent(transform, "KouShui", "RectTransform")

	KouShuiClose_Btn = LuaHelper.FindComponent(transform, "KouShui/KouShuiClose_Btn", "Button")
	listener = UIEventListener.Get(KouShuiClose_Btn.gameObject)
	listener.onClick = this.KouShuiCloseBtnEvent

	KouShuiScrollView = LuaHelper.FindComponent(transform, "KouShui/KouShuiScrollView", "ScrollRect")

	KouShuiNum_Txt = LuaHelper.FindComponent(transform, "KouShui/KouShuiNum_Txt", "Text")

	KouShuiNext_Btn = LuaHelper.FindComponent(transform, "KouShui/KouShuiNext_Btn", "Button")
	listener = UIEventListener.Get(KouShuiNext_Btn.gameObject)
	listener.onClick = this.KouShuiNextBtnEvent

	KouShuiPrevious_Btn = LuaHelper.FindComponent(transform, "KouShui/KouShuiPrevious_Btn", "Button")
	listener = UIEventListener.Get(KouShuiPrevious_Btn.gameObject)
	listener.onClick = this.KouShuiPreviousBtnEvent
end

function ClubStatisticalPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
	if (nil ~= argTable) then
		if (nil~=argTable.clubId) then
			clubId = argTable.clubId
			cmd_1157.request(clubId)
		end
		---------------------------------------------------------------------------------------
		position = argTable.position
		cmd_1178.request(clubId)
		if argTable.position == 2 then
			LuaHelper.SetActive(MainAllowWatch_Tog,true)
		else
			LuaHelper.SetActive(MainAllowWatch_Tog,false)
		end
    end
end

function ClubStatisticalPanel.OnDestroy()
  	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	Main = nil;
	MainClose_Btn = nil;
	MainScrollView = nil;
	TotalBalance_Txt = nil;
	TotalScore_Txt = nil;
	TotalNegativeScore_Txt = nil;
	MainKouShui_Btn = nil;
	MainAllowWatch_Tog = nil
	KouShui = nil;
	KouShuiClose_Btn = nil;
	KouShuiScrollView = nil;

	ScrollViewItem = {}
	--logWarn("ClubStatisticalPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubStatisticalPanel.BgBtnEvent(go)
	UnityEditorLog("ClubStatisticalPanel.BgBtnEvent(go) 点击")
end

function ClubStatisticalPanel.MainCloseBtnEvent(go)
	UnityEditorLog("ClubStatisticalPanel.MainCloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubStatisticalPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubStatisticalPanel.MainKouShuiBtnEvent(go)
	UnityEditorLog("ClubStatisticalPanel.MainKouShuiBtnEvent(go) 点击")
	if nil ~= clubId then
		cmd_1159.request(clubId,0)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1159 })
	end
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubStatisticalPanel.MainAllowWatchTogEvent(go)
	UnityEditorLog("ClubStatisticalPanel.MainKouShuiBtnEvent(go) 点击")
	if nil ~= clubId then
		local closeScoreInfo = 1
		if MainAllowWatch_Tog.isOn then
			closeScoreInfo = 0
		end
		cmd_1177.request(closeScoreInfo,clubId)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1177 })
	end
end

function ClubStatisticalPanel.KouShuiCloseBtnEvent(go)
	UnityEditorLog("ClubStatisticalPanel.KouShuiCloseBtnEvent(go) 点击")
	LuaHelper.SetActive(Main,true)
	LuaHelper.SetActive(KouShui,false)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubStatisticalPanel.KouShuiNextBtnEvent(go)
	UnityEditorLog("ClubStatisticalPanel.KouShuiNextBtnEvent(go) 点击")
	if pageNo < totalPage then
		cmd_1159.request(clubId, pageNo + 1)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1159 })
	end
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubStatisticalPanel.KouShuiPreviousBtnEvent(go)
	UnityEditorLog("ClubStatisticalPanel.KouShuiPreviousBtnEvent(go) 点击")
	if pageNo > 0 then
		cmd_1159.request(clubId, pageNo - 1)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1159 })
	end
	Event.Brocast(GameEvent.PlaySFX,10)
end

--function ClubStatisticalPanel.CloseBtnEvent(go)
--	UnityEditorLog("ClubStatisticalPanel.CloseBtnEvent(go) 点击")
--	cmd_1500.request()
--	Event.Brocast(GameEvent.CloseUI,"ClubStatisticalPanel")
--end
--
--function ClubStatisticalPanel.OnValueChangedMessage(isOn)
--	if isOn then
--		cmd_1153.request(clubId)
--		Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1153})
--	else
--		if (2 == position) or (1 == position) then
--			cmd_1104.request(clubId)
--			Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1104})
--		else
--			this.SetScrollViewData(ClubApplyScrollView,{},this.SetScrollViewItem)
--		end
--	end
--end
--
--function ClubStatisticalPanel.Callback1104(msg)
--	UnityEditorLog(string.format("-----s2c----1104msg---->>:%s",getTableString(msg)))
--	if IsPanelActive("WaitingPanel") then
--	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--	end
--	if msg.code ~= 0 then
--		return
--	end
--
--	this.SetScrollViewData(ClubApplyScrollView,msg.applyList,this.SetScrollViewItem)
--end


function ClubStatisticalPanel.SetScrollViewData(go, data, fun)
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

function ClubStatisticalPanel.SetScrollViewItem(go, data)
	local textInfo = LuaHelper.FindComponent(go.transform,"Text","Text")
	local textTime = LuaHelper.FindComponent(go.transform,"Text_Time","Text")
	local imageAgree = LuaHelper.FindComponent(go.transform,"Agree_Img","Image")
	local imageRefuse = LuaHelper.FindComponent(go.transform,"Refuse_Img","Image")
	local imageWait = LuaHelper.FindComponent(go.transform,"Wait_Img","Image")

	local btnAgree = LuaHelper.FindComponent(go.transform, "Agree_Btn", "Button")
	listener = UIEventListener.Get(btnAgree.gameObject)
	listener.onClick = this.OnClickAgree
	local textAgreeInfoId = LuaHelper.FindComponent(go.transform,"Agree_Btn/Text_ApplyId","Text")
	-- local textAgreeClubId = LuaHelper.FindComponent(go.transform,"Agree_Btn/Text_ClubId","Text")
	local btnRefuse = LuaHelper.FindComponent(go.transform, "Refuse_Btn", "Button")
	listener = UIEventListener.Get(btnRefuse.gameObject)
	listener.onClick = this.OnClickRefuse
	local textRefuseInfoId = LuaHelper.FindComponent(go.transform,"Refuse_Btn/Text_ApplyId","Text")
	-- local textRefuseClubId = LuaHelper.FindComponent(go.transform,"Refuse_Btn/Text_ClubId","Text")
    if nil ~= data then
    	textTime.text = data.createTime --os.date("%Y-%m-%d %H:%M:%S",(tonumber(data.createTime)/1000))
    	if data.playerId == userData.ID then 
    		LuaHelper.SetActive(btnAgree, false)
    		LuaHelper.SetActive(btnRefuse, false)
    		if data.status == 0 then 
    			LuaHelper.SetActive(imageWait, true)
    			LuaHelper.SetActive(imageAgree, false)
    			LuaHelper.SetActive(imageRefuse, false)
    		elseif data.status == 1 then 
    			LuaHelper.SetActive(imageWait, false)
    			LuaHelper.SetActive(imageAgree, true)
    			LuaHelper.SetActive(imageRefuse, false)
    		elseif data.status == 2 then 
    			LuaHelper.SetActive(imageWait, false)
    			LuaHelper.SetActive(imageAgree, false)
    			LuaHelper.SetActive(imageRefuse, true)
    		end
    	else
    		LuaHelper.SetActive(imageWait, false)
    		if data.status == 0 then 
    			LuaHelper.SetActive(btnAgree, true)
    			LuaHelper.SetActive(btnRefuse, true)
    			LuaHelper.SetActive(imageAgree, false)
    			LuaHelper.SetActive(imageRefuse, false)
    			textAgreeInfoId.text = string.format("%s,%s,%s",data.applyId,data.clubId,data.playerId)
    			textRefuseInfoId.text = string.format("%s,%s,%s",data.applyId,data.clubId,data.playerId)
     			-- textAgreeApplyId.text = tostring(data.applyId)
				-- textRefuseApplyId.text = tostring(data.applyId)
				-- textAgreeClubId.text = tostring(data.clubId)
				-- textRefuseClubId.text = tostring(data.clubId)
    		elseif data.status == 1 then 
    			LuaHelper.SetActive(btnAgree, false)
    			LuaHelper.SetActive(btnRefuse, false)
    			LuaHelper.SetActive(imageAgree, true)
    			LuaHelper.SetActive(imageRefuse, false)
    		elseif data.status == 2 then 
    			LuaHelper.SetActive(btnAgree, false)
    			LuaHelper.SetActive(btnRefuse, false)
    			LuaHelper.SetActive(imageAgree, false)
    			LuaHelper.SetActive(imageRefuse, true)
    		end
    	end

		local info = "%s申请加入《%s》"
		if nil ~= data.messageType then
			if 0 == data.messageType then
				-- messageType  int消息类型  0 为申请加入俱乐部的消息  1某个玩家被俱乐部踢出消息  2 玩家退出俱乐部消息    3谁加入了俱乐部的消息
				info = "%s申请加入《%s》"
			elseif 1 == data.messageType then
				info = "%s被踢出了《%s》俱乐部"
				LuaHelper.SetActive(imageWait, false)
				LuaHelper.SetActive(imageAgree, false)
				LuaHelper.SetActive(imageRefuse, false)
				LuaHelper.SetActive(btnAgree, false)
				LuaHelper.SetActive(btnRefuse, false)
			elseif 2 == data.messageType then
				info = "%s退出了《%s》"
				LuaHelper.SetActive(imageWait, false)
				LuaHelper.SetActive(imageAgree, false)
				LuaHelper.SetActive(imageRefuse, false)
				LuaHelper.SetActive(btnAgree, false)
				LuaHelper.SetActive(btnRefuse, false)
			elseif 3 == data.messageType then
				info = "%s加入了《%s》"
				LuaHelper.SetActive(imageWait, false)
				--LuaHelper.SetActive(imageAgree, false)
				LuaHelper.SetActive(imageRefuse, false)
				LuaHelper.SetActive(btnAgree, false)
				LuaHelper.SetActive(btnRefuse, false)
			end
		end
		textInfo.text = string.format(info,data.nickName,data.clubName)
    end
    LuaHelper.SetActive(go, true)
end

function ClubStatisticalPanel.MainScrollView(go, data)
	local TotalDownScore_Txt = LuaHelper.FindComponent(go.transform,"TotalDownScore_Txt","Text")
	local TotalUpScore_Txt = LuaHelper.FindComponent(go.transform,"TotalUpScore_Txt","Text")
	local TotalWater_Txt = LuaHelper.FindComponent(go.transform,"TotalWater_Txt","Text")
	----------------------------------------------------------------------------------------
    if nil ~= data then
		TotalDownScore_Txt.text = tostring(data.totalDownScore)
		TotalUpScore_Txt.text = tostring(data.totalUpScore)
		TotalWater_Txt.text = tostring(data.totalWater)
    end
    LuaHelper.SetActive(go, true)
end

function ClubStatisticalPanel.KouShuiScrollView(go, data)
	local Text = LuaHelper.FindComponent(go.transform,"Text","Text")
	local Text_Time = LuaHelper.FindComponent(go.transform,"Text_Time","Text")
	----------------------------------------------------------------------------------------
    if nil ~= data then
		if nil ~= data.modifyTime then
			Text_Time.text = data.modifyTime-- os.date("%Y-%m-%d %H:%M:%S", (tonumber(tostring(data.modifyTime)) / 1000))
		end

		if (nil ~= data.modifyInfo) and (nil~=data.modifyNickName) and (nil~=data.beforeModify) and (nil~=data.afterModify) and (nil~=data.nickName) then
			local shui = "系统"
			if nil ~= data.modifyNickName and 'SYSTEM' ~= data.modifyNickName then
				shui = data.modifyNickName
			end
			local shangXia = "上分"
			if (nil ~= data.modifyInfo) and (data.modifyInfo < 0) then
				shangXia = "下分"
			end
			Text.text = string.format("%s给%s%s%d分，%s前的分数为%d，当前分数%d",shui,data.nickName,shangXia,data.modifyInfo,shangXia,data.beforeModify,data.afterModify)
		else
			Text.text = ""
		end
    end
    LuaHelper.SetActive(go, true)
end

function ClubStatisticalPanel.Callback1157(msg)
	UnityEditorLog(string.format("-----s2c----1157msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		TotalScore_Txt.text = tostring(msg.totalScore)
		TotalNegativeScore_Txt.text = tostring(msg.totalNegativeScore)
		TotalBalance_Txt.text = tostring(msg.totalBalance)

		--totalDownScoreArr =
		--{
		--}
		--totalWaterArr =
		--{
		--}
		--totalUpScoreArr =
		--{
		--}
		if (nil~= msg.totalDownScoreArr) and (nil~= msg.totalWaterArr) and (nil~= msg.totalUpScoreArr) then
			local tab1 = {}
			for i = 1, 8 do
				local tab = {}
				if nil ~= msg.totalDownScoreArr[i] then
					tab.totalDownScore = msg.totalDownScoreArr[i]
				else
					tab.totalDownScore = 0
				end
				if nil ~= msg.totalWaterArr[i] then
					tab.totalWater = msg.totalWaterArr[i]
				else
					tab.totalWater = 0
				end
				if nil ~= msg.totalUpScoreArr[i] then
					tab.totalUpScore = msg.totalUpScoreArr[i]
				else
					tab.totalUpScore = 0
				end
				table.insert(tab1,tab)
			end
			this.SetScrollViewData(MainScrollView,tab1,this.MainScrollView)
		end
	end
end

function ClubStatisticalPanel.Callback1159(msg)
	UnityEditorLog(string.format("-----s2c----1159msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
		Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if 0 == msg.code then
		pageNo = msg.pageNo
		totalPage = msg.totalPage
		KouShuiNum_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
		if nil ~= msg.RESULT then
			this.SetScrollViewData(KouShuiScrollView, msg.RESULT, this.KouShuiScrollView)
		end
		LuaHelper.SetActive(Main,false)
		LuaHelper.SetActive(KouShui,true)
	end
end

function ClubStatisticalPanel.Callback1177(msg)
	UnityEditorLog(string.format("-----s2c----1159msg---->>:%s",getTableString(msg)))
	cmd_1178.request(clubId)
end

function ClubStatisticalPanel.Callback1178(msg)
	UnityEditorLog(string.format("-----s2c----1159msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
		Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if 0 == msg.code then
		MainAllowWatch_Tog.isOn = msg.closeScoreInfo == 0
		if msg.closeScoreInfo == 1 and position ~= 2 then
			Event.Brocast(GameEvent.CloseUI,"ClubStatisticalPanel")
		end
	end
end

--function ClubStatisticalPanel.SplitString( str,reps )
--    local resultStrList = {}
--    string.gsub(str,'[^'..reps..']+',function ( w )
--        table.insert(resultStrList,w)
--    end)
--    return resultStrList
--end