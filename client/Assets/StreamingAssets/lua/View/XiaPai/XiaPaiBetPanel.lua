---
--- Created by Tool
--- DateTime: 
--- Des: 下注界面 
---

require "Common.define"
local Event = require "events"
local localDataUtils =  require "Util.LocalDataUtils"
local xiaPaikData = require "Logic.XiaPai.XiaPaiData"
local gameData = require "Logic.XiaPai.XiaPaiGameData"
local userData = require "Common.UserData"

local cmd_1715 = require "Network.cmd.XiaPai.1715"
local cmd_1718 = require "Network.cmd.XiaPai.1718"
local cmd_1720 = require "Network.cmd.XiaPai.1720"
local cmd_1739 = require "Network.cmd.XiaPai.1739"
local ActionId = require "Common.ActionId"

local transform;
local gameObject;
local luaBehaviour;

-- 逻辑动作幂等槽(叫/跟/弃各自独立)
local pendingActions = {}
local function xpSend(slot, payload, requestFn)
    local id = ActionId.Ensure(pendingActions, slot, payload)
    requestFn(id)
end
local function xpClear(slot)
    ActionId.Clear(pendingActions, slot)
end

local Bg_Btn;

local Bet;
local Bet_Btn;
local Fold_Btn;
local Countdown_Txt;

local Bet1;
local Fold1_Btn;
local Bet_Nums = {};
local Bet_Slider;
local Bet_Txt;
local Bet1_Btn;

local Bet2;
local TotalBet_Txt;
local Chips_Img = {};
local Fold2_Btn;
local Clear_Btn;
local Confirm_Btn;

-------------------------------------------------------------
local jettonTotal = 0;

local maxBetNum = 0;
local minBetNum = 0;

local betScore = 0;

------------------------------const--------------------------------
local jettonLevelList = xiaPaikData.jettonListConfig

XiaPaiBetPanel = {};
local this = XiaPaiBetPanel;


--启动事件--
function XiaPaiBetPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiBetPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1715.cmd,this.CallBack1715)
	Event.AddListener(cmd_1718.cmd,this.CallBack1718)
	Event.AddListener(cmd_1720.cmd,this.CallBack1720)
	Event.AddListener(cmd_1739.cmd,this.CallBack1739)
end

function XiaPaiBetPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiBetPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1715.cmd,this.CallBack1715)
	Event.RemoveListener(cmd_1718.cmd,this.CallBack1718)
	Event.RemoveListener(cmd_1720.cmd,this.CallBack1720)
	Event.RemoveListener(cmd_1739.cmd,this.CallBack1739)
	-------------------------------------------------------------------------------
	jettonTotal = 0;

	maxBetNum = 0;
	minBetNum = 0;

	betScore = 0;
end

function XiaPaiBetPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);

  	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Bet = LuaHelper.FindComponent(transform, "Bet", "RectTransform")

	Bet_Btn = LuaHelper.FindComponent(transform, "Bet/Bet_Btn", "Button")
	listener = UIEventListener.Get(Bet_Btn.gameObject)
	listener.onClick = this.BetBtnEvent

	Fold_Btn = LuaHelper.FindComponent(transform, "Bet/Fold_Btn", "Button")
	listener = UIEventListener.Get(Fold_Btn.gameObject)
	listener.onClick = this.FoldBtnEvent

	Countdown_Txt = LuaHelper.FindComponent(transform, "Bet/Bet_Btn/Countdown_Txt", "Text")

	Bet1 = LuaHelper.FindComponent(transform, "Bet1", "RectTransform")

	Fold1_Btn = LuaHelper.FindComponent(transform, "Bet1/Fold1_Btn", "Button")
	listener = UIEventListener.Get(Fold1_Btn.gameObject)
	listener.onClick = this.FoldBtnEvent

	Bet_Nums = {};
	for i=1,4 do
		local temp = LuaHelper.FindComponent(transform, string.format("Bet1/Bet_Nums/Num%d_Img/Text",i), "Text")
		table.insert(Bet_Nums,temp)
	end

	Bet_Txt = LuaHelper.FindComponent(transform, "Bet1/Bet_Txt", "Text")

	Bet_Slider = LuaHelper.FindComponent(transform,"Bet1/Bet_Slider","Slider")
	--Bet_Slider.onValueChanged:AddListener(this.GetOnValueChangedBetSlider(Bet_Txt))
	Bet_Slider.onValueChanged:AddListener(this.OnValueChangedBetSlider)

	Bet1_Btn = LuaHelper.FindComponent(transform, "Bet1/Bet1_Btn", "Button")
	listener = UIEventListener.Get(Bet1_Btn.gameObject)
	listener.onClick = this.Bet1BtnEvent

	Bet2 = LuaHelper.FindComponent(transform, "Bet2", "RectTransform")
	TotalBet_Txt = LuaHelper.FindComponent(transform, "Bet2/TotalBet_Img/TotalBet_Txt", "Text")

	Chips_Img = {};
	for i=1,5 do
		local tab = {}
		tab.btn = LuaHelper.FindComponent(transform, string.format("Bet2/Chips_Img/Chip%d_Btn",i), "Button")
		tab.txt = LuaHelper.FindComponent(transform, string.format("Bet2/Chips_Img/Chip%d_Btn/Text",i), "Text")
		-----------------------------------------------------------
		if nil ~= jettonLevelList[i] then
			tab.txt.text = tostring(jettonLevelList[i])
			listener = UIEventListener.Get(tab.btn.gameObject)
			listener.onClick = this.GetBetEvent(jettonLevelList[i])
		end
		-----------------------------------------------------------
		table.insert(Chips_Img,tab)
	end

	Fold2_Btn = LuaHelper.FindComponent(transform, "Bet2/Fold2_Btn", "Button")
	listener = UIEventListener.Get(Fold2_Btn.gameObject)
	listener.onClick = this.FoldBtnEvent

	Clear_Btn = LuaHelper.FindComponent(transform, "Bet2/Clear_Btn", "Button")
	listener = UIEventListener.Get(Clear_Btn.gameObject)
	listener.onClick = this.GetClearBtnEvent(TotalBet_Txt)

	Confirm_Btn = LuaHelper.FindComponent(transform, "Bet2/Confirm_Btn", "Button")
	listener = UIEventListener.Get(Confirm_Btn.gameObject)
	listener.onClick = this.ConfirmBtnEvent
	-- UnityEditorLog("Init End")
end

