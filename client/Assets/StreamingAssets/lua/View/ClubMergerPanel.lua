---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"

local cmd_1170 = require "Network.cmd.1170"
local cmd_1171 = require "Network.cmd.1171"
local cmd_1172 = require "Network.cmd.1172"
local cmd_1173 = require "Network.cmd.1173"
local cmd_1175 = require "Network.cmd.1175"
local cmd_1176 = require "Network.cmd.1176"
--local cmd_1106 = require "Network.cmd.1106"
----local cmd_1500 = require "Network.cmd.1500"
--local cmd_1153 = require "Network.cmd.1153"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Merger_Btn;
local ClubMergerScrollView;
--local ToggleGroup_Message = {};
--local MessageTips_Img;

local Rate;
local RatetBg_Btn;
local Rate_InputF;
local RateClose_Btn;
local RateSave_Btn;
---------------------------------------------------------------
local clubId;
local position = 0;--职位 2:群主,1:管理员,0:成员  int

local rateTab = {};--设置返水比例的数据

ClubMergerPanel = {};
local this = ClubMergerPanel;

local ScrollViewItem
--启动事件--
function ClubMergerPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubMergerPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1170.cmd, this.Callback1170)
	Event.AddListener(cmd_1171.cmd, this.Callback1171)
	Event.AddListener(cmd_1172.cmd, this.Callback1172)
	Event.AddListener(cmd_1173.cmd, this.Callback1173)
	Event.AddListener(cmd_1175.cmd, this.Callback1175)
	Event.AddListener(cmd_1176.cmd, this.Callback1176)
	--Event.AddListener(cmd_1106.cmd, this.Callback1106)
	--Event.AddListener(cmd_1153.cmd, this.Callback1153)
end

function ClubMergerPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubMergerPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1170.cmd, this.Callback1170)
	Event.RemoveListener(cmd_1172.cmd, this.Callback1172)
	Event.RemoveListener(cmd_1173.cmd, this.Callback1173)
	Event.RemoveListener(cmd_1175.cmd, this.Callback1175)
	Event.RemoveListener(cmd_1176.cmd, this.Callback1176)
	--Event.RemoveListener(cmd_1106.cmd, this.Callback1106)
	--Event.RemoveListener(cmd_1153.cmd, this.Callback1153)
end

function ClubMergerPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	-- 合并俱乐部界面背景：club_bg2.jpg，并拉伸Bg_Img铺满整屏，避免边缘透出后面界面
	uiUtils.SetLocalBg(transform, {"Bg_Img"}, "club_bg2.jpg")
	uiUtils.StretchFull(transform, "Bg_Img")
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	Merger_Btn = LuaHelper.FindComponent(transform, "Merger_Btn", "Button")
	listener = UIEventListener.Get(Merger_Btn.gameObject)
	listener.onClick = this.MergerBtnEvent

	ClubMergerScrollView = LuaHelper.FindComponent(transform, "ClubMergerScrollView", "ScrollRect")

	--ToggleGroup_Message = {};
	--ToggleGroup_Message[1] = LuaHelper.FindComponent(transform, "ToggleGroup_Message/Toggle1", "Toggle")
	--ToggleGroup_Message[1].onValueChanged:AddListener(this.OnValueChangedMessage)
	----for i = 1, 2 do
	----	local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_Message/Toggle%d", i), "Toggle")
	----	temp.onValueChanged:AddListener(this.OnValueChangedMessage)
	----	table.insert(ToggleGroup_Message, temp)
	----end

	--MessageTips_Img = LuaHelper.FindComponent(transform, "ToggleGroup_Message/Toggle2/MessageTips_Img", "Image")

	Rate = LuaHelper.FindComponent(transform, "Rate", "RectTransform")

	RatetBg_Btn = LuaHelper.FindComponent(transform, "Rate/RatetBg_Btn", "Button")
	listener = UIEventListener.Get(RatetBg_Btn.gameObject)
	listener.onClick = this.RatetBgBtnEvent

	Rate_InputF = LuaHelper.FindComponent(transform, "Rate/Rate_InputF", "InputField")
	listener = UIEventListener.Get(Rate_InputF.gameObject)
	listener.onClick = this.RateInputFEvent

	RateClose_Btn= LuaHelper.FindComponent(transform, "Rate/RateClose_Btn", "Button")
	listener = UIEventListener.Get(RateClose_Btn.gameObject)
	listener.onClick = this.RateCloseBtnEvent

	RateSave_Btn= LuaHelper.FindComponent(transform, "Rate/RateSave_Btn", "Button")
	listener = UIEventListener.Get(RateSave_Btn.gameObject)
	listener.onClick = this.RateSaveBtnEvent

