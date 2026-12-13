---
--- Created by Tool
--- DateTime:
--- Des: 玩家信息
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local cmd_1017 = require "Network.cmd.1017"
local cmd_1734 = require "Network.cmd.ShiSanShui.3734"

local transform
local gameObject
local luaBehaviour

local Bg_Btn
local Head_RImg
local Name_Txt
local Sex_Txt
local IP_Txt
local Address_Txt
local score_Txt
local id_Txt
local Buttons = {}

----------------------------------------------------------
local userId

local chatCoolTab
local emoji

ShiSanShuiPlayerInfoPanel = {}
local this = ShiSanShuiPlayerInfoPanel

--启动事件--
function ShiSanShuiPlayerInfoPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiPlayerInfoPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1017.cmd, this.Callback1017)
    Event.AddListener(cmd_1734.cmd, this.Callback1734)
end

function ShiSanShuiPlayerInfoPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiPlayerInfoPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1017.cmd, this.Callback1017)
    Event.RemoveListener(cmd_1734.cmd, this.Callback1734)
end

function ShiSanShuiPlayerInfoPanel.InitPanel()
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
    score_Txt = LuaHelper.FindComponent(transform, "Score_Img/Score_Txt", "Text")
    id_Txt = LuaHelper.FindComponent(transform, "ID_Txt", "Text")

    Buttons = {}
    for i = 1, 5 do
        local temp = LuaHelper.FindComponent(transform, string.format("Buttons/Button%d", i), "Button")
        listener = UIEventListener.Get(temp.gameObject)
        listener.onClick = this.GetButtonsEvent(i)
        table.insert(Buttons, temp)
    end
end

function ShiSanShuiPlayerInfoPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if nil ~= argTable then
        if nil ~= argTable.userId then
            userId = argTable.userId
            cmd_1734.request(userId)
            id_Txt.text = "ID:" .. userId
        end
        if nil ~= argTable.chatCoolTab then
            chatCoolTab = argTable.chatCoolTab
        end
        if nil ~= argTable.data then
            if nil ~= argTable.data.score then
                score_Txt.text = argTable.data.score
            end
        end
        emoji = argTable.emoji
        if not (emoji) then
            for k, v in pairs(Buttons) do
                LuaHelper.SetActive(LuaHelper.FindTransform(v.transform, "Image2"), true)
            end
        end
    end
end

function ShiSanShuiPlayerInfoPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    Bg_Btn = nil
    Head_RImg = nil
    Name_Txt = nil
    Sex_Txt = nil
    IP_Txt = nil
    Address_Txt = nil
    score_Txt = nil
    id_Txt = nil
    Buttons = {}

    ----------------------------------------
    userId = nil
    chatCoolTab = nil
    emoji = nil
    --logWarn("ShiSanShuiPlayerInfoPanel.OnDestroy---->>>");
end

-----------------------------------------------------------------------------------------------
function ShiSanShuiPlayerInfoPanel.InitData(tab)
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
        if tab.toUserSex then
            local sexstring = {[0] = "男", [1] = "女"}
            Sex_Txt.text = "性别：" .. sexstring[tab.sex]
        end
        if nil ~= tab.toUserLocation then
            IP_Txt.text = tab.toUserLocation
        else
            IP_Txt.text = "中国"
        end
    end
end

-----------------------------------------点击事件------------------------------------------------

function ShiSanShuiPlayerInfoPanel.BgBtnEvent(go)
    UnityEditorLog("ShiSanShuiPlayerInfoPanel.BgBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiPlayerInfoPanel")
end

function ShiSanShuiPlayerInfoPanel.GetButtonsEvent(arg)
    local fun = function(go)
        if not (emoji) then
            return
        end
        if (nil ~= userId) and (nil ~= arg) then
            if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[7]) and ((os.time() - chatCoolTab[7]) < 5) then
                Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
                return
            end
            local content = arg .. "," .. userId
            cmd_1017.request(7, content)
        end
    end
    return fun
end

---------------------------------------------网络事件----------------------------------------------------
function ShiSanShuiPlayerInfoPanel.Callback1017(msg)
    if msg.code == 0 then
        if IsPanelActive("ShiSanShuiPlayerInfoPanel") then
            Event.Brocast(GameEvent.CloseUI, "ShiSanShuiPlayerInfoPanel")
        end
    end
end

function ShiSanShuiPlayerInfoPanel.Callback1734(msg)
    UnityEditorLog(string.format("-----s2c----1734msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        this.InitData(msg)
        if IsPanelActive("WaitingPanel") then
            Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
        end
    end
end
