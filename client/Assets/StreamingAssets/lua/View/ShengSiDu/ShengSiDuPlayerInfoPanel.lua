---
--- Created by Tool
--- DateTime:
--- Des: 玩家信息
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local cmd_1017 = require "Network.cmd.1017"

local transform
local gameObject
local luaBehaviour

local Bg_Btn
local Head_RImg
local Name_Txt
local id_Txt
local Buttons = {}

----------------------------------------------------------
local userId

local chatCoolTab
local emoji

ShengSiDuPlayerInfoPanel = {}
local this = ShengSiDuPlayerInfoPanel

--启动事件--
function ShengSiDuPlayerInfoPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuPlayerInfoPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1017.cmd, this.Callback1017)
end

function ShengSiDuPlayerInfoPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuPlayerInfoPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1017.cmd, this.Callback1017)
end

function ShengSiDuPlayerInfoPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);

    local listener = nil
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Head_RImg = LuaHelper.FindComponent(transform, "HeadBg_Img/Mask/Head_RImg", "RawImage")
    Name_Txt = LuaHelper.FindComponent(transform, "Name_Txt", "Text")
    id_Txt = LuaHelper.FindComponent(transform, "Id_Txt", "Text")

    Buttons = {}
    for i = 1, 5 do
        local temp = LuaHelper.FindComponent(transform, string.format("Buttons/Button%d", i), "Button")
        listener = UIEventListener.Get(temp.gameObject)
        listener.onClick = this.GetButtonsEvent(i)
        table.insert(Buttons, temp)
    end
end

function ShengSiDuPlayerInfoPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if nil ~= argTable then
        if nil ~= argTable.chatCoolTab then
            chatCoolTab = argTable.chatCoolTab
        end
        if argTable.playerInfo then
            uiUtils.UpdateRawHead(argTable.playerInfo.icon, Head_RImg)
            Name_Txt.text = argTable.playerInfo.nickName
            id_Txt.text = "ID:" .. argTable.playerInfo.userId
            userId = argTable.playerInfo.userId
        end
        emoji = argTable.emoji
        if not (emoji) then
            for k, v in pairs(Buttons) do
                LuaHelper.SetActive(LuaHelper.FindTransform(v.transform, "Image2"), true)
            end
        end
    end
end

function ShengSiDuPlayerInfoPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    Bg_Btn = nil
    Head_RImg = nil
    Name_Txt = nil
    id_Txt = nil
    Buttons = {}

    ----------------------------------------
    userId = nil
    chatCoolTab = nil
    emoji = nil
    --logWarn("ShengSiDuPlayerInfoPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ShengSiDuPlayerInfoPanel.BgBtnEvent(go)
    UnityEditorLog("ShengSiDuPlayerInfoPanel.BgBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuPlayerInfoPanel")
end

function ShengSiDuPlayerInfoPanel.GetButtonsEvent(arg)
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
function ShengSiDuPlayerInfoPanel.Callback1017(msg)
    if msg.code == 0 then
        if IsPanelActive("ShengSiDuPlayerInfoPanel") then
            Event.Brocast(GameEvent.CloseUI, "ShengSiDuPlayerInfoPanel")
        end
    end
end