end

function ClubMergerPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
	if (nil ~= argTable) then
		if nil ~= argTable.position then
			position = argTable.position
		end
		if (nil ~= argTable.clubId) then
			clubId = argTable.clubId
		end

		---------------------------------------------------------------------------------------
		cmd_1173.request(clubId)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1173 })
	end
end

function ClubMergerPanel.OnDestroy()
	transform = nil;
	gameObject = nil;
	luaBehaviour = nil;

	Bg_Btn = nil;
	Close_Btn = nil;
	Merger_Btn = nil;
	ClubMergerScrollView = nil;
	--ToggleGroup_Message = {};
	--MessageTips_Img = nil;
	Rate = nil;
	RatetBg_Btn = nil;
	Rate_InputF = nil;
	RateClose_Btn = nil;
	RateSave_Btn = nil;

	clubId = nil
	position = 0;

	rateTab = {};

	ScrollViewItem = {}
	--logWarn("ClubMergerPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubMergerPanel.BgBtnEvent(go)
	UnityEditorLog("ClubMergerPanel.BgBtnEvent(go) 点击")
end

function ClubMergerPanel.CloseBtnEvent(go)
	UnityEditorLog("ClubMergerPanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubMergerPanel")
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubMergerPanel.MergerBtnEvent(go)
	UnityEditorLog("ClubMergerPanel.MergerBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI, "ApplyForMergerPanel", { clubId = clubId, position = position })
end

function ClubMergerPanel.RatetBgBtnEvent(go)
	UnityEditorLog("ClubMergerPanel.RatetBgBtnEvent(go) 点击")

end

function ClubMergerPanel.RateInputFEvent(go)
	UnityEditorLog("ClubMergerPanel.RateInputFEvent(go) 点击")
	local tab = {}
	tab.changeFun = function(num)
		Rate_InputF.text = num
	end
	tab.number = Rate_InputF.text
	Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
	Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubMergerPanel.RateCloseBtnEvent(go)
	UnityEditorLog("ClubMergerPanel.RateCloseBtnEvent(go) 点击")
	LuaHelper.SetActive(Rate,false)
end

function ClubMergerPanel.RateSaveBtnEvent(go)
	UnityEditorLog("ClubMergerPanel.RateSaveBtnEvent(go) 点击")
	if (nil ~= rateTab) and (nil ~= rateTab.clubMergeId) and (nil ~= rateTab.sup_clubId) and (nil ~= rateTab.sub_clubId) then
		local rate = tonumber(Rate_InputF.text)
		if (nil == rate) then
			Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请正确的返水比例~" })
			return
		end
		rate = rate / 100
		if (rate > 1) or (rate < 0) then
			Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请返水比例范围有误~" })
		end

		cmd_1175.request(rateTab.clubMergeId, rateTab.sup_clubId,rate)
	end
end

--function ClubMergerPanel.OnValueChangedMessage(isOn)
--	if isOn then
--		cmd_1153.request(clubId)
--		Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1153})
--	else
--		if (2 == position) or (1 == position) then
--			cmd_1173.request(clubId)
--			Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1173})
--		else
--			this.SetScrollViewData(ClubMergerScrollView,{},this.SetScrollViewItem)
--		end
--	end
--end

function ClubMergerPanel.SetScrollViewData(go, data, fun)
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