function XiaPaiBetPanel.ShowViewByArgs(argTable)
  -- logWarn("ShowViewByArgs---->>>"..gameObject.name);
	--UnityEditorLog("XiaPaiBetPanel.ShowViewByArgs(argTable) argTable:"..getTableString(argTable))
    if (nil ~= argTable)then
        UnityEditorLog("XiaPaiBetPanel.ShowViewByArgs(argTable) argTable:"..getTableString(argTable))
        if (nil ~= argTable.betScore) then
            betScore = argTable.betScore
            -- 【修复·跟注按钮显示错误金额(如(19))导致首次点击被服务器驳回"须在X~Y之间"】
            -- 跟注额是固定值=当前权威叫分(gameData.callBetNum,与1739返回的callCardScore同源)。
            -- 打开本面板的消息来源不一(1716叫牌/1719别人跟注/1721别人弃牌),其中1719传的是
            -- "上一位跟注者的实际下注额",并非本人应跟的叫分;叠加面板池化复用后betScore模块变量残留,
            -- 就会把过期/错误金额贴到跟注按钮上。这里统一以当前叫分为准,保证按钮金额正确、首次点击即成功。
            if (nil ~= gameData.callBetNum) and (gameData.callBetNum > 0) then
                betScore = gameData.callBetNum
            end
            Countdown_Txt.text = betScore
            LuaHelper.SetActive(Bet,true)
            LuaHelper.SetActive(Bet1,false)
            LuaHelper.SetActive(Bet2,false)
        else
            if (nil ~= argTable.minBetNum) and (nil ~= argTable.maxBetNum) then
                if (nil ~= argTable.yingCall) and (argTable.yingCall) then
                    -- LuaHelper.SetActive(Fold_Btn,false)
                    LuaHelper.SetActive(Fold1_Btn,false)
                    LuaHelper.SetActive(Fold2_Btn,false)
                else
                    -- LuaHelper.SetActive(Fold_Btn,true)
                    LuaHelper.SetActive(Fold1_Btn,true)
                    LuaHelper.SetActive(Fold2_Btn,true)
                end
                ---------------------------------------------------------------------------
                maxBetNum = argTable.maxBetNum
                minBetNum = argTable.minBetNum
                jettonTotal = minBetNum
                Bet_Txt.text = jettonTotal
                TotalBet_Txt.text = jettonTotal
                -----------------------------------------------------------------------------
                local betType = localDataUtils.GetBetType()
                if (nil == betType) or (0 == betType) then
                    betType = 1
                    localDataUtils.SaveBetType(1)
                end
                -- localDataUtils.SaveBetType(1)
                UnityEditorLog("betType:"..tostring(betType))
                if 1 == betType then
                    LuaHelper.SetActive(Bet,false)
                    LuaHelper.SetActive(Bet1,true)
                    LuaHelper.SetActive(Bet2,false)
                    -- UnityEditorLog("AA----------------")
                    local space = (maxBetNum - minBetNum) / 3
                    -- UnityEditorLog("AA----------------")
                    local listener = nil
                    for i = 1, 4 do
                        if i == 1 then
                            Bet_Nums[i].text = minBetNum

                            listener = UIEventListener.Get(Bet_Nums[i].gameObject)
                            listener.onClick = this.GetBetNumEvent(minBetNum)
                        elseif i == 4 then
                            Bet_Nums[i].text = maxBetNum

                            listener = UIEventListener.Get(Bet_Nums[i].gameObject)
                            listener.onClick = this.GetBetNumEvent(maxBetNum)
                        else
                            local betNum = minBetNum + this.GetValue((i - 1) * space, 1)
                            Bet_Nums[i].text = betNum

                            listener = UIEventListener.Get(Bet_Nums[i].gameObject)
                            listener.onClick = this.GetBetNumEvent(betNum)
                        end
                    end
                    -- UnityEditorLog("AA----------------")
                    Bet_Slider.value = 0
                else
                    LuaHelper.SetActive(Bet,false)
                    LuaHelper.SetActive(Bet1,false)
                    LuaHelper.SetActive(Bet2,true)
                end
            else
                logError("argTable.minBetNum:"..tostring(argTable.minBetNum).." argTable.maxBetNum:"..tostring(argTable.maxBetNum))
            end
        end
    else
        UnityEditorLog("XiaPaiBetPanel.ShowViewByArgs(argTable) nil == argTable")
    end
	--if IsPanelActive("RequestingPanel") then
	--	UnityEditorLog("XiaPaiBetPanel.ShowViewByArgs(argTable) CloseUI RequestingPanel")
	--	Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
	--end
	--UnityEditorLog("XiaPaiBetPanel.ShowViewByArgs(argTable) end")

	--cmd_1739.request()
end

function XiaPaiBetPanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;
	--------------------------------------------------
	Bg_Btn = nil;
	Bet = nil;
	Bet_Btn = nil;
	Fold_Btn = nil;
	Countdown_Txt = nil;
	Bet1 = nil;
	Fold1_Btn = nil;
	Bet_Nums = {};
	Bet_Slider = nil;
	Bet_Txt = nil;
	Bet1_Btn = nil;
	Bet2 = nil;
	TotalBet_Txt = nil;
	Chips_Img = {};
	Clear_Btn = nil;
	Confirm_Btn = nil;
  --logWarn("XiaPaiBetPanel.OnDestroy---->>>");
end

