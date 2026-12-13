---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"

local cmd_1102 = require "Network.cmd.1102"


local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Invitation_Input;
local InviteCode_Input
local Find_Btn;

ClubJoinPanel = {};
local this = ClubJoinPanel;


--启动事件--
function ClubJoinPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubJoinPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1102.cmd, this.Callback1102)
end

function ClubJoinPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubJoinPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1102.cmd, this.Callback1102)
end

function ClubJoinPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
	listener = UIEventListener.Get(Close_Btn.gameObject)
	listener.onClick = this.CloseBtnEvent

	Invitation_Input= LuaHelper.FindComponent(transform, "Invitation_Input", "InputField")
	listener = UIEventListener.Get(Invitation_Input.gameObject)
	listener.onClick = this.InvitationInputEvent
	InviteCode_Input= LuaHelper.FindComponent(transform, "InviteCode_Input", "InputField")

	Find_Btn= LuaHelper.FindComponent(transform, "Find_Btn", "Button")
	listener = UIEventListener.Get(Find_Btn.gameObject)
	listener.onClick = this.FindBtnEvent
end

function ClubJoinPanel.ShowViewByArgs(argTable)
  --logWarn("ShowViewByArgs---->>>"..gameObject.name);
end

function ClubJoinPanel.OnDestroy()
  	transform = nil;
  	gameObject= nil;
  	luaBehaviour= nil;
	
  	Bg_Btn = nil 
  	Close_Btn = nil 
  	Invitation_Input = nil 
  	InviteCode_Input = nil 
  	Find_Btn = nil 
  	--logWarn("ClubJoinPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubJoinPanel.BgBtnEvent(go)
	UnityEditorLog("ClubJoinPanel.BgBtnEvent(go) 点击")
	-- Event.Brocast(GameEvent.CloseUI,"ClubJoinPanel")
end

function ClubJoinPanel.CloseBtnEvent(go)
	UnityEditorLog("ClubJoinPanel.CloseBtnEvent(go) 点击")
	Event.Brocast(GameEvent.CloseUI,"ClubJoinPanel")
end

function ClubJoinPanel.InvitationInputEvent(go)
	UnityEditorLog("ClubJoinPanel.InvitationInputEvent(go) 点击")
	local tab = {}
	tab.changeFun = function(num)
		Invitation_Input.text = num
	end
	tab.number = Invitation_Input.text
	Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
end

function ClubJoinPanel.FindBtnEvent(go)
	UnityEditorLog("ClubJoinPanel.FindBtnEvent(go) 点击")

	--if Invitation_Input == nil or Invitation_Input.text == "" then
	--	return
	--end
	--if InviteCode_Input == nil or InviteCode_Input.text == "" then
	--	return
	--end
	local id = tonumber(Invitation_Input.text)
	if id == nil then 
		Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="请输入俱乐部ID", time=3})
		return
	end

	--local inviteCode = tonumber(InviteCode_Input.text)
	--if inviteCode == nil then
	--	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="请输入邀请码", time=3})
	--	return
	--end

	--cmd_1102.request(id,inviteCode)
	cmd_1102.request(id)
	Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1102})
end

function ClubJoinPanel.Callback1102(msg)
	UnityEditorLog(string.format("-----s2c----1102msg---->>:%s",getTableString(msg)))
	if IsPanelActive("WaitingPanel") then
	    Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
	end
	if msg.code ~= 0 then 
		return 
	end
	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="已提交申请请等待管理员审核", time=3})
	Event.Brocast(GameEvent.CloseUI,"ClubJoinPanel")
end