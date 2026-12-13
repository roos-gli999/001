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
----local cmd_1500 = require "Network.cmd.1500"
--local cmd_1153 = require "Network.cmd.1153"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Agree_Btn;
local Refuse_Btn;
local Name_Txt;
local Info_Txt;

----------------------------------------------------------
local agreeEvent;

InvitePanel = {};
local this = InvitePanel;

local ScrollViewItem
--启动事件--
function InvitePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function InvitePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	--Event.AddListener(cmd_1104.cmd, this.Callback1104)
	--Event.AddListener(cmd_1106.cmd, this.Callback1106)
	--Event.AddListener(cmd_1153.cmd, this.Callback1153)
end

function InvitePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function InvitePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	--Event.RemoveListener(cmd_1104.cmd, this.Callback1104)
	--Event.RemoveListener(cmd_1106.cmd, this.Callback1106)
	--Event.RemoveListener(cmd_1153.cmd, this.Callback1153)
end

function InvitePanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	Agree_Btn = LuaHelper.FindComponent(transform, "Agree_Btn", "Button")
	listener = UIEventListener.Get(Agree_Btn.gameObject)
	listener.onClick = this.AgreeBtnEvent

	Refuse_Btn = LuaHelper.FindComponent(transform, "Refuse_Btn", "Button")
	listener = UIEventListener.Get(Refuse_Btn.gameObject)
	listener.onClick = this.RefuseBtnEvent

	Name_Txt = LuaHelper.FindComponent(transform, "Name_Txt", "Text")
	Info_Txt = LuaHelper.FindComponent(transform, "Info_Txt", "Text")
end

function InvitePanel.ShowViewByArgs(argTable)
	if nil ~= argTable then
		if nil ~= argTable.fromUserId then

		end
		if nil ~= argTable.fromUserName then
			Name_Txt.text = tostring(argTable.fromUserName)
		end
		if nil ~= argTable.remark then
			local remarkArr = string.split(argTable.remark, '_');
			Info_Txt.text = tostring(remarkArr[1])
			if (nil ~= remarkArr[2]) and ("false" == remarkArr[2]) then
				argTable.sxe = false
			end
		end

		if (nil ~= argTable.clubId) and (nil ~= argTable.roomId) and (nil ~= argTable.token) then
			local fun = function()
				local tbl = {}
				tbl.roomId = argTable.roomId
				tbl.token = argTable.token
				tbl.clubId = argTable.clubId
				tbl.sxe = argTable.sxe
				local firstnum = string.sub(tostring(tbl.roomId),1,1)
				if (nil ~= argTable.roomConfig) and (nil ~= argTable.roomConfig[firstnum]) and ("" ~= argTable.roomConfig[firstnum]) then
					tbl.game = argTable.roomConfig[firstnum]
				else
					Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "房间配置出错~" })
					return
				end
				Event.Brocast(GameEvent.JoinRoomFromClub, tbl)
			end
			agreeEvent = fun
		end
	end
end