-------------------------------------------------------------------------------------------------
function XiaPaiBetPanel.GetValue(num, unit, isKeep)
    local value = 0
    if (nil ~= num) and (num > 0) and (nil ~= unit) and (unit > 0) then
        value = math.floor(num / unit + 0.5) * unit
    end
    if (nil ~= isKeep) and isKeep and (value < unit) then
        value = unit
    end
    return value
end

--function XiaPaiBetPanel.ShwBet(jettonTotal)
--	Bet_Txt.text = jettonTotal
--end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiBetPanel.BgBtnEvent(go)
	UnityEditorLog("XiaPaiBetPanel.BgBtnEvent(go) 点击")
end

function XiaPaiBetPanel.BetBtnEvent(go)
	UnityEditorLog("XiaPaiBetPanel.BetBtnEvent(go) 点击")
	xpSend("follow", tostring(betScore), function(id)
		cmd_1718.request(betScore, id)
	end)
end

function XiaPaiBetPanel.FoldBtnEvent(go)
	UnityEditorLog("XiaPaiBetPanel.FoldBtnEvent(go) 点击")
	xpSend("fold", "1", function(id)
		cmd_1720.request(id)
	end)
end

-- function XiaPaiBetPanel.Fold1BtnEvent(go)
-- 	UnityEditorLog("XiaPaiBetPanel.Fold1BtnEvent(go) 点击")
-- 	cmd_1720.request()
-- end

function XiaPaiBetPanel.Bet1BtnEvent(go)
	UnityEditorLog("XiaPaiBetPanel.Bet1BtnEvent(go) 点击")
	--if (nil ~= jettonTotal) and (jettonTotal <= 0) then
	--	logError("jettonTotal少于零:"..tostring(jettonTotal).." maxBetNum:"..tostring(maxBetNum).." minBetNum:"..tostring(minBetNum))
	--end
	xpSend("call", tostring(jettonTotal), function(id)
		cmd_1715.request(jettonTotal, id)
	end)
end

-- function XiaPaiBetPanel.ClearBtnEvent(go)
-- 	UnityEditorLog("XiaPaiBetPanel.ClearBtnEvent(go) 点击")
-- 	jettonTotal = minBetNum
-- 	TotalBet_Txt.text = jettonTotal
-- end

function XiaPaiBetPanel.GetClearBtnEvent(TotalBet_Txt)
	local fun = function (go)
		jettonTotal = minBetNum
		TotalBet_Txt.text = jettonTotal
	end
	return fun
end
--
--function XiaPaiBetPanel.GetBetNumEvent(num,Bet_Txt)
--	local fun = function (go)
--		jettonTotal = num
--		Bet_Txt.text = jettonTotal
--		local value = (num - minBetNum)/(maxBetNum - minBetNum)
--		Bet_Slider.value = value
--	end
--	return fun
--end

function XiaPaiBetPanel.GetBetNumEvent(num)
	local fun = function (go)
		jettonTotal = num
		Bet_Txt.text = jettonTotal
		local value = (num - minBetNum)/(maxBetNum - minBetNum)
		Bet_Slider.value = value
	end
	return fun
end


function XiaPaiBetPanel.ConfirmBtnEvent(go)
	UnityEditorLog("XiaPaiBetPanel.ConfirmBtnEvent(go) 点击")
	xpSend("call", tostring(jettonTotal), function(id)
		cmd_1715.request(jettonTotal, id)
	end)
end

--function XiaPaiBetPanel.GetBetEvent(arg,TotalBet_Txt)
--	local fun = function (go)
--	-- UnityEditorLog("arg:"..tostring(arg))
--		jettonTotal = jettonTotal + arg
--		if jettonTotal > maxBetNum then
--			jettonTotal = maxBetNum
--		end
--		-- Bet_Txt.text = jettonTotal
--		TotalBet_Txt.text = jettonTotal
--	end
--	return fun
--end

function XiaPaiBetPanel.GetBetEvent(arg)
	local fun = function (go)
	-- UnityEditorLog("arg:"..tostring(arg))
		jettonTotal = jettonTotal + arg
		if jettonTotal > maxBetNum then
			jettonTotal = maxBetNum
		end
		-- Bet_Txt.text = jettonTotal
		TotalBet_Txt.text = jettonTotal
	end
	return fun
end

function XiaPaiBetPanel.OnValueChangedBetSlider(num)
	UnityEditorLog("XiaPaiBetPanel.OnValueChangedBetSlider(go) num:" .. num)
	jettonTotal = this.GetValue((maxBetNum - minBetNum) * num, 1, false)
	jettonTotal = jettonTotal + minBetNum
	--this.ShwBet(jettonTotal)
	Bet_Txt.text = jettonTotal
end

function XiaPaiBetPanel.GetOnValueChangedBetSlider(Bet_Txt)
	local fun = function(num)
		jettonTotal = this.GetValue((maxBetNum - minBetNum) * num, 1, false)
		jettonTotal = jettonTotal + minBetNum
		Bet_Txt.text = jettonTotal
	end
	return fun
end
----------------------------------------------------------------------------------------------
function XiaPaiBetPanel.CallBack1715(msg)
	UnityEditorLog("XiaPaiBetPanel.CallBack1715(msg) msg:"..getTableString(msg))
	if nil ~= msg.code then --回放数据code为空的
		if msg.code == 0 then
			xpClear("call")
			if IsPanelActive("XiaPaiBetPanel") then
				Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
			end
		else
			cmd_1739.request()
			--------------------------------------------------------------------------------------------------
			--local index = 0
			--local fun = function()
			--	if (Application.platform == RuntimePlatform.Android) then
			--		local outPath = LuaHelper.GetOutPath()
			--		if (nil ~= outPath) and ("" ~= outPath) then
			--			index = index + 1
			--			UnityEditorLog("--------------------------------这是第" .. index .. "次上传log-------------------------------------")
			--			UnityEditorLog("输出log地址：" .. tostring(outPath))
			--			local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
			--			--UnityEditorLog("#outPath:"..tostring(#outPath))
			--			--UnityEditorLog("txtName:"..tostring(txtName))
			--			local bucketName = "jinniulog"
			--			local objectName = "xiapai/1/" ..tostring(userData.ID).."/" ..txtName--..".txt"
			--			local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
			--			local fun = function(url)
			--				--url 为上传成功的图片地址
			--				UnityEditorLog("上传成功~url：" .. tostring(url))
			--				--if nil ~= callFun then
			--				--	callFun(url)
			--				--end
			--				--Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
			--			end
			--			PutFileToOss(bucketName, objectName, bytes, fun)
			--		else
			--			UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
			--		end
			--	end
			--end
			--local timer = Timer.New(fun, 3, 2, false)
			--timer:Start()
			------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
			--local timer1 = Timer.New(fun, 60, 2, false)
			--timer1:Start()
			----------------------------------------------------------------------------------------------------------------------------------------
			UploadLogToOss("jinniulog","xiapai/1/" ..tostring(userData.ID))
		end
	end
end

function XiaPaiBetPanel.CallBack1718(msg)
	UnityEditorLog("XiaPaiBetPanel.CallBack1718(msg) msg:"..getTableString(msg))
	if nil ~= msg.code then --回放数据code为空的
		if msg.code == 0 then
			xpClear("follow")
			if IsPanelActive("XiaPaiBetPanel") then
				Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
			end
		else
			cmd_1739.request()
			--------------------------------------------------------------------------------------------------
			--local index = 0
			--local fun = function()
			--	if (Application.platform == RuntimePlatform.Android) then
			--		local outPath = LuaHelper.GetOutPath()
			--		if (nil ~= outPath) and ("" ~= outPath) then
			--			index = index + 1
			--			UnityEditorLog("--------------------------------这是第"..index.."次上传log-------------------------------------")
			--			UnityEditorLog("输出log地址：" .. tostring(outPath))
			--			local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
			--			--UnityEditorLog("#outPath:"..tostring(#outPath))
			--			--UnityEditorLog("txtName:"..tostring(txtName))
			--			local bucketName = "jinniulog"
			--			local objectName = "xiapai/2/" ..tostring(userData.ID).."/" ..txtName--..".txt"
			--			local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
			--			local fun = function(url)
			--				--url 为上传成功的图片地址
			--				UnityEditorLog("上传成功~url：" .. tostring(url))
			--				--if nil ~= callFun then
			--				--	callFun(url)
			--				--end
			--				--Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
			--			end
			--			PutFileToOss(bucketName, objectName, bytes, fun)
			--		else
			--			UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
			--		end
			--	end
			--end
			--local timer = Timer.New(fun, 3, 2, false)
			--timer:Start()
			------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
			--local timer1 = Timer.New(fun, 60, 2, false)
			--timer1:Start()
			----------------------------------------------------------------------------------------------------------------------------------------
			UploadLogToOss("jinniulog","xiapai/2/" ..tostring(userData.ID))
		end
	end
end

function XiaPaiBetPanel.CallBack1720(msg)
	UnityEditorLog("XiaPaiBetPanel.CallBack1720(msg) msg:"..getTableString(msg))
	if msg.code == 0 then
		xpClear("fold")
		if IsPanelActive("XiaPaiBetPanel") then
			Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
		end
	end
end

function XiaPaiBetPanel.CallBack1739(msg)
	UnityEditorLog("XiaPaiBetPanel.CallBack1739(msg) msg:"..getTableString(msg))
	if nil ~= msg.callCardScore then
		betScore = msg.callCardScore
		Countdown_Txt.text = betScore
		----------------------------------------------------------------------------
		--local minBetNum = gameData.ruleInfo.minBetNum
		--if msg.callCardScore > 0 then
		--	minBetNum = msg.callCardScore
		--end
		--this.ShowViewByArgs({ maxBetNum = gameData.ruleInfo.maxBetNum, minBetNum = minBetNum, yingCall = gameData.ruleInfo.yingCall })

		---------------------------------------------------------------------------
		maxBetNum = maxBetNum
		minBetNum = gameData.ruleInfo.minBetNum
		if msg.callCardScore > 0 then
			minBetNum = msg.callCardScore
		end
		jettonTotal = minBetNum
		Bet_Txt.text = jettonTotal
		TotalBet_Txt.text = jettonTotal
		-----------------------------------------------------------------------------
		local betType = localDataUtils.GetBetType()
		if (nil == betType) or (0 == betType) then
			betType = 1
			localDataUtils.SaveBetType(1)
		end
		-- localDataUtils.SaveBetType(1)
		UnityEditorLog("betType:"..tostring(betType))
		if 1 == betType then
			--LuaHelper.SetActive(Bet,false)
			--LuaHelper.SetActive(Bet1,true)
			--LuaHelper.SetActive(Bet2,false)
			-- UnityEditorLog("AA----------------")
			local space = (maxBetNum - minBetNum) / 3
			-- UnityEditorLog("AA----------------")
			local listener = nil
			for i = 1, 4 do
				if i == 1 then
					Bet_Nums[i].text = minBetNum

					listener = UIEventListener.Get(Bet_Nums[i].gameObject)
					listener.onClick = this.GetBetNumEvent(minBetNum)
				elseif i == 4 then
					Bet_Nums[i].text = maxBetNum

					listener = UIEventListener.Get(Bet_Nums[i].gameObject)
					listener.onClick = this.GetBetNumEvent(maxBetNum)
				else
					local betNum = minBetNum + this.GetValue((i - 1) * space, 1)
					Bet_Nums[i].text = betNum

					listener = UIEventListener.Get(Bet_Nums[i].gameObject)
					listener.onClick = this.GetBetNumEvent(betNum)
				end
			end
			-- UnityEditorLog("AA----------------")
			Bet_Slider.value = 0
		else
			--LuaHelper.SetActive(Bet,false)
			--LuaHelper.SetActive(Bet1,false)
			--LuaHelper.SetActive(Bet2,true)
		end
	end
end