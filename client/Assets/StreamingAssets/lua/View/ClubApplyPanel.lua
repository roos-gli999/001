---
--- Created by Tool
--- DateTime:
--- Des:
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"

local cmd_1104 = require "Network.cmd.1104"
local cmd_1106 = require "Network.cmd.1106"
local cmd_1153 = require "Network.cmd.1153"
local cmd_1171 = require "Network.cmd.1171"
local cmd_1173 = require "Network.cmd.1173"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local ClubApplyScrollView;
local ToggleGroup_Message = {};
local MessageTips_Img;
---------------------------------------------------------------
local clubId;
local position = 0;

-- 分别缓存两类数据，收齐后合并渲染
local memberApplyList = {}
local mergeApplyList  = {}
local memberLoaded    = false
local mergeLoaded     = false
local IS_CLUB_MERGE_MESSAGE = false

ClubApplyPanel = {};
local this = ClubApplyPanel;

local ScrollViewItem
--启动事件--
function ClubApplyPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();
end

function ClubApplyPanel.OnEnableView()
	Event.AddListener(cmd_1104.cmd, this.Callback1104)
	Event.AddListener(cmd_1106.cmd, this.Callback1106)
	Event.AddListener(cmd_1153.cmd, this.Callback1153)
	Event.AddListener(cmd_1173.cmd, this.Callback1173)
	Event.AddListener(cmd_1171.cmd, this.Callback1171)
end

function ClubApplyPanel.Start()
end

function ClubApplyPanel.OnDisableView()
	Event.RemoveListener(cmd_1104.cmd, this.Callback1104)
	Event.RemoveListener(cmd_1106.cmd, this.Callback1106)
	Event.RemoveListener(cmd_1153.cmd, this.Callback1153)
	Event.RemoveListener(cmd_1173.cmd, this.Callback1173)
	Event.RemoveListener(cmd_1171.cmd, this.Callback1171)
end

function ClubApplyPanel.InitPanel()
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	ClubApplyScrollView = LuaHelper.FindComponent(transform, "ClubApplyScrollView", "ScrollRect")

	ToggleGroup_Message = {};
	ToggleGroup_Message[1] = LuaHelper.FindComponent(transform, "ToggleGroup_Message/Toggle1", "Toggle")
	ToggleGroup_Message[1].onValueChanged:AddListener(this.OnValueChangedMessage)

	MessageTips_Img = LuaHelper.FindComponent(transform, "ToggleGroup_Message/Toggle2/MessageTips_Img", "Image")
end

function ClubApplyPanel.ShowViewByArgs(argTable)
	if (nil ~= argTable) and (nil~=argTable.clubId) then
		if nil ~= argTable.position then
			position = argTable.position
		end
		clubId = argTable.clubId

		-- 重置缓存
		memberApplyList = {}
		mergeApplyList  = {}
		memberLoaded    = false
		mergeLoaded     = false
		IS_CLUB_MERGE_MESSAGE = (nil ~= argTable.IS_CLUB_MERGE_MESSAGE) and argTable.IS_CLUB_MERGE_MESSAGE

		if ToggleGroup_Message[1].isOn then
			-- 积分记录 Tab
			cmd_1153.request(clubId)
			Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1153 })
		else
			-- 申请消息 Tab：拉取成员申请（管理员以上才有）
			if (2 == position) or (1 == position) then
				cmd_1104.request(clubId)
				Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1104 })
				-- 始终拉取合并申请列表（待审核/被拒绝），避免关闭再打开就消失
				cmd_1173.request(clubId)
			else
				-- 普通成员：两组数据都视为空
				memberLoaded = true
				mergeLoaded  = true
				this.RenderCombinedList()
			end
		end

		if IS_CLUB_MERGE_MESSAGE then
			LuaHelper.SetActive(MessageTips_Img, true)
		else
			LuaHelper.SetActive(MessageTips_Img, false)
		end
	end
end

function ClubApplyPanel.OnDestroy()
  	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	Close_Btn = nil;
	ClubApplyScrollView = nil;
	ToggleGroup_Message = {};
	MessageTips_Img = nil;

	clubId = nil
	position = 0;
	memberApplyList = {}
	mergeApplyList  = {}
	memberLoaded    = false
	mergeLoaded     = false
	IS_CLUB_MERGE_MESSAGE = false

	ScrollViewItem = {}
end

-----------------------------------------点击事件------------------------------------------------

function ClubApplyPanel.BgBtnEvent(go)
	UnityEditorLog("ClubApplyPanel.BgBtnEvent(go) 点击")
end

function ClubApplyPanel.CloseBtnEvent(go)
	UnityEditorLog("ClubApplyPanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubApplyPanel")
end

