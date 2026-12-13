---
--- Created by Tool
--- DateTime: 
--- Des: 房间规则 
---

require "Common.define"
local Event = require "events"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongRoomRulePanel = {};
local this = JunLiMahjongRoomRulePanel;

local imageBG
local textPayment
local textPlayerNum
local textGui
local textMa
local textPaiNum
local textDianPao
local textSpecial


--启动事件--
function JunLiMahjongRoomRulePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongRoomRulePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function JunLiMahjongRoomRulePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongRoomRulePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function JunLiMahjongRoomRulePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 

    imageBG = LuaHelper.FindComponent(transform, "Image_BG", "Image")
    listener = UIEventListener.Get(imageBG.gameObject)
    listener.onClick = this.OnClickClose

    textPayment = LuaHelper.FindComponent(transform, "Image_Rule/Text_Payment", "Text")

    textPlayerNum = LuaHelper.FindComponent(transform, "Image_Rule/Text_PlayerNum", "Text")

    textGui = LuaHelper.FindComponent(transform, "Image_Rule/Text_Gui", "Text")

    textMa = LuaHelper.FindComponent(transform, "Image_Rule/Text_Ma", "Text")

    textPaiNum = LuaHelper.FindComponent(transform, "Image_Rule/Text_PaiNum", "Text")

    textDianPao = LuaHelper.FindComponent(transform, "Image_Rule/Text_ZiMo", "Text")

    textSpecial = LuaHelper.FindComponent(transform, "Image_Rule/Text_WanFa", "Text")

    listener = nil 

end

function JunLiMahjongRoomRulePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
 --    M.ruleInfo.playerNum = tmp.playerNum 	--人数 int 
	-- M.ruleInfo.payType = tmp.payType 		--付费方式1房主付,2 AA付,3 大赢家付 int
	-- M.ruleInfo.roomFee = tmp.roomFee  		--房费 int
	-- M.ruleInfo.round = tmp.baNum  			--把数/局数 int
	-- M.ruleInfo.gui = rule.laizi				--是否有鬼 bool
	-- M.ruleInfo.maGenGang = rule.magengang 	--是否马跟杠 bool
	-- M.ruleInfo.dianPao = rule.dianpao 		--能否点炮 bool
	-- M.ruleInfo.cardNum = rule.cardNum 		--牌数 int
	-- M.ruleInfo.ma = rule.mapai				--马牌 int
	-- M.ruleInfo.special = special 			--特殊玩法
	
	if gameData.ruleInfo.payType == 1 then 
		textPayment.text = "付费:房主付费"
	elseif gameData.ruleInfo.payType == 2 then 
		textPayment.text = "付费:AA付费"
	elseif gameData.ruleInfo.payType == 3 then 
		textPayment.text = "付费:大赢家付费"
	end

	textPlayerNum.text = string.format("人数:%s人" , tostring(gameData.ruleInfo.playerNum))

	if gameData.ruleInfo.gui == true then 
		textGui.text = "鬼牌:有鬼"
	else
		textGui.text = "鬼牌:无鬼"
	end

	if gameData.ruleInfo.ma == 0 then 
		textMa.text = "马牌:无马"
	elseif gameData.ruleInfo.ma == 100 then 
		textMa.text = "马牌:翻马"
	else
		textMa.text = string.format("马牌:%s马" , tostring(gameData.ruleInfo.ma))
	end

	textPaiNum.text = string.format("牌数:%s" , tostring(gameData.ruleInfo.cardNum))

	if gameData.ruleInfo.dianPao == true then 
		textDianPao.text = "自摸,点炮"
	else
		textDianPao.text = "自摸"
	end

	this.SetSpecial(gameData.ruleInfo.special)
	
end

function JunLiMahjongRoomRulePanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    imageBG = nil 
    textPayment = nil 
    textPlayerNum = nil 
    textGui = nil 
    textMa = nil 
    textPaiNum = nil 
    textDianPao = nil 
    textSpecial = nil 
    --logWarn("JunLiMahjongRoomRulePanel.OnDestroy---->>>");
end

function JunLiMahjongRoomRulePanel.OnClickClose(go)
	Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoomRulePanel")
end

function JunLiMahjongRoomRulePanel.SetSpecial(tbl)
	-- duiduihu
	-- hunyise
	-- hundui
	-- qingyise
	-- qingyao
	-- qixiaodui
	-- yaojiu
	-- qingdui
	-- ziyise
	-- shisanyao
	local sp = ""
	if tbl.duiduihu == true then 
		sp = sp .. "对对胡x2   "
	end
	if tbl.hunyise == true then 
		sp = sp .. "混一色x2   "
	end
	if tbl.hundui == true then 
		sp = sp .. "混对x4     "
	end
	if tbl.qingyise == true then 
		sp = sp .. "清一色x4   "
	end
	if tbl.qingyao == true then 
		sp = sp .. "清幺x16    "
	end
	if tbl.qixiaodui == true then 
		sp = sp .. "七小对x4   "
	end
	if tbl.yaojiu == true then 
		sp = sp .. "幺九x4       "
	end
	if tbl.qingdui == true then 
		sp = sp .. "清对x8     "
	end
	if tbl.ziyise == true then 
		sp = sp .. "字一色x16  "
	end
	if tbl.shisanyao == true then 
		sp = sp .. "十三幺x16  "
	end
	textSpecial.text = sp
end