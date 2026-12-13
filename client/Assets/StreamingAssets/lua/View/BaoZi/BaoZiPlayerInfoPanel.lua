---
--- Created by Tool
--- DateTime:
--- Des: 玩家信息
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"

local Cmd_1017 = require "Network.cmd.1017"
local cmd_1424 = require "Network.cmd.BaoZi.1424"

local transform
local gameObject
local luaBehaviour

local Bg_Btn
local Head_RImg
local Name_Txt
local Sex_Txt
local IP_Txt
local Address_Txt
local Buttons = {}

----------------------------------------------------------
local userId
local fromSeat
local toSeat

local chatCoolTab
local emoji  --是否可以互动表情

BaoZiPlayerInfoPanel = {}
local this = BaoZiPlayerInfoPanel

--启动事件--
function BaoZiPlayerInfoPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function BaoZiPlayerInfoPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(Cmd_1017.cmd, this.Callback1017)
    Event.AddListener(cmd_1424.cmd, this.CallBack1424)
end

function BaoZiPlayerInfoPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function BaoZiPlayerInfoPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(Cmd_1017.cmd, this.Callback1017)
    Event.RemoveListener(cmd_1424.cmd, this.CallBack1424)
end

function BaoZiPlayerInfoPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);

    local listener = nil
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Head_RImg = LuaHelper.FindComponent(transform, "HeadBg_Img/Mask/Head_RImg", "RawImage")
    Name_Txt = LuaHelper.FindComponent(transform, "Name_Txt", "Text")
    Sex_Txt = LuaHelper.FindComponent(transform, "Sex_Txt", "Text")
    IP_Txt = LuaHelper.FindComponent(transform, "IP_Txt", "Text")
    Address_Txt = LuaHelper.FindComponent(transform, "Address_Txt", "Text")

    Buttons = {}
    for i = 1, 5 do
        local temp = LuaHelper.FindComponent(transform, string.format("Buttons/Button%d", i), "Button")
        listener = UIEventListener.Get(temp.gameObject)
        listener.onClick = this.GetButtonsEvent(i)
        table.insert(Buttons, temp)
    end
end

function BaoZiPlayerInfoPanel.ShowViewByArgs(argTable)
    if nil ~= argTable then
        if nil ~= argTable.fromSeat then
            fromSeat = argTable.fromSeat
        end
        if nil ~= argTable.toSeat then
            toSeat = argTable.toSeat
        end
        if nil ~= argTable.userId then
            userId = argTable.userId
            cmd_1424.request(argTable.userId)
            Event.Brocast(GameEvent.ShowUI, "WaitingPanel", {time = 5, cmd = cmd_1424})
        end
        if nil ~= argTable.chatCoolTab then
            chatCoolTab = argTable.chatCoolTab
        end
        emoji = argTable.emoji
        if not (emoji) then
            for k, v in pairs(Buttons) do
                LuaHelper.SetActive(LuaHelper.FindTransform(v.transform, "Image2"), true)
            end
        end
    end
end

function BaoZiPlayerInfoPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    Bg_Btn = nil
    Head_RImg = nil
    Name_Txt = nil
    Sex_Txt = nil
    IP_Txt = nil
    Address_Txt = nil
    Buttons = {}

    ----------------------------------------
    userId = nil
    fromSeat = nil
    toSeat = nil
    chatCoolTab = nil
	emoji = nil
end

-----------------------------------------------------------------------------------------------
function BaoZiPlayerInfoPanel.InitData(tab)
    if nil ~= tab then
        if nil ~= tab.toUserNickName then
            Name_Txt.text = tab.toUserNickName
        else
            Name_Txt.text = ""
        end

        if nil ~= tab.toUserHead then
            uiUtils.UpdateRawHead(tab.toUserHead, Head_RImg)
        end

        if nil ~= tab.toUserIp then
            IP_Txt.text = tab.toUserIp
        else
            IP_Txt.text = ""
        end

        if nil ~= tab.toUserLocation then
            IP_Txt.text = tab.toUserLocation
        else
            IP_Txt.text = "中国"
        end
    end
end

-----------------------------------------点击事件------------------------------------------------

function BaoZiPlayerInfoPanel.BgBtnEvent(go)
    UnityEditorLog("BaoZiPlayerInfoPanel.BgBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "BaoZiPlayerInfoPanel")
end

function BaoZiPlayerInfoPanel.GetButtonsEvent(arg)
    local fun = function(go)
		if not (emoji) then
			return
		end
        if (nil ~= userId) and (nil ~= arg) then
            if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[7]) and ((os.time() - chatCoolTab[7]) < 5) then
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
                return
            end
            local content = arg .. "," .. toSeat .. "," .. fromSeat
            Cmd_1017.request(7, content)
        end
    end
    return fun
end

---------------------------------------------网络事件----------------------------------------------------
function BaoZiPlayerInfoPanel.Callback1017(msg)
    if msg.code == 0 then
        if IsPanelActive("BaoZiPlayerInfoPanel") then
            Event.Brocast(GameEvent.CloseUI, "BaoZiPlayerInfoPanel")
        end
    end
end

function BaoZiPlayerInfoPanel.CallBack1424(msg)
    UnityEditorLog(string.format("-----s2c----1424msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        this.InitData(msg)
        if IsPanelActive("WaitingPanel") then
            Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
        end
    end
end