function ClubApplyPanel.OnValueChangedMessage(isOn)
	-- 重置缓存再重新拉取
	memberApplyList = {}
	mergeApplyList  = {}
	memberLoaded    = false
	mergeLoaded     = false

	if isOn then
		cmd_1153.request(clubId)
		Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1153})
	else
		if (2 == position) or (1 == position) then
			cmd_1104.request(clubId)
			Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1104})
			-- 始终拉取合并申请列表（待审核/被拒绝），避免关闭再打开就消失
			cmd_1173.request(clubId)
		else
			memberLoaded = true
			mergeLoaded  = true
			this.RenderCombinedList()
		end
	end
end

-----------------------------------------网络回调------------------------------------------------

function ClubApplyPanel.Callback1104(msg)
	UnityEditorLog(string.format("-----s2c----1104msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then
		memberLoaded = true
		this.RenderCombinedList()
		return
	end
	LuaHelper.SetActive(MessageTips_Img, false)
	memberApplyList = msg.applyList or {}
	memberLoaded    = true
	this.RenderCombinedList()
end

function ClubApplyPanel.Callback1173(msg)
	UnityEditorLog(string.format("-----s2c----1173msg(ApplyPanel)---->>:%s",getTableString(msg)))
	if msg.code ~= 0 then
		mergeLoaded = true
		this.RenderCombinedList()
		return
	end
	-- 只取待审核的申请（含 clubMergeApplyId 字段），忽略已生效的合并关系
	mergeApplyList = {}
	if nil ~= msg.mergeApplyInfo then
		for _, v in ipairs(msg.mergeApplyInfo) do
			if nil ~= v.clubMergeApplyId then
				if (v.sup_clubId == clubId) and (v.status == 0) then
					-- 本俱乐部是主俱乐部：待审核的合并申请（可同意/拒绝）
					v._mergeKind = "review"
					table.insert(mergeApplyList, v)
				elseif (v.sub_clubId == clubId) and (v.status == 2) then
					-- 本俱乐部是副俱乐部：自己的申请被拒绝的通知
					v._mergeKind = "rejected"
					table.insert(mergeApplyList, v)
				end
			end
		end
	end
	mergeLoaded = true
	this.RenderCombinedList()
end

-- 合并审核（同意/拒绝）响应
function ClubApplyPanel.Callback1171(msg)
	UnityEditorLog(string.format("-----s2c----1171msg(ApplyPanel)---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then
		if nil ~= msg.repeatMember and nil ~= next(msg.repeatMember) then
			local str = "俱乐部有重复成员：\n"
			for _, v in ipairs(msg.repeatMember) do
				if nil ~= v.userId then
					str = str .. "ID:" .. tostring(v.userId) .. "\n"
				end
			end
			Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = str })
		end
		return
	end
	-- 刷新列表
	mergeApplyList = {}
	mergeLoaded    = false
	cmd_1173.request(clubId)
end

function ClubApplyPanel.Callback1106(msg)
	UnityEditorLog(string.format("-----s2c----1106msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then
		return
	end
	-- 刷新成员申请列表
	memberApplyList = {}
	memberLoaded    = false
	cmd_1104.request(clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1104})
end

function ClubApplyPanel.Callback1153(msg)
	UnityEditorLog(string.format("-----s2c----1153msg---->>:%s",getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then
		return
    end
	this.SetScrollViewData(ClubApplyScrollView, msg.RESULT, this.SetScrollViewItem1)
end

-----------------------------------------渲染逻辑------------------------------------------------

-- 将成员申请 + 合并申请合并后统一渲染
function ClubApplyPanel.RenderCombinedList()
	if not memberLoaded or not mergeLoaded then return end

	local combined = {}
	for _, v in ipairs(mergeApplyList) do
		v._isMergeApply = true
		table.insert(combined, v)
	end
	for _, v in ipairs(memberApplyList) do
		v._isMergeApply = false
		table.insert(combined, v)
	end

	this.SetScrollViewData(ClubApplyScrollView, combined, this.SetScrollViewItemUnified)
end

-- 统一分发渲染器
function ClubApplyPanel.SetScrollViewItemUnified(go, data)
	if data._isMergeApply then
		this.RenderMergeApplyItem(go, data)
	else
		this.SetScrollViewItem(go, data)
	end
end

-- 渲染合并申请条目
function ClubApplyPanel.RenderMergeApplyItem(go, data)
	local textInfo  = LuaHelper.FindComponent(go.transform, "Text", "Text")
	local textTime  = LuaHelper.FindComponent(go.transform, "Text_Time", "Text")
	local imageAgree  = LuaHelper.FindComponent(go.transform, "Agree_Img", "Image")
	local imageRefuse = LuaHelper.FindComponent(go.transform, "Refuse_Img", "Image")
	local imageWait   = LuaHelper.FindComponent(go.transform, "Wait_Img", "Image")
	local btnAgree    = LuaHelper.FindComponent(go.transform, "Agree_Btn", "Button")
	local btnRefuse   = LuaHelper.FindComponent(go.transform, "Refuse_Btn", "Button")

	LuaHelper.SetActive(imageAgree,  false)
	LuaHelper.SetActive(imageRefuse, false)
	LuaHelper.SetActive(imageWait,   false)

	-- 副俱乐部：自己的合并申请被拒绝的通知（只读，无审核按钮）
	if data._mergeKind == "rejected" then
		textInfo.text = string.format("您向《%s》提交的合并申请已被拒绝", tostring(data.club_name or ""))
		textTime.text = "合并申请"
		LuaHelper.SetActive(imageRefuse, true)
		LuaHelper.SetActive(btnAgree,  false)
		LuaHelper.SetActive(btnRefuse, false)
		LuaHelper.SetActive(go, true)
		return
	end

	local clubName   = tostring(data.club_name or "")
	local subClubId  = tostring(data.sub_clubId or "")
	local memberCnt  = tonumber(data.count or 0)
	local totalScore = tonumber(data.sub_clubScore or 0)
	textInfo.text = string.format("《%s》(ID:%s)申请合并加入\n成员%d人，总积分%d",
		clubName, subClubId, memberCnt, totalScore)
	textTime.text = "合并申请"

	-- 同意按钮（用闭包捕获 data）
	local listener
	local agreeFun = function(go_btn)
		local tab = {}
		tab.content = string.format("同意《%s》合并申请？\n对方总积分：%d", clubName, totalScore)
		tab.btnData = {
			[1] = { fun = function()
				cmd_1171.request(data.clubMergeApplyId, data.sup_clubId, data.sub_clubId, 1)
				Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1171 })
			end, mess = "确定" },
			[2] = { fun = function() end, mess = "取消" }
		}
		Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab)
	end
	listener = UIEventListener.Get(btnAgree.gameObject)
	listener.onClick = agreeFun

	-- 拒绝按钮
	local refuseFun = function(go_btn)
		local tab = {}
		tab.content = string.format("拒绝《%s》的合并申请？", clubName)
		tab.btnData = {
			[1] = { fun = function()
				cmd_1171.request(data.clubMergeApplyId, data.sup_clubId, data.sub_clubId, 2)
				Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1171 })
			end, mess = "确定" },
			[2] = { fun = function() end, mess = "取消" }
		}
		Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab)
	end
	listener = UIEventListener.Get(btnRefuse.gameObject)
	listener.onClick = refuseFun

	LuaHelper.SetActive(btnAgree,  true)
	LuaHelper.SetActive(btnRefuse, true)
	LuaHelper.SetActive(go, true)
