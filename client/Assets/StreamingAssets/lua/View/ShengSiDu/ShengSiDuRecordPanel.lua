---
--- Created by Tool
--- DateTime:
--- Des: 总结算
---

require "Common.define"
local Event = require "events"
local uiutil = require "Util.UiUtils"

local transform
local gameObject
local luaBehaviour

ShengSiDuRecordPanel = {}
local this = ShengSiDuRecordPanel

local btn_wechat  --微信
local btn_club  --俱乐部
local btn_hall  --大厅
local players  --玩家

local clubId  --俱乐部

--启动事件--
function ShengSiDuRecordPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuRecordPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuRecordPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuRecordPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuRecordPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    btn_wechat = LuaHelper.FindComponent(transform, "WeChat_Btn", "Button")
    UIEventListener.Get(btn_wechat.gameObject).onClick = this.onClickWeChat
    btn_club = LuaHelper.FindComponent(transform, "Club_Btn", "Button")
    UIEventListener.Get(btn_club.gameObject).onClick = this.onClickClub
    btn_hall = LuaHelper.FindComponent(transform, "Hall_Btn", "Button")
    UIEventListener.Get(btn_hall.gameObject).onClick = this.onClickHall
    -- 去掉结算弹窗的"微信分享"和"返回大厅"按钮(只保留"俱乐部")
    LuaHelper.SetActive(btn_wechat.gameObject, false)
    LuaHelper.SetActive(btn_hall.gameObject, false)
    players = {}
    for i = 1, 4 do
        local player = {}
        player.tf = LuaHelper.FindRectTransform(transform, "Player" .. i .. "_Img")
        player.img_wim = LuaHelper.FindComponent(player.tf, "Win_Img", "Image")
        player.rimg_head = LuaHelper.FindComponent(player.tf, "Head_Img/Mask_Img/Head_RImg", "RawImage")
        player.txt_nickName = LuaHelper.FindComponent(player.tf, "NickName_Txt", "Text")
        player.txt_id = LuaHelper.FindComponent(player.tf, "Id_Txt", "Text")
        player.txt_ypjs = LuaHelper.FindComponent(player.tf, "YPJS_score_Txt", "Text")
        player.txt_bqtcs = LuaHelper.FindComponent(player.tf, "BQTCS_score_Txt", "Text")
        player.txt_bbtcs = LuaHelper.FindComponent(player.tf, "BBTCS_score_Txt", "Text")
        player.txt_tbjcs = LuaHelper.FindComponent(player.tf, "TBJCS_score_Txt", "Text")
        player.txt_yttx = LuaHelper.FindComponent(player.tf, "YTTX_score_Txt", "Text")
        player.txt_zongfenadd = LuaHelper.FindComponent(player.tf, "ZongFenAdd_Txt", "Text")
        player.txt_zongfensub = LuaHelper.FindComponent(player.tf, "ZongFenSub_Txt", "Text")
        table.insert(players, player)
    end
end

function ShengSiDuRecordPanel.ShowViewByArgs(argTable)
    if argTable then
        local maxWinScore
        if argTable.clubId then
            clubId = argTable.clubId
            LuaHelper.SetActive(btn_club, true)
            if argTable.bigWinnerMinScore then
                maxWinScore = argTable.bigWinnerMinScore
            end
        end
        if argTable.msg and argTable.msg.totalCalculate then
            for k, v in pairs(argTable.msg.totalCalculate) do
                uiutil.UpdateRawHead(v.icon, players[k].rimg_head)
                players[k].txt_nickName.text = v.txt_nickName
                players[k].txt_id.text = v.userId
                players[k].txt_ypjs.text = v.winTimes
                players[k].txt_bqtcs.text = v.beiquantong
                players[k].txt_bbtcs.text = v.beibantong
                players[k].txt_tbjcs.text = v.tongbieren
                players[k].txt_yttx.text = v.yitongtianxia
                if v.winScore >= 0 then
                    players[k].txt_zongfenadd.text = v.winScore
                    LuaHelper.SetActive(players[k].txt_zongfenadd, true)
                    LuaHelper.SetActive(players[k].txt_zongfensub, false)
                else
                    players[k].txt_zongfensub.text = v.winScore
                    LuaHelper.SetActive(players[k].txt_zongfensub, true)
                    LuaHelper.SetActive(players[k].txt_zongfenadd, false)
                end
                if not (maxWinScore) or maxWinScore < v.winScore then
                    maxWinScore = v.winScore
                end
                LuaHelper.SetActive(players[k].tf, true)
            end
            if maxWinScore > 0 then
                for k, v in pairs(argTable.msg.totalCalculate) do
                    if v.winScore == maxWinScore then
                        LuaHelper.SetActive(players[k].img_wim, true)
                    end
                end
            end
        end
    end
end

function ShengSiDuRecordPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShengSiDuRecordPanel.OnDestroy---->>>");
    btn_wechat = nil
    btn_club = nil
    btn_hall = nil
    players = nil
    clubId = nil
end

function ShengSiDuRecordPanel.onClickWeChat()
    -- body
end

function ShengSiDuRecordPanel.onClickClub()
    -- 返回来源俱乐部列表(参考吓牌):优先 CurClubId(合并俱乐部里 server 给的是副俱乐部,中途加入者非其成员会报错)
    local savedClubId = clubId
    local globalData = require "Common.GlobalData"
    if globalData.CurClubId and globalData.CurClubId ~= 0 then
        savedClubId = globalData.CurClubId
    end
    if not (IsPanelActive("MainPanel")) then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu", clubId = savedClubId})
    end
    if IsPanelActive("ShengSiDuGamePanel") then
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuRecordPanel")
    -- MainPanel 已存在时 ShowViewByArgs 不会被调用,需手动跳到俱乐部列表
    if savedClubId ~= nil and savedClubId ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
    end
end

function ShengSiDuRecordPanel.onClickHall()
    if IsPanelActive("ShengSiDuGamePanel") then
        Event.Brocast(GameEvent.CloseUI, "ShengSiDuGamePanel")
    end
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuRecordPanel")
    if not (IsPanelActive("MainPanel")) then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "ShengSiDu"})
    end
end
