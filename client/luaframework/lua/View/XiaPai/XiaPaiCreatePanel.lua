---
--- Created by Tool
--- DateTime: 
--- Des: 创建房间 
---

require "Common.define"
local Event = require "events"

local transform;
local gameObject;
local luaBehaviour;

local cmd_1705 = require "Network.cmd.XiaPai.1705"
local cmd_1706 = require "Network.cmd.XiaPai.1706"

local cmd_1152 = require "Network.cmd.1152"
local cmd_1155 = require "Network.cmd.1155"

local Bg_Btn;
local Close_Btn;
local ToggleGroup_Wang;
local ToggleGroup_BaShu;
local ToggleGroup_PayType;
local ToggleGroup_StartNum;
local ToggleGroup_MaxUserNum;
local ToggleGroup_YingCall;
local ToggleGroup_TwoIsTwenty;
local ToggleGroup_IsZhaDanMax;
local DiFen_Slider;
local Text_DiFen;
local MinBetNum_Slider;
local Text_MinBetNum;
local MaxBetNum_Slider;
local Text_MaxBetNum;
local Create_Btn;
local Create_Txt;
local Parameter_Btn;

local DiFenSub_Img;
local DiFenAdd_Img;
local MinBetNumSub_Img;
local MinBetNumAdd_Img;
local MaxBetNumSub_Img;
local MaxBetNumAdd_Img;

local RateNum_Slider;
local Text_RateNum;
local RateNumSub_Img;
local RateNumAdd_Img;

local CanVoice_Tog;
local CanUseInteractiveExpressions_Tog;
local CanChat_Tog;
local CannotExit_Tog;
local NotSmallCard_Tog;
local GameScore_InputF;
local EntryRestrictions_InputF;

local imageToggleGroupMask;

-------------------------------------------------------------------------------------
local baShuConfig = {8,16,24};
local payTypeConfig = {0,1,2};--0是群主，1是aa,2是大赢家，，传零就行
local startNumConfig = {2,3,4,5};
local maxUserNumConfig = {7,8,9,10};
local difen = 50;		--最大低分
--local minBetNum = 100;	--最大最小下注
--local maxBetNum = 100;	--最大最大下注
local betNumMax = 300; --投注最大金额
local rateNumMax = 15; --最大抽水
local chatConfig = {1,2,4,8};--1为是否屏蔽语音，2为是否屏蔽发表情，4为是否发文字聊天，8为是否禁止中途退出游戏，都可以就加起来
-------------------------------------------------------------------------------------
local clubId;--当clubId不为空时，为设置俱乐部房间功能
local gameCode;
local roomSoleId; --房间的ID（非房间号）为空为修改全部房间
local ruleInfo;--房间规则--一般和俱乐部ID一起 为空为随便默认
local callFun	--俱乐部修改参数的时候修改成功用到的函数

XiaPaiCreatePanel = {};
local this = XiaPaiCreatePanel;


--启动事件--
function XiaPaiCreatePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiCreatePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1705.cmd,this.CallBack1705)
	Event.AddListener(cmd_1706.cmd,this.CallBack1706)
	Event.AddListener(cmd_1152.cmd,this.CallBack1152)
	Event.AddListener(cmd_1155.cmd,this.CallBack1155)
end

function XiaPaiCreatePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiCreatePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1705.cmd,this.CallBack1705)
	Event.RemoveListener(cmd_1706.cmd,this.CallBack1706)
	Event.RemoveListener(cmd_1152.cmd,this.CallBack1152)
	Event.RemoveListener(cmd_1155.cmd,this.CallBack1155)
end

function XiaPaiCreatePanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);

	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	ToggleGroup_Wang = {};
	local wangParent = transform:Find("ToggleGroup_Wang")
	if nil ~= wangParent then
		LuaHelper.SetActive(wangParent.gameObject, false) -- 隐藏王选择，默认有大小王
	end
	for i=1,2 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_Wang/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_Wang,temp)
	end

	ToggleGroup_BaShu = {};
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_BaShu/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_BaShu,temp)
	end
	-- 局数选项文案统一为 8/16/24,房卡⌈局数/8⌉(8局=1张/16=2/24=3),三款游戏一致
	local baShuLabels = { "8局(每位1房卡)", "16局(每位2房卡)", "24局(每位3房卡)" }
	for i=1,3 do
		local lab = LuaHelper.FindComponent(ToggleGroup_BaShu[i].transform, "Label", "Text")
		if lab then lab.text = baShuLabels[i] end
	end

	ToggleGroup_PayType = {};
	for i=1,3 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_PayType/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_PayType,temp)
	end

	ToggleGroup_StartNum = {};
	for i=1,4 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_StartNum/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_StartNum,temp)
	end

	ToggleGroup_MaxUserNum = {};
	for i=1,4 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_MaxUserNum/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_MaxUserNum,temp)
	end

	ToggleGroup_YingCall = {};
	for i=1,2 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_YingCall/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_YingCall,temp)
	end

	-- 隐藏2当20选项（默认2当20）
	ToggleGroup_TwoIsTwenty = {};
	local twoParent = transform:Find("ToggleGroup_TwoIsTwenty")
	if nil ~= twoParent then LuaHelper.SetActive(twoParent.gameObject, false) end
	for i=1,2 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_TwoIsTwenty/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_TwoIsTwenty,temp)
	end

	-- 隐藏炸弹选择（默认炸弹最大，只比炸弹点数，炸弹恒大于非炸弹）
	ToggleGroup_IsZhaDanMax= {};
	local zhadanParent = transform:Find("ToggleGroup_IsZhaDanMax")
	if nil ~= zhadanParent then LuaHelper.SetActive(zhadanParent.gameObject, false) end
	for i=1,2 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_IsZhaDanMax/Toggle%d",i), "Toggle")
		table.insert(ToggleGroup_IsZhaDanMax,temp)
	end

	DiFen_Slider = LuaHelper.FindComponent(transform, "DiFen_Slider", "Slider");
	DiFen_Slider.onValueChanged:AddListener(this.OnValueChangedDiFenSlider)

	MinBetNum_Slider = LuaHelper.FindComponent(transform, "MinBetNum_Slider", "Slider");
 	MinBetNum_Slider.onValueChanged:AddListener(this.OnValueChangedMinBetNumSlider)

	MaxBetNum_Slider = LuaHelper.FindComponent(transform, "MaxBetNum_Slider", "Slider");
	MaxBetNum_Slider.onValueChanged:AddListener(this.OnValueChangedMaxBetNumSlider)

	Text_DiFen = LuaHelper.FindComponent(transform, "DiFen_Slider/Text_Value", "Text");
	Text_MinBetNum = LuaHelper.FindComponent(transform, "MinBetNum_Slider/Text_Value", "Text");
	Text_MaxBetNum = LuaHelper.FindComponent(transform, "MaxBetNum_Slider/Text_Value", "Text");

	Create_Btn = LuaHelper.FindComponent(transform, "Create_Btn", "Button")
	listener = UIEventListener.Get(Create_Btn.gameObject)
	listener.onClick = this.CreateBtnEvent

	Create_Txt = LuaHelper.FindComponent(transform, "Create_Btn/Text", "Text")

	Parameter_Btn = LuaHelper.FindComponent(transform, "Parameter_Btn", "Button")
	listener = UIEventListener.Get(Parameter_Btn.gameObject)
	listener.onClick = this.ParameterBtnEvent

	DiFenSub_Img = LuaHelper.FindComponent(transform, "DiFenSub_Img", "Image")
	listener = UIEventListener.Get(DiFenSub_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(DiFen_Slider,Text_DiFen,-difen)

	DiFenAdd_Img = LuaHelper.FindComponent(transform, "DiFenAdd_Img", "Image")
	listener = UIEventListener.Get(DiFenAdd_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(DiFen_Slider,Text_DiFen,difen)

	MinBetNumSub_Img = LuaHelper.FindComponent(transform, "MinBetNumSub_Img", "Image")
	listener = UIEventListener.Get(MinBetNumSub_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(MinBetNum_Slider,Text_MinBetNum,-betNumMax)

	MinBetNumAdd_Img = LuaHelper.FindComponent(transform, "MinBetNumAdd_Img", "Image")
	listener = UIEventListener.Get(MinBetNumAdd_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(MinBetNum_Slider,Text_MinBetNum,betNumMax)
	
	MaxBetNumSub_Img = LuaHelper.FindComponent(transform, "MaxBetNumSub_Img", "Image")
	listener = UIEventListener.Get(MaxBetNumSub_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(MaxBetNum_Slider,Text_MaxBetNum,-betNumMax)

	MaxBetNumAdd_Img = LuaHelper.FindComponent(transform, "MaxBetNumAdd_Img", "Image")
	listener = UIEventListener.Get(MaxBetNumAdd_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(MaxBetNum_Slider,Text_MaxBetNum,betNumMax)

	RateNum_Slider = LuaHelper.FindComponent(transform, "RateNum_Slider", "Slider");
	RateNum_Slider.onValueChanged:AddListener(this.OnValueChangedRateNumSlider)

	Text_RateNum = LuaHelper.FindComponent(transform, "RateNum_Slider/Text_Value", "Text");

	RateNumSub_Img = LuaHelper.FindComponent(transform, "RateNumSub_Img", "Image")
	listener = UIEventListener.Get(RateNumSub_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(RateNum_Slider,Text_RateNum,-rateNumMax)

	RateNumAdd_Img = LuaHelper.FindComponent(transform, "RateNumAdd_Img", "Image")
	listener = UIEventListener.Get(RateNumAdd_Img.gameObject)
	listener.onClick = this.GetChangeValueEvent(RateNum_Slider,Text_RateNum,rateNumMax)

	-- 隐藏语音/聊天/互动表情（默认全部屏蔽）
	CanVoice_Tog = LuaHelper.FindComponent(transform, "CanVoice_Tog", "Toggle")
	if nil ~= CanVoice_Tog then LuaHelper.SetActive(CanVoice_Tog.gameObject, false) end
	CanUseInteractiveExpressions_Tog = LuaHelper.FindComponent(transform, "CanUseInteractiveExpressions_Tog", "Toggle")
	if nil ~= CanUseInteractiveExpressions_Tog then LuaHelper.SetActive(CanUseInteractiveExpressions_Tog.gameObject, false) end
	CanChat_Tog = LuaHelper.FindComponent(transform, "CanChat_Tog", "Toggle")
	if nil ~= CanChat_Tog then LuaHelper.SetActive(CanChat_Tog.gameObject, false) end
	CannotExit_Tog = LuaHelper.FindComponent(transform, "CannotExit_Tog", "Toggle")
	if nil ~= CannotExit_Tog then LuaHelper.SetActive(CannotExit_Tog.gameObject, false) end
	-- 隐藏去小牌选项（默认有小牌）
	NotSmallCard_Tog = LuaHelper.FindComponent(transform, "NotSmallCard_Tog", "Toggle")
	if nil ~= NotSmallCard_Tog then LuaHelper.SetActive(NotSmallCard_Tog.gameObject, false) end
	NotSmallCard_Tog.onValueChanged:AddListener(this.OnValueChangedNotSmallCardTog)

	GameScore_InputF = LuaHelper.FindComponent(transform, "GameScore_InputF", "InputField")

	EntryRestrictions_InputF = LuaHelper.FindComponent(transform, "EntryRestrictions_InputF", "InputField")

	imageToggleGroupMask = LuaHelper.FindComponent(transform, "ToggleGroup_MaxUserNum/Image_ToggleGroupMask", "Image")

	local moveUp = 130                                                                                              
	local moveItems = {                                                                                            
		DiFen_Slider, DiFenSub_Img, DiFenAdd_Img,                                                                  
		MinBetNum_Slider, MinBetNumSub_Img, MinBetNumAdd_Img,                                                      
		MaxBetNum_Slider, MaxBetNumSub_Img, MaxBetNumAdd_Img,                                                      
		RateNum_Slider, RateNumSub_Img, RateNumAdd_Img,                                                            
		GameScore_InputF,                                                                                                                                              
	}                                                                                                                 
	for _, item in ipairs(moveItems) do                                                                            
		if nil ~= item then                                                                                        
			local pos = item.transform.localPosition                                                               
			item.transform.localPosition = Vector3.New(pos.x, pos.y + moveUp, pos.z)                               
		end                                                                                                        
	end
	if nil ~= EntryRestrictions_InputF then                                                                        
		local pos = EntryRestrictions_InputF.transform.localPosition                                               
		EntryRestrictions_InputF.transform.localPosition = Vector3.New(pos.x - 100, pos.y, pos.z)          
	end
end

function XiaPaiCreatePanel.ShowViewByArgs(argTable)
  --logWarn("ShowViewByArgs---->>>"..gameObject.name);
	if nil ~= argTable then
		if argTable.clubId then
			clubId = argTable.clubId
		end
		if argTable.gameCode then
			gameCode = argTable.gameCode
		end
		-- 选的还是当前游戏(吓牌)→读当前桌配置;新建/从别的游戏切换过来→置 nil 走吓牌默认配置。
		-- 必须按 dataGameCode 判定当前桌类型:不能只看 difen——跑得快规则也有 difen 字段,
		-- 否则从跑得快切到吓牌会误用跑得快的规则。
		if argTable.ruleInfo and argTable.dataGameCode == "xiapai" then
			ruleInfo = argTable.ruleInfo
		else
			ruleInfo = nil
		end
		if argTable.roomSoleId then
			roomSoleId = argTable.roomSoleId
		end

		if nil ~= ruleInfo then
			--ruleInfo =
			--{
			--	difen = 1
			--	minBetNum = 1
			--	baNum = 8
			--	[yingCall] = false
			--	[isGuipai] = false
			--	maxUserNum = 10
			--	startScore = 0 --
			--	startNum = 2
			--	rate = 0
			--	[trusteeship] = false
			--	roomSettingId = 0
			--	maxBetNum = 300
			--	payType = 0
			--	isDaiFen = 0
			--	roomType = 0
			--	[twoIstwenty] = false
			--	[zhadanMax] = false
			--	isMustOwnerPay = 0
			--}
			if nil ~= ruleInfo.difen then
				DiFen_Slider.value = (ruleInfo.difen / difen)
				this.OnValueChangedDiFenSlider(DiFen_Slider.value)
			end
			if nil ~= ruleInfo.minBetNum then
				MinBetNum_Slider.value = (ruleInfo.minBetNum / betNumMax)
				this.OnValueChangedMinBetNumSlider(MinBetNum_Slider.value)
			end
			if nil ~= ruleInfo.maxBetNum then
				MaxBetNum_Slider.value = (ruleInfo.maxBetNum / betNumMax)
				this.OnValueChangedMaxBetNumSlider(MaxBetNum_Slider.value)
			end
			if nil ~= ruleInfo.baNum then
				for i = 1, #baShuConfig do
					if ruleInfo.baNum == baShuConfig[i] then
						ToggleGroup_BaShu[i].isOn = true
					else
						ToggleGroup_BaShu[i].isOn = false
					end
				end
			end
			if nil ~= ruleInfo.yingCall then
				if ruleInfo.yingCall then
					ToggleGroup_YingCall[1].isOn = true
					ToggleGroup_YingCall[2].isOn = false
				else
					ToggleGroup_YingCall[1].isOn = false
					ToggleGroup_YingCall[2].isOn = true
				end
			end
			-- isGuipai 已固定为true，不从ruleInfo读取
			if nil ~= ruleInfo.maxUserNum then
				for i = 1, #maxUserNumConfig do
					if ruleInfo.maxUserNum == maxUserNumConfig[i] then
						ToggleGroup_MaxUserNum[i].isOn = true
					else
						ToggleGroup_MaxUserNum[i].isOn = false
					end
				end
			end
			if nil ~= ruleInfo.startNum then
				for i = 1, #startNumConfig do
					if ruleInfo.startNum == startNumConfig[i] then
						ToggleGroup_StartNum[i].isOn = true
					else
						ToggleGroup_StartNum[i].isOn = false
					end
				end
			end
			if nil ~= ruleInfo.rate then
				RateNum_Slider.value = ((ruleInfo.rate*100) / rateNumMax)
				this.OnValueChangedRateNumSlider(RateNum_Slider.value)
			end
			if nil ~= ruleInfo.payType then
				for i = 1, #payTypeConfig do
					if ruleInfo.maxUserNum == payTypeConfig[i] then
						ToggleGroup_PayType[i].isOn = true
					else
						ToggleGroup_PayType[i].isOn = false
					end
				end
			end
			-- twoIsTwenty 已固定为true，不从ruleInfo读取
			-- 以下参数已固定，不从ruleInfo读取：
			-- zhadanMax=false, notSmallCard=0, canVoice=0, twoIsTwenty=true, isGuipai=true

			if nil ~= ruleInfo.gameScore then
				GameScore_InputF.text = tostring(ruleInfo.gameScore)
			else
				GameScore_InputF.text = 0
			end

			if nil ~= ruleInfo.joinGameScore then
				EntryRestrictions_InputF.text = tostring(ruleInfo.joinGameScore)
			else
				EntryRestrictions_InputF.text = 0
			end
		else
			DiFen_Slider.value = 5 / difen
			MinBetNum_Slider.value = 15 / betNumMax
			MaxBetNum_Slider.value = 100 / betNumMax
			RateNum_Slider.value = 7 / rateNumMax
			-- 局数8(baShuConfig{8,16,24})
			for i = 1, #baShuConfig do ToggleGroup_BaShu[i].isOn = (baShuConfig[i] == 8) end
			-- 开始人数2(startNumConfig{2,3,4,5})
			for i = 1, #startNumConfig do ToggleGroup_StartNum[i].isOn = (startNumConfig[i] == 2) end
			-- 封顶人数10(maxUserNumConfig{7,8,9,10})
			for i = 1, #maxUserNumConfig do ToggleGroup_MaxUserNum[i].isOn = (maxUserNumConfig[i] == 10) end
			-- 支付方式:房主支付(payTypeConfig{0,1,2})
			for i = 1, #payTypeConfig do ToggleGroup_PayType[i].isOn = (payTypeConfig[i] == 0) end
			-- 英叫牌:是
			ToggleGroup_YingCall[1].isOn = true
			ToggleGroup_YingCall[2].isOn = false
			GameScore_InputF.text = "300"          -- 发牌限制
			EntryRestrictions_InputF.text = "500"   -- 进场限制
			this.OnValueChangedDiFenSlider(DiFen_Slider.value)
			this.OnValueChangedMinBetNumSlider(MinBetNum_Slider.value)
			this.OnValueChangedMaxBetNumSlider(MaxBetNum_Slider.value)
			this.OnValueChangedRateNumSlider(RateNum_Slider.value)
		end
		Create_Txt.text = "修改参数"
		LuaHelper.SetActive(RateNum_Slider,true)
		LuaHelper.SetActive(RateNumSub_Img,true)
		LuaHelper.SetActive(RateNumAdd_Img,true)
		-- 语音/聊天/互动表情已固定屏蔽，不再显示
		--LuaHelper.SetActive(CanVoice_Tog,true)
		--LuaHelper.SetActive(CanUseInteractiveExpressions_Tog,true)
		--LuaHelper.SetActive(CanChat_Tog,true)
		--LuaHelper.SetActive(CannotExit_Tog,true)
		LuaHelper.SetActive(GameScore_InputF,true)
		LuaHelper.SetActive(EntryRestrictions_InputF,true)
		if argTable.callFun then
			callFun = argTable.callFun
		end
	else
		DiFen_Slider.value = 5 / difen
		MinBetNum_Slider.value = 15 / betNumMax
		MaxBetNum_Slider.value = 100 / betNumMax
		ToggleGroup_BaShu[2].isOn = true
		this.OnValueChangedDiFenSlider(DiFen_Slider.value)
		this.OnValueChangedMinBetNumSlider(MinBetNum_Slider.value)
		this.OnValueChangedMaxBetNumSlider(MaxBetNum_Slider.value)
		this.OnValueChangedRateNumSlider(RateNum_Slider.value)
		Create_Txt.text = "创建房间"
		LuaHelper.SetActive(RateNum_Slider,false)
		LuaHelper.SetActive(RateNumSub_Img,false)
		LuaHelper.SetActive(RateNumAdd_Img,false)
		LuaHelper.SetActive(CanVoice_Tog,false)
		LuaHelper.SetActive(CanUseInteractiveExpressions_Tog,false)
		LuaHelper.SetActive(CanChat_Tog,false)
		LuaHelper.SetActive(CannotExit_Tog,false)
		LuaHelper.SetActive(GameScore_InputF,false)
		LuaHelper.SetActive(EntryRestrictions_InputF,false)
	end

end

function XiaPaiCreatePanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	Close_Btn = nil;
	ToggleGroup_Wang = {};
	ToggleGroup_BaShu = {};
	ToggleGroup_PayType = {};
	ToggleGroup_StartNum = {};
	ToggleGroup_MaxUserNum = {};
	ToggleGroup_YingCall = {};
	ToggleGroup_TwoIsTwenty = {};
	ToggleGroup_IsZhaDanMax = {};
	DiFen_Slider = nil;
	MinBetNum_Slider = nil;
	MaxBetNum_Slider = nil;
	Text_DiFen = nil;
	Text_MinBetNum = nil;
	Text_MaxBetNum = nil;
	Create_Btn = nil;
	Parameter_Btn = nil;

	RateNum_Slider =nil;
	Text_RateNum =nil;
	RateNumSub_Img =nil;
	RateNumAdd_Img =nil;

	CanVoice_Tog = nil;
	CanUseInteractiveExpressions_Tog = nil;
	CanChat_Tog = nil;
	CannotExit_Tog = nil;
	NotSmallCard_Tog = nil;

	GameScore_InputF = nil;
	EntryRestrictions_InputF = nil;

	imageToggleGroupMask = nil;
	-----------------------------------------------------------
	clubId = nil;
	gameCode = nil;
	roomSoleId = nil;
	ruleInfo = nil;
	callFun = nil
    --logWarn("XiaPaiCreatePanel.OnDestroy---->>>");
end
-----------------------------------------内部事件------------------------------------------------
function XiaPaiCreatePanel.GetValue(num, unit, isKeep)
    local value = 0
    if (nil ~= num) and (num > 0) and (nil ~= unit) and (unit > 0) then
        value = math.floor(num / unit + 0.5) * unit
    end
    if (nil ~= isKeep) and isKeep and (value < unit) then
        value = unit
    end
    return value
end

function XiaPaiCreatePanel.GetConfigData(value, config)
	local tab = {}
	if (nil ~= value) and (nil ~= config) then
		local value1 = value
		for i = #config, 1, -1 do
			if (nil ~= config[i]) then
				if value1 >= config[i] then
					value1 = value1 - config[i]
					tab[i] = true
				else
					tab[i] = false
				end
			end
		end
	end
	return tab
end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiCreatePanel.BgBtnEvent(go)
	UnityEditorLog("XiaPaiCreatePanel.BgBtnEvent(go) 点击")
end

function XiaPaiCreatePanel.CloseBtnEvent(go)
	UnityEditorLog("XiaPaiCreatePanel.CloseBtnEvent(go) 点击")
	if nil ~= clubId then
		Event.Brocast(GameEvent.CloseUI,"XiaPaiCreatePanel")
	else
		Event.Brocast(GameEvent.ShowUI,"MainPanel",{from = "XiaPai"})
		Event.Brocast(GameEvent.CloseUI,"XiaPaiCreatePanel")
	end
end

function XiaPaiCreatePanel.OnValueChangedDiFenSlider(num)
	UnityEditorLog("XiaPaiCreatePanel.OnValueChangedDiFenSlider(go) 改变："..num)
	Text_DiFen.text = this.GetValue(difen*num,1,true)
end

function XiaPaiCreatePanel.OnValueChangedMinBetNumSlider(num)
	UnityEditorLog("XiaPaiCreatePanel.OnValueChangedMinBetNumSlider(go) 改变："..num)
	Text_MinBetNum.text = this.GetValue(betNumMax*num,1,true)
end

function XiaPaiCreatePanel.OnValueChangedMaxBetNumSlider(num)
	UnityEditorLog("XiaPaiCreatePanel.OnValueChangedMaxBetNumSlider(go) 改变："..num)
	Text_MaxBetNum.text = this.GetValue(betNumMax*num,1,true)
end

function XiaPaiCreatePanel.OnValueChangedRateNumSlider(num)
	UnityEditorLog("XiaPaiCreatePanel.OnValueChangedRateNumSlider(go) 改变："..num)
	Text_RateNum.text = this.GetValue(rateNumMax * num, 1)
end

function XiaPaiCreatePanel.GetChangeValueEvent(slider,text,maxValue)
	local fun = function (go)
		local value = slider.value
		value = value + (1/maxValue)
		slider.value = value
		text.text = this.GetValue(math.abs(maxValue*slider.value),1,true)
	end
	return fun
end

function XiaPaiCreatePanel.OnValueChangedNotSmallCardTog(isOn)
	if isOn then
		LuaHelper.SetActive(imageToggleGroupMask,true)
	else
		LuaHelper.SetActive(imageToggleGroupMask,false)
	end
end

function XiaPaiCreatePanel.CreateBtnEvent(go,updateParam)
	UnityEditorLog("XiaPaiCreatePanel.CreateBtnEvent(go) 点击")
	---@param minBetNum int 最小投注数     --必填
	---@param maxBetNum int 最大投注数     --必填
	---@param isGuiPai bool 是否需要鬼牌     --必填
	---@param isZhaDanMax bool 是否是炸弹最大     --必填
	---@param yingCall bool 是否硬叫     --必填
	---@param twoIsTwenty bool 是否二当二十     --必填
	---@param baShu int 把数     --必填
	---@param payType int 房卡支付方式     --必填
	---@param startNum int 开始人数     --必填
	---@param maxUserNum int 房间上限人数     --必填
	---@param difen int 低分额度     --必填

	local minBetNum = tonumber(Text_MinBetNum.text)
	if (nil == minBetNum) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "最小投注数数据有误~"})
		return
	end

	local maxBetNum = tonumber(Text_MaxBetNum.text)
	if (nil == maxBetNum) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "最大投注数数据有误~"})
		return
	end

	local isGuiPai = true -- 默认有大小王（52张牌=54-2张2）

	local isZhaDanMax = true -- 固定：炸弹最大，只比炸弹点数，炸弹恒大于非炸弹

	local yingCall = ToggleGroup_YingCall[1].isOn
	if (nil == yingCall) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "是否硬叫数据有误~"})
		return
	end

	local twoIsTwenty = true -- 固定：2当20
	if (nil == yingCall) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "是否二当二十数据有误~"})
		return
	end

	local baShu = nil
	if nil ~= baShuConfig then
		for i=1,#ToggleGroup_BaShu do
			if (ToggleGroup_BaShu[i].isOn) and (nil ~= baShuConfig[i]) then
				baShu = baShuConfig[i]
				break;
			end
		end
	end	
	if (nil == baShu) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "把数数据有误~"})
		return
	end

	local payType = nil
	if nil ~= payTypeConfig then
		for i=1,#ToggleGroup_PayType do
			if (ToggleGroup_PayType[i].isOn) and (nil ~= payTypeConfig[i]) then
				payType = payTypeConfig[i]
				break;
			end
		end
	end	
	if (nil == payType) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "房卡支付方式数据有误~"})
		return
	end

	local startNum = nil
	if nil ~= startNumConfig then
		for i=1,#ToggleGroup_StartNum do
			if (ToggleGroup_StartNum[i].isOn) and (nil ~= startNumConfig[i]) then
				startNum = startNumConfig[i]
				break;
			end
		end
	end	
	if (nil == startNum) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "开始人数数据有误~"})
		return
	end

	local maxUserNum = nil
	if nil ~= maxUserNumConfig then
		for i=1,#ToggleGroup_MaxUserNum do
			if (ToggleGroup_MaxUserNum[i].isOn) and (nil ~= maxUserNumConfig[i]) then
				maxUserNum = maxUserNumConfig[i]
				break;
			end
		end
	end	
	if (nil == maxUserNum) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "房间上限人数数据有误~"})
		return
	end

	local difen = tonumber(Text_DiFen.text)
	if (nil == difen) then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "低分额度数据有误~"})
		return
	end

	local gameScore = tonumber(GameScore_InputF.text)

	local joinGameScore = tonumber(EntryRestrictions_InputF.text)

	local notSmallCard = 0 -- 固定：有小牌
	
	if (nil ~= clubId) and (nil ~= gameCode) then
		--修改房间参数
		local rate = tonumber(Text_RateNum.text)
		if (nil == rate) then
			Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "抽水数据有误~"})
			return
		end

		local canVoice = 0 -- 固定：全部屏蔽（语音/聊天/互动表情）

		if (nil ~= roomSoleId) then
			if updateParam then
				cmd_1155.request(clubId, roomSoleId, gameCode, minBetNum, maxBetNum, isGuiPai, isZhaDanMax, yingCall, twoIsTwenty, baShu, payType, startNum, maxUserNum, difen, rate/100,notSmallCard,canVoice,gameScore,joinGameScore)
			else
				cmd_1152.request(clubId,gameCode,roomSoleId)
			end
		else
			if updateParam then
				cmd_1155.request(clubId, nil, gameCode, minBetNum, maxBetNum, isGuiPai, isZhaDanMax, yingCall, twoIsTwenty, baShu, payType, startNum, maxUserNum, difen, rate/100,notSmallCard,canVoice,gameScore,joinGameScore)
			else
				cmd_1152.request(clubId,gameCode)
			end
		end
	else
		--正常创建房间
		cmd_1705.request(minBetNum, maxBetNum, isGuiPai, isZhaDanMax, yingCall, twoIsTwenty, baShu, payType, startNum, maxUserNum, difen, notSmallCard)
	end
