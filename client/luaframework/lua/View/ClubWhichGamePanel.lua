---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local globalData = require "Common.GlobalData"
--
local cmd_1152 = require "Network.cmd.1152"
local cmd_1192 = require "Network.cmd.1192"
local cmd_1193 = require "Network.cmd.1193"
--local cmd_1015 = require "Network.cmd.1015"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local ToggleGroup_Games = {};
local Close_Btn;
local Confirm_Btn;

-------------------------------const-------------------------------
-- 顺序必须与预制 ToggleGroup_Games/Toggle1..7 的静态文案严格对齐:
-- 1吓牌 2麻将 3豹子 4(同花顺,已下线→空占位隐藏) 5十三水 6跑得快 7(穿针,已下线→空占位隐藏)。
-- 【坑】删游戏时不能直接从数组里删元素,否则后面游戏的下标和预制文案错位(十三水会变成显示同花顺标签)。
local allGameConfig = {'xiapai','mahjong','baozi','','shisanshui','paodekuai',''};
local gameConfig = {};
-- 每个 toggle 在预制体里的自然锚点坐标(InitPanel 时捕获,用于复位,避免麻将回归后与挪位游戏重叠)
local naturalPos = {};
-------------------------------------------------------------------
local callFun;--修改游戏成功后的执行函数
local AddTable_Btn;--群主:添加牌桌(运行时从 Confirm_Btn 克隆,不改预制体)
local DelTable_Btn;--群主:删除当前牌桌

local clubId;
local gameCode;
local roomSoleId;
local mergeFlag;-- = msg.mergeFlag
local canManage;-- 群主从俱乐部详情页进来(无 roomSoleId)时,也允许添加新牌桌

ClubWhichGamePanel = {};
local this = ClubWhichGamePanel;


--启动事件--
function ClubWhichGamePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubWhichGamePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1152.cmd, this.Callback1152)
	Event.AddListener(cmd_1192.cmd, this.Callback1192)
	Event.AddListener(cmd_1193.cmd, this.Callback1193)
end

function ClubWhichGamePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubWhichGamePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1152.cmd, this.Callback1152)
	Event.RemoveListener(cmd_1192.cmd, this.Callback1192)
	Event.RemoveListener(cmd_1193.cmd, this.Callback1193)
end

function ClubWhichGamePanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	ToggleGroup_Games = {}
	naturalPos = {}
	for i = 1, 7 do
		local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_Games/Toggle%d", i), "Toggle")
		temp.onValueChanged:AddListener(this.GetOnValueChangedGames(allGameConfig,i))
		table.insert(ToggleGroup_Games, temp)
		local p = temp.transform.anchoredPosition
		naturalPos[i] = Vector2(p.x, p.y)
	end

	Confirm_Btn = LuaHelper.FindComponent(transform, "Confirm_Btn", "Button")
	listener = UIEventListener.Get(Confirm_Btn.gameObject)
	listener.onClick = this.ConfirmBtnEvent

end

function ClubWhichGamePanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	-- 根据服务端启用的游戏过滤Toggle显隐
	gameConfig = {}
	local enabled = globalData.EnabledGameZones or {}
	-- forceGames:只显示指定的几个游戏(无视启用过滤),用于俱乐部牌桌"切换类别"只给已实现的游戏(吓牌/十三水/豹子)。
	-- 空占位('')永远不显示。
	local force = argTable and argTable.forceGames
	local forceSet = nil
	if force then
		forceSet = {}
		for _, g in ipairs(force) do forceSet[g] = true end
	end
	for i = 1, #allGameConfig do
		local code = allGameConfig[i]
		local show
		if code == nil or code == "" then
			show = false
		else
			local isEnabled = (enabled[code] == true)
			local showAll = (next(enabled) == nil) -- 没有任何启用信息时显示全部
			local enabledOk = isEnabled or showAll
			if forceSet then
				-- forceGames 只限定候选范围,仍受后台"游戏控制"开关控制:关闭的游戏不显示
				show = (forceSet[code] == true) and enabledOk
			else
				show = enabledOk
			end
		end
		if show then
			table.insert(gameConfig, code)
		end
		if i <= #ToggleGroup_Games then
			LuaHelper.SetActive(ToggleGroup_Games[i].gameObject, show)
		end
	end

	if nil ~= argTable then
		if nil ~= argTable.clubId then
			clubId = argTable.clubId
		end
		if nil ~= argTable.gameCode then
			gameCode = argTable.gameCode
			for i = 1, #allGameConfig do
				if i <= #ToggleGroup_Games then
					ToggleGroup_Games[i].isOn = (gameCode == allGameConfig[i])
				end
			end
		end
		if nil ~= argTable.roomSoleId then
			roomSoleId = argTable.roomSoleId
		end
		if nil ~= argTable.callFun then
			callFun = argTable.callFun
		end
		if nil ~= argTable.mergeFlag then
			mergeFlag = argTable.mergeFlag
		end
		if nil ~= argTable.canManage then
			canManage = argTable.canManage
		end
	end
	this.ApplyDesiredLayout()
	-- 群主牌桌管理:"牌桌设置"入口(带 roomSoleId)可增可删;俱乐部详情页群主入口(无 roomSoleId)只能新增。
	this.EnsureTableManageButtons()
	local canAddTable = (nil ~= roomSoleId) or (true == canManage)
	local canDelTable = (nil ~= roomSoleId)
	if nil ~= AddTable_Btn then
		LuaHelper.SetActive(AddTable_Btn, canAddTable)
	end
	if nil ~= DelTable_Btn then
		LuaHelper.SetActive(DelTable_Btn, canDelTable)
	end