function ClubMergerPanel.ClubMergerScrollView(go, data)
	local imageHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")

	--local imagePlayerName = LuaHelper.FindComponent(go.transform,"PlayerName_Img","Image")
	local textPlayerName = LuaHelper.FindComponent(go.transform,"PlayerName_Img/PlayerName_Txt","Text")

	--local imagePlayerID = LuaHelper.FindComponent(go.transform,"PlayerID_Img","Image")
	local textPlayerID = LuaHelper.FindComponent(go.transform,"PlayerID_Img/PlayerID_Txt","Text")

	--local imageName = LuaHelper.FindComponent(go.transform,"Name_Img","Image")
	local textName = LuaHelper.FindComponent(go.transform,"Name_Img/Name_Txt","Text")

	--local imageId = LuaHelper.FindComponent(go.transform,"ID_Img","Image")
	local textId = LuaHelper.FindComponent(go.transform,"ID_Img/ID_Txt","Text")

	--local imageNum = LuaHelper.FindComponent(go.transform,"Num_Img","Image")
	local textNum = LuaHelper.FindComponent(go.transform,"Num_Img/Num_Txt","Text")

	--local imageCount = LuaHelper.FindComponent(go.transform,"Count_Img","Image")
	local textCount = LuaHelper.FindComponent(go.transform,"Count_Img/Count_Txt","Text")

	local Wallet_Btn = LuaHelper.FindComponent(go.transform, "Wallet_Btn", "Button")
	local Separate_Btn = LuaHelper.FindComponent(go.transform, "Separate_Btn", "Button")
	local Apply = LuaHelper.FindComponent(go.transform, "Apply", "RectTransform")
	local ApplyText = LuaHelper.FindComponent(go.transform, "Apply/Text", "Text")
	local Agree_Btn = LuaHelper.FindComponent(go.transform, "Apply/Agree_Btn", "Button")
	local Refuse_Btn = LuaHelper.FindComponent(go.transform, "Apply/Refuse_Btn", "Button")

	local Rate_Btn = LuaHelper.FindComponent(go.transform, "Rate_Btn", "Button")
	local Rate_Txt = LuaHelper.FindComponent(go.transform, "Rate_Btn/Text", "Text")

	local Separate = LuaHelper.FindComponent(go.transform, "Separate", "RectTransform")
	local SeparateAgree_Btn = LuaHelper.FindComponent(go.transform, "Separate/Agree_Btn", "Button")
	local SeparateRefuse_Btn = LuaHelper.FindComponent(go.transform, "Separate/Refuse_Btn", "Button")
	local Authority_Tog = LuaHelper.FindComponent(go.transform, "Authority_Tog", "Toggle")

	local Statistics_Btn = LuaHelper.FindComponent(go.transform, "Statistics_Btn", "Button")

    if nil ~= data then
		--有两种数据 区别以下
		--1：
		--clubMergeId  :int 申请表id
		--applyClubId  :  int 发起申请的俱乐部id
		--toClubId  :  int 目标俱乐部id
		--2：
		--commissionRrate : double 返水比列
		--clubMergeId  :  int 合并表的id

		--nickName = 'Test'
		--toClubId = 770308
		--club_icon = 'animal1'
		--clubId = 288682
		--applyClubId = 288682
		--roomSize = 18
		--club_name = '111'
		--ownerId = 430
		--clubMergeId = 1

		uiUtils.UpdateRawHead(data.club_icon, imageHead)
		textId.text = "ID:"..tostring(data.clubId)
		textName.text = tostring(data.club_name)
		textNum.text = tostring(data.count)
		textPlayerName.text = tostring(data.nickName)
		textPlayerID.text = tostring(data.ownerId)
		textCount.text = tostring(data.roomSize)

		--------------------------------------------------------------------------------------------------------------
		local listener
		if (nil ~= data.clubMergeApplyId) and (nil ~= data.sup_clubId)and (nil ~= data.sub_clubId)
				and (nil ~= data.clubId) and (data.clubId ~= data.sup_clubId) then
			local agreeFun = function()
				--cmd_1171.request(data.clubMergeApplyId, data.sup_clubId, data.sub_clubId, 1)
				----------------------------------------------------------------------------------
				local tab = {}
				tab.content = "申请合并 总分："..tostring(data.sub_clubScore);
				--tab.isCloseCall = true
				tab.btnData = {
					[1] = { fun = function()
						cmd_1171.request(data.clubMergeApplyId, data.sup_clubId, data.sub_clubId, 1)
					end, mess = "确定" },
					[2] = { fun = function()
						UnityEditorLog("取消")
					end, mess = "取消" }
				};
				Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);
				--------------------------------------------------------------------------------------
			end
			listener = UIEventListener.Get(Agree_Btn.gameObject)
			listener.onClick = agreeFun
			--------------------------------------------------------------
			local refuseFun = function()
				cmd_1171.request(data.clubMergeApplyId, data.sup_clubId, data.sub_clubId, 2)
			end
			listener = UIEventListener.Get(Refuse_Btn.gameObject)
			listener.onClick = refuseFun
			-------------------------------------------------------------------------------------
			if nil ~= data.sub_clubScore then
				ApplyText.text = "申请合并 总分："..tostring(data.sub_clubScore)
			else
				ApplyText.text = "申请合并"
			end
			LuaHelper.SetActive(Wallet_Btn,false)
			LuaHelper.SetActive(Separate_Btn,false)
			LuaHelper.SetActive(Apply,true)
			LuaHelper.SetActive(Rate_Btn,false)
			LuaHelper.SetActive(Separate,false)
			LuaHelper.SetActive(Authority_Tog,false)
		elseif (nil ~= data.commissionRrate) and (nil ~= data.clubMergeId) then
			Rate_Txt.text = string.format("返水比例: %s%%", tostring(data.commissionRrate * 100))
			local walletFun = function()
				local tbl = {}
				--tbl.clubId = clubId
				if (nil ~= data.sub_clubId) then
					tbl.clubId = data.sub_clubId
					-- 返佣钱包始终记在【副俱乐部群主】身上，统一查群主的钱包：
					-- 群主看的是自己的，管理员看的也是本副俱乐部群主的数额(只读)。
					tbl.toUserId = data.subOwnerId or data.ownerId or userData.ID
					-- 只有【本副俱乐部群主】才显示提取按钮；管理员只能看数额不能提取。
					-- 用服务端权威 subOwnerId(副俱乐部群主ID) 判断，且两侧都 tonumber 归一：
					-- 彻底避开 ①本地 position 滞后为0 ②clubId 不准 ③cjson 把 int 解成 double/字符串 导致的类型不匹配。
					tbl.isSelf = (tonumber(data.subOwnerId) == tonumber(userData.ID))
					Event.Brocast(GameEvent.ShowUI,"ClubDaiLiRecordDetailsPanel",tbl)
				end
			end
			listener = UIEventListener.Get(Wallet_Btn.gameObject)
			listener.onClick = walletFun
			---------------------------------------------------------------------------------
			local separateFun = function()
				if (nil ~= data.clubId) and (nil ~= data.sup_clubId) and (nil ~= data.sub_clubId) then
					local tab = {}
					tab.content = "分离俱乐部后，积分也随之带出，是否分离？";
					--tab.isCloseCall = true
					tab.btnData = {
						[1] = { fun = function()
							--cmd_1172.request(data.clubMergeId, clubId, data.clubId)
							if nil ~= clubId then
								local currentClubId = clubId
								local otherClubId
								if (clubId ~= data.sup_clubId) then
									otherClubId = data.sup_clubId
								elseif (clubId ~= data.sub_clubId) then
									otherClubId = data.sub_clubId
								end
								cmd_1170.request(currentClubId, otherClubId, 1)
							end
						end, mess = "确定" },
						[2] = { fun = function()
							UnityEditorLog("取消")
						end, mess = "取消" }
					};
					Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);
				end
			end
			listener = UIEventListener.Get(Separate_Btn.gameObject)
			listener.onClick = separateFun
			-------------------------------------------------------------------------------------
			local rateFun = function()
				-- 只有【主俱乐部群主】(职位=群主 且 当前所在俱乐部==该合并的主俱乐部sup)才弹出设置弹窗；
				-- 管理员/副群主点击只看不弹(返水比率对他们只读)
				if (nil ~= data.commissionRrate) and (nil ~= data.sup_clubId) and (nil ~= data.sub_clubId) and (clubId == data.sup_clubId) and (2 == position) then
					rateTab = {}
					rateTab.commissionRrate = data.commissionRrate
					rateTab.clubMergeId = data.clubMergeId
					rateTab.sup_clubId = data.sup_clubId
					rateTab.sub_clubId = data.sub_clubId
					-------------------------------------------------------------------
					Rate_InputF.text = tostring(data.commissionRrate * 100)
					LuaHelper.SetActive(Rate, true)
				end
			end
			listener = UIEventListener.Get(Rate_Btn.gameObject)
			listener.onClick = rateFun
			---------------------------------------------------------------------------------
			LuaHelper.SetActive(Wallet_Btn,true)
			--LuaHelper.SetActive(Separate_Btn,true)
			LuaHelper.SetActive(Apply,false)
			LuaHelper.SetActive(Rate_Btn,true)
			if (nil ~= data.disapply_clubId) and (0 ~= data.disapply_clubId) then
				if (clubId ~= data.disapply_clubId) then
					local separateAgreeFun = function()
						local tab = {}
						tab.content = "是否同意分离俱乐部(同意后积分也随之带出)？";
						--tab.isCloseCall = true
						tab.btnData = {
							[1] = { fun = function()
								if (nil ~= data.clubMergeId) and (nil ~= data.sub_clubId) and (nil ~= data.sup_clubId) then
									cmd_1172.request(data.clubMergeId, data.sub_clubId, data.sup_clubId,1)
								end
							end, mess = "确定" },
							[2] = { fun = function()
								UnityEditorLog("取消")
							end, mess = "取消" }
						};
						Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);
					end
					listener = UIEventListener.Get(SeparateAgree_Btn.gameObject)
					listener.onClick = separateAgreeFun
					--------------------------------------------------------------
					local separateRefuseFun = function()
						local tab = {}
						tab.content = "是否同意分离俱乐部(同意后积分也随之带出)？";
						--tab.isCloseCall = true
						tab.btnData = {
							[1] = { fun = function()
								if (nil ~= data.clubMergeId) and (nil ~= data.sub_clubId) and (nil ~= data.sup_clubId) then
									cmd_1172.request(data.clubMergeId, data.sub_clubId, data.sup_clubId,2)
								end
							end, mess = "确定" },
							[2] = { fun = function()
								UnityEditorLog("取消")
							end, mess = "取消" }
						};
						Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);
					end
					listener = UIEventListener.Get(SeparateRefuse_Btn.gameObject)
					listener.onClick = separateRefuseFun
					-------------------------------------------------------------------------------------
					LuaHelper.SetActive(Separate,true)
				else
					LuaHelper.SetActive(Separate,false)
				end
				LuaHelper.SetActive(Separate_Btn,false)
			else
				LuaHelper.SetActive(Separate_Btn,true)
				LuaHelper.SetActive(Separate,false)
			end
			if (nil ~= data.sup_clubId) and (clubId == data.sup_clubId) then
				Authority_Tog.isOn = true
				Authority_Tog.interactable = false -- 需求：写死勾选且不能取消
				LuaHelper.SetActive(Authority_Tog, true)
				local fun = function(isOn)
					if (nil ~= data.clubMergeId) and (nil ~= data.sub_clubId) and (nil ~= data.sup_clubId) then
						if isOn then
							cmd_1176.request(data.clubMergeId,data.sup_clubId,data.sub_clubId,1)
						else
							cmd_1176.request(data.clubMergeId,data.sup_clubId,data.sub_clubId,0)
						end
					end
				end
				Authority_Tog.onValueChanged:AddListener(fun)
				------------------------------------------------------------------------------------------------------
				local fun1 = function(go)
					if (nil ~= data.sub_clubId) then
						Event.Brocast(GameEvent.ShowUI, "ClubStatisticalPanel", { clubId = data.sub_clubId ,position = 2 })
					end
				end
				listener = UIEventListener.Get(Statistics_Btn.gameObject)
				listener.onClick = fun1
				LuaHelper.SetActive(Statistics_Btn, true)
			else
				LuaHelper.SetActive(Authority_Tog, false)
			end
		else
			LuaHelper.SetActive(Wallet_Btn,false)
			LuaHelper.SetActive(Separate_Btn,false)
			LuaHelper.SetActive(Apply,false)
			LuaHelper.SetActive(Rate_Btn,false)
			LuaHelper.SetActive(Separate,false)
			LuaHelper.SetActive(Authority_Tog,false)
			LuaHelper.SetActive(Statistics_Btn, false)
		end
		-- 副俱乐部管理员(非群主)：合并俱乐部页只读——保留"查看返佣钱包"(Wallet_Btn)和
		-- "查看返水比率"(Rate_Btn，只显示比率、点击不弹设置，见 rateFun 的群主校验)，
		-- 隐藏其余可操作按钮(分离/审批合并/授权委托/统计)，杜绝管理员误操作。
		-- 群主(position==2)不受影响，保持原有全部功能。
		if 2 ~= position then
			LuaHelper.SetActive(Separate_Btn, false)
			LuaHelper.SetActive(Apply, false)
			LuaHelper.SetActive(Separate, false)
			LuaHelper.SetActive(Authority_Tog, false)
			LuaHelper.SetActive(Statistics_Btn, false)
		end
    end
    LuaHelper.SetActive(go, true)