end

function ClubApplyPanel.SetScrollViewData(go, data, fun)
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

-- 渲染成员申请条目（原逻辑保持不变）
function ClubApplyPanel.SetScrollViewItem(go, data)
	local textInfo = LuaHelper.FindComponent(go.transform,"Text","Text")
	local textTime = LuaHelper.FindComponent(go.transform,"Text_Time","Text")
	local imageAgree = LuaHelper.FindComponent(go.transform,"Agree_Img","Image")
	local imageRefuse = LuaHelper.FindComponent(go.transform,"Refuse_Img","Image")
	local imageWait = LuaHelper.FindComponent(go.transform,"Wait_Img","Image")

	local btnAgree = LuaHelper.FindComponent(go.transform, "Agree_Btn", "Button")
	listener = UIEventListener.Get(btnAgree.gameObject)
	listener.onClick = this.OnClickAgree
	local textAgreeInfoId = LuaHelper.FindComponent(go.transform,"Agree_Btn/Text_ApplyId","Text")
	local btnRefuse = LuaHelper.FindComponent(go.transform, "Refuse_Btn", "Button")
	listener = UIEventListener.Get(btnRefuse.gameObject)
	listener.onClick = this.OnClickRefuse
	local textRefuseInfoId = LuaHelper.FindComponent(go.transform,"Refuse_Btn/Text_ApplyId","Text")
    if nil ~= data then
    	textTime.text = data.createTime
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
				info = "%s(%s)申请加入《%s》"
			elseif 1 == data.messageType then
				info = "%s(%s)被踢出了《%s》俱乐部"
				LuaHelper.SetActive(imageWait, false)
				LuaHelper.SetActive(imageAgree, false)
				LuaHelper.SetActive(imageRefuse, false)
				LuaHelper.SetActive(btnAgree, false)
				LuaHelper.SetActive(btnRefuse, false)
			elseif 2 == data.messageType then
				info = "%s(%s)退出了《%s》"
				LuaHelper.SetActive(imageWait, false)
				LuaHelper.SetActive(imageAgree, false)
				LuaHelper.SetActive(imageRefuse, false)
				LuaHelper.SetActive(btnAgree, false)
				LuaHelper.SetActive(btnRefuse, false)
			elseif 3 == data.messageType then
				info = "%s(%s)加入了《%s》"
				LuaHelper.SetActive(imageWait, false)
				LuaHelper.SetActive(imageRefuse, false)
				LuaHelper.SetActive(btnAgree, false)
				LuaHelper.SetActive(btnRefuse, false)
			end
		end
		textInfo.text = string.format(info, data.nickName, data.playerId, data.clubName)
    end
    LuaHelper.SetActive(go, true)
