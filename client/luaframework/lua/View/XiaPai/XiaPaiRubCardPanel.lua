---
--- Created by Tool
--- DateTime: 
--- Des: 搓牌
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local localDataUtils =  require "Util.LocalDataUtils"

local transform;
local gameObject;
local luaBehaviour;

XiaPaiRubCardPanel = {};
local this = XiaPaiRubCardPanel;

local btnClose
local cardImages
local btnLiangPai

--------------------------------------------------------------------

local cardSizeDelta					--牌的大小

local frequency = 3					--更新频率
local freqIndex = 1					--更新

local beatEvent = nil
local onDownPos						--点击下去时的位置
local onUpPos						--点击弹起的位置

local isChange = 0;
local isOver = {};				--搓牌结束

local callFunc

local type = nil;					--1：竖，2：横

-- local isSend;


--启动事件--
function XiaPaiRubCardPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiRubCardPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function XiaPaiRubCardPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiRubCardPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function XiaPaiRubCardPanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	btnClose = nil
	cardImages = nil

	--------------------------------------------------------------------
	if beatEvent ~= nil then
		UpdateBeat:RemoveListener(beatEvent)
		beatEvent = nil
	end


	frequency = 3					--更新频率
	freqIndex = 1					--更新

	onDownPos = nil;						--点击下去时的位置
	onUpPos	= nil;					--点击弹起的位置

	isChange = 0;
	isOver = {};				--搓牌结束

	callFunc = nil

	-- isSend = nil;
	--logWarn("XiaPaiRubCardPanel.OnDestroy---->>>");
end

function XiaPaiRubCardPanel.InitPanel()
	--logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button");
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button");
	listener = UIEventListener.Get(btnClose.gameObject)
	listener.onClick = this.BgBtnEvent

	cardImages = {}
	for i = 1, 2 do
		local tab = {}
		tab.imageBG = LuaHelper.FindComponent(transform, string.format("Card%d", i), "Image")
		tab.maskBlack = LuaHelper.FindComponent(transform, string.format("Card%d/Image_BlackMask", i), "Image")
		tab.imageBlack = LuaHelper.FindComponent(transform, string.format("Card%d/Image_BlackMask/Image_Black", i), "Image")
		tab.maskCard = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask", i), "Image")
		tab.imageCards = {}
		for j = 1, 4 do
			local tab1 = {}
			tab1.imageCard = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask/Image_Card%d", i, j), "Image")
			tab1.image1 = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask/Image_Card%d/Image1", i, j), "Image")
			tab1.image2 = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask/Image_Card%d/Image2", i, j), "Image")
			table.insert(tab.imageCards, tab1)
		end
		--tab.imageCard = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask/Image_Card", i), "Image")
		--tab.image1 = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask/Image_Card/Image1", i), "Image")
		--tab.image2 = LuaHelper.FindComponent(transform, string.format("Card%d/Image_CardMask/Image_Card/Image2", i), "Image")

		tab.showCard = LuaHelper.FindComponent(transform, string.format("Card%d/Image_ShowCard", i), "Image")

		tab.btnRub = LuaHelper.FindComponent(transform, string.format("Card%d/Button_Rub", i), "Button")
		listener = UIEventListener.Get(tab.btnRub.gameObject)
		listener.onDown = this.RubCardOnDownEvent(i)
		listener.onUp = this.RubCardOnUpEvent(i)

		tab.imageBGStartPos = tab.imageBG.transform.localPosition
		tab.maskBlackStartPos = tab.maskBlack.transform.localPosition
		tab.imageBlackStartPos = tab.imageBlack.transform.localPosition
		tab.maskCardStartPos = tab.maskCard.transform.localPosition
		--tab.imageCardStartPos = tab.imageCard.transform.localPosition
		tab.imageCardStartPosTab = {}
		for j = 1, 4 do
			local temp = tab.imageCards[j].imageCard.transform.localPosition
			table.insert(tab.imageCardStartPosTab,temp)
		end
		tab.btnRubStartPos = tab.btnRub.transform.localPosition
		if i == 1 then
			cardSizeDelta = tab.imageCards[1].imageCard.rectTransform.sizeDelta
		end
		isOver[i] = false
		table.insert(cardImages, tab)
	end

	btnLiangPai = LuaHelper.FindComponent(transform, "Button_LiangPai", "Button");
	listener = UIEventListener.Get(btnLiangPai.gameObject)
	listener.onClick = this.OnClickLiangPai

end



function XiaPaiRubCardPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	if nil == argTable then
		return
	end
	-------------------------------------------------------------------
	local cardBack = localDataUtils.GetCardBack()
	if (nil == cardBack) or ("" == cardBack) then
		cardBack = "521"
		localDataUtils.SaveCardBack("521")
	end
	uiUtils.UpdatePokerSprite(cardBack,cardImages[1].imageBlack,uiUtils.XiaPaiRubTiles)
	uiUtils.UpdatePokerSprite(cardBack,cardImages[2].imageBlack,uiUtils.XiaPaiRubTiles)
	-- imageBlack
	-------------------------------------------------------------------
	-- LuaHelper.SetActive(btnLiangPai , false)
	LuaHelper.SetActive(btnLiangPai , true)
	for k,v in pairs(cardImages) do
		-- LuaHelper.SetActive(v.imageBG,true)
		LuaHelper.SetActive(v.maskBlack,true)
		LuaHelper.SetActive(v.imageBlack,true)
		LuaHelper.SetActive(v.maskCard,true)
		--LuaHelper.SetActive(v.imageCard,true)
		for i = 1, 4 do
			LuaHelper.SetActive(v.imageCards[i].imageCard,true)
			LuaHelper.SetActive(v.imageCards[i].image1,true)
			LuaHelper.SetActive(v.imageCards[i].image2,true)
		end
		--LuaHelper.SetActive(v.imageCards[4].image1,true)
		--LuaHelper.SetActive(v.imageCards[4].image2,true)
		LuaHelper.SetActive(v.btnRub,true)
		LuaHelper.SetActive(v.showCard,false)
	end
	if (nil ~= argTable.pokerIds) and (nil ~= next(argTable.pokerIds)) and (#argTable.pokerIds == 2) then
		--uiUtils.UpdatePokerSprite(argTable.pokerIds[1],cardImages[1].imageCards[1],uiUtils.XiaPaiRubTiles)
		for i = 1, 4 do
			uiUtils.UpdatePokerSprite(argTable.pokerIds[1],cardImages[1].imageCards[i].imageCard,uiUtils.XiaPaiRubTiles)
			uiUtils.UpdatePokerSprite(argTable.pokerIds[2],cardImages[2].imageCards[i].imageCard,uiUtils.XiaPaiRubTiles)
		end
		uiUtils.UpdatePokerSprite(argTable.pokerIds[1],cardImages[1].showCard,uiUtils.XiaPaiRubTiles)
		--uiUtils.UpdatePokerSprite(argTable.pokerIds[2],cardImages[2].imageCard,uiUtils.XiaPaiRubTiles)
		uiUtils.UpdatePokerSprite(argTable.pokerIds[2],cardImages[2].showCard,uiUtils.XiaPaiRubTiles)
		LuaHelper.SetActive(cardImages[1].showCard,false)
		LuaHelper.SetActive(cardImages[2].showCard,false)
		-- uiUtils.UpdatePokerSprite(argTable.pokerIds[2],Card_Img,uiUtils.XiaPaiRubTiles)
	else
		UnityEditorLog("XiaPaiRubCardPanel.ShowViewByArgs(argTable) 数据错误~")
	end
	if argTable.callFunc ~= nil then
		callFunc = argTable.callFunc
	end
	beatEvent = UpdateBeat:CreateListener(this.Update)
	UpdateBeat:AddListener(beatEvent)

	-- UnityEditorLog("-------------------------------------isOver:"..getTableString(isOver))
end


----------------------------------------内部事件------------------------------------------------
function XiaPaiRubCardPanel.Update()
	-------------------------------------------------------------
	if freqIndex < frequency then
		freqIndex = freqIndex + 1
		return
	end
	freqIndex = 1
	-------------------------------------------------------------
	if isChange == nil or isChange == 0 then
		return
	end
	if isOver[isChange] ~= nil and isOver[isChange] == false then
		local nowPos = Input.mousePosition
		local speed = 0.6
		local offsety = (nowPos.y - onDownPos.y) * speed
		local offsetx = (nowPos.x - onDownPos.x) * speed
		--if offsety < 0 then
		--	return
		--end
		if (nil == type) and ((0 ~= offsetx) or (0 ~= offsety)) then
			if math.abs(offsetx) > math.abs(offsety) then
				type = 2
			else
				type = 1
			end
		end

		if 1 == type then
			--LuaHelper.SetSizeDelta(cardImages[isChange].maskBlack, cardSizeDelta.x , cardSizeDelta.y - offsety)
			--cardImages[isChange].maskCard.transform.localPosition = cardImages[isChange].maskCardStartPos + Vector3.New(0, offsety, 0)
			cardImages[isChange].imageBlack.transform.localPosition = cardImages[isChange].imageBlackStartPos + Vector3.New(0, -offsety, 0)
			--cardImages[isChange].imageCards[1].transform.localPosition = cardImages[isChange].imageCardStartPos + Vector3.New(offsetx, offsety, 0)
			for i = 1, 4 do
				cardImages[isChange].imageCards[i].imageCard.transform.localPosition = cardImages[isChange].imageCardStartPosTab[i] + Vector3.New(0, offsety, 0)
			end
		else
			--LuaHelper.SetSizeDelta(cardImages[isChange].maskBlack, cardSizeDelta.x - offsetx, cardSizeDelta.y)
			--cardImages[isChange].maskCard.transform.localPosition = cardImages[isChange].maskCardStartPos + Vector3.New(offsetx, 0, 0)
			cardImages[isChange].imageBlack.transform.localPosition = cardImages[isChange].imageBlackStartPos + Vector3.New(-offsetx, 0, 0)
			--cardImages[isChange].imageCards[1].transform.localPosition = cardImages[isChange].imageCardStartPos + Vector3.New(offsetx, offsety, 0)
			for i = 1, 4 do
				cardImages[isChange].imageCards[i].imageCard.transform.localPosition = cardImages[isChange].imageCardStartPosTab[i] + Vector3.New(offsetx, 0, 0)
			end
		end


		local hideInterval = 0.6
		if (math.abs(offsety / cardSizeDelta.y) > hideInterval) or (math.abs(offsetx / cardSizeDelta.x) > hideInterval) then
			-- LuaHelper.SetActive(cardImages[isChange].imageBG,false)
			LuaHelper.SetActive(cardImages[isChange].maskBlack, false)
			LuaHelper.SetActive(cardImages[isChange].imageBlack, false)
			LuaHelper.SetActive(cardImages[isChange].maskCard, false)
			--LuaHelper.SetActive(cardImages[isChange].imageCard,false)
			for i = 1, 4 do
				LuaHelper.SetActive(cardImages[isChange].imageCards[i].imageCard, false)
				LuaHelper.SetActive(cardImages[isChange].imageCards[i].image1, false)
				LuaHelper.SetActive(cardImages[isChange].imageCards[i].image2, false)
			end
			--LuaHelper.SetActive(cardImages[isChange].image1,false)
			--LuaHelper.SetActive(cardImages[isChange].image2,false)
			LuaHelper.SetActive(cardImages[isChange].btnRub, false)
			LuaHelper.SetActive(cardImages[isChange].showCard, true)
			isOver[isChange] = true
			-- local isEnd = true
			-- for k,v in pairs(isOver) do
			-- 	if v == false then
			-- 		isEnd = false
			-- 	end
			-- end
			-- if isEnd == true then
			-- 	LuaHelper.SetActive(btnLiangPai , true)
			-- end
		end
	end

end
-----------------------------------------点击事件------------------------------------------------

function XiaPaiRubCardPanel.BgBtnEvent(go)
	UnityEditorLog("XiaPaiRubCardPanel.BgBtnEvent(go) 点击")
	if IsPanelActive("XiaPaiRubCardPanel") then
		Event.Brocast(GameEvent.CloseUI, "XiaPaiRubCardPanel")
	end
end

function XiaPaiRubCardPanel.OnClickLiangPai(go)
	if callFunc ~= nil then
		callFunc()
		if IsPanelActive("XiaPaiRubCardPanel") then
			Event.Brocast(GameEvent.CloseUI, "XiaPaiRubCardPanel")
		end
	end
end


function XiaPaiRubCardPanel.RubCardOnDownEvent(arg)
	UnityEditorLog("XiaPaiRubCardPanel.RubCardOnDownEvent(arg) 点击")
	local fun = function(go)
		onDownPos = Input.mousePosition
		isChange = tonumber(arg)
		type = nil;
	end
	return fun
end

function XiaPaiRubCardPanel.RubCardOnUpEvent(arg)
	UnityEditorLog("XiaPaiRubCardPanel.RubCardOnUpEvent(arg) 点击")
	local fun = function(go)
		onUpPos = Input.mousePosition
		local index = tonumber(arg)
		if nil ~= cardImages[index].maskBlack then
			LuaHelper.SetSizeDelta(cardImages[index].maskBlack.rectTransform, cardSizeDelta.x, cardSizeDelta.y)
		end
		--cardImages[isChange].maskCard.transform.localPosition = cardImages[index].maskCardStartPos
		cardImages[isChange].imageBlack.transform.localPosition = cardImages[isChange].imageBlackStartPos
		--cardImages[isChange].imageCard.transform.localPosition = cardImages[index].imageCardStartPos
		for i = 1, 4 do
			cardImages[isChange].imageCards[i].imageCard.transform.localPosition = cardImages[index].imageCardStartPosTab[i]
		end
		isChange = 0
	end
	return fun
end

