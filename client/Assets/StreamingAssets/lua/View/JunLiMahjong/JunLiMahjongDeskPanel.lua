---
--- Created by Tool
--- DateTime: 
--- Des: 麻将桌 
---

require "Common.define"
require "Logic.ObjectPool"
require "Logic.JunLiMahjong.JunLiMahjongEvent"

local Event = require "events"
local mjUtils = require "Logic.JunLiMahjong.JunLiMahjongUtils"
local cardData = require "Logic.JunLiMahjong.JunLiMahjongCardData"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local userData = require "Common.UserData"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongDeskPanel = {};
local this = JunLiMahjongDeskPanel;

local variableDesk = {}

local handCardPos = {}
local outCardPos = {}
local groupCardPos = {}
local stackCardPos = {}

local objPool = {}

local stackCardsTbl = {}
local handCardsTbl = {}
local outCardsTbl = {}
local groupCardsTbl = {}

local getCardCound
local zhuangSeat
local coroutineEffect

local isPeng

local changedColorCards = {} --改变颜色的牌的颜色引用

local coroutineTab = {} --协程

local tweenSequenceTab = {} --动画

local lastSeat = nil --上一个操作的位置
----------------------------------------const--------------------------------------
local cardDefaultColor = Color.New(0.807843, 0.807843, 0.807843, 1)


--启动事件--
function JunLiMahjongDeskPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongDeskPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(JunLiMahjongEvent.StartGame, this.StartGame)
    Event.AddListener(JunLiMahjongEvent.SendCard, this.SendCard)
    Event.AddListener(JunLiMahjongEvent.ZhuanPan, this.ZhuanPan)
    Event.AddListener(JunLiMahjongEvent.GetCard, this.GetCard)
    Event.AddListener(JunLiMahjongEvent.Discard, this.Discard)
    Event.AddListener(JunLiMahjongEvent.SelectCard, this.SelectCard)
    Event.AddListener(JunLiMahjongEvent.PengCard, this.PengCard)
    Event.AddListener(JunLiMahjongEvent.ChiCard, this.ChiCard)
    Event.AddListener(JunLiMahjongEvent.BuGang, this.BuGang)
    Event.AddListener(JunLiMahjongEvent.MingGang, this.MingGang)
    Event.AddListener(JunLiMahjongEvent.AnGang, this.AnGang)

    Event.AddListener(JunLiMahjongEvent.Initialization, this.Initialization)
    Event.AddListener(JunLiMahjongEvent.ReconnectStackCard, this.ReconnectStackCard)
    Event.AddListener(JunLiMahjongEvent.ReconnectHandCard, this.ReconnectHandCard)
    Event.AddListener(JunLiMahjongEvent.ClearDesk, this.ClearDesk)
    Event.AddListener(JunLiMahjongEvent.ShowEndCard, this.ShowEndCard)
    Event.AddListener(JunLiMahjongEvent.ResetAllHandCardsPos, this.ResetAllHandCardsPos)

    Event.AddListener(JunLiMahjongEvent.ShowAllCards, this.ShowAllCards)
    Event.AddListener(JunLiMahjongEvent.ShowAnGang, this.ShowAnGang)
    Event.AddListener(JunLiMahjongEvent.SetSelectCardDiscolour, this.SetSelectCardDiscolour)
    Event.AddListener(JunLiMahjongEvent.ReplaceCard,this.ReplaceCard)

    Event.AddListener(JunLiMahjongEvent.ShowRemainingCards,this.ShowRemainingCards)
end

function JunLiMahjongDeskPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongDeskPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(JunLiMahjongEvent.StartGame,this.StartGame)
    Event.RemoveListener(JunLiMahjongEvent.SendCard,this.SendCard)
    Event.RemoveListener(JunLiMahjongEvent.ZhuanPan,this.ZhuanPan)
    Event.RemoveListener(JunLiMahjongEvent.GetCard,this.GetCard)
    Event.RemoveListener(JunLiMahjongEvent.Discard,this.Discard)
    Event.RemoveListener(JunLiMahjongEvent.SelectCard,this.SelectCard)
    Event.RemoveListener(JunLiMahjongEvent.PengCard,this.PengCard)
    Event.RemoveListener(JunLiMahjongEvent.ChiCard, this.ChiCard)
    Event.RemoveListener(JunLiMahjongEvent.BuGang,this.BuGang)
    Event.RemoveListener(JunLiMahjongEvent.MingGang,this.MingGang)
    Event.RemoveListener(JunLiMahjongEvent.AnGang,this.AnGang)

    Event.RemoveListener(JunLiMahjongEvent.Initialization,this.Initialization)
    Event.RemoveListener(JunLiMahjongEvent.ReconnectStackCard,this.ReconnectStackCard)
    Event.RemoveListener(JunLiMahjongEvent.ReconnectHandCard,this.ReconnectHandCard)
    Event.RemoveListener(JunLiMahjongEvent.ClearDesk,this.ClearDesk)
    Event.RemoveListener(JunLiMahjongEvent.ShowEndCard,this.ShowEndCard)
    Event.RemoveListener(JunLiMahjongEvent.ResetAllHandCardsPos, this.ResetAllHandCardsPos)

    Event.RemoveListener(JunLiMahjongEvent.ShowAllCards, this.ShowAllCards)
    Event.RemoveListener(JunLiMahjongEvent.SetSelectCardDiscolour, this.SetSelectCardDiscolour)
    Event.RemoveListener(JunLiMahjongEvent.ReplaceCard,this.ReplaceCard)

    Event.AddListener(JunLiMahjongEvent.ShowRemainingCards,this.ShowRemainingCards)
end

function JunLiMahjongDeskPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);

    -- UnityEditorLog("JunLiMahjongDeskPanel.InitPanel----Start")

    this.EnsureLight()

    variableDesk.majiangzhuo = LuaHelper.FindTransform(transform,"majiangzhuo")

    variableDesk.direction = LuaHelper.FindTransform(transform,"majiangzhuo/dongnanxibei")

    variableDesk.dong = LuaHelper.FindTransform(transform,"majiangzhuo/zhongxin/dong")
    variableDesk.nan = LuaHelper.FindTransform(transform,"majiangzhuo/zhongxin/nan")
    variableDesk.xi = LuaHelper.FindTransform(transform,"majiangzhuo/zhongxin/xi")
    variableDesk.bei = LuaHelper.FindTransform(transform,"majiangzhuo/zhongxin/bei")

    variableDesk.partition = LuaHelper.FindTransform(transform,"majiangzhuo/Object001")

    variableDesk.MahjongCard = LuaHelper.FindTransform(transform,"MJCard")

    --variableDesk.majiang = LuaHelper.FindComponent(transform,"MJCard/majiang","MeshRenderer")
    --
    --UnityEditorLog("variableDesk.majiang"..tostring(variableDesk.majiang.materials[1].color))

    --variableDesk.pengShang = LuaHelper.FindTransform(transform,"Peng_Shang")
    variableDesk.pengShang = LuaHelper.FindTransform(transform,"Peng_Shang1")

    --variableDesk.pengDui = LuaHelper.FindTransform(transform,"Peng_Dui")
    variableDesk.pengDui = LuaHelper.FindTransform(transform,"Peng_Dui1")

    --variableDesk.pengXia = LuaHelper.FindTransform(transform,"Peng_Xia")
    variableDesk.pengXia = LuaHelper.FindTransform(transform,"Peng_Xia1")

    variableDesk.chi = LuaHelper.FindTransform(transform,"Chi")

    --variableDesk.gangShang = LuaHelper.FindTransform(transform,"Gang_Shang")
    variableDesk.gangShang = LuaHelper.FindTransform(transform,"Gang_Shang1")

    --variableDesk.gangDui = LuaHelper.FindTransform(transform,"Gang_Dui")
    variableDesk.gangDui = LuaHelper.FindTransform(transform,"Gang_Dui1")

    --variableDesk.gangXia = LuaHelper.FindTransform(transform,"Gang_Xia")
    variableDesk.gangXia = LuaHelper.FindTransform(transform,"Gang_Xia1")

    --variableDesk.gangAn = LuaHelper.FindTransform(transform,"Gang_An")
    variableDesk.gangAn = LuaHelper.FindTransform(transform,"Gang_An1")

    --variableDesk.gangAnSelf = LuaHelper.FindTransform(transform,"Gang_AnSelf")
    variableDesk.gangAnSelf = LuaHelper.FindTransform(transform,"Gang_AnSelf1")

    variableDesk.stackCards = LuaHelper.FindTransform(transform,"stackCards")

    for i=1,4 do
        handCardPos[i] = LuaHelper.FindTransform(transform,string.format("handCards/player%d",i))
        outCardPos[i] = LuaHelper.FindTransform(transform,string.format("outCards/player%d",i))
        groupCardPos[i] = LuaHelper.FindTransform(transform,string.format("groupCards/player%d",i))
        stackCardPos[i] = LuaHelper.FindTransform(transform,string.format("stackCards/player%d",i))
    end

    variableDesk.mJZhiZheng = LuaHelper.FindTransform(transform,"MJZhiZheng")

    objPool = {}
    objPool.MJCard = ObjectPool:New(transform, variableDesk.MahjongCard.gameObject)

    -- UnityEditorLog("JunLiMahjongDeskPanel.InitPanel----End")
end