end

function ClubApplyPanel.SetScrollViewItem1(go, data)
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
    if nil ~= data then
		if nil ~= data.modifyTime then
			Text_Time.text = data.modifyTime
		end
		if (nil ~= data.modifyInfo) and (nil~=data.modifyNickName) and (nil~=data.beforeModify) and (nil~=data.afterModify) then
			-- 返佣入账(-3主盟主服务费差额 / -7副盟主返佣差额)：优先走返佣专属文案，不再走牌局/上下分分支
			if (nil ~= data.modifyUserId) and ((data.modifyUserId == -3) or (data.modifyUserId == -7)) then
				local clubName = data.fromClubName or ""
				if clubName == "" then
					Text.text = string.format("系统给你上分%d分（返佣），上分前分数%d，当前分数%d", data.modifyInfo, data.beforeModify, data.afterModify)
				else
					Text.text = string.format("系统给你上分%d分（%s-返佣），上分前分数%d，当前分数%d", data.modifyInfo, clubName, data.beforeModify, data.afterModify)
				end
				LuaHelper.SetActive(go, true)
				return
			end
			-- 自扣流水(给别人上下分)：giveTo=1，显示"你给XX上分/下分X分"
			if (nil ~= data.giveTo) and (1 == data.giveTo) then
				local giveToName = data.giveToName or ""
				local dir = "上分"
				if (nil ~= data.modifyInfo) and (data.modifyInfo > 0) then
					dir = "下分"
				end
				local showAmount = math.abs(data.modifyInfo)
				Text.text = string.format("你给%s%s%d分，%s前的分数为%d，当前分数%d", giveToName, dir, showAmount, dir, data.beforeModify, data.afterModify)
				LuaHelper.SetActive(go, true)
				return
			end
			local shui = "系统"
			if nil ~= data.modifyNickName and 'SYSTEM' ~= data.modifyNickName then
				shui = data.modifyNickName
			end
			local shangXia = "上分"
			if (nil ~= data.modifyInfo) and (data.modifyInfo < 0) then
				shangXia = "下分"
			end
			if (nil ~= data.roomId) and (nil ~= data.gameName) then
				local gameName = ""
				if data.gameName == "xiapai" then
					gameName = "吓牌"
				elseif data.gameName == "baozi" then
					gameName = "豹子"
				elseif data.gameName == 'mahjong' then
					gameName = "麻将"
				elseif data.gameName == 'Hall' then
					gameName = "--"
				elseif data.gameName == 'shisanshui' then
					gameName = "十三水"
				elseif data.gameName == 'paodekuai' then
					gameName = "跑得快"
				end
				if nil ~= data.gross then
					-- 牌局赢：有服务费(只大赢家)才显示"总赢取/扣除服务费"括号明细；其余赢家只显示奖励分
					local fee = data.fee or 0
					if fee > 0 then
						Text.text = string.format("系统结算奖励%d分 (总赢取%d分，扣除服务费%d分)，结算前分数%d，当前分数%d", data.modifyInfo, data.gross, fee, data.beforeModify, data.afterModify)
					else
						Text.text = string.format("系统结算奖励%d分，结算前分数%d，当前分数%d", data.modifyInfo, data.beforeModify, data.afterModify)
					end
				else
					-- 牌局输：系统结算扣除
					Text.text = string.format("系统结算扣除%d分，结算前分数%d，当前分数%d", -data.modifyInfo, data.beforeModify, data.afterModify)
				end
			else
				Text.text = string.format("%s给你%s%d分，%s前的分数为%d，当前分数%d",shui,shangXia,data.modifyInfo,shangXia,data.beforeModify,data.afterModify)
			end
		else
			Text.text = ""
		end
    end
    LuaHelper.SetActive(go, true)
end

function ClubApplyPanel.OnClickAgree(go)
	local textInfoId = LuaHelper.FindComponent(go.transform,"Text_ApplyId","Text")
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

function ClubApplyPanel.OnClickRefuse(go)
	local textInfoId = LuaHelper.FindComponent(go.transform,"Text_ApplyId","Text")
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

function ClubApplyPanel.SplitString( str,reps )
    local resultStrList = {}
    string.gsub(str,'[^'..reps..']+',function ( w )
        table.insert(resultStrList,w)
    end)
    return resultStrList
end