function InvitePanel.OnDestroy()
  	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	Close_Btn = nil;
	Agree_Btn = nil;
	Refuse_Btn = nil;
	Name_Txt = nil;
	Info_Txt = nil;

	agreeEvent = nil;

	--logWarn("InvitePanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function InvitePanel.BgBtnEvent(go)
	UnityEditorLog("InvitePanel.BgBtnEvent(go) 点击")
end

function InvitePanel.CloseBtnEvent(go)
	UnityEditorLog("InvitePanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"InvitePanel")
end

function InvitePanel.AgreeBtnEvent(go)
	UnityEditorLog("InvitePanel.AgreeBtnEvent(go) 点击")
	if nil ~= agreeEvent then
		agreeEvent()
		agreeEvent = nil;
	end
	Event.Brocast(GameEvent.CloseUI,"InvitePanel")
end

function InvitePanel.RefuseBtnEvent(go)
	UnityEditorLog("InvitePanel.RefuseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"InvitePanel")
end



--function InvitePanel.Callback1104(msg)
--	UnityEditorLog(string.format("-----s2c----1104msg---->>:%s",getTableString(msg)))
--	if IsPanelActive("WaitingPanel") then
--	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--	end
--	if msg.code ~= 0 then
--		return
--	end
--	LuaHelper.SetActive(MessageTips_Img,false)
--	this.SetScrollViewData(ClubApplyScrollView,msg.applyList,this.SetScrollViewItem)
--end


function InvitePanel.SetScrollViewData(go, data, fun)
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

function InvitePanel.SetScrollViewItem(go, data)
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

function InvitePanel.SetScrollViewItem1(go, data)
	local Text = LuaHelper.FindComponent(go.transform,"Text","Text")
	local Text_Time = LuaHelper.FindComponent(go.transform,"Text_Time","Text")
	local Agree_Img = LuaHelper.FindComponent(go.transform,"Agree_Img","Image")
	local Wait_Img = LuaHelper.FindComponent(go.transform,"Wait_Img","Image")
	local Refuse_Img = LuaHelper.FindComponent(go.transform,"Refuse_Img","Image")
	local Agree_Btn = LuaHelper.FindComponent(go.transform, "Agree_Btn", "Button")
	local Refuse_Btn = LuaHelper.FindComponent(go.transform, "Refuse_Btn", "Button")
	LuaHelper.SetActive(Agree_Img,false)
	LuaHelper.SetActive(Wait_Img,false)
	LuaHelper.SetActive(Refuse_Img,false)
	LuaHelper.SetActive(Agree_Btn,false)
	LuaHelper.SetActive(Refuse_Btn,false)
	-------------------------------------------------------------------------------
    if nil ~= data then
		if nil ~= data.modifyTime then
			Text_Time.text = data.modifyTime-- os.date("%Y-%m-%d %H:%M:%S", (tonumber(tostring(data.modifyTime)) / 1000))
		end
		
		if (nil ~= data.modifyInfo) and (nil~=data.modifyNickName) and (nil~=data.beforeModify) and (nil~=data.afterModify) then
			local shui = "系统"
			if nil ~= data.modifyNickName and 'SYSTEM' ~= data.modifyNickName then
				shui = data.modifyNickName
			end
			local shangXia = "上分"
			if (nil ~= data.modifyInfo) and (data.modifyInfo < 0) then
				shangXia = "下分"
			end
			Text.text = string.format("%s给你%s%d分，%s前的分数为%d，当前分数%d",shui,shangXia,data.modifyInfo,shangXia,data.beforeModify,data.afterModify)
		else
			Text.text = ""
		end
		
    end
    LuaHelper.SetActive(go, true)
end

function InvitePanel.OnClickAgree(go)
	local textInfoId = LuaHelper.FindComponent(go.transform,"Text_ApplyId","Text")
	-- local textAgreeClubId = LuaHelper.FindComponent(go.transform,"Text_ClubId","Text")
	if textInfoId == nil or textInfoId.text == "" then 
		UnityEditorLog(" Id is nil")
		return
	end
	local tbl = SplitString(textInfoId.text,",")
	if tbl[1] == nil or tbl[2] == nil or tbl[3] == nil then 
		UnityEditorLog("tbl[index] is nil ")
		return 
	end
	cmd_1106.request(tonumber(tbl[1]),1,tonumber(tbl[2]),tonumber(tbl[3]))
	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1106})
end

function InvitePanel.OnClickRefuse(go)
	local textInfoId = LuaHelper.FindComponent(go.transform,"Text_ApplyId","Text")
	-- local textRefuseClubId = LuaHelper.FindComponent(go.transform,"Text_ClubId","Text")
	if textInfoId == nil or textInfoId.text == "" then 
		UnityEditorLog(" Id is nil")
		return
	end
	local tbl = SplitString(textInfoId.text,",")
	if tbl[1] == nil or tbl[2] == nil or tbl[3] == nil then 
		UnityEditorLog("tbl[index] is nil ")
		return 
	end
	cmd_1106.request(tonumber(tbl[1]),2,tonumber(tbl[2]),tonumber(tbl[3]))
	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1106})
end

function InvitePanel.Callback1106(msg)
	UnityEditorLog(string.format("-----s2c----1106msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	cmd_1104.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1104})
end

function InvitePanel.Callback1153(msg)
	UnityEditorLog(string.format("-----s2c----1153msg---->>:%s",getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then
		return
    end

	this.SetScrollViewData(ClubApplyScrollView,msg.RESULT,this.SetScrollViewItem1)
    --cmd_1104.request(clubId)
    --Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1104})
end

function InvitePanel.SplitString( str,reps )
    local resultStrList = {}
    string.gsub(str,'[^'..reps..']+',function ( w )
        table.insert(resultStrList,w)
    end)
    return resultStrList
end