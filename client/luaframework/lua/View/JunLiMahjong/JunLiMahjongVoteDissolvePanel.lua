---
--- Created by Tool
--- DateTime: 
--- Des: VoteDissolve 
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"

local cmd_1242 = require "Network.cmd.JunLiMahjong.1242"
local cmd_1243 = require "Network.cmd.JunLiMahjong.1243"
local cmd_1244 = require "Network.cmd.JunLiMahjong.1244"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongVoteDissolvePanel = {};
local this = JunLiMahjongVoteDissolvePanel;


local btnAgree
local btnRefuse
local textPlayerPrompt
local textTitle
local tblPlayer
local textCountDown


local OptingTextTimer

--启动事件--
function JunLiMahjongVoteDissolvePanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongVoteDissolvePanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	--投票解散
    Event.AddListener(cmd_1242.cmd, this.Callback_1242)
    --投票结果(房间所有人)
    Event.AddListener(cmd_1243.cmd, this.Callback_1243)
    --房间解散通知,解散的结果信息(房间所有人)
    Event.AddListener(cmd_1244.cmd, this.Callback_1244)
end

function JunLiMahjongVoteDissolvePanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongVoteDissolvePanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	this.StopOptCountDown()
    Event.RemoveListener(cmd_1242.cmd, this.Callback_1242)
    Event.RemoveListener(cmd_1243.cmd, this.Callback_1243)
    Event.RemoveListener(cmd_1244.cmd, this.Callback_1244)
end

function JunLiMahjongVoteDissolvePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil

    btnAgree = LuaHelper.FindComponent(transform,"Button_Agree","Button")
    listener = UIEventListener.Get(btnAgree.gameObject)
    listener.onClick = this.OnClickAgree

    btnRefuse = LuaHelper.FindComponent(transform,"Button_Refuse","Button")
    listener = UIEventListener.Get(btnRefuse.gameObject)
    listener.onClick = this.OnClickRefuse

    textPlayerPrompt = LuaHelper.FindComponent(transform,"Text_PlayerPrompt","Text")

    textTitle = LuaHelper.FindComponent(transform,"Text_Title","Text")

    textCountDown = LuaHelper.FindComponent(transform,"Text_CountDown","Text")

	tblPlayer = {}
	for i = 1, 4 do
		local playerInfo = {}
        playerInfo.player = LuaHelper.FindComponent(transform,string.format("GridLayoutPanel/Player%d",i),"RectTransform")
		playerInfo.rawImageHead = LuaHelper.FindComponent(transform,string.format("GridLayoutPanel/Player%d/RawImage_Head",i),"RawImage")
		playerInfo.textNickName = LuaHelper.FindComponent(transform,string.format("GridLayoutPanel/Player%d/Text_NickName",i),"Text")
		playerInfo.textID = LuaHelper.FindComponent(transform,string.format("GridLayoutPanel/Player%d/Text_ID",i),"Text")
		playerInfo.textChosing = LuaHelper.FindComponent(transform,string.format("GridLayoutPanel/Player%d/Text_Chosing",i),"Text")
		playerInfo.imageRight = LuaHelper.FindComponent(transform,string.format("GridLayoutPanel/Player%d/Image_Right",i),"Image")
		playerInfo.userId = 0
		LuaHelper.SetActive(playerInfo.player, false)
        table.insert(tblPlayer,playerInfo)
	end
end

function JunLiMahjongVoteDissolvePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    UnityEditorLog(string.format("----JunLiMahjongVoteDissolvePanel.ShowViewByArgs---->:%s",getTableString(argTable)))
    if (nil ~= argTable.disbandReason) and (1 == argTable.disbandReason) then
        textTitle.text = string.format("【%s】低于发牌限制，是否同意解散",argTable.sponsorName)
    else
        textTitle.text = string.format("【%s】发起投票解散对局",argTable.sponsorName)
    end
    if argTable.currentTime ~= nil and argTable.applyVoteTime ~= nil then
        local timer = gameData.voteTimeout - (argTable.currentTime/1000 - argTable.applyVoteTime/1000)
        this.StartOptCountDown(timer)
    else
        this.StartOptCountDown(gameData.voteTimeout)
    end
    this.UpdatePlayers(argTable.voteInfo)