end

--function ClubMergerPanel.OnClickAgree(go)
--	local textInfoId = LuaHelper.FindComponent(go.transform,"Text_ApplyId","Text")
--	-- local textAgreeClubId = LuaHelper.FindComponent(go.transform,"Text_ClubId","Text")
--	if textInfoId == nil or textInfoId.text == "" then
--		UnityEditorLog(" Id is nil")
--		return
--	end
--	local tbl = SplitString(textInfoId.text,",")
--	if tbl[1] == nil or tbl[2] == nil or tbl[3] == nil then
--		UnityEditorLog("tbl[index] is nil ")
--		return
--	end
--	cmd_1106.request(tonumber(tbl[1]),1,tonumber(tbl[2]),tonumber(tbl[3]))
--	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1106})
--end
--
--function ClubMergerPanel.OnClickRefuse(go)
--	local textInfoId = LuaHelper.FindComponent(go.transform,"Text_ApplyId","Text")
--	-- local textRefuseClubId = LuaHelper.FindComponent(go.transform,"Text_ClubId","Text")
--	if textInfoId == nil or textInfoId.text == "" then
--		UnityEditorLog(" Id is nil")
--		return
--	end
--	local tbl = SplitString(textInfoId.text,",")
--	if tbl[1] == nil or tbl[2] == nil or tbl[3] == nil then
--		UnityEditorLog("tbl[index] is nil ")
--		return
--	end
--	cmd_1106.request(tonumber(tbl[1]),2,tonumber(tbl[2]),tonumber(tbl[3]))
--	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1106})
--end
--
--function ClubMergerPanel.Callback1106(msg)
--	UnityEditorLog(string.format("-----s2c----1106msg---->>:%s",getTableString(msg)))
--	if IsPanelActive("WaitingPanel") then
--	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--	end
--	if msg.code ~= 0 then
--		return
--	end
--	cmd_1173.request(clubId)
--    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1173})
--end
--
--function ClubMergerPanel.Callback1153(msg)
--	UnityEditorLog(string.format("-----s2c----1153msg---->>:%s",getTableString(msg)))
--    if IsPanelActive("WaitingPanel") then
--	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--    end
--    if msg.code ~= 0 then
--		return
--    end
--
--	this.SetScrollViewData(ClubMergerScrollView,msg.RESULT,this.SetScrollViewItem1)
--    --cmd_1173.request(clubId)
--    --Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1173})
--end