-- 确保3D牌桌有光照:Standard(PBR)shader无光会渲染近黑。tolua未绑定Light类型无法直接AddComponent,
-- 走C#桥接 nativeMgr:CallNative("Lighting","Setup") 设置环境光+方向光(只照layer0,不影响2D UI)。
function JunLiMahjongDeskPanel.EnsureLight()
    local ok, err = pcall(function()
        if nativeMgr ~= nil then
            nativeMgr:CallNative("Lighting", "Setup", "")
            UnityEditorLog("EnsureLight: 已通过C#桥接设置光照")
        else
            UnityEditorLog("EnsureLight: nativeMgr 为 nil,跳过")
        end
    end)
    if not ok then
        UnityEditorLog("EnsureLight 失败: "..tostring(err))
    end
end

function JunLiMahjongDeskPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    isPeng = false
end

function JunLiMahjongDeskPanel.OnDestroy()
    -- UnityEditorLog("JunLiMahjongDeskPanel.OnDestroy----")
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    if nil ~= coroutineEffect then 
        coroutine.stop(coroutineEffect)
        coroutineEffect = nil 
    end

    variableDesk = {}

    handCardPos = {}
    outCardPos = {}
    groupCardPos = {}
    stackCardPos = {}


    stackCardsTbl = {}
    handCardsTbl = {}
    outCardsTbl = {}
    groupCardsTbl = {}

    getCardCound = nil 
    zhuangSeat = nil 
    isPeng = nil
    changedColorCards = {};
    --cardDefaultColor = nil;
    objPool.MJCard:DespawnAll()
    -- objPool.PengShang:DespawnAll()
    -- objPool.PengDui:DespawnAll()
    -- objPool.PengXia:DespawnAll()
    -- objPool.GangShang:DespawnAll()
    -- objPool.GangDui:DespawnAll()
    -- objPool.GangXia:DespawnAll()
    -- objPool.GangAn:DespawnAll()
    objPool = {}

    lastSeat = nil;
    this.SaveOrDestroyCoroutine()
    this.SaveOrStopTweenSequence()
    --logWarn("JunLiMahjongDeskPanel.OnDestroy---->>>");
end

function JunLiMahjongDeskPanel.CreateMahjong(parent,tp,index,id)
    local card = {}
    card.obj = objPool.MJCard:Spawn(true)
    card.obj.transform.parent = parent
    card.obj.localRotation = Vector3.New(0,0,0)
    card.obj.localScale = Vector3.New(1, 1, 1)
    if tp == "hand" then 
        card.obj.localPosition = mjUtils.GetHandPos(index)
    elseif tp == "stack" then 
        card.obj.localPosition = mjUtils.GetStackPos(index)
    elseif tp == "out" then 
        card.obj.localPosition = mjUtils.GetOutPos(index)
    elseif tp == "get" then 
        card.obj.localPosition = mjUtils.GetObtainPos()
    end
    card.id = nil
    if id ~= nil then
        card.id = id
        mjUtils.SetMahjongValue(card.obj.gameObject,id)
    else
        -- 兜底: id 为 nil(服务端闲家摸牌卡住时出牌/补牌会带 nil)时,默认 UV(0,0) 正好落在
        -- MaJiangTexture 图集空白区 -> 纯白色方块。改传 999 走牌背图集区(绿色牌背)避免白块。
        mjUtils.SetMahjongValue(card.obj.gameObject,999)
    end
    return card
end

function JunLiMahjongDeskPanel.StartAnimation(trans, toPos, interval, callFun)
    local mySequence = LuaHelper.DOTweenSequence();
    mySequence:Append(trans:DOLocalMove(toPos, interval/gameData.videoSpeed));   --huifang
    if nil ~= callFun then
        mySequence:AppendCallback(callFun)
    end
    this.SaveOrStopTweenSequence(mySequence)
end

function JunLiMahjongDeskPanel.ClearDesk()
    objPool.MJCard:DespawnAll()
    for k,v in pairs(groupCardsTbl) do
        for p,t in pairs(v) do
            GameObject.Destroy(t.obj.gameObject)
        end
    end
    stackCardsTbl = {}
    handCardsTbl = {}
    outCardsTbl = {}
    groupCardsTbl = {}
    getCardCound = 0
    isPeng = false
    LuaHelper.SetActive(variableDesk.mJZhiZheng,false)
    Event.Brocast(JunLiMahjongEvent.SetSelectCardDiscolour)

    this.SaveOrDestroyCoroutine()
    this.SaveOrStopTweenSequence()
end

function JunLiMahjongDeskPanel.SaveOrDestroyCoroutine(coroutine1) --处理所有协程
    if (nil ~= coroutine1) then
        table.insert(coroutineTab,coroutine1)
    else
        for k, v in ipairs(coroutineTab) do
            coroutine.stop(v)
        end
        coroutineTab = {}
    end
end

function JunLiMahjongDeskPanel.SaveOrStopTweenSequence(tweenSequence) --处理所有动画事件
    if (nil ~= tweenSequence) then
        table.insert(tweenSequenceTab, tweenSequence)
    else
        for k, v in ipairs(tweenSequenceTab) do
            DG.Tweening.Tween.Kill(v, false)
        end
        tweenSequenceTab = {}
    end
end

