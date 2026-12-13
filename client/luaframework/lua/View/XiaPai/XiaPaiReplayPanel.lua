---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local Apeed_Txt;
local Acceleration_Btn;
local Deceleration_Btn;

----------------------------------------------------------------
local speed = 1;
local replayCoroutine; --协程
-- 回放世代号:每次开始/停止回放都+1。回放协程启动时捕获当时的世代号,之后每次等待(coroutine.wait)
-- 醒来都校验世代号是否仍一致;不一致(有新回放开始 或 已关闭)就立刻退出,绝不再广播。
-- 根因:coroutine.stop 依赖 comap[co](弱表,可能被GC)来停掉正在 wait 的协程,极端情况下停不干净,
-- 旧协程醒来继续广播它那一局的 1711/1712/1721...→ 与新回放的消息交错 → "播着播着变成另一局、
-- 像多个回放一起播、少牌乱牌"。世代号是确定性兜底:即使 stop 没停住,旧协程也一句都广播不出去。
local replayEpoch = 0;
local ctrlOnly = false; --仅作"回放控制条"复用(别的游戏借用这套按钮样式):不开吓牌牌桌/不跑吓牌回放
local ctrlGamePanel; --控制条模式下,"退出"要关闭的游戏面板名

---------------------------------const--------------------------
local speedConfig = {1,2,4};

XiaPaiReplayPanel = {};
local this = XiaPaiReplayPanel;

--启动事件--
function XiaPaiReplayPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiReplayPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function XiaPaiReplayPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiReplayPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function XiaPaiReplayPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil;
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    listener = UIEventListener.Get(Close_Btn.gameObject)
    listener.onClick = this.CloseBtnEvent

    Apeed_Txt = LuaHelper.FindComponent(transform, "Apeed_Txt", "Text")

    Acceleration_Btn = LuaHelper.FindComponent(transform, "Acceleration_Btn", "Button")
    listener = UIEventListener.Get(Acceleration_Btn.gameObject)
    listener.onClick = this.AccelerationBtnEvent

    Deceleration_Btn = LuaHelper.FindComponent(transform, "Deceleration_Btn", "Button")
    listener = UIEventListener.Get(Deceleration_Btn.gameObject)
    listener.onClick = this.DecelerationBtnEvent
end

function XiaPaiReplayPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    speed = 1
    ctrlOnly = (nil ~= argTable) and (argTable.ctrlOnly == 1)
    ctrlGamePanel = (nil ~= argTable) and argTable.gamePanel or nil
    -- 全局回放倍速(显示倍数 1/2/4):本面板的加速/减速会更新它,借用方(如十三水)的回放协程读它来调快慢
    REPLAY_SPEED_MULT = 1
    if ctrlOnly then
        -- 仅复用控制条:不开吓牌牌桌、不跑吓牌回放。按钮事件改为驱动全局倍速 + 关闭借用方面板。
    else
        -- 在打开牌桌面板之前就置位全局回放标记(零时序依赖)：牌桌据此进入只读模式，
        -- 且回放时无本地手牌、需按服务器快照显示全部牌(见 XiaPaiGamePanel 的手牌遮蔽逻辑)。
        IS_XIAPAI_REPLAY = 1
        if nil ~= argTable then
            if (nil ~= argTable.GAME_START) and (nil ~= argTable.GAME_START.roomInfo) then
                Event.Brocast(GameEvent.ShowUI, "XiaPaiGamePanel", argTable.GAME_START.roomInfo)
            end
            if (nil ~= argTable.GAME_BATTLE) and (nil ~= argTable.GAME_CALC) then
                -- 幂等停止上一段回放协程，避免新旧回放消息交错广播(修复:同一局反复回放牌面错乱)
                -- 世代号+1:作废任何可能没被 stop 干净的旧回放协程,确保只有本次回放能广播。
                replayEpoch = replayEpoch + 1
                if nil ~= replayCoroutine then
                    coroutine.stop(replayCoroutine)
                    replayCoroutine = nil
                end
                replayCoroutine = coroutine.start(this.Replay, argTable)
            else
                Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "回放数据有误~" })
            end
        end
    end
    Apeed_Txt.text = (1/speed).." ×"

    -- 游戏牌桌是异步打开且后开(会盖在本面板之上)，延迟把回放控制面板提到最前，
    -- 这样自带的"退出/加速/减速/速度"按钮才会显示在牌桌之上，背景也挡住牌桌点击(只读)。
    local fun = function()
        if nil ~= transform then
            transform:SetAsLastSibling()
        end
    end
    local timer = Timer.New(fun, 1, 1, false)
    timer:Start()
end

function XiaPaiReplayPanel.OnDestroy()
    IS_XIAPAI_REPLAY = nil  -- 退出回放：清除全局回放标记，退出只读模式
    transform = nil;
    gameObject = nil;
    luaBehaviour = nil;

    Bg_Btn = nil;
    Close_Btn = nil;
    Apeed_Txt = nil;
    Acceleration_Btn = nil;
    Deceleration_Btn = nil;

    speed = 1;
    ctrlOnly = false;
    ctrlGamePanel = nil;
    replayEpoch = replayEpoch + 1 -- 作废残留回放协程
    if replayCoroutine ~= nil then
        coroutine.stop(replayCoroutine)
    end
    replayCoroutine = nil
    --logWarn("XiaPaiReplayPanel.OnDestroy---->>>");