--function ClubMergerPanel.SplitString( str,reps )
--    local resultStrList = {}
--    string.gsub(str,'[^'..reps..']+',function ( w )
--        table.insert(resultStrList,w)
--    end)
--    return resultStrList
--end

------------------------------------------------------------------------------------------------------------------------

function ClubMergerPanel.Callback1170(msg)
	UnityEditorLog(string.format("-----s2c----1170msg---->>:%s",getTableString(msg)))
	--if IsPanelActive("WaitingPanel") then
	--	Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	--end
	if 0 == msg.code then
		if not IsPanelActive("ApplyForMergerPanel") then
			Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "申请分离成功~"})
		end
	end
end

function ClubMergerPanel.Callback1171(msg)
	UnityEditorLog(string.format("-----s2c----1171msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		cmd_1173.request(clubId)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1173 })
	else
		if (nil ~= msg.repeatMember) and (nil ~= next(msg.repeatMember)) then
			local str = "俱乐部有重复成员：\n"
			for k, v in ipairs(msg.repeatMember) do
				if nil ~= v.userId then
					str = str .. "ID:"..tostring(v.userId)
				end
			end

			local tab = {}
			tab.content = str
			--tab.isCloseCall = true
			tab.btnData = {
				[1] = {
					fun = function()
						UnityEditorLog("确定")
					end,
					mess = "确定"
				},
				--[2] = {
				--	fun = function()
				--		UnityEditorLog("取消")
				--		Application.Quit()
				--	end,
				--	mess = "取消"
				--}
			}
			Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab)
		end
	end
end
function ClubMergerPanel.Callback1172(msg)
	UnityEditorLog(string.format("-----s2c----1172msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		cmd_1173.request(clubId)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1173 })
	end
end

function ClubMergerPanel.Callback1173(msg)
	UnityEditorLog(string.format("-----s2c----1173msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then
		return
	end
	local tab = {}
	local hasSup = false -- 本俱乐部是否已经是别人的副俱乐部
	local hasPendingSup = false -- 本俱乐部是否正在申请加入别人

	if nil ~= msg.mergeInfo then
		for k, v in ipairs(msg.mergeInfo) do
			table.insert(tab, v)
			if v.sub_clubId == clubId then
				hasSup = true
			end
		end
	end
	if nil ~= msg.mergeApplyInfo then
		for k, v in ipairs(msg.mergeApplyInfo) do
			-- 只统计待审核(status=0)；被拒绝(status=2)不计、也不在合并管理面板里显示
			if v.status == 0 then
				if v.sub_clubId == clubId then
					hasPendingSup = true
				end
				-- 合并管理面板只展示"本俱乐部作为主俱乐部的待审核申请"（可同意/拒绝）
				if v.sup_clubId == clubId then
					table.insert(tab, v)
				end
			end
		end
	end
	-- 仅当本俱乐部已是(或正申请成为)副俱乐部时，隐藏"申请合并"入口按钮
	if nil ~= Merger_Btn then
		LuaHelper.SetActive(Merger_Btn, (not hasSup) and (not hasPendingSup))
	end
	this.SetScrollViewData(ClubMergerScrollView,tab,this.ClubMergerScrollView)
end

function ClubMergerPanel.Callback1175(msg)
	UnityEditorLog(string.format("-----s2c----1175msg---->>:%s", getTableString(msg)))
	if 0 == msg.code then
		cmd_1173.request(clubId)
		Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1173 })
		LuaHelper.SetActive(Rate,false)
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "修改返水比例成功~" })
	end
end

function ClubMergerPanel.Callback1176(msg)
	UnityEditorLog(string.format("-----s2c----1176msg---->>:%s", getTableString(msg)))
	if 0 == msg.code then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "修改上分权限成功~" })
	end
end