function JunLiMahjongDeskPanel.StartGame(cardNum,zhuangSeatC)
    --100    24  24  26  26
    --108    26  26  28  28
    -------------------------------------------------------------
    lastSeat = nil;
    zhuangSeat = zhuangSeatC
    --------------------------------------------------------------
    local rotateY = (1 - zhuangSeatC) * 90 
    local vec = Vector3.New(0,rotateY,0)
    LuaHelper.DOLocalRotate(variableDesk.majiangzhuo.transform,vec,0.02)

    this.ClearDesk()
    if gameData.isVideo == true or (gameData.isTing) then
        LuaHelper.DOLocalRotate(handCardPos[2].transform,Vector3.New(90,-90,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[3].transform,Vector3.New(90,-180,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[4].transform,Vector3.New(90,90,0),0.02)
    else
        LuaHelper.DOLocalRotate(handCardPos[2].transform,Vector3.New(0,-90,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[3].transform,Vector3.New(0,-180,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[4].transform,Vector3.New(0,90,0),0.02)
    end
    --coroutine.start(this.CreateStackCard,cardNum,zhuangSeatC)--屏蔽牌墙 --2020.12.15
end

function JunLiMahjongDeskPanel.CreateStackCard(cardNum,zhuangSeatC)
    coroutine.wait(0.5/gameData.videoSpeed)
    variableDesk.stackCards.localPosition = Vector3.New(0,-1,0)
    local tblNum = {}
    if cardNum == 100 then
        tblNum[1] = 24
        tblNum[2] = 24
        tblNum[3] = 26
        tblNum[4] = 26
    elseif cardNum == 108 then
        tblNum[1] = 26
        tblNum[2] = 26
        tblNum[3] = 28
        tblNum[4] = 28
    elseif cardNum == 112 then
        tblNum[1] = 28
        tblNum[2] = 28
        tblNum[3] = 28
        tblNum[4] = 28
    elseif cardNum == 136 then
        tblNum[1] = 34
        tblNum[2] = 34
        tblNum[3] = 34
        tblNum[4] = 34
    elseif cardNum == 144 then
        tblNum[1] = 36
        tblNum[2] = 36
        tblNum[3] = 36
        tblNum[4] = 36
    end
    for i = 1, cardNum do
        if i < (tblNum[1] + 1) then
            local index = i
            local card = this.CreateMahjong(stackCardPos[1].transform, "stack", index)
            table.insert(stackCardsTbl, card)
        elseif i < (tblNum[1] + tblNum[2] + 1) then
            local index = i - tblNum[1]
            local card = this.CreateMahjong(stackCardPos[4].transform, "stack", index)
            table.insert(stackCardsTbl, card)
        elseif i < (tblNum[1] + tblNum[2] + tblNum[3] + 1) then
            local index = i - (tblNum[1] + tblNum[2])
            local card = this.CreateMahjong(stackCardPos[3].transform, "stack", index)
            table.insert(stackCardsTbl, card)
        else
            local index = i - (tblNum[1] + tblNum[2] + tblNum[3])
            local card = this.CreateMahjong(stackCardPos[2].transform, "stack", index)
            table.insert(stackCardsTbl, card)
        end
    end
    --UnityEditorLog("stackCardsTbl"..getTableString(stackCardsTbl))

    LuaHelper.SetActive(variableDesk.partition, false)
    local fun = function()
        LuaHelper.SetActive(variableDesk.partition, true)
    end
    this.StartAnimation(variableDesk.stackCards.transform,Vector3.New(0,0,0),1,fun)
end

function JunLiMahjongDeskPanel.SendCard(tbl)
    -- cardData.Players[1].handCard

    for i,v in ipairs(tbl) do
        handCardsTbl[v] = {}
        outCardsTbl[v] = {}
        groupCardsTbl[v] = {}
    end
    this.SaveOrDestroyCoroutine(coroutine.start(this.CreateHand,tbl))
    isPeng = false
end

function JunLiMahjongDeskPanel.ZhuanPan(seatC,state)
    coroutine.stop(coroutineEffect)
    LuaHelper.SetActive(variableDesk.dong, false)
    LuaHelper.SetActive(variableDesk.nan, false)
    LuaHelper.SetActive(variableDesk.xi, false)
    LuaHelper.SetActive(variableDesk.bei, false)
    if zhuangSeat == nil then
        return 
    end
    local wind = this.GetWind(seatC)
    if wind == nil then
        return
    end
    -- UnityEditorLog(string.format("---zhuangSeat-->%s-----seatC-->%s-------wind-->%s",tostring(zhuangSeat),tostring(seatC),tostring(wind)))

    if wind == 1 then
        coroutineEffect = coroutine.start(this.Effect,variableDesk.dong)
    elseif wind == 2 then
        coroutineEffect = coroutine.start(this.Effect,variableDesk.nan)
    elseif wind == 3 then
        coroutineEffect = coroutine.start(this.Effect,variableDesk.xi)
    elseif wind == 4 then
        coroutineEffect = coroutine.start(this.Effect,variableDesk.bei)
    end
    if nil ~= state and state == 0 and seatC == 1 then 
        isPeng = true
    end

    ------------------------------------------------------- 处理自己的牌（预防大相公，小相公）------------------------------------------------------------------
    --if not gameData.isVideo then
    --    --if (1 ~= seatC) and (nil ~= lastSeat) and (1 == lastSeat) then
    --    --    local isCorrect = (#handCardsTbl[1] % 3 == 1) and true or false
    --    --    if not isCorrect then
    --    --        this.SynchronizationCard(cardData.Players[1].handCard,1)
    --    --        UploadLogToOss("jinniulog","mahjong/3/" ..tostring(userData.ID))
    --    --    end
    --    --end
    --    if (nil ~= lastSeat) and (nil ~= handCardsTbl[lastSeat]) then
    --        local isCorrect = (#handCardsTbl[lastSeat] % 3 == 1) and true or false
    --        if not isCorrect then
    --            UnityEditorLog("出现了大小相公玩家("..tostring(lastSeat)..")手牌数量为："..tostring(#handCardsTbl[lastSeat]))
    --            this.SynchronizationCard(cardData.Players[lastSeat].handCard, lastSeat)
    --            UploadLogToOss("jinniulog", "mahjong/3/" .. tostring(userData.ID))
    --        end
    --    end
    --end
    UnityEditorLog("JunLiMahjongDeskPanel.ZhuanPan(seatC,state) Start lastSeat:"..tostring(lastSeat))
    this.SaveOrDestroyCoroutine(coroutine.start(this.CheckHandCards, seatC,lastSeat))
    lastSeat = seatC
    UnityEditorLog("JunLiMahjongDeskPanel.ZhuanPan(seatC,state) End lastSeat:"..tostring(lastSeat))
end

function JunLiMahjongDeskPanel.CheckHandCards(seatC,lastSeat1) --处理自己的牌（预防大相公，小相公）
    -- 【漳浦17张麻将·彻底禁用】这段是13张麻将时代的"预防相公"逻辑：用固定手牌数判相公，
    -- 判定失败就调 SynchronizationCard 按 cardData.Players[seat].handCard 当基准删牌。
    -- 但漳浦17张里碰/杠/吃后手牌会合法变成15/14/13(碰-2、明杠-3、暗杠-4)，18则是补花/马牌；
    -- 且对手座位的 handCard 在正常打牌时从不更新，永远停在开局16，用它当基准删牌只会越删越乱
    -- (监控实测手牌在15/13/14/18间乱跳)。服务端1253每次都广播正确手牌数，客户端根本无需自己纠删。
    -- 故直接短路，不再调用 SynchronizationCard 删牌。
    return
end

function JunLiMahjongDeskPanel.Effect(obj)
    local bo = false
    while true do
        bo = not bo 
        LuaHelper.SetActive(obj, bo)
        coroutine.wait(0.5/gameData.videoSpeed)
    end
end

function JunLiMahjongDeskPanel.GetWind(seatC)
    if zhuangSeat == nil then
        return nil 
    end
    local wind = seatC - zhuangSeat + 1 
    if wind < 1 then 
        wind = wind + 4
    end 
    return wind

end

function JunLiMahjongDeskPanel.CreateHand(tbl)
    --UnityEditorLog("unLiMahjongDeskPanel.CreateHand(tbl) tbl:"..getTableString(tbl))
    coroutine.wait(0.5/gameData.videoSpeed)
    UnityEditorLog("JunLiMahjongDeskPanel.CreateHand(tbl) start os.time()"..tostring(os.time()))
    Event.Brocast(GameEvent.PlaySFX,24500)
    for i = 4, 1, -1 do
        local n = 4-- i == 4 and 1 or 4
        for _,v in ipairs(tbl) do
            for j=1,n do
                --local index = j + (i - 1) * 4
                local index = (n - j + 1) + (i - 1) * 4
                -- 999=牌背。对手(v~=1)牌背面朝上,默认走牌背图集区(0.25,-0.625),否则留 nil 不调 SetMahjongValue -> 白色方块
                local id = 999

                if gameData.isVideo == true or (gameData.isTing) then
                    id = cardData.Players[v].handCard[index]
                else
                    if v == 1 then 
                        id = cardData.Players[1].handCard[index]
                    end
                end
                local card = this.CreateMahjong(handCardPos[v].transform,"hand",index,id)
                table.insert(handCardsTbl[v],card)
                --UnityEditorLog("#handCardsTbl"..#handCardsTbl[v],card)
                if (nil ~= stackCardsTbl) and (nil ~= stackCardsTbl[getCardCound + 1]) then
                    getCardCound = getCardCound + 1
                    objPool.MJCard:Despawn(stackCardsTbl[getCardCound].obj.transform.gameObject)
                end
            end
            coroutine.wait(0.1/gameData.videoSpeed)  --huifang
        end
    end

    UnityEditorLog("JunLiMahjongDeskPanel.CreateHand(tbl) start os.time()"..tostring(os.time()))
    local id = 999
    local index = tbl[1]
    if gameData.isVideo == true or (gameData.isTing) then
        id = cardData.Players[index].handCard[#cardData.Players[index].handCard]
    else
        if index == 1 then 
            id = cardData.Players[index].handCard[#cardData.Players[index].handCard]
        end
    end
    
    this.GetCard(index,id)

    Event.Brocast(JunLiMahjongEvent.CreatedCard)
    UnityEditorLog("创建手牌成功~")
end

function JunLiMahjongDeskPanel.GetCard(seat,id)
    UnityEditorLog("JunLiMahjongDeskPanel.GetCard(seat,id) seat:"..tostring(seat).." id:"..tostring(id))
    local card
    if id ~= nil then
        card = this.CreateMahjong(handCardPos[seat].transform,"get",0,id)
    else
        -- 对手摸牌背面朝上,传 999 走牌背图集区,别留 nil -> 白色方块
        card = this.CreateMahjong(handCardPos[seat].transform,"get",0,999)
    end
    table.insert(handCardsTbl[seat],card)
    if (nil ~= stackCardsTbl) and (nil ~= stackCardsTbl[getCardCound + 1]) then
        getCardCound = getCardCound + 1
        objPool.MJCard:Despawn(stackCardsTbl[getCardCound].obj.transform.gameObject)
    end
    isPeng = false

    --local endtime = os.clock();                           --> os.clock()用法
    --print(string.format("摸牌end time : %.4f", endtime));
end

function JunLiMahjongDeskPanel.Discard(seat,id,state,isNotShowOut)
    --UnityEditorLog("JunLiMahjongDeskPanel.Discard(seat,id,state,isNotShowOut) seat:"..tostring(seat).." id:"..tostring(id).." state:"..tostring(state).." isNotShowOut:"..tostring(isNotShowOut))
    if (nil ~= isNotShowOut) and (isNotShowOut) then
        --不在桌面显示
    else
        --在桌面显示
        local card
        local index = #outCardsTbl[seat] + 1
        if id ~= nil then
            card = this.CreateMahjong(outCardPos[seat].transform,"out",index,id)
        else
            card = this.CreateMahjong(outCardPos[seat].transform,"out",index)
        end
        ----------------------------------------------------------------
        Event.Brocast(GameEvent.PlaySFX,24502)
        -----------------------------------------------------------------
        variableDesk.mJZhiZheng.parent = card.obj.transform
        variableDesk.mJZhiZheng.transform.localPosition = Vector3.New(0, 0, -0.5)
        variableDesk.mJZhiZheng.transform.localScale = Vector3.one;
        variableDesk.mJZhiZheng.transform.localRotation = Vector3.zero;
        LuaHelper.SetActive(variableDesk.mJZhiZheng,true)

        table.insert(outCardsTbl[seat],card)
    end
    if nil ~= state and state == 0 then 

    else
        this.RemoveACardFromHand(seat,id)
    end
    isPeng = false
end

function JunLiMahjongDeskPanel.ReplaceCard(seat, id, newCard)
    --UnityEditorLog("JunLiMahjongDeskPanel.Discard(seat,id,state,isNotShowOut) seat:"..tostring(seat).." id:"..tostring(id).." state:"..tostring(state).." isNotShowOut:"..tostring(isNotShowOut))
    local pos = nil
    if seat ~= 1 and gameData.isVideo == false and gameData.isTing == false then
        --UnityEditorLog("其他玩家牌位置：---------")
        --for k,v in ipairs(handCardsTbl[seat]) do
        --    UnityEditorLog("其他玩家牌位置 index:"..tostring(k).." pos:"..getTableString(v.obj.transform.localPosition))
        --end
        pos = handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.localPosition
        objPool.MJCard:Despawn(handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.gameObject)
        table.remove(handCardsTbl[seat])
    else
        if id == handCardsTbl[seat][#handCardsTbl[seat]].id and isPeng ~= true then
            pos = handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.localPosition
            objPool.MJCard:Despawn(handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.gameObject)
            table.remove(handCardsTbl[seat], #handCardsTbl[seat])
        else
            local index = this.FindACardFromHand(seat, id)
            if index == nil then
                UnityEditorLog("------------手牌不存在-----------" .. tostring(id))
                --------------------------------------------------------------------------------------------------
                --local index = 0
                --local fun = function()
                --    if (Application.platform == RuntimePlatform.Android) then
                --        local outPath = LuaHelper.GetOutPath()
                --        if (nil ~= outPath) and ("" ~= outPath) then
                --            index = index + 1
                --            UnityEditorLog("--------------------------------这是第"..index.."次上传log-------------------------------------")
                --            UnityEditorLog("输出log地址：" .. tostring(outPath))
                --            local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
                --            --UnityEditorLog("#outPath:"..tostring(#outPath))
                --            --UnityEditorLog("txtName:"..tostring(txtName))
                --            local bucketName = "jinniulog"
                --            local objectName = "mahjong/1/" ..tostring(userData.ID).."/" ..txtName--..".txt"
                --            local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
                --            local fun = function(url)
                --                --url 为上传成功的图片地址
                --                UnityEditorLog("上传成功~url：" .. tostring(url))
                --                --if nil ~= callFun then
                --                --	callFun(url)
                --                --end
                --                --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
                --            end
                --            PutFileToOss(bucketName, objectName, bytes, fun)
                --        else
                --            UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
                --        end
                --    end
                --end
                --local timer = Timer.New(fun, 3, 2, false)
                --timer:Start()
                ------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
                --local timer1 = Timer.New(fun, 60, 2, false)
                --timer1:Start()
                ----------------------------------------------------------------------------------------------------------------------------------------
                UploadLogToOss("jinniulog","mahjong/1/" ..tostring(userData.ID))

                UnityEditorLog("cardData.Players["..seat.."].handCard:"..getTableString(cardData.Players[seat].handCard))
                UnityEditorLog("handCardsTbl["..seat.."].handCard:"..getTableString(handCardsTbl[seat]))

                --------------------------------------------------------------------------------------------------------------------------------------
                this.SynchronizationCard(cardData.Players[seat].handCard,seat)
                return
            end
            local bo = handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.localPosition.x > 4 and true or false
            pos = handCardsTbl[seat][index].obj.transform.localPosition
            objPool.MJCard:Despawn(handCardsTbl[seat][index].obj.transform.gameObject)
            table.remove(handCardsTbl[seat], index)
            --local tbl = this.CalculationHandPos(seat)
            --coroutine.start(this.MoveHand, seat, tbl, bo)
        end
    end
    if nil ~= pos then
        if newCard ~= nil then
            local card = this.CreateMahjong(handCardPos[seat].transform, "get", 0, newCard)
            card.obj.transform.localPosition = pos
            table.insert(handCardsTbl[seat], card)
        else
            -- 对手换牌/摸牌背面朝上,传 999 走牌背图集区,别留 nil -> 白色方块
            local card = this.CreateMahjong(handCardPos[seat].transform, "get", 0, 999)
            card.obj.transform.localPosition = pos
            table.insert(handCardsTbl[seat], card)
        end
    end
end

function JunLiMahjongDeskPanel.ShowRemainingCards(cardId, text)
    if (nil ~= cardId) and (nil ~= text) then
        local card = cardId
        local maxNum = 4
        for k,v in pairs(outCardsTbl) do
            for k1,v1 in ipairs(v) do
                if (nil ~= v1.id) and card == (v1.id % 100) then
                    maxNum = maxNum - 1
                end
            end
        end
        for k,v in pairs(groupCardsTbl) do
            for k1,v1 in ipairs(v) do
                if (nil ~= v1.idTbl) and (nil ~= v1.obj) then
                    for k2, v2 in ipairs(v1.idTbl) do
                        if card == (v2 % 100) then
                            maxNum = maxNum - 1
                        end
                    end
                end
            end
        end
        for k, v in pairs(handCardsTbl) do
            for k1,v1 in ipairs(v) do
                if (nil ~= v1.id) and card == (v1.id % 100) then
                    maxNum = maxNum - 1
                end
            end
        end
        if (nil ~= text) and (nil ~= text.text) then
            text.text = maxNum.."张"
        end
    end
end

function JunLiMahjongDeskPanel.RemoveCardsFromHand(seat,cardTbl)
    for i,v in ipairs(cardTbl) do
        if seat ~= 1 and gameData.isVideo == false and  gameData.isTing == false then
            objPool.MJCard:Despawn(handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.gameObject)
            table.remove(handCardsTbl[seat])
        else
            local index = this.FindACardFromHand(seat,v)
            if index == nil then 
                UnityEditorLog("------------手牌不存在-----------" .. tostring(v))
                --------------------------------------------------------------------------------------------------
                --local index = 0
                --local fun = function()
                --    if (Application.platform == RuntimePlatform.Android) then
                --        local outPath = LuaHelper.GetOutPath()
                --        if (nil ~= outPath) and ("" ~= outPath) then
                --            index = index + 1
                --            UnityEditorLog("--------------------------------这是第"..index.."次上传log-------------------------------------")
                --            UnityEditorLog("输出log地址：" .. tostring(outPath))
                --            local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
                --            --UnityEditorLog("#outPath:"..tostring(#outPath))
                --            --UnityEditorLog("txtName:"..tostring(txtName))
                --            local bucketName = "jinniulog"
                --            local objectName = "mahjong/2/" ..tostring(userData.ID).."/" ..txtName--..".txt"
                --            local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
                --            local fun = function(url)
                --                --url 为上传成功的图片地址
                --                UnityEditorLog("上传成功~url：" .. tostring(url))
                --                --if nil ~= callFun then
                --                --	callFun(url)
                --                --end
                --                --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
                --            end
                --            PutFileToOss(bucketName, objectName, bytes, fun)
                --        else
                --            UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
                --        end
                --    end
                --end
                --local timer = Timer.New(fun, 3, 2, false)
                --timer:Start()
                ------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
                --local timer1 = Timer.New(fun, 60, 2, false)
                --timer1:Start()
                ----------------------------------------------------------------------------------------------------------------------------------------
                UploadLogToOss("jinniulog","mahjong/2/" ..tostring(userData.ID))
                UnityEditorLog("cardData.Players["..seat.."].handCard:"..getTableString(cardData.Players[seat].handCard))
                UnityEditorLog("handCardsTbl["..seat.."].handCard:"..getTableString(handCardsTbl[seat]))

                --------------------------------------------------------------------------------------------------------------------------------------
                this.SynchronizationCard(cardData.Players[seat].handCard,seat)
                return
            end
            objPool.MJCard:Despawn(handCardsTbl[seat][index].obj.transform.gameObject)
            table.remove(handCardsTbl[seat],index)
        end
    end

    if seat ~= 1 and gameData.isVideo == false and  gameData.isTing == false then
        --this.MoveCardToSpecialLocation(seat)
        -- 对手吃/碰后也要重排手牌,否则背牌遮住吃碰的牌
        this.ResetOpponentHandPos(seat)
        return
    end
    local tbl = this.CalculationHandPos(seat)
    this.SaveOrDestroyCoroutine(coroutine.start(this.MoveHand,seat,tbl,false))
end

function JunLiMahjongDeskPanel.RemoveACardFromHand(seat,id)
    if seat ~= 1 and gameData.isVideo == false and gameData.isTing == false then
        --UnityEditorLog("其他玩家牌位置：---------")
        --for k,v in ipairs(handCardsTbl[seat]) do
        --    UnityEditorLog("其他玩家牌位置 index:"..tostring(k).." pos:"..getTableString(v.obj.transform.localPosition))
        --end
        objPool.MJCard:Despawn(handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.gameObject)
        table.remove(handCardsTbl[seat])
    else
        if id == handCardsTbl[seat][#handCardsTbl[seat]].id and isPeng ~= true then 
            objPool.MJCard:Despawn(handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.gameObject)
            table.remove(handCardsTbl[seat],#handCardsTbl[seat])
        else
            --if 1==seat then
            --    this.SynchronizationCard(cardData.Players[seat].handCard,seat)
            --    return
            --end
            local index = this.FindACardFromHand(seat,id)
            if index == nil then
                UnityEditorLog("------------手牌不存在-----------" .. tostring(id))
                ----------------------------------------------------------------------------------------------------
                --local index = 0
                --local fun = function()
                --    if (Application.platform == RuntimePlatform.Android) then
                --        local outPath = LuaHelper.GetOutPath()
                --        if (nil ~= outPath) and ("" ~= outPath) then
                --            index = index + 1
                --            UnityEditorLog("--------------------------------这是第"..index.."次上传log-------------------------------------")
                --            UnityEditorLog("输出log地址：" .. tostring(outPath))
                --            local txtName = string.sub(outPath,string.len(outPath) - 27, string.len(outPath))
                --            --UnityEditorLog("#outPath:"..tostring(#outPath))
                --            --UnityEditorLog("txtName:"..tostring(txtName))
                --            local bucketName = "jinniulog"
                --            local objectName = "mahjong/0/" ..tostring(userData.ID).."/" ..txtName--..".txt"
                --            local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
                --            local fun = function(url)
                --                --url 为上传成功的图片地址
                --                UnityEditorLog("上传成功~url：" .. tostring(url))
                --                --if nil ~= callFun then
                --                --	callFun(url)
                --                --end
                --                --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
                --            end
                --            PutFileToOss(bucketName, objectName, bytes, fun)
                --        else
                --            UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
                --        end
                --    end
                --end
                --local timer = Timer.New(fun, 3, 2, false)
                --timer:Start()
                ------------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
                --local timer1 = Timer.New(fun, 60, 2, false)
                --timer1:Start()
                ----------------------------------------------------------------------------------------------------------------------------------------
                UploadLogToOss("jinniulog","mahjong/0/" ..tostring(userData.ID))

                UnityEditorLog("cardData.Players["..seat.."].handCard:"..getTableString(cardData.Players[seat].handCard))
                UnityEditorLog("handCardsTbl["..seat.."].handCard:"..getTableString(handCardsTbl[seat]))

                --------------------------------------------------------------------------------------------------------------------------------------
                this.SynchronizationCard(cardData.Players[seat].handCard,seat)
                return
            end
            local bo = handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.localPosition.x > 4 and true or false
            objPool.MJCard:Despawn(handCardsTbl[seat][index].obj.transform.gameObject)
            table.remove(handCardsTbl[seat],index)
            local tbl = this.CalculationHandPos(seat)
             --UnityEditorLog(string.format("-----CalculationHandPos---->>:%s",getTableString(tbl)))
             --UnityEditorLog(string.format("-----handCardsTbl[seat]---->>:%s",getTableString(handCardsTbl[seat])))
            this.SaveOrDestroyCoroutine(coroutine.start(this.MoveHand,seat,tbl,bo))
        end
    end
end

function JunLiMahjongDeskPanel.MoveHand(seat,tbl,bo)
    local endPos = nil
    local endCard = nil
    local cards = handCardsTbl[seat]
    local total = (nil ~= cards) and #cards or 0
    -- 【手牌不显示根因修复】原来按 id 匹配槽位: 同名牌有多张时(如三个51/两对),
    -- 每张都会匹配到 tbl 里第一张同 id 的槽位 -> 多张牌叠在同一槽位, 其他槽位空着,
    -- 表现为手牌少几张(17张只看到12张)且中间有空洞。改为"每个槽位取一张未用过的牌",
    -- 保证 N 张牌正好占满前 N 个槽位, 既不空槽也不叠牌。
    local used = {}
    for k = 1, #tbl do
        local v = tbl[k]
        local pick = nil
        for i = 1, total do
            if (not used[i]) and (nil ~= cards[i].id) and (cards[i].id == v.id) then
                pick = i
                break
            end
        end
        if nil == pick then
            -- 牌面多集不一致(服务端刚下发的牌还没同步到对象 id)时的兜底: 取任意一张还没排的牌
            for i = 1, total do
                if not used[i] then
                    pick = i
                    break
                end
            end
        end
        if nil ~= pick then
            used[pick] = true
            cards[pick].id = v.id
            mjUtils.SetMahjongValue(cards[pick].obj.gameObject, v.id)
            if bo == true and k == #tbl then
                endPos = v.pos
                endCard = cards[pick]
            else
                this.StartAnimation(cards[pick].obj.transform, v.pos, 0.2)
            end
        end
    end
    if bo == false then
        return 
    end
    if (nil == endPos) or (total < 1) or (nil == endCard) then
        return
    end
    UnityEditorLog(endPos)
    coroutine.wait(0.1/gameData.videoSpeed)  --huifang
    local fun3 = function()
        this.StartAnimation(endCard.obj.transform, endPos, 0.1)
    end
    local fun2 = function()
        this.StartAnimation(endCard.obj.transform, endPos + Vector3.New(0, 1.2, 0), 0.1, fun3)
    end
    this.StartAnimation(endCard.obj.transform, mjUtils.GetObtainPos() + Vector3.New(0, 1.2, 0), 0.1, fun2)
end

function JunLiMahjongDeskPanel.FindACardFromHand(seat,id)
    -- pairs 遍历顺序不稳定，同名牌会随机命中，改成按数组顺序取第一张
    for k,v in ipairs(handCardsTbl[seat]) do
        if nil ~= v.id and v.id == id then 
            return k
        end
    end
    return nil 
end

function JunLiMahjongDeskPanel.CalculationHandPos(seat)
    local tbl = {}
    --local handTbl = {}
    for i,v in ipairs(cardData.Players[seat].handCard) do
        local tmp = {}
        tmp.pos = mjUtils.GetHandPos(i)
        tmp.id = v
        table.insert(tbl,tmp)
        ------------------------------------------------------------------------------
        --if nil ~= handCardsTbl[seat] then
        --    for i1, v1 in ipairs(handCardsTbl[seat]) do
        --        if (nil ~= v1.id) and (v1.id == v) then
        --            table.insert(handTbl, v1)
        --            break
        --        end
        --    end
        --end
        ------------------------------------------------------------------------------
    end
    --if #handTbl == #handCardsTbl[seat] then
    --    handCardsTbl[seat] = handTbl
    --end
    return tbl 
end

function JunLiMahjongDeskPanel.SelectCard(id,cardIndex)
    --UnityEditorLog("JunLiMahjongDeskPanel.SelectCard(id,cardIndex) id:"..tostring(id).." cardIndex:"..tostring(cardIndex))
    this.ResetHandCardsPos()
    if nil ~= id then
        local index = #handCardsTbl[1]
        if id ~= 0 then
            index = this.FindACardFromHand(1,id)
            -- 麻将同名牌有多张：FindACardFromHand 只会命中第一张，和服务端下发的
            -- cardIndex 对不上就会反复重排（表现为「牌的位置不正确」刷屏、手牌抖动）。
            -- 只要服务端下标位置的牌确实是这张，就直接采信 cardIndex。
            if nil ~= cardIndex and index ~= cardIndex
                and nil ~= handCardsTbl[1][cardIndex]
                and handCardsTbl[1][cardIndex].id == id then
                index = cardIndex
            end
        end
        if nil ~= index and nil ~= handCardsTbl[1][index] then
            local pos = handCardsTbl[1][index].obj.transform.localPosition + Vector3.New(0,0.3,0)
            handCardsTbl[1][index].obj.transform.localPosition = pos
        end

        if nil ~= cardIndex then
            if (cardIndex == index) then
                UnityEditorLog("牌的位置正确")
            elseif not this._selectCardRetried then
                -- 兜底：只重排一次，避免两侧下标语义不一致时无限递归刷屏
                this._selectCardRetried = true
                local fun = function()
                    this._selectCardRetried = false
                    this.SelectCard(id,cardIndex)
                end
                this.SynchronizationCard(cardData.Players[1].handCard, 1, fun)
            end
        end
    end
end

function JunLiMahjongDeskPanel.ResetHandCardsPos(seat) --这里是把自己的手牌全部放下
    local seat1 = 1
    if nil ~= seat then
        seat1 = seat
    end
    for k,v in pairs(handCardsTbl[seat1]) do
        v.obj.transform.localPosition = Vector3.New(v.obj.transform.localPosition.x,0,0)
    end
    -- if gameData.isVideo == true then 
    --     for i=2,4 do
    --         for k,v in pairs(handCardsTbl[i]) do
    --             v.obj.transform.localPosition = Vector3.New(v.obj.transform.localPosition.x,0,0)
    --         end
    --     end
    -- end
end

-- 对手(背牌)吃碰后重新排手牌位置:对手看不到具体牌,直接按 GetHandPos(1..count) 重排,
-- 否则背牌会停在原位遮住刚吃/碰出来的组牌(对齐自己 handCardsTbl 在 ResetAllHandCardsPos 里的排法)。
function JunLiMahjongDeskPanel.ResetOpponentHandPos(seat)
    local cards = handCardsTbl[seat]
    if nil == cards then return end
    for k = 1, #cards do
        local card = cards[k]
        if (nil ~= card) and (nil ~= card.obj) then
            this.StartAnimation(card.obj.transform, mjUtils.GetHandPos(k), 0.2)
        end
    end
end

function JunLiMahjongDeskPanel.ResetAllHandCardsPos(handCards) --重新排序全部玩家的牌，现在是用于开局补花
    UnityEditorLog("JunLiMahjongDeskPanel.ResetAllHandCardsPos(handCards) Start")
    local index = 1
    if (nil ~= handCards) and (#handCardsTbl[1] == #handCards) then --自己重新排序后的手牌
        local isFirstHand = (#handCardsTbl[1] % 3 == 2) and true or false
        for k, v in pairs(handCardsTbl[1]) do
            if nil ~= handCards[k] then
                v.id = handCards[k]
                mjUtils.SetMahjongValue(v.obj.gameObject, handCards[k])
                if (isFirstHand) and (k == #handCardsTbl[1]) then --如果是先手张时
                    v.obj.transform.localPosition = mjUtils.GetObtainPos()
                else
                    v.obj.transform.localPosition = mjUtils.GetHandPos(k)
                end
            end
        end
        index = 2
    end

    --if (nil ~= handCardsTbl) and (nil ~= handCardsTbl[1]) and (#handCardsTbl[1] == 17) then
    --    --如果是自己先出牌的，自己的牌就不用整理了
    --    index = 2
    --end
    for i = index, 4 do
        if nil ~= handCardsTbl[i] then
            --for j = #handCardsTbl[i], 1, -1 do
            --    handCardsTbl[i].obj.transform.localPosition = mjUtils.GetHandPos(j)--Vector3.New(v.obj.transform.localPosition.x, 0, 0)
            --    --UnityEditorLog("mjUtils.GetHandPos(k)")
            --end
            --for k, v in pairs(handCardsTbl[i]) do
            --    v.obj.transform.localPosition = mjUtils.GetHandPos(#handCardsTbl[i] - k + 1)--Vector3.New(v.obj.transform.localPosition.x, 0, 0)
            --    UnityEditorLog("mjUtils.GetHandPos(k)")
            --end

            if 1 == i then
                local tbl = this.CalculationHandPos(i)
                -- 原来写死 16(旧13张麻将时代的手牌数)，漳浦16/17张时条件不成立 -> 自己手牌永远不重排，
                -- 花牌/摸牌后槽位错乱。改成"手牌对象数与牌面数一致就重排"。
                if (#tbl > 0) and (#tbl == #handCardsTbl[i]) then
                    this.SaveOrDestroyCoroutine(coroutine.start(this.MoveHand, i, tbl, false))
                end
            else
                for k, v in pairs(handCardsTbl[i]) do
                    v.obj.transform.localPosition = mjUtils.GetHandPos(k)
                    --UnityEditorLog("mjUtils.GetHandPos() k:" .. tostring(k) .. " localPosition:" .. getTableString(v.obj.transform.localPosition))
                end
            end

            --for k, v in pairs(handCardsTbl[i]) do
            --    v.obj.transform.localPosition = mjUtils.GetHandPos(k)
            --    UnityEditorLog("mjUtils.GetHandPos() k:"..tostring(k).." localPosition:"..getTableString(v.obj.transform.localPosition))
            --end
        end
    end
    UnityEditorLog("JunLiMahjongDeskPanel.ResetAllHandCardsPos(handCards) End")
end

function JunLiMahjongDeskPanel.ShowAllCards(cards) --显示所有人的手牌，现在用于探牌
    --UnityEditorLog("JunLiMahjongDeskPanel.ShowAllCards(cards) cards:"..getTableString(cards))
    if nil ~= cards then
        for i = 1, 4 do
            --if nil ~= handCardsTbl[i] and nil~= cards[i] and (#handCardsTbl[i] == #cards[i]) then
            --    for k, v in pairs(handCardsTbl[i]) do
            --        if nil ~= cards[i][k] then
            --            v.id = cards[i][k]
            --            mjUtils.SetMahjongValue(v.obj.gameObject,cards[i][k])
            --            v.obj.transform.localPosition = mjUtils.GetHandPos(k)
            --        end
            --    end
            --end

            if (nil ~= handCardsTbl[i]) and (nil ~= cards[i]) then
                for k, v in ipairs(cards[i]) do
                    if nil ~= handCardsTbl[i][k] then
                        handCardsTbl[i][k].id = v
                        mjUtils.SetMahjongValue(handCardsTbl[i][k].obj.gameObject, v)
                        handCardsTbl[i][k].obj.transform.localPosition = mjUtils.GetHandPos(k)
                    else
                        local card = this.CreateMahjong(handCardPos[i].transform,"hand",k,v)
                        table.insert(handCardsTbl[i],card)
                    end
                end
                if (#handCardsTbl[i]) > (#cards[i]) then
                    UnityEditorLog("#handCardsTbl[i]:"..tostring(#handCardsTbl[i]))
                    UnityEditorLog("#cards[i]:"..tostring(#cards[i]))
                    UnityEditorLog("handCardsTbl[i]:"..getTableString(handCardsTbl[i]))
                    UnityEditorLog("cards[i]:"..getTableString(cards[i]))
                    for j = #handCardsTbl[i], (#cards[i] + 1), -1 do
                        objPool.MJCard:Despawn(handCardsTbl[i][j].obj.transform.gameObject)
                        table.remove(handCardsTbl[i], j)
                    end
                    UnityEditorLog("AhandCardsTbl[i]:"..getTableString(handCardsTbl[i]))
                    UnityEditorLog("Acards[i]:"..getTableString(cards[i]))
                end
            end
        end
        -- 【bug修复·探牌对家全变1筒】只翻开【确有牌面数据】的座位。
        -- 牌背(999)与 1筒(titleID 21)在 CalculateOffSet 里都映射到 UV(0,0):牌背朝下时其牌面默认就停在
        -- "1筒"格,平时朝下看不见;一旦某座位无牌面数据却仍被翻到正面,那张"未被赋真实牌值"的牌面就露成 1筒。
        -- 故:有数据的座位才翻正面;无数据的座位保持牌背朝上(宁可看不到对家的牌,也不显示假的 1筒)。
        local upRot = {Vector3.New(90,-90,0), Vector3.New(90,-180,0), Vector3.New(90,90,0)}
        local downRot = {Vector3.New(0,-90,0), Vector3.New(0,-180,0), Vector3.New(0,90,0)}
        for i = 2, 4 do
            if (nil ~= cards[i]) and (nil ~= next(cards[i])) then
                LuaHelper.DOLocalRotate(handCardPos[i].transform, upRot[i-1], 0.02)
            else
                LuaHelper.DOLocalRotate(handCardPos[i].transform, downRot[i-1], 0.02)
                UnityEditorLog("[麻将探牌] 座位"..tostring(i).."无牌面数据,保持牌背不翻开(防显示成1筒)")
            end
        end
    else
        LuaHelper.DOLocalRotate(handCardPos[2].transform,Vector3.New(0,-90,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[3].transform,Vector3.New(0,-180,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[4].transform,Vector3.New(0,90,0),0.02)
    end
end

function JunLiMahjongDeskPanel.ShowAnGang(anGangTab) --显示暗杠的牌，现在用于探牌
    if (nil ~= anGangTab) then
        UnityEditorLog("JunLiMahjongDeskPanel.ShowAnGang(anGangTab) anGangTab:"..getTableString(anGangTab) )
        for k,v in pairs(anGangTab) do
            if (nil ~= groupCardsTbl[k]) then
                local index = 1
                for k1,v1 in ipairs(groupCardsTbl[k]) do
                    if (nil ~= v1.gType) and (53 == v1.gType) and (nil ~= v1.obj) and (nil ~= anGangTab[k]) and (nil ~= anGangTab[k][index]) then
                        for k2,v2 in ipairs(anGangTab[k][index]) do
                            local card = LuaHelper.FindTransform(v1.obj.transform,tostring(k2))
                            mjUtils.SetMahjongValue(card.gameObject,v2)
                            if k2 == 4 then
                                --card.localRotation = Vector3.New(90,0,0)
                                LuaHelper.DOLocalRotate(card,Vector3.New(90,0,0),0.02)
                            end
                        end
                        UnityEditorLog("JunLiMahjongDeskPanel.ShowAnGang(anGangTab) index:"..tostring(index))
                        index = index + 1
                    end
                end
            end
        end
    end
end

function JunLiMahjongDeskPanel.PengCard(playerSeat,fromSeat,cardTbl,cardId,state)
    this.ResetHandCardsPos(playerSeat)
     --UnityEditorLog("playerSeat-->" .. playerSeat)--3
     --UnityEditorLog("fromSeat-->" .. fromSeat)--1
     --UnityEditorLog("cardId-->" .. cardId)--232
    UnityEditorLog(string.format("----cardTbl---->%s",getTableString(cardTbl)))--223 123
    if nil ~= state and state == 0 then 

    else
        this.RemoveACardFromOut(fromSeat,cardId)
        this.RemoveCardsFromHand(playerSeat,cardTbl)
    end
    local tbl = {}
    for i,v in ipairs(cardTbl) do
        table.insert(tbl,v)
    end
    table.insert(tbl, 2, cardId) --插进第二个位置
    local wind = this.CalculationFromWhich(playerSeat,fromSeat)
    local card = {}
    card.idTbl = tbl
    local index = #groupCardsTbl[playerSeat] + 1
    if wind == 1 then 
        -- xiajia
        card.obj = LuaHelper.CloneRectTransform(variableDesk.pengXia,groupCardPos[playerSeat])
    elseif wind == 2 then 
        -- duijia
        card.obj = LuaHelper.CloneRectTransform(variableDesk.pengDui,groupCardPos[playerSeat])
    else
        -- shangjia 
        card.obj = LuaHelper.CloneRectTransform(variableDesk.pengShang,groupCardPos[playerSeat])
    end
    this.SetGroupMahjong(card.obj,index,tbl)
    table.insert(groupCardsTbl[playerSeat],card)
    isPeng = true
    ------------------------------------------------------------------------------------------
    --this.MoveCardToSpecialLocation(playerSeat)
end

function JunLiMahjongDeskPanel.ChiCard(playerSeat,fromSeat,cardTbl,cardId,state)
    this.ResetHandCardsPos(playerSeat)
     --UnityEditorLog("playerSeat-->" .. playerSeat)--3
     --UnityEditorLog("fromSeat-->" .. fromSeat)--1
     --UnityEditorLog("cardId-->" .. cardId)--232
    UnityEditorLog(string.format("----cardTbl---->%s",getTableString(cardTbl)))--223 123
    if nil ~= state and state == 0 then

    else
        this.RemoveACardFromOut(fromSeat,cardId)
        this.RemoveCardsFromHand(playerSeat,cardTbl)
    end
    local tbl = {}
    for i,v in ipairs(cardTbl) do
        table.insert(tbl,v)
    end
    table.insert(tbl, 2, cardId) --插进第二个位置
    local card = {}
    card.idTbl = tbl
    local index = #groupCardsTbl[playerSeat] + 1
    card.obj = LuaHelper.CloneRectTransform(variableDesk.chi,groupCardPos[playerSeat])
    this.SetGroupMahjong(card.obj,index,tbl)
    table.insert(groupCardsTbl[playerSeat],card)
    isPeng = true
    ------------------------------------------------------------------------------------------
    --this.MoveCardToSpecialLocation(playerSeat)
end

function JunLiMahjongDeskPanel.MoveCardToSpecialLocation(seat)
    local fun = function()
        if (nil ~= seat) and (nil ~= handCardsTbl[seat]) then
            --UnityEditorLog("JunLiMahjongDeskPanel.MoveCardToSpecialLocation(seat)"..getTableString(handCardsTbl[seat]))
            local count = #handCardsTbl[seat]
            local isFirstHand = (count % 3 == 2) and true or false
            if isFirstHand then
                local index = count
                for k,v in ipairs(handCardsTbl[seat]) do
                    if v.obj.transform.localPosition.x < handCardsTbl[seat][index].obj.transform.localPosition.x then
                        index = k
                    end
                end
                handCardsTbl[seat][index].obj.transform.localPosition = mjUtils.GetObtainPos()
                --handCardsTbl[seat][count].obj.transform.localPosition = mjUtils.GetObtainPos()
            end
        end
    end
    local timer = Timer.New(fun, 0.3 / gameData.videoSpeed, 1, false)
    timer:Start()
end

function JunLiMahjongDeskPanel.SetGroupMahjong(obj,index,cardTbl)
    obj.localRotation = Vector3.New(0,0,0)
    obj.localScale = Vector3.New(1, 1, 1)
    obj.localPosition = mjUtils.GetGroupPos(index)
    for i,v in ipairs(cardTbl) do
        local card = LuaHelper.FindTransform(obj.transform,tostring(i))
        mjUtils.SetMahjongValue(card.gameObject,v)
    end
    -- 碰/杠分组自带的 "Target_Plane" 是牌上方的黄色三角指向标,按需求去掉(隐藏)
    local targetPlane = LuaHelper.FindTransform(obj.transform, "Target_Plane")
    if nil ~= targetPlane then
        LuaHelper.SetActive(targetPlane, false)
    end
    -----------------------------------------------------------------------
    --if (isOtherAnGang) then
    --    local card = LuaHelper.FindTransform(obj.transform,tostring(4))
    --    card.localRotation = Vector3.New(0,0,0)
    --    --card.localScale = Vector3.New(1, 1, 1)
    --    --card.localPosition = Vector3.New(0.95,0.4,0)
    --end
end

function JunLiMahjongDeskPanel.CalculationFromWhich(playerSeat,fromSeat)
    local index = fromSeat - playerSeat
    if index < 1 then 
        index = index + 4 
    end
    -- 1-->xia  2-->dui   3-->shang
    return index 
end

function JunLiMahjongDeskPanel.RemoveACardFromOut(seat,id)
    local index = #outCardsTbl[seat]
    if outCardsTbl[seat][index].id == id then
        objPool.MJCard:Despawn(outCardsTbl[seat][index].obj.transform.gameObject)
        table.remove(outCardsTbl[seat])
    else
        UnityEditorLog("-------------BuoutCardsTblGang can't find--------------" .. tostring(id))
    end
end

function JunLiMahjongDeskPanel.BuGang(playerSeat,cardTbl,state)
    local card = nil 
    for k,v in pairs(groupCardsTbl[playerSeat]) do
        if v.idTbl[1]%100 == cardTbl[1]%100 then 
            card = v
            break
        end
    end
    if card == nil then 
        UnityEditorLog("-------------BuGang can't find--------------")
        return 
    end
    local card4 = LuaHelper.FindTransform(card.obj.transform,"4")
    mjUtils.SetMahjongValue(card4.gameObject,cardTbl[1])
    table.insert(card.idTbl,cardTbl[1])
    LuaHelper.SetActive(card4, true)
    if nil ~= state and state == 0 then 

    else
        this.RemoveCardsFromHand(playerSeat,cardTbl)
    end
    isPeng = false

    --this.MoveCardToSpecialLocation(playerSeat)
end


function JunLiMahjongDeskPanel.MingGang(playerSeat,fromSeat,cardTbl,cardId,state)
    this.ResetHandCardsPos(playerSeat)
    if nil ~= state and state == 0 then 

    else
        this.RemoveACardFromOut(fromSeat,cardId)
        this.RemoveCardsFromHand(playerSeat,cardTbl)
    end
    local tbl = {}
    for i,v in ipairs(cardTbl) do
        table.insert(tbl,v)
    end
    table.insert(tbl,cardId)
    local wind = this.CalculationFromWhich(playerSeat,fromSeat)
    local card = {}
    card.idTbl = tbl
    local index = #groupCardsTbl[playerSeat] + 1
    if wind == 1 then 
        -- xiajia
        card.obj = LuaHelper.CloneRectTransform(variableDesk.gangXia,groupCardPos[playerSeat])
    elseif wind == 2 then 
        -- duijia
        card.obj = LuaHelper.CloneRectTransform(variableDesk.gangDui,groupCardPos[playerSeat])
    else
        -- shangjia 
        card.obj = LuaHelper.CloneRectTransform(variableDesk.gangShang,groupCardPos[playerSeat])
    end
    this.SetGroupMahjong(card.obj,index,tbl)
    table.insert(groupCardsTbl[playerSeat],card)
    isPeng = false

    --this.MoveCardToSpecialLocation(playerSeat)
end

function JunLiMahjongDeskPanel.AnGang(playerSeat,cardTbl,state)
    this.ResetHandCardsPos(playerSeat)
    if nil ~= state and state == 0 then 

    else
        this.RemoveCardsFromHand(playerSeat,cardTbl)
    end
    local card = {}
    card.idTbl = cardTbl
    local index = #groupCardsTbl[playerSeat] + 1
    if playerSeat == 1 then 
        card.obj = LuaHelper.CloneRectTransform(variableDesk.gangAnSelf,groupCardPos[playerSeat])
    else
        card.obj = LuaHelper.CloneRectTransform(variableDesk.gangAn,groupCardPos[playerSeat])
    end
    this.SetGroupMahjong(card.obj,index,cardTbl)
    ------------------------------------------------------------------------------------------
    card.gType = 53 --标记为暗杠
    --------------------------------------------------------------------------------------
    table.insert(groupCardsTbl[playerSeat],card)
    isPeng = false

    --this.MoveCardToSpecialLocation(playerSeat)
end

function JunLiMahjongDeskPanel.Initialization(zhuangSeatC)
    this.ClearDesk()
    -- stackCardsTbl = {}
    -- handCardsTbl = {}
    -- outCardsTbl = {}
    -- groupCardsTbl = {}
    -- getCardCound = 0
    -- isPeng = false
    for i=1,4 do
        handCardsTbl[i] = {}
        outCardsTbl[i] = {}
        groupCardsTbl[i] = {}
    end
    zhuangSeat = zhuangSeatC
    local rotateY = (1 - zhuangSeatC) * 90 
    local vec = Vector3.New(0,rotateY,0)
    -- UnityEditorLog("Initialization")
    -- UnityEditorLog(getTableString(variableDesk))
    LuaHelper.DOLocalRotate(variableDesk.majiangzhuo.transform,vec,0.02)
end


function JunLiMahjongDeskPanel.ReconnectStackCard(cardNum,cardPoolSize)
    -- UnityEditorLog("JunLiMahjongDeskPanel.ReconnectStackCard-----------------------------")
    -- UnityEditorLog(cardNum)
    -- UnityEditorLog(cardPoolSize)
    getCardCound = 0
    -- UnityEditorLog(getCardCound)
    -- UnityEditorLog("+++++++++++++++++++++++++++++++++++++++")
    -- UnityEditorLog(getTableString(variableDesk))
    -- UnityEditorLog("---------------------------------------")
    -- UnityEditorLog(variableDesk.stackCards)
    variableDesk.stackCards.localPosition = Vector3.New(0,0,0)
    -- UnityEditorLog("1")
    local tblNum = {}
    if cardNum == 100 then 
        tblNum[1] = 24
        tblNum[2] = 24
        tblNum[3] = 26
        tblNum[4] = 26
    elseif cardNum == 108 then 
        tblNum[1] = 26
        tblNum[2] = 26
        tblNum[3] = 28
        tblNum[4] = 28
    elseif cardNum == 144 then
        tblNum[1] = 36
        tblNum[2] = 36
        tblNum[3] = 36
        tblNum[4] = 36
    end
    -- UnityEditorLog("2")
    for i=1,cardNum do
        if i < (tblNum[1]+1) then 
            local index = i
            local card = this.CreateMahjong(stackCardPos[1].transform,"stack",index)
            table.insert(stackCardsTbl,card)
        elseif i < (tblNum[1]+tblNum[2]+1) then 
            local index = i - tblNum[1]
            local card = this.CreateMahjong(stackCardPos[4].transform,"stack",index)
            table.insert(stackCardsTbl,card)
        elseif i < (tblNum[1]+tblNum[2]+tblNum[3]+1) then 
            local index = i - (tblNum[1]+tblNum[2])
            local card = this.CreateMahjong(stackCardPos[3].transform,"stack",index)
            table.insert(stackCardsTbl,card)
        else
            local index = i - (tblNum[1]+tblNum[2]+tblNum[3])
            local card = this.CreateMahjong(stackCardPos[2].transform,"stack",index)
            table.insert(stackCardsTbl,card)
        end
    end
    -- UnityEditorLog("3")
    local count = cardNum - cardPoolSize
    for i=1,count do
        getCardCound = getCardCound + 1
        objPool.MJCard:Despawn(stackCardsTbl[getCardCound].obj.transform.gameObject)
    end
    -- UnityEditorLog("4")
    
end

function JunLiMahjongDeskPanel.ReconnectHandCard(seat,handCardSize,indexSeat)
    -- UnityEditorLog("JunLiMahjongDeskPanel.ReconnectHandCard-----------------------------")
    -- 【重连Bug·吃碰牌与手牌重叠】重建前先回收该座位已渲染的手牌对象并清空表，防重复 append 导致
    -- 手牌翻倍(手牌里混入本已吃/碰走的牌 → 与副露重叠)。对齐「整手替换」幂等语义。
    if nil ~= handCardsTbl[seat] then
        for k,v in ipairs(handCardsTbl[seat]) do
            if nil ~= v and nil ~= v.obj then
                objPool.MJCard:Despawn(v.obj.transform.gameObject)
            end
        end
    end
    handCardsTbl[seat] = {}
    if seat == 1 then
        if indexSeat == 1 then 
            local index = #cardData.Players[1].handCard
            for i=1, index - 1 do
                local card = this.CreateMahjong(handCardPos[seat].transform,"hand",i,cardData.Players[1].handCard[i])
                table.insert(handCardsTbl[seat],card)
            end

            this.GetCard(1,cardData.Players[1].handCard[index])
        else
            for i,v in ipairs(cardData.Players[1].handCard) do
                local card = this.CreateMahjong(handCardPos[seat].transform,"hand",i,v)
                table.insert(handCardsTbl[seat],card)
            end
        end
    else
        for i=1,handCardSize do
            -- 对手背面牌显式传 999(牌背),避免留 nil 走默认白色贴图 -> 白方块
            local card = this.CreateMahjong(handCardPos[seat].transform,"hand",i,999)
            table.insert(handCardsTbl[seat],card)
        end
    end
    UnityEditorLog(string.format("【重连手牌】seat=%d handCardSize=%s 渲染后=%d", seat, tostring(handCardSize), #(handCardsTbl[seat] or {})))
end

function JunLiMahjongDeskPanel.ShowEndCard(playerData)
    if nil ~= playerData then
        UnityEditorLog("JunLiMahjongDeskPanel.ShowEndCard(playerData) playerData:"..getTableString(playerData))
        for k,v in pairs(handCardsTbl) do
            if k ~= 1 then
                for p,t in pairs(v) do
                    objPool.MJCard:Despawn(t.obj.transform.gameObject)
                end
                handCardsTbl[k] = {}
            end
        end
        for p,t in pairs(playerData) do
            if p ~= 1 then
                local tp = "hand"
                for j,v in ipairs(t.card.handCard) do
                    if v == 0 then
                        tp = "get"
                    else
                        local card = this.CreateMahjongWithTitleID(handCardPos[p].transform,tp,j,v)
                        table.insert(handCardsTbl[p],card)
                    end
                end
            end
        end
        LuaHelper.DOLocalRotate(handCardPos[2].transform,Vector3.New(90,-90,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[3].transform,Vector3.New(90,-180,0),0.02)
        LuaHelper.DOLocalRotate(handCardPos[4].transform,Vector3.New(90,90,0),0.02)
    else
        logError("JunLiMahjongDeskPanel.ShowEndCard(playerData) playerData:"..getTableString(playerData))
    end
end

function JunLiMahjongDeskPanel.CreateMahjongWithTitleID(parent,tp,index,id)
    local card = {}
    card.obj = objPool.MJCard:Spawn(true)
    card.obj.transform.parent = parent
    card.obj.localRotation = Vector3.New(0,0,0)
    card.obj.localScale = Vector3.New(1, 1, 1)
    if tp == "hand" then 
        card.obj.localPosition = mjUtils.GetHandPos(index)
    elseif tp == "stack" then 
        card.obj.localPosition = mjUtils.GetStackPos(index)
    elseif tp == "out" then 
        card.obj.localPosition = mjUtils.GetOutPos(index)
    elseif tp == "get" then 
        card.obj.localPosition = mjUtils.GetObtainPos()
    end
    card.id = nil 
    if id ~= nil then 
        card.id = id
        mjUtils.SetMahjongValueWithTitleID(card.obj.gameObject,id)
    end
    return card
end

function JunLiMahjongDeskPanel.SetSelectCardDiscolour(cardId)
    if nil ~= cardId then
        for k,v in ipairs(changedColorCards) do
            if nil ~= v.color then
                v.color = cardDefaultColor
            end
        end
        changedColorCards = {}

        local card = cardId % 100
        local cardColor = Color.New(0.078431, 0.537255, 1, 1)

        --for k,v in ipairs(stackCardsTbl) do
        --    for k1,v1 in ipairs(v) do
        --        if (nil ~= v1.id) and (cardId ~= v1.id) and card == (v1.id % 100) then
        --            local meshRenderer = LuaHelper.FindComponent(v1.obj.transform,"majiang","MeshRenderer")
        --            if (nil ~= meshRenderer.materials) then
        --                if (nil ~= meshRenderer.materials[0]) and (nil ~= meshRenderer.materials[0].color) then
        --                    meshRenderer.materials[0].color = cardColor
        --                    table.insert(changedColorCards, meshRenderer.materials[0])
        --                end
        --                if (nil ~= meshRenderer.materials[1]) and (nil ~= meshRenderer.materials[1].color) then
        --                    meshRenderer.materials[1].color = cardColor
        --                    table.insert(changedColorCards, meshRenderer.materials[1])
        --                end
        --            end
        --        end
        --    end
        --end
        for k, v in pairs(handCardsTbl) do
            for k1,v1 in ipairs(v) do
                if (nil ~= v1.id) and (cardId ~= v1.id) and card == (v1.id % 100) then
                    local meshRenderer = LuaHelper.FindComponent(v1.obj.transform,"majiang","MeshRenderer")
                    if (nil ~= meshRenderer.materials) then
                        if (nil ~= meshRenderer.materials[0]) and (nil ~= meshRenderer.materials[0].color) then
                            meshRenderer.materials[0].color = cardColor
                            table.insert(changedColorCards, meshRenderer.materials[0])
                        end
                        if (nil ~= meshRenderer.materials[1]) and (nil ~= meshRenderer.materials[1].color) then
                            meshRenderer.materials[1].color = cardColor
                            table.insert(changedColorCards, meshRenderer.materials[1])
                        end
                    end
                end
            end
        end
        --UnityEditorLog("JunLiMahjongDeskPanel.SetSelectCardDiscolour(cardId):"..getTableString())
        for k,v in pairs(outCardsTbl) do
            for k1,v1 in ipairs(v) do
                if (nil ~= v1.id) and (cardId ~= v1.id) and card == (v1.id % 100) then
                    local meshRenderer = LuaHelper.FindComponent(v1.obj.transform,"majiang","MeshRenderer")
                    if (nil ~= meshRenderer.materials) then
                        if (nil ~= meshRenderer.materials[0]) and (nil ~= meshRenderer.materials[0].color) then
                            meshRenderer.materials[0].color = cardColor
                            table.insert(changedColorCards, meshRenderer.materials[0])
                        end
                        if (nil ~= meshRenderer.materials[1]) and (nil ~= meshRenderer.materials[1].color) then
                            meshRenderer.materials[1].color = cardColor
                            table.insert(changedColorCards, meshRenderer.materials[1])
                        end
                    end
                end
            end
        end
        for k,v in pairs(groupCardsTbl) do
            for k1,v1 in ipairs(v) do
                if (nil ~= v1.idTbl) and (nil ~= v1.obj) then
                    for k2, v2 in ipairs(v1.idTbl) do
                        if (cardId ~= v2) and card == (v2 % 100) then
                            local meshRenderer = LuaHelper.FindComponent(v1.obj.transform, string.format("%d/majiang", k2), "MeshRenderer")
                            if (nil ~= meshRenderer.materials) then
                                if (nil ~= meshRenderer.materials[0]) and (nil ~= meshRenderer.materials[0].color) then
                                    meshRenderer.materials[0].color = cardColor
                                    table.insert(changedColorCards, meshRenderer.materials[0])
                                end
                                if (nil ~= meshRenderer.materials[1]) and (nil ~= meshRenderer.materials[1].color) then
                                    meshRenderer.materials[1].color = cardColor
                                    table.insert(changedColorCards, meshRenderer.materials[1])
                                end
                            end
                        end
                    end
                end
            end
        end
    else
        for k,v in ipairs(changedColorCards) do
            if nil ~= v.color then
                v.color = cardDefaultColor
            end
        end
        changedColorCards = {}
    end
end

function JunLiMahjongDeskPanel.SynchronizationCard(handCards, seat, callFun) --同步牌的
    UnityEditorLog("JunLiMahjongDeskPanel.SynchronizationCard(handCards, seat) Start")
    if (nil ~= handCards) and (nil ~= next(handCards)) and (nil ~= seat) then
        if (#handCardsTbl[seat] > #handCards) then
            local removeNum = (#handCardsTbl[seat]) - (#handCards)
            UnityEditorLog("removeNum:"..tostring(removeNum))
            for i = 1, removeNum do
                objPool.MJCard:Despawn(handCardsTbl[seat][#handCardsTbl[seat]].obj.transform.gameObject)
                table.remove(handCardsTbl[seat])
            end
            UnityEditorLog("#handCardsTbl[seat]:"..tostring(#handCardsTbl[seat]))
            UnityEditorLog("#handCards:"..tostring(#handCards))
        end
        if (nil ~= handCards) and (#handCardsTbl[seat] == #handCards) then
            --自己重新排序后的手牌
            local isFirstHand = (#handCardsTbl[seat] % 3 == 2) and true or false
            for k, v in pairs(handCardsTbl[seat]) do
                if nil ~= handCards[k] then
                    v.id = handCards[k]
                    mjUtils.SetMahjongValue(v.obj.gameObject, handCards[k])
                    if (1 == seat) and (isFirstHand) and (k == #handCardsTbl[seat]) then
                        --如果是先手张时
                        v.obj.transform.localPosition = mjUtils.GetObtainPos()
                    else
                        v.obj.transform.localPosition = mjUtils.GetHandPos(k)
                    end
                end
            end
        end
    end
    if nil ~= callFun then
        callFun()
    end
    UnityEditorLog("JunLiMahjongDeskPanel.SynchronizationCard(handCards, seat) End")
end