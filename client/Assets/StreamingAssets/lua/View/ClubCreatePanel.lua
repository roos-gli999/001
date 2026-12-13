---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"

local cmd_1101 = require "Network.cmd.1101"
--local cmd_1015 = require "Network.cmd.1015"
local cmd_1162 = require "Network.cmd.1162"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Name_Input;
local Create_Btn;

ClubCreatePanel = {};
local this = ClubCreatePanel;


--启动事件--
function ClubCreatePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubCreatePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1101.cmd, this.Callback1101)
end

function ClubCreatePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubCreatePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1101.cmd, this.Callback1101)
end

function ClubCreatePanel.InitPanel()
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

end

function ClubCreatePanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ClubCreatePanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;
	--logWarn("ClubCreatePanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubCreatePanel.BgBtnEvent(go)
	UnityEditorLog("ClubCreatePanel.BgBtnEvent(go) 点击")
	-- Event.Brocast(GameEvent.CloseUI,"ClubCreatePanel")

end

function ClubCreatePanel.CloseBtnEvent(go)
	UnityEditorLog("ClubCreatePanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubCreatePanel")
end

function ClubCreatePanel.CreateBtnEvent(go)
	UnityEditorLog("ClubCreatePanel.CreateBtnEvent(go) 点击")
	if Name_Input == nil or Name_Input.text == "" then 
		return
	end
	cmd_1101.request(Name_Input.text)
	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1101})
end

function ClubCreatePanel.Callback1101(msg)
	UnityEditorLog(string.format("-----s2c----1101msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "创建成功" })
	Event.Brocast(GameEvent.CloseUI,"ClubCreatePanel")
end
