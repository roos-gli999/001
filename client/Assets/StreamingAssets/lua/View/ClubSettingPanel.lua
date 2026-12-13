---
--- Created by Tool
--- DateTime: 
--- Des: 
---

require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local List = require "Util.CSharpList"
local Event = require "events"
local cmd_1132 = require "Network.cmd.1132"
local cmd_1125 = require "Network.cmd.1125"

local transform;
local gameObject;
local luaBehaviour;

ClubSettingPanel = {};
local this = ClubSettingPanel;

local btnClose
local image1
local textShangZhuang
local textShangZhuangMax
local textChouShui
local textMaxPlayer
local btnSure1
local btnCancel1
local image2
local inputShangZhuang
local inputShangZhuangMax
local inputChouShui
local inputMaxPlayer
local btnSure2
local btnCancel2

local roomSoleId
local clubId
--启动事件--
function ClubSettingPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubSettingPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1132.cmd,this.CallBack1132)
	Event.AddListener(cmd_1125.cmd,this.CallBack1125)
end

function ClubSettingPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubSettingPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1132.cmd,this.CallBack1132)
	Event.RemoveListener(cmd_1125.cmd,this.CallBack1125)
end

function ClubSettingPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil

    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    image1 = LuaHelper.FindComponent(transform, "Image_1" , "Image")

    textShangZhuang = LuaHelper.FindComponent(transform, "Image_1/Text_ShangZhuang" , "Text")
    textShangZhuangMax = LuaHelper.FindComponent(transform, "Image_1/Text_ShangZhuangMax" , "Text")
    textChouShui = LuaHelper.FindComponent(transform, "Image_1/Text_ChouShui" , "Text")
    textMaxPlayer = LuaHelper.FindComponent(transform, "Image_1/Text_MaxPlayer" , "Text")

    btnSure1 = LuaHelper.FindComponent(transform, "Image_1/Button_Sure1", "Button")
    listener = UIEventListener.Get(btnSure1.gameObject)
    listener.onClick = this.OnClickSure1

    btnCancel1 = LuaHelper.FindComponent(transform, "Image_1/Button_Cancel1", "Button")
    listener = UIEventListener.Get(btnCancel1.gameObject)
    listener.onClick = this.OnClickCancel1

    image2 = LuaHelper.FindComponent(transform, "Image_2" , "Image")

    inputShangZhuang = LuaHelper.FindComponent(transform, "Image_2/InputField_ShangZhuang", "InputField")
    inputShangZhuangMax = LuaHelper.FindComponent(transform, "Image_2/InputField_ShangZhuangMax", "InputField")
    inputChouShui = LuaHelper.FindComponent(transform, "Image_2/InputField_ChouShui", "InputField")
    inputMaxPlayer = LuaHelper.FindComponent(transform, "Image_2/InputField_MaxPlayer", "InputField")

    btnSure2 = LuaHelper.FindComponent(transform, "Image_2/Button_Sure2", "Button")
    listener = UIEventListener.Get(btnSure2.gameObject)
    listener.onClick = this.OnClickSure2

    btnCancel2 = LuaHelper.FindComponent(transform, "Image_2/Button_Cancel2", "Button")
    listener = UIEventListener.Get(btnCancel2.gameObject)
    listener.onClick = this.OnClickCancel2

    listener = nil
end

function ClubSettingPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnClose = nil 
    image1 = nil 
    textShangZhuang = nil 
    textShangZhuangMax = nil 
    textChouShui = nil 
    textMaxPlayer = nil 
    btnSure1 = nil 
    btnCancel1 = nil 
    image2 = nil 
    inputShangZhuang = nil 
    inputShangZhuangMax = nil 
    inputChouShui = nil 
    inputMaxPlayer = nil 
    btnSure2 = nil 
    btnCancel2 = nil 

    roomSoleId = nil 
    clubId = nil 
    --logWarn("ClubSettingPanel.OnDestroy---->>>");
end

function ClubSettingPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable == nil then 
    	return 
    end 
    LuaHelper.SetActive(btnSure1,false)
    textShangZhuang.text = tostring(argTable.shangzhuang)
    textShangZhuangMax.text = tostring(argTable.shangzhuangMax)
    textChouShui.text = tostring(argTable.choushui * 100) .. "%"
    textMaxPlayer.text = tostring(argTable.maxplayer)

    inputShangZhuang.text = tostring(argTable.shangzhuang)
    inputShangZhuangMax.text = tostring(argTable.shangzhuangMax)
    inputChouShui.text = tostring(argTable.choushui * 100)
    inputMaxPlayer.text = tostring(argTable.maxplayer)

    if argTable.isJurisdiction == true then 
    	LuaHelper.SetActive(btnSure1,true)
    end

    roomSoleId = argTable.roomSoleId
    clubId = argTable.clubId

    LuaHelper.SetActive(image1,true)
    LuaHelper.SetActive(image2,false)
end

function ClubSettingPanel.OnClickClose(go)
	Event.Brocast(GameEvent.CloseUI,"ClubSettingPanel")
end

function ClubSettingPanel.OnClickSure1(go)
	cmd_1132.request(clubId,roomSoleId,2)
end

function ClubSettingPanel.OnClickCancel1(go)
	
	Event.Brocast(GameEvent.CloseUI,"ClubSettingPanel")
end

function ClubSettingPanel.OnClickSure2(go)
    --local shangZhuangMax = tonumber(inputShangZhuangMax.text)
    --if (nil == shangZhuangMax) then
    --    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最大上庄金额不能为空"})
    --    return
    --end
    --if (shangZhuangMax <= 1000)  then
    --    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最大上庄金额不能少于或等于1000"})
    --    return
    --end
    --if (shangZhuangMax > 5000) then
    --    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最大上庄金额不能大于5000"})
    --    return
    --end

    local shangZhuang = tonumber(inputShangZhuang.text)
    if (nil == shangZhuang) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最小上庄金额不能为空"})
        return
    end
    if (shangZhuang < 100)  then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最小上庄金额不能少于100"})
        return
    end
    if (shangZhuang > 500) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最小上庄金额不能大于500"})
        return
    end

    local shangZhuangMax = tonumber(inputShangZhuangMax.text)
    if (nil == shangZhuangMax) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最大上庄金额不能为空"})
        return
    end
    if (shangZhuangMax < 100)  then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最大上庄金额不能少于100"})
        return
    end
    if (shangZhuangMax > 2000) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "最大上庄金额不能大于2000"})
        return
    end

	cmd_1125.request(clubId,roomSoleId,tonumber(inputShangZhuang.text),tonumber(inputShangZhuangMax.text),tonumber(inputChouShui.text)/100,tonumber(inputMaxPlayer.text))
end

function ClubSettingPanel.OnClickCancel2(go)
	Event.Brocast(GameEvent.CloseUI,"ClubSettingPanel")
end

function ClubSettingPanel.CallBack1132(msg)
	if msg.code ~= 0 then
		return 
	end
	LuaHelper.SetActive(image1,false)
    LuaHelper.SetActive(image2,true)
end

function ClubSettingPanel.CallBack1125(msg)
	if msg.code ~= 0 then
		return 
	end
	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="调整成功"})
end