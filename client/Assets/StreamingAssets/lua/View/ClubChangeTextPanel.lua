---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"

local cmd_1135 = require "Network.cmd.1135"
local cmd_1116 = require "Network.cmd.1116"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Name_Input;
local Create_Btn;
local Title1_Img;
local Title2_Img;
---------------------------------------------------------------
local clubId;    --俱乐部ID
local type = 1; --1为修改俱乐部名字 ，2为修改俱乐部公告

ClubChangeTextPanel = {};
local this = ClubChangeTextPanel;


--启动事件--
function ClubChangeTextPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function ClubChangeTextPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1135.cmd, this.Callback1135)
    Event.AddListener(cmd_1116.cmd, this.Callback1116)
end

function ClubChangeTextPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ClubChangeTextPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1135.cmd, this.Callback1135)
    Event.RemoveListener(cmd_1116.cmd, this.Callback1116)
end

function ClubChangeTextPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil;
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    listener = UIEventListener.Get(Close_Btn.gameObject)
    listener.onClick = this.CloseBtnEvent

    Name_Input = LuaHelper.FindComponent(transform, "Name_Input", "InputField")

    Create_Btn = LuaHelper.FindComponent(transform, "Create_Btn", "Button")
    listener = UIEventListener.Get(Create_Btn.gameObject)
    listener.onClick = this.CreateBtnEvent

    Title1_Img = LuaHelper.FindComponent(transform, "Title1_Img", "Image")
    Title2_Img = LuaHelper.FindComponent(transform, "Title2_Img", "Image")

end

function ClubChangeTextPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if (nil ~= argTable) and (nil ~= argTable.clubId) then
        clubId = argTable.clubId
        if (nil ~= argTable.type) then
            type = argTable.type
            if 1 == argTable.type then
                LuaHelper.SetActive(Title1_Img, true)
                LuaHelper.SetActive(Title2_Img, false)
            elseif 2 == argTable.type then
                LuaHelper.SetActive(Title1_Img, false)
                LuaHelper.SetActive(Title2_Img, true)
            end
        end
    end
end

function ClubChangeTextPanel.OnDestroy()
    transform = nil;
    gameObject = nil;
    luaBehaviour = nil;

    Bg_Btn = nil;
    Close_Btn = nil;
    Name_Input = nil;
    Create_Btn = nil;
    Title1_Img = nil;
    Title2_Img = nil;
    ---------------------------------------------------------
    clubId = nil;    --俱乐部ID
    type = 1; --1为修改俱乐部名字 ，2为修改俱乐部公告
    --logWarn("ClubChangeTextPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubChangeTextPanel.BgBtnEvent(go)
    UnityEditorLog("ClubChangeTextPanel.BgBtnEvent(go) 点击")
    -- Event.Brocast(GameEvent.CloseUI,"ClubChangeTextPanel")

end

function ClubChangeTextPanel.CloseBtnEvent(go)
    UnityEditorLog("ClubChangeTextPanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ClubChangeTextPanel")
end

function ClubChangeTextPanel.CreateBtnEvent(go)
    UnityEditorLog("ClubChangeTextPanel.CreateBtnEvent(go) 点击")
    if Name_Input == nil or Name_Input.text == "" then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入内容~" })
        return
    end
    if 1 == type then
        cmd_1135.request(clubId, Name_Input.text)
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1135 })
    elseif 2 == type then
        cmd_1116.request(Name_Input.text,clubId)
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1116 })
    end

end

function ClubChangeTextPanel.Callback1135(msg)
    UnityEditorLog(string.format("-----s2c----1135msg---->>:%s", getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then
        return
    end
    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "修改俱乐部名字成功~" })
    Event.Brocast(GameEvent.CloseUI, "ClubChangeTextPanel")
end

function ClubChangeTextPanel.Callback1116(msg)
    UnityEditorLog(string.format("-----s2c----1116msg---->>:%s", getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then
        return
    end
    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "修改俱乐部公告成功~" })
    Event.Brocast(GameEvent.CloseUI, "ClubChangeTextPanel")
end