end

function XiaPaiCreatePanel.ParameterBtnEvent(go)
	UnityEditorLog("XiaPaiCreatePanel.ParameterBtnEvent(go) 点击")
	Event.Brocast(GameEvent.ShowUI,"RulePanel")
end

function XiaPaiCreatePanel.CallBack1705(msg)
	UnityEditorLog(string.format("-----s2c----1705msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		if nil ~= msg.roomId then
			if nil~= msg.token then
				cmd_1706.request(msg.roomId,msg.token)
			else
				cmd_1706.request(msg.roomId)
			end
		end
	end
end

function XiaPaiCreatePanel.CallBack1706(msg)
	UnityEditorLog(string.format("-----s2c----1706msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		if IsPanelActive("ClubRoomPanel") then
        	Event.Brocast(GameEvent.CloseUI,"ClubRoomPanel")
    	end
    	if IsPanelActive("ClubViewPanel") then
        	Event.Brocast(GameEvent.CloseUI,"ClubViewPanel")
    	end
		Event.Brocast(GameEvent.CloseUI,"XiaPaiCreatePanel")
		if not IsPanelActive("XiaPaiGamePanel") then 
			Event.Brocast(GameEvent.ShowUI,"XiaPaiGamePanel",msg)
		end
	else
		UnityEditorLog("code~=0 code:"..msg.code)
		Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="加入房间失败"})
	end
end

function XiaPaiCreatePanel.CallBack1152(msg)
	UnityEditorLog(string.format("-----s2c----1152msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		this.CreateBtnEvent(nil,true)
	end
end

function XiaPaiCreatePanel.CallBack1155(msg)
	UnityEditorLog(string.format("-----s2c----1155msg---->>:%s",getTableString(msg)))
	if msg.code == 0 then
		Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="修改房间参数成功~"})
		Event.Brocast(GameEvent.CloseUI,"XiaPaiCreatePanel")
		if callFun then
			callFun()
		end
	end
end