end

function JunLiMahjongVoteDissolvePanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnAgree = nil
    btnRefuse = nil
    textPlayerPrompt = nil
    textTitle = nil 
    tblPlayer = nil
    textCountDown = nil 


    OptingTextTimer = nil
    --logWarn("JunLiMahjongVoteDissolvePanel.OnDestroy---->>>");
end

function JunLiMahjongVoteDissolvePanel.StartOptCountDown(num)
    local countDown = tonumber(tostring(num))
    textCountDown.text = tostring(countDown)
    if OptingTextTimer then
        OptingTextTimer:Stop()
    end
    OptingTextTimer = Timer.New(
        function()
            countDown = countDown - 1
            if countDown > -1 then 
                if textCountDown then 
                    textCountDown.text = tostring(countDown)
                end
                if textPlayerPrompt then 
                    textPlayerPrompt.text = string.format("您已同意，等待其他玩家投票(%s)",tostring(countDown))
                end
            end
        end,
        1,
        countDown,
        false)
    OptingTextTimer:Start()

end

function JunLiMahjongVoteDissolvePanel.StopOptCountDown()
    if OptingTextTimer ~= nil then
        OptingTextTimer:Stop()
        OptingTextTimer = nil
    end
end

function JunLiMahjongVoteDissolvePanel.OnClickAgree(go)
    cmd_1242.request(1)
end

function JunLiMahjongVoteDissolvePanel.OnClickRefuse(go)
    cmd_1242.request(-1)
end

function JunLiMahjongVoteDissolvePanel.UpdatePlayers(tbl)
    for i, v in pairs(tbl) do
        tblPlayer[i].textNickName.text = v.nickName
        tblPlayer[i].textID.text = "ID:" .. tostring(v.userId)
        uiUtils.UpdateRawHead(v.head, tblPlayer[i].rawImageHead)
        tblPlayer[i].userId = v.userId
        this.UpdatePlayer(v.userId, v.vote)
        LuaHelper.SetActive(tblPlayer[i].player, true)
    end
end

---@param site number 位置
---@param choose number vote:1同意,-1拒绝,0未投票
function JunLiMahjongVoteDissolvePanel.UpdatePlayer(userId, vote)
    for i,v in ipairs(tblPlayer) do
    	if v.userId ~= 0 then 
        	if v.userId == userId then 
        	    if vote == 1 then 
        	        LuaHelper.SetActive(v.textChosing, false)
        	        LuaHelper.SetActive(v.imageRight, true)
        	        if userData.ID == userId then 
        	            LuaHelper.SetActive(textPlayerPrompt, true)
        	            LuaHelper.SetActive(textCountDown, false)
        	            LuaHelper.SetActive(btnAgree, false)
        	            LuaHelper.SetActive(btnRefuse, false)
        	        end
        	    else
        	        LuaHelper.SetActive(v.textChosing, true)
        	        LuaHelper.SetActive(v.imageRight, false)
        	        if userData.ID == userId then 
        	            LuaHelper.SetActive(textPlayerPrompt, false)
        	            LuaHelper.SetActive(textCountDown, true)
        	            LuaHelper.SetActive(btnAgree, true)
        	            LuaHelper.SetActive(btnRefuse, true)
        	        end
        	    end
        	    break
        	end
        end
    end
end

function JunLiMahjongVoteDissolvePanel.Callback_1242(msg)
    UnityEditorLog(string.format("-----s2c----1242msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then 
        LuaHelper.SetActive(textPlayerPrompt, true)
        LuaHelper.SetActive(textCountDown, false)
        LuaHelper.SetActive(btnAgree, false)
        LuaHelper.SetActive(btnRefuse, false)
    end
end

function JunLiMahjongVoteDissolvePanel.Callback_1243(msg)
    UnityEditorLog(string.format("-----s2c----1243msg---->>:%s",getTableString(msg)))
    for i,v in ipairs(msg.voteInfo) do
        this.UpdatePlayer(v.userId,v.vote)
    end
end

function JunLiMahjongVoteDissolvePanel.Callback_1244(msg)
    UnityEditorLog(string.format("-----s2c----1244msg---->>:%s",getTableString(msg)))
    
    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongVoteDissolvePanel")
end