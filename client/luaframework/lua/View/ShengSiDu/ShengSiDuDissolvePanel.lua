---
--- Created by Tool
--- DateTime:
--- Des: 解散房间
---

require "Common.define"
local Event = require "events"
local uiutil = require "Util.UiUtils"
local userData = require "Common.UserData"
local cmd_1742 = require "Network.cmd.ShengSiDu.6742" --解散投票
local cmd_1743 = require "Network.cmd.ShengSiDu.6743" --解散投票

local transform
local gameObject
local luaBehaviour

ShengSiDuDissolvePanel = {}
local this = ShengSiDuDissolvePanel

local txt_content  --投票提示1
local txt_content2  --投票提示2
local players  --玩家
local btn_cancel  --取消
local btn_confirm  --确认

-- 玩家信息
local playerInfo
-- 通过id确认玩家
local idtoplayer
-- 我的投票结果
local myvote
-- 计时器
local timer
--启动事件--
function ShengSiDuDissolvePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuDissolvePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1742.cmd, this.Callback1742)
    Event.AddListener(cmd_1743.cmd, this.Callback1743)
end

function ShengSiDuDissolvePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuDissolvePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1742.cmd, this.Callback1742)
    Event.RemoveListener(cmd_1743.cmd, this.Callback1743)
end

function ShengSiDuDissolvePanel.InitPanel()
    txt_content = LuaHelper.FindComponent(transform, "Content_Txt", "Text")
    txt_content2 = LuaHelper.FindComponent(transform, "Content2_Txt", "Text")
    players = {}
    for i = 1, 4 do
        players[i] = {}
        players[i].tf = LuaHelper.FindRectTransform(transform, "Player" .. i .. "_Img")
        players[i].rimg_head = LuaHelper.FindComponent(players[i].tf, "Mask_Img/Head_RImg", "RawImage")
        players[i].txt_nickName = LuaHelper.FindComponent(players[i].tf, "NickName_Txt", "Text")
        players[i].txt_id = LuaHelper.FindComponent(players[i].tf, "Id_Txt", "Text")
        players[i].img_click = LuaHelper.FindComponent(players[i].tf, "Click_Img", "Image")
        players[i].txt_click = LuaHelper.FindComponent(players[i].tf, "Click_Txt", "Text")
    end
    btn_cancel = LuaHelper.FindComponent(transform, "Cancel_Btn", "Button")
    UIEventListener.Get(btn_cancel.gameObject).onClick = this.onClickCancel
    btn_confirm = LuaHelper.FindComponent(transform, "Confirm_Btn", "Button")
    UIEventListener.Get(btn_confirm.gameObject).onClick = this.onClickConfirm
    idtoplayer = {}
end

function ShengSiDuDissolvePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable then
        if argTable.playerInfo then
            playerInfo = argTable.playerInfo
            for k, v in pairs(playerInfo) do
                uiutil.UpdateRawHead(v.icon, players[k].rimg_head)
                players[k].txt_id.text = v.userId
                players[k].txt_nickName.text = v.nickName
                LuaHelper.SetActive(players[k].tf, true)
                idtoplayer[v.userId] = k
            end
        end
        if argTable.msg then
            print("msg=" .. getTableString(argTable.msg))
            this.Callback1743(argTable.msg, argTable.dissolveTime or argTable.applyVoteTime)
        end
    end
end

function ShengSiDuDissolvePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    txt_content = nil
    txt_content2 = nil
    players = nil
    btn_cancel = nil
    btn_confirm = nil
    playerInfo = nil
    idtoplayer = nil
    myvote = nil
    if timer then
        timer:Stop()
    end
    timer = nil
end

function ShengSiDuDissolvePanel.onClickCancel(go)
    cmd_1742.request(-1)
end

function ShengSiDuDissolvePanel.onClickConfirm(go)
    cmd_1742.request(1)
end

function ShengSiDuDissolvePanel.Callback1742(msg)
    -- body
end

function ShengSiDuDissolvePanel.Callback1743(msg, haveTime)
    if msg.disbandReason == 1 then
        txt_content.text = string.format("【%s】分数不足发起解散", playerInfo[idtoplayer[msg.sponsor]].nickName)
    else
        txt_content.text = string.format("【%s】发起投票解散对局", playerInfo[idtoplayer[msg.sponsor]].nickName)
    end
    for k, v in pairs(msg.voteInfo) do
        local player = players[idtoplayer[v.userId]]
        if v.vote == 1 then
            LuaHelper.SetActive(player.img_click, true)
            LuaHelper.SetActive(player.txt_click, false)
        elseif v.vote == 0 then
            LuaHelper.SetActive(player.txt_click, true)
            LuaHelper.SetActive(player.img_click, false)
        else
            LuaHelper.SetActive(player.txt_click, false)
            LuaHelper.SetActive(player.img_click, false)
        end
        if v.userId == userData.ID then
            myvote = v.vote
        end
    end
    local applyVoteTime = msg.applyVoteTime / 1000
    applyVoteTime = applyVoteTime - applyVoteTime % 1
    if not (haveTime) then
        haveTime = 180
        if msg.disbandReason == 1 then
            haveTime = 10
        end
    end
    if myvote == 0 then
        txt_content2.text = #playerInfo .. "人同意才会解散房间，解散后将按照目前得分进行最终排名(" .. haveTime .. ")"
    elseif myvote == 1 then
        txt_content2.text = string.format("您已同意，等待其他玩家投票(%ds)", haveTime)
        LuaHelper.SetActive(btn_cancel, false)
        LuaHelper.SetActive(btn_confirm, false)
    elseif myvote == -1 then
        txt_content2.text = string.format("您已拒绝，等待其他玩家投票(%ds)", haveTime)
        LuaHelper.SetActive(btn_cancel, false)
        LuaHelper.SetActive(btn_confirm, false)
    end
    if myvote ~= 0 and not (timer) then
        local fun = function()
            haveTime = haveTime - 1
            if haveTime < 0 then
                if timer then
                    timer:Stop()
                end
                return
            end
            if myvote == 1 then
                txt_content2.text = string.format("您已同意，等待其他玩家投票(%ds)", haveTime)
            elseif myvote == -1 then
                txt_content2.text = string.format("您已拒绝，等待其他玩家投票(%ds)", haveTime)
            elseif myvote == 0 then
                txt_content2.text = #playerInfo .. "人同意才会解散房间，解散后将按照目前得分进行最终排名(" .. haveTime .. ")"
            end
        end
        timer = Timer.New(fun, 1, haveTime, false)
        timer:Start()
    end
end