end

--------------------------------------------内部事件--------------------------------------------
function XiaPaiReplayPanel.Replay(msg)
    local myEpoch = replayEpoch -- 捕获本次回放世代号;一旦被新回放/关闭改变,本协程立即停手
    --for k,v in ipairs(msg.GAME_BATTLE) do
    --
    --    coroutine.wait()
    --end
    for i = 1, #msg.GAME_BATTLE do
        if myEpoch ~= replayEpoch then return end -- 已被新回放接管/面板已关:不再广播任何消息
        if nil ~= msg.GAME_BATTLE[i] then
            if nil ~= msg.GAME_BATTLE[i].CMD then
                --if '1711' == msg.GAME_BATTLE[i].CMD then
                --    for k,v in ipairs(msg.GAME_BATTLE[i].RESULT) do
                --        v.betArr = nil;
                --        v.score = v.scoreTotal
                --    end
                --end
                --if '1712' == msg.GAME_BATTLE[i].CMD then
                --    msg.GAME_BATTLE[i].handCardsInfo = msg.GAME_BATTLE[i].handCards
                --end

                Event.Brocast(msg.GAME_BATTLE[i].CMD,msg.GAME_BATTLE[i])
            end
        end
        if (nil ~= msg.GAME_BATTLE[i]) and (nil ~= msg.GAME_BATTLE[i + 1]) and (nil ~= msg.GAME_BATTLE[i].currentTime) and (nil ~= msg.GAME_BATTLE[i + 1].currentTime) then
            local now = tonumber(tostring(msg.GAME_BATTLE[i].currentTime)) / 1000
            local next = tonumber(tostring(msg.GAME_BATTLE[i + 1].currentTime)) / 1000
            -- 原汁原味回放：按真实时间间隔等(思考停顿多久就等多久)，不封顶压缩、不自动加快。
            -- 快慢只由"加速/减速"按钮控制(speed 缩放 d)。
            local d = next - now
            coroutine.wait(d * speed)
        --else
        --    coroutine.wait(1)
        end
    end
    if myEpoch ~= replayEpoch then return end -- 结算广播前再校验一次,防止晚到的结算串进新回放
    Event.Brocast("1722", msg.GAME_CALC)
end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiReplayPanel.BgBtnEvent(go)
    UnityEditorLog("XiaPaiReplayPanel.BgBtnEvent(go) 点击")
end

function XiaPaiReplayPanel.CloseBtnEvent(go)
    UnityEditorLog("XiaPaiReplayPanel.CloseBtnEvent(go) 点击")
    -- 停止回放协程(修复:关闭回放后旧协程仍在后台广播牌消息,污染下一次回放)
    replayEpoch = replayEpoch + 1 -- 作废残留回放协程,确保关闭后一句都不再广播
    if nil ~= replayCoroutine then
        coroutine.stop(replayCoroutine)
        replayCoroutine = nil
    end
    -- 关闭即清除回放标记:面板是池化复用的,OnDestroy 不一定触发;若标记残留,
    -- 退出回放后返回直播房间会把实时吓牌消息(1703~1799)也一并丢弃→直播打不了牌。必须在关闭时复位。
    if not ctrlOnly then
        IS_XIAPAI_REPLAY = nil
    end
    speed = 1
    if ctrlOnly then
        -- 控制条模式:关掉借用方的游戏面板(如十三水)+自己
        if ctrlGamePanel and IsPanelActive(ctrlGamePanel) then
            Event.Brocast(GameEvent.CloseUI, ctrlGamePanel)
        end
        Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel")
        return
    end
    if IsPanelActive("XiaPaiGamePanel") then
        Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
    end
    Event.Brocast(GameEvent.CloseUI, "XiaPaiReplayPanel")
end

function XiaPaiReplayPanel.AccelerationBtnEvent(go)
    UnityEditorLog("XiaPaiReplayPanel.AccelerationBtnEvent(go) 点击")
    for i = 1, #speedConfig do
        if (nil ~= speedConfig[i]) and (speedConfig[i] == (1/speed)) then
            if nil ~= speedConfig[i + 1] then
                speed = 1 / (speedConfig[i + 1])
                Apeed_Txt.text = (1 / speed) .. " ×"
                REPLAY_SPEED_MULT = 1 / speed -- 同步全局倍速(借用方读它)
                break
            end
        end
    end
end

function XiaPaiReplayPanel.DecelerationBtnEvent(go)
    UnityEditorLog("XiaPaiReplayPanel.DecelerationBtnEvent(go) 点击")
    for i = #speedConfig, 1, -1 do
        if (nil ~= speedConfig[i]) and (speedConfig[i] == (1/speed)) then
            if nil ~= speedConfig[i - 1] then
                speed = 1/(speedConfig[i - 1])
                Apeed_Txt.text = (1/speed).." ×"
                REPLAY_SPEED_MULT = 1 / speed -- 同步全局倍速(借用方读它)
                break
            end
        end
    end
end