end

-- 递归找按钮下面的文字节点(预制体里按钮子节点命名不统一, 直接取第一个 Text 更稳)
local function findTextDeep(node)
	if nil == node then
		return nil
	end
	local text = node:GetComponent("Text")
	if nil ~= text then
		return text
	end
	for i = 0, node.childCount - 1 do
		local found = findTextDeep(node:GetChild(i))
		if nil ~= found then
			return found
		end
	end
	return nil
end

-- 从 Confirm_Btn 克隆出"添加牌桌/删除牌桌"两个按钮, 纯运行时生成, 不依赖预制体改动。
function ClubWhichGamePanel.EnsureTableManageButtons()
	if nil ~= AddTable_Btn then
		return
	end
	if nil == Confirm_Btn then
		return
	end
	local parent = Confirm_Btn.transform.parent
	local basePos = Confirm_Btn.transform.anchoredPosition
	local function create(name, label, offsetX, onClick)
		local rt = LuaHelper.CloneRectTransform(Confirm_Btn.transform, parent)
		rt.name = name
		rt.anchoredPosition = Vector2(basePos.x + offsetX, basePos.y)
		local textComp = findTextDeep(rt)
		if nil ~= textComp then
			textComp.text = label
		end
		local button = rt:GetComponent("Button")
		if nil ~= button then
			UIEventListener.Get(button.gameObject).onClick = onClick
		end
		LuaHelper.SetActive(rt, true)
		return rt
	end
	AddTable_Btn = create("AddTable_Btn", "添加牌桌", -250, function(go) this.AddTableEvent(go) end)
	DelTable_Btn = create("DelTable_Btn", "删除牌桌", 250, function(go) this.DelTableEvent(go) end)
	LuaHelper.SetActive(AddTable_Btn, false)
	LuaHelper.SetActive(DelTable_Btn, false)
end

-- 当前选中的玩法类别
function ClubWhichGamePanel.SelectedGameCode()
	for i = 1, #ToggleGroup_Games do
		if ToggleGroup_Games[i].isOn then
			local code = allGameConfig[i]
			if nil ~= code and "" ~= code then
				return code
			end
		end
	end
	return nil
end

function ClubWhichGamePanel.AddTableEvent(go)
	local code = this.SelectedGameCode()
	if nil == code then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "请选择游戏~"})
		return
	end
	if nil == clubId then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "俱乐部ID有误~"})
		return
	end
	cmd_1192.request(clubId, code, nil)
end

function ClubWhichGamePanel.DelTableEvent(go)
	if nil == roomSoleId or nil == clubId then
		return
	end
	local tab = {}
	tab.content = "确定删除这张牌桌吗？"
	tab.btnData = {
		[1] = { fun = function()
			cmd_1193.request(clubId, roomSoleId)
		end, mess = "删除" },
		[2] = { fun = function()
		end, mess = "取消" }
	}
	Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab)
end

function ClubWhichGamePanel.Callback1192(msg)
	UnityEditorLog(string.format("-----s2c----1192msg---->>:%s", getTableString(msg)))
	if 0 == msg.code then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "添加牌桌成功~"})
		Event.Brocast(GameEvent.CloseUI, "ClubWhichGamePanel")
	end
end

function ClubWhichGamePanel.Callback1193(msg)
	UnityEditorLog(string.format("-----s2c----1193msg---->>:%s", getTableString(msg)))
	if 0 == msg.code then
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "删除牌桌成功~"})
		Event.Brocast(GameEvent.CloseUI, "ClubWhichGamePanel")
	end
end

-- 麻将已回归 2 号位(顶部中),5 个游戏(吓牌/麻将/豹子/十三水/跑得快)各留自然槽位即可,
-- 不再需要把十三水/跑得快挪到麻将/同花顺的隐藏槽位。用 InitPanel 捕获的自然坐标复位,
-- 面板复用也不受历史挪位影响(隐藏占位 4同花顺/7穿针 靠 SetActive(false) 不显示,天然留空)。
function ClubWhichGamePanel.ApplyDesiredLayout()
	for i = 1, #allGameConfig do
		local tg = ToggleGroup_Games[i]
		if tg and naturalPos[i] then
			tg.transform.anchoredPosition = Vector2(naturalPos[i].x, naturalPos[i].y)
		end
	end
end

function ClubWhichGamePanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	ToggleGroup_Games = {};
	Close_Btn = nil;
	Confirm_Btn = nil;

	callFun = nil;
	clubId = nil;
	gameCode = nil;
	roomSoleId = nil;
	mergeFlag = nil;
	AddTable_Btn = nil;
	DelTable_Btn = nil;
	--logWarn("ClubWhichGamePanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubWhichGamePanel.BgBtnEvent(go)
	UnityEditorLog("ClubWhichGamePanel.BgBtnEvent(go) 点击")
	-- Event.Brocast(GameEvent.CloseUI,"ClubWhichGamePanel")

end

function ClubWhichGamePanel.CloseBtnEvent(go)
	UnityEditorLog("ClubWhichGamePanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubWhichGamePanel")
end

function ClubWhichGamePanel.ConfirmBtnEvent(go)
	UnityEditorLog("ClubWhichGamePanel.ConfirmBtnEvent(go) 点击")
	local gameCode1
	for i = 1, #ToggleGroup_Games do
		if ToggleGroup_Games[i].isOn then
			gameCode1 = allGameConfig[i]
			break
		end
	end
	if nil == gameCode1 then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "请选择游戏~"})
		return
	end
	if nil == clubId then
		Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "俱乐部ID有误~"})
		return
	end
	-- if (nil ~= gameCode)and (gameCode == gameCode1) then
	-- 	if nil ~= callFun then
	-- 		callFun(gameCode)
	-- 	end
	-- 	Event.Brocast(GameEvent.CloseUI,"ClubWhichGamePanel")
	-- else
	-- 	if nil ~= roomSoleId then
	-- 		cmd_1152.request(clubId, gameCode1, roomSoleId)
	-- 	else
	-- 		cmd_1152.request(clubId, gameCode1)
	-- 	end
	-- end
	if nil ~= gameCode1 then
		if nil ~= callFun then
			callFun(gameCode1)
		end
		Event.Brocast(GameEvent.CloseUI,"ClubWhichGamePanel")
	end
end

function ClubWhichGamePanel.GetOnValueChangedGames(configTab,index)
	local fun =  function (isOn)
		if isOn then
			if (nil~= configTab) and (nil~=index) and (nil~=configTab[index]) then
				if "" == configTab[index] then
					for i = 1, #configTab do
						if (nil ~= configTab[i]) and (""~=configTab[i]) then
							ToggleGroup_Games[i].isOn = true
						else
							ToggleGroup_Games[i].isOn = false
						end
					end
				end
			end
		end
	end
	return fun
end

-----------------------------------------------------------------------------------

function ClubWhichGamePanel.Callback1152(msg)
	UnityEditorLog(string.format("-----s2c----1152msg---->>:%s",getTableString(msg)))
	if 0 == msg.code then
		if nil ~= msg.gameCode then
			if nil ~= callFun then
				callFun(msg.gameCode)
			end
			Event.Brocast(GameEvent.CloseUI,"ClubWhichGamePanel")
		else
			if nil ~= callFun then
				callFun()
			end
			Event.Brocast(GameEvent.CloseUI,"ClubWhichGamePanel")
		end
	end
end
