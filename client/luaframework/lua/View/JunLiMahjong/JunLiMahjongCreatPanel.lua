---
--- Created by Tool
--- DateTime: 
--- Des: Creat 
---

require "Common.define"
local Event = require "events"
local json = require "cjson"
local localDataUtils =  require "Util.LocalDataUtils"
local luaAppConfig = require "Common.LuaAppConfig"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local userData = require "Common.UserData"

local cmd_1211 = require "Network.cmd.JunLiMahjong.1211"
local cmd_1212 = require "Network.cmd.JunLiMahjong.1212"
local cmd_1209 = require "Network.cmd.JunLiMahjong.1209"
----------------------------------------------------------------------------------
local cmd_1152 = require "Network.cmd.1152"
local cmd_1155MJ = require "Network.cmd.1155MJ"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongCreatPanel = {};
local this = JunLiMahjongCreatPanel;

local btnClose
local btnCreate
local txtCreate
local btnReplace
local btnRooms
local textOwnerPay
local toggleOwner
local toggleAA
local toggleWinner
local toggle4Player
local toggle3Player
local toggle2Player
local toggle4Round
local toggle8Round
local toggle16Round
local text4Round
local text8Round
local text16Round
local toggleGui
local toggleNoGui
local toggle100Card
local toggle108Card
local toggleZiMo
local toggleDianPao
local toggleSpecial1
local toggleSpecial2
local toggleSpecial3
local toggleSpecial4
local toggleSpecial5
local toggleSpecial6
local toggleSpecial7
local toggleSpecial8
local toggleSpecial9
local toggleSpecial10
local toggleSpecial11
local toggle0Ma
local toggle4Ma
local toggle6Ma
local toggle8Ma
local toggle16Ma
local toggleFanMa

local ToggleGroup_Fen = {}
local ToggleGroup_PlayType = {}
local ToggleGroup_ChaHua = {}
local ToggleGroup_TanPai = {}
local ToggleGroup_Sxe = {}

local RateNum_Slider;
local Text_RateNum;
local RateNumSub_Img;
local RateNumAdd_Img;

-- 进场/发牌限制输入框：顶层 local 已超 200 上限，改挂到 ui 表(ui.LimitEnter_InputF/ui.LimitEnterFaPai_InputF)避免再加 local。

local ui = {};
ui.RatesTf = nil;
ui.Rates={};
ui.Rate_Tog = nil;

ui.CanVoice_Tog = nil;
ui.CanUseInteractiveExpressions_Tog = nil;
ui.CanChat_Tog = nil;
ui.IsDissolve_Tog = nil;
ui.AutoReady_InputF=nil;
ui.LimitEnter_InputF = nil;
ui.LimitEnterFaPai_InputF = nil;
---------------------------------------------------------------------------------------
local creatRoomType
local clubId
local roomId
local token
-------------------------------------------------------------------------------------
--local clubId;--当clubId不为空时，为设置俱乐部房间功能
local gameCode;--当gameCode不为空时，为设置俱乐部房间功能
local roomSoleId; --房间的ID（非房间号）为空为修改全部房间
local ruleInfo;--房间规则--一般和俱乐部ID一起 为空为随便默认
local callFun	--俱乐部修改参数的时候修改成功用到的函数

------------------------------------------const---------------------------------------
local playTypeConfig = {"sansan","siba","baba"};
local difenConfig = {10,20,20,30,50,100};
local zhangfenConfig = {10,10,20,20,20,50};
local rateNumMax = 15; --最大抽水

local chatConfig = {1,2,4};--1为是否屏蔽语音，2为是否屏蔽发表情，4为是否发文字聊天，都可以就加起来

--启动事件--
function JunLiMahjongCreatPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongCreatPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1211.cmd,this.Callback_CreateRoom)
    Event.AddListener(cmd_1212.cmd,this.Callback_Join)
    Event.AddListener(cmd_1209.cmd,this.Callback_1209)
    Event.AddListener(cmd_1152.cmd,this.CallBack1152)
    Event.AddListener(cmd_1155MJ.cmd,this.Callback_1155MJ)
end

function JunLiMahjongCreatPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongCreatPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1211.cmd,this.Callback_CreateRoom)
    Event.RemoveListener(cmd_1212.cmd,this.Callback_Join)
    Event.RemoveListener(cmd_1209.cmd,this.Callback_1209)
    Event.RemoveListener(cmd_1152.cmd,this.CallBack1152)
    Event.RemoveListener(cmd_1155MJ.cmd,this.Callback_1155MJ)
end

function JunLiMahjongCreatPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    btnCreate = LuaHelper.FindComponent(transform, "Button_Create", "Button")
    listener = UIEventListener.Get(btnCreate.gameObject)
    listener.onClick = this.OnClickCreate

    txtCreate = LuaHelper.FindComponent(transform, "Button_Create/Text", "Text")

    btnReplace = LuaHelper.FindComponent(transform, "Button_Replace", "Button")
    listener = UIEventListener.Get(btnReplace.gameObject)
    listener.onClick = this.OnClickReplace

    btnRooms = LuaHelper.FindComponent(transform, "Button_Rooms", "Button")
    listener = UIEventListener.Get(btnRooms.gameObject)
    listener.onClick = this.OnClickRooms

    textOwnerPay = LuaHelper.FindComponent(transform,"ToggleGroup_Payment/Toggle_houseOwner/Label","Text")

    toggleOwner = LuaHelper.FindComponent(transform,"ToggleGroup_Payment/Toggle_houseOwner","Toggle")
    toggleAA = LuaHelper.FindComponent(transform,"ToggleGroup_Payment/Toggle_AA","Toggle")
    toggleWinner = LuaHelper.FindComponent(transform,"ToggleGroup_Payment/Toggle_winner","Toggle")

    toggle4Player = LuaHelper.FindComponent(transform,"ToggleGroup_PlayerNum/Toggle_four","Toggle")
    --toggle4Player.onValueChanged:AddListener(this.onValueChanged4Player)
    toggle3Player = LuaHelper.FindComponent(transform,"ToggleGroup_PlayerNum/Toggle_three","Toggle")
    --toggle3Player.onValueChanged:AddListener(this.onValueChanged3Player)
    toggle2Player = LuaHelper.FindComponent(transform,"ToggleGroup_PlayerNum/Toggle_two","Toggle")
    --toggle2Player.onValueChanged:AddListener(this.onValueChanged2Player)

    toggle4Round = LuaHelper.FindComponent(transform,"ToggleGroup_Round/Toggle_four","Toggle")
    toggle8Round = LuaHelper.FindComponent(transform,"ToggleGroup_Round/Toggle_eight","Toggle")
    toggle16Round = LuaHelper.FindComponent(transform,"ToggleGroup_Round/Toggle_sixteen","Toggle")

    text4Round = LuaHelper.FindComponent(transform,"ToggleGroup_Round/Toggle_four/Label","Text")
    text8Round = LuaHelper.FindComponent(transform,"ToggleGroup_Round/Toggle_eight/Label","Text")
    text16Round = LuaHelper.FindComponent(transform,"ToggleGroup_Round/Toggle_sixteen/Label","Text")

    toggleGui = LuaHelper.FindComponent(transform,"ToggleGroup_Gui/Toggle_you","Toggle")
    toggleNoGui = LuaHelper.FindComponent(transform,"ToggleGroup_Gui/Toggle_wu","Toggle")

    toggle100Card = LuaHelper.FindComponent(transform,"ToggleGroup_PaiNum/Toggle_100","Toggle")
    toggle100Card.onValueChanged:AddListener(this.onValueChangedMaGenGang)
    toggle108Card = LuaHelper.FindComponent(transform,"ToggleGroup_PaiNum/Toggle_108","Toggle")
    toggle108Card.onValueChanged:AddListener(this.onValueChangedMaGenGang)

    toggleZiMo = LuaHelper.FindComponent(transform,"ToggleGroup_ZiMo/Toggle_ZiMo","Toggle")
    toggleDianPao = LuaHelper.FindComponent(transform,"ToggleGroup_ZiMo/Toggle_DianPao","Toggle")

    toggleSpecial1 = LuaHelper.FindComponent(transform,"Special/Toggle_Special1","Toggle") -- 对对胡
    toggleSpecial2 = LuaHelper.FindComponent(transform,"Special/Toggle_Special2","Toggle") -- 混一色
    toggleSpecial3 = LuaHelper.FindComponent(transform,"Special/Toggle_Special3","Toggle") -- 清对
    toggleSpecial4 = LuaHelper.FindComponent(transform,"Special/Toggle_Special4","Toggle") -- 清一色
    toggleSpecial5 = LuaHelper.FindComponent(transform,"Special/Toggle_Special5","Toggle") -- 清幺
    toggleSpecial6 = LuaHelper.FindComponent(transform,"Special/Toggle_Special6","Toggle") -- 七小对
    toggleSpecial7 = LuaHelper.FindComponent(transform,"Special/Toggle_Special7","Toggle") -- 幺九
    toggleSpecial8 = LuaHelper.FindComponent(transform,"Special/Toggle_Special8","Toggle") -- 清对
    toggleSpecial9 = LuaHelper.FindComponent(transform,"Special/Toggle_Special9","Toggle") -- 字一色
    toggleSpecial10 = LuaHelper.FindComponent(transform,"Special/Toggle_Special10","Toggle") -- 十三幺
    toggleSpecial11 = LuaHelper.FindComponent(transform,"Special/Toggle_Special11","Toggle") -- 马跟杠

    toggle0Ma = LuaHelper.FindComponent(transform,"ToggleGroup_MaPai/Toggle_0","Toggle")
    toggle0Ma.onValueChanged:AddListener(this.onValueChangedMaGenGang)
    toggle4Ma = LuaHelper.FindComponent(transform,"ToggleGroup_MaPai/Toggle_4","Toggle")
    toggle4Ma.onValueChanged:AddListener(this.onValueChangedMaGenGang)
    toggle6Ma = LuaHelper.FindComponent(transform,"ToggleGroup_MaPai/Toggle_6","Toggle")
    toggle6Ma.onValueChanged:AddListener(this.onValueChangedMaGenGang)
    toggle8Ma = LuaHelper.FindComponent(transform,"ToggleGroup_MaPai/Toggle_8","Toggle")
    toggle8Ma.onValueChanged:AddListener(this.onValueChangedMaGenGang)
    toggle16Ma = LuaHelper.FindComponent(transform,"ToggleGroup_MaPai/Toggle_16","Toggle")
    toggle16Ma.onValueChanged:AddListener(this.onValueChangedMaGenGang)
    toggleFanMa = LuaHelper.FindComponent(transform,"ToggleGroup_MaPai/Toggle_fan","Toggle")
    toggleFanMa.onValueChanged:AddListener(this.onValueChangedMaGenGang)

    ToggleGroup_Fen = {}
    for i = 1, 6 do
        local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_Fen/Toggle%d", i), "Toggle")
        table.insert(ToggleGroup_Fen, temp)
    end

    ToggleGroup_PlayType = {}
    for i = 1, 3 do
        local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_PlayType/Toggle%d", i), "Toggle")
        table.insert(ToggleGroup_PlayType, temp)
    end

    ToggleGroup_ChaHua = {}
    for i = 1, 2 do
        local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_ChaHua/Toggle%d", i), "Toggle")
        table.insert(ToggleGroup_ChaHua, temp)
    end

    ToggleGroup_TanPai = {}
    for i = 1, 2 do
        local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_TanPai/Toggle%d", i), "Toggle")
        table.insert(ToggleGroup_TanPai, temp)
    end

    ToggleGroup_Sxe = {}
    for i = 1, 2 do
        local temp = LuaHelper.FindComponent(transform, string.format("ToggleGroup_Sxe/Toggle%d", i), "Toggle")
        table.insert(ToggleGroup_Sxe, temp)
    end

    RateNum_Slider = LuaHelper.FindComponent(transform, "RateNum_Slider", "Slider");
    RateNum_Slider.onValueChanged:AddListener(this.OnValueChangedRateNumSlider)

    Text_RateNum = LuaHelper.FindComponent(transform, "RateNum_Slider/Text_Value", "Text");

    RateNumSub_Img = LuaHelper.FindComponent(transform, "RateNumSub_Img", "Image")
    listener = UIEventListener.Get(RateNumSub_Img.gameObject)
    listener.onClick = this.GetChangeValueEvent(RateNum_Slider,Text_RateNum,-rateNumMax)

    RateNumAdd_Img = LuaHelper.FindComponent(transform, "RateNumAdd_Img", "Image")
    listener = UIEventListener.Get(RateNumAdd_Img.gameObject)
    listener.onClick = this.GetChangeValueEvent(RateNum_Slider,Text_RateNum,rateNumMax)

    ui.LimitEnter_InputF = LuaHelper.FindComponent(transform, "LimitEnter_InputF", "InputField")
    ui.LimitEnterFaPai_InputF = LuaHelper.FindComponent(transform, "LimitEnterFaPai_InputF", "InputField")

    ui.RatesTf = LuaHelper.FindComponent(transform, "Rates", "RectTransform")
    ui.Rates = {}
    for i = 1, 5 do
        local tab = {}
        tab.Score1_InputF = LuaHelper.FindComponent(transform, string.format("Rates/Rate%d/Score1_InputF", i), "InputField")
        tab.Score2_InputF = LuaHelper.FindComponent(transform, string.format("Rates/Rate%d/Score2_InputF", i), "InputField")
        table.insert(ui.Rates, tab)
    end

    ui.Rate_Tog = LuaHelper.FindComponent(transform, "Rate_Tog", "Toggle")
    ui.Rate_Tog.onValueChanged:AddListener(this.OnValueChangedRateTog)

    ui.CanVoice_Tog = LuaHelper.FindComponent(transform, "CanVoice_Tog", "Toggle")
    ui.CanUseInteractiveExpressions_Tog = LuaHelper.FindComponent(transform, "CanUseInteractiveExpressions_Tog", "Toggle")
    ui.CanChat_Tog = LuaHelper.FindComponent(transform, "CanChat_Tog", "Toggle")
    ui.IsDissolve_Tog = LuaHelper.FindComponent(transform, "IsDissolve_Tog", "Toggle")
    ui.AutoReady_InputF = LuaHelper.FindComponent(transform, "AutoReady_InputF", "InputField")
end

function JunLiMahjongCreatPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnClose = nil
    btnCreate = nil
    btnReplace = nil
    btnRooms = nil
    textOwnerPay = nil
    toggleOwner = nil
    toggleAA = nil
    toggleWinner = nil
    toggle4Player = nil
    toggle3Player = nil
    toggle2Player = nil
    toggle4Round = nil
    toggle8Round = nil
    toggle16Round = nil
    text4Round = nil
    text8Round = nil
    text16Round = nil
    toggleGui = nil
    toggleNoGui = nil
    toggle100Card = nil
    toggle108Card = nil
    toggleZiMo = nil
    toggleDianPao = nil
    toggleSpecial1 = nil
    toggleSpecial2 = nil
    toggleSpecial3 = nil
    toggleSpecial4 = nil
    toggleSpecial5 = nil
    toggleSpecial6 = nil
    toggleSpecial7 = nil
    toggleSpecial8 = nil
    toggleSpecial9 = nil
    toggleSpecial10 = nil
    toggleSpecial11 = nil
    toggle0Ma = nil
    toggle4Ma = nil
    toggle6Ma = nil
    toggle8Ma = nil
    toggle16Ma = nil
    toggleFanMa = nil

    ToggleGroup_Fen = {}
    ToggleGroup_PlayType = {}
    ToggleGroup_ChaHua = {}
    ToggleGroup_TanPai = {}
    ToggleGroup_Sxe = {}

    RateNum_Slider = nil;
    Text_RateNum = nil;
    RateNumSub_Img = nil;
    RateNumAdd_Img = nil;
    ui.LimitEnter_InputF = nil;
    ui.LimitEnterFaPai_InputF = nil;
    ui = {};


    creatRoomType = nil

    clubId = nil
    roomId = nil;

    gameCode = nil;--当gameCode不为空时，为设置俱乐部房间功能
    roomSoleId = nil; --房间的ID（非房间号）为空为修改全部房间
    ruleInfo = nil;--房间规则--一般和俱乐部ID一起 为空为随便默认
    callFun = nil	--俱乐部修改参数的时候修改成功用到的函数
    --logWarn("JunLiMahjongCreatPanel.OnDestroy---->>>");
end

function JunLiMahjongCreatPanel.ShowViewByArgs(argTable)
    UnityEditorLog("wenyuhk--JunLiMahjongCreatPanel.ShowViewByArgs(argTable)"..debug.traceback())
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if (nil ~= argTable) and (nil ~= argTable.gameCode) then
        UnityEditorLog("JunLiMahjongCreatPanel.ShowViewByArgs(argTable) argTable:"..getTableString(argTable))
        gameCode = argTable.gameCode
        if nil ~= argTable.clubId then
            clubId = argTable.clubId
        end
        if nil ~= argTable.ruleInfo then
            ruleInfo = argTable.ruleInfo
        end
        if nil ~= argTable.roomSoleId then
            roomSoleId = argTable.roomSoleId
        end
        if (nil ~= argTable.dataGameCode) and (gameCode == argTable.dataGameCode) then
            if nil ~= ruleInfo then

                if nil ~= ruleInfo.difen and nil ~= ruleInfo.zhangfen then
                    for i = 1, #difenConfig do
                        if (difenConfig[i] == ruleInfo.difen) and (zhangfenConfig[i] == ruleInfo.zhangfen) then
                            ToggleGroup_Fen[i].isOn = true
                        else
                            ToggleGroup_Fen[i].isOn = false
                        end
                    end
                end
                if nil ~= ruleInfo.id then

                end
                if nil ~= ruleInfo.initialScore then

                end
                if nil ~= ruleInfo.chahua then
                    if 2 == ruleInfo.chahua then
                        ToggleGroup_ChaHua[1].isOn = true
                        ToggleGroup_ChaHua[2].isOn = false
                    else
                        ToggleGroup_ChaHua[1].isOn = false
                        ToggleGroup_ChaHua[2].isOn = true
                    end
                end
                if nil ~= ruleInfo.baNum then

                end
                if nil ~= ruleInfo.limitEnter then
                    ui.LimitEnter_InputF.text = tostring(ruleInfo.limitEnter)
                end
                if nil ~= ruleInfo.limitFapai then
                    ui.LimitEnterFaPai_InputF.text = tostring(ruleInfo.limitFapai)
                else
                    ui.LimitEnterFaPai_InputF.text = 0
                end
                if nil ~= ruleInfo.tanpai then
                    if ruleInfo.tanpai then
                        ToggleGroup_TanPai[1].isOn = true
                        ToggleGroup_TanPai[2].isOn = false
                    else
                        ToggleGroup_TanPai[1].isOn = false
                        ToggleGroup_TanPai[2].isOn = true
                    end
                end
                if nil ~= ruleInfo.mapai then
                    toggle0Ma.isOn = false
                    toggle4Ma.isOn = false
                    toggle6Ma.isOn = false
                    toggle8Ma.isOn = false
                    toggle16Ma.isOn = false
                    toggleFanMa.isOn = false
                    if 0 == ruleInfo.mapai then
                        toggle0Ma.isOn = true
                    elseif 4 == ruleInfo.mapai then
                        toggle4Ma.isOn = true
                    elseif 8 == ruleInfo.mapai then
                        toggle8Ma.isOn = true
                    elseif 16 == ruleInfo.mapai then
                        toggleFanMa.isOn = true
                    end
                end
                if nil ~= ruleInfo.playerNum then
                    -- 漳浦两人麻将【写死 2 人，不受配置影响】。配置里若含 playerNum=3/4 也不回填，一律 2。
                    toggle4Player.isOn = false
                    toggle3Player.isOn = false
                    toggle2Player.isOn = true
                end
                if nil ~= ruleInfo.playType then
                    for i = 1, #playTypeConfig do
                        if (playTypeConfig[i] == ruleInfo.playType) then
                            ToggleGroup_PlayType[i].isOn = true
                        else
                            ToggleGroup_PlayType[i].isOn = false
                        end
                    end
                end
                if nil ~= ruleInfo.trusteeshipTimeout then

                end
                if nil ~= ruleInfo.yiduidaodi then

                end
                if nil ~= ruleInfo.trusteeship then

                end
                if nil ~= ruleInfo.roomFeeStr then

                end
                if nil ~= ruleInfo.canNegativeScore then

                end
                if nil ~= ruleInfo.settlementMaxLimit then

                end
                if nil ~= ruleInfo.quanNum then

                end
                if nil ~= ruleInfo.sxe then
                    if ruleInfo.sxe then
                        ToggleGroup_Sxe[1].isOn = true
                        ToggleGroup_Sxe[2].isOn = false
                    else
                        ToggleGroup_Sxe[1].isOn = false
                        ToggleGroup_Sxe[2].isOn = true
                    end
                end
                if nil ~= ruleInfo.roomFee then

                end
                if nil ~= ruleInfo.dianpao then

                end
                if nil ~= ruleInfo.mustHu then

                end
                if nil ~= ruleInfo.huTypes then

                end
                if nil ~= ruleInfo.payType then

                end
                if nil ~= ruleInfo.huaza2 then

                end
                if nil ~= ruleInfo.laizi then

                end
                if nil ~= ruleInfo.cardNum then

                end
                if nil ~= ruleInfo.rate then
                    RateNum_Slider.value = ((ruleInfo.rate*100) / rateNumMax)
                    this.OnValueChangedRateNumSlider(RateNum_Slider.value)
                end
                if nil ~= ruleInfo.commissionsMode then
                    if 0 == ruleInfo.commissionsMode then
                        ui.Rate_Tog.isOn = false
                        this.OnValueChangedRateTog(false)
                    elseif 1 == ruleInfo.commissionsMode then
                        ui.Rate_Tog.isOn = true
                        this.OnValueChangedRateTog(true)
                    end
                end
                if (nil ~= ruleInfo.commissions) and (nil ~= ruleInfo.commissions) then
                    for i = 1, 5 do
                        if (nil ~= ui.Rates[i]) and (nil ~= ruleInfo.commissions[i]) and (nil ~= ruleInfo.commissions[i].k) and (nil ~= ruleInfo.commissions[i].v) then
                            ui.Rates[i].Score1_InputF.text = ruleInfo.commissions[i].k
                            ui.Rates[i].Score2_InputF.text = ruleInfo.commissions[i].v
                        else
                            ui.Rates[i].Score1_InputF.text = ""
                            ui.Rates[i].Score2_InputF.text = ""
                        end
                    end
                end

                if nil ~= ruleInfo.canVoice then
                    local configtab = this.GetConfigData(ruleInfo.canVoice,chatConfig)
                    if (nil ~= configtab[1]) and (configtab[1]) then
                        ui.CanVoice_Tog.isOn = true
                    else
                        ui.CanVoice_Tog.isOn = false
                    end
                    if (nil ~= configtab[2]) and (configtab[2]) then
                        ui.CanUseInteractiveExpressions_Tog.isOn = true
                    else
                        ui.CanUseInteractiveExpressions_Tog.isOn = false
                    end
                    if (nil ~= configtab[3]) and (configtab[3]) then
                        ui.CanChat_Tog.isOn = true
                    else
                        ui.CanChat_Tog.isOn = false
                    end
                end

                if (nil ~= ruleInfo.autoReady) then
                    ui.AutoReady_InputF.text = tostring(ruleInfo.autoReady)
                else
                    ui.AutoReady_InputF.text = 10
                end
                if nil ~= ruleInfo.isDissolve and 1 == ruleInfo.isDissolve then
                    ui.IsDissolve_Tog.isOn = true
                else
                    ui.IsDissolve_Tog.isOn = false
                end
            end
            local callFun = function(msg)
                if (nil ~= msg) and (nil ~= ruleInfo.id) then
                    for k, v in ipairs(msg) do
                        if (nil ~= v.id) and (v.id == ruleInfo.id) then
                            if nil ~= v.playerNum then
                                -- 漳浦两人麻将【写死 2 人，不受配置影响】。原逻辑按配置返回的 playerNum(2/3/4)
                                -- 回填 toggle，配置一旦含 4 就会把创建面板切回 4 人。现一律强制 2。
                                toggle4Player.isOn = false
                                toggle3Player.isOn = false
                                toggle2Player.isOn = true
                            end
                            if nil ~= v.baNum then
                                toggle4Round.isOn = false
                                toggle8Round.isOn = false
                                toggle16Round.isOn = false
                                if v.baNum == 4 then
                                    toggle4Round.isOn = true
                                elseif v.baNum == 8 then
                                    toggle8Round.isOn = true
                                elseif v.baNum == 16 then
                                    toggle16Round.isOn = true
                                end
                            end
                            if nil ~= v.payType then
                                toggleOwner.isOn = false
                                toggleAA.isOn = false
                                toggleWinner.isOn = false
                                if v.payType == 1 then
                                    toggleOwner.isOn = true
                                elseif v.payType == 2 then
                                    toggleAA.isOn = true
                                elseif v.payType == 3 then
                                    toggleWinner.isOn = true
                                elseif v.payType == 4 then

                                end
                            end
                            if nil ~= v.roomFee then

                            end
                        end
                    end
                end
            end
            coroutine.start(this.Http_coroutine,nil,callFun)
        else
            coroutine.start(this.Http_coroutine)
        end
        txtCreate.text = "修改参数"

        if argTable.callFun then
            callFun = argTable.callFun
        end

        --LuaHelper.SetActive(RateNum_Slider,true)
        --LuaHelper.SetActive(RateNumSub_Img,true)
        --LuaHelper.SetActive(RateNumAdd_Img,true)
        LuaHelper.SetActive(ui.LimitEnter_InputF,true)
        LuaHelper.SetActive(ui.LimitEnterFaPai_InputF,true)
        LuaHelper.SetActive(ui.Rate_Tog,true)

        LuaHelper.SetActive(ui.CanVoice_Tog,true)
        LuaHelper.SetActive(ui.CanUseInteractiveExpressions_Tog,true)
        LuaHelper.SetActive(ui.CanChat_Tog,true)
        LuaHelper.SetActive(ui.IsDissolve_Tog,true)
        LuaHelper.SetActive(ui.AutoReady_InputF,true)
        return
    end

    if nil ~= gameCode then
        -- 俱乐部改参数(含从其它牌桌类别切到麻将,此时 gameCode="mahjong" 但 dataGameCode 仍为旧类别、
        -- 走不到上面的 gameCode==dataGameCode 分支)也要显示"修改参数",而不是预制体默认的"创建牌局"。
        txtCreate.text = "修改参数"
    end

    ui.LimitEnter_InputF.text = 0
    LuaHelper.SetActive(ui.LimitEnter_InputF,false)
    ui.LimitEnterFaPai_InputF.text = 0
    LuaHelper.SetActive(ui.LimitEnterFaPai_InputF,false)

    if (nil ~= argTable) and (nil ~= argTable.roomId) then
        roomId = argTable.roomId
    end

    LuaHelper.SetActive(RateNum_Slider,false)
    LuaHelper.SetActive(RateNumSub_Img,false)
    LuaHelper.SetActive(RateNumAdd_Img,false)
    LuaHelper.SetActive(ui.Rate_Tog,false)
    LuaHelper.SetActive(ui.CanVoice_Tog,false)
    LuaHelper.SetActive(ui.CanUseInteractiveExpressions_Tog,false)
    LuaHelper.SetActive(ui.CanChat_Tog,false)
    LuaHelper.SetActive(ui.IsDissolve_Tog,false)

    ui.AutoReady_InputF.text = 10
    LuaHelper.SetActive(ui.AutoReady_InputF,false)

    clubId = nil
    LuaHelper.SetActive(toggleZiMo, false)
    LuaHelper.SetActive(toggleDianPao, false)
    LuaHelper.SetActive(toggleAA, false)
    LuaHelper.SetActive(toggleWinner, false)
    textOwnerPay.text = "房主付费"

    if userData.longitude == 0 and userData.latitude == 0 then
        this.GetGPS()
    end

    if gameData.roomData ~= nil and next(gameData.roomData) ~= nil then
        this.SetData()
        this.onValueChangedMaGenGang()

        toggleOwner.isOn = true

        if argTable ~= nil and argTable.clubId ~= nil then
            textOwnerPay.text = "群主付费"
            clubId = argTable.clubId
        end
    else
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 60, cmd = cmd_1211})
        coroutine.start(this.Http_coroutine,argTable)
    end

end

function JunLiMahjongCreatPanel.GetConfigData(value, config)
    local tab = {}
    if (nil ~= value) and (nil ~= config) then
        local value1 = value
        for i = #config, 1, -1 do
            if (nil ~= config[i]) then
                if value1 >= config[i] then
                    value1 = value1 - config[i]
                    tab[i] = true
                else
                    tab[i] = false
                end
            end
        end
    end
    return tab
end

function JunLiMahjongCreatPanel.Http_coroutine(argTable,callFun)
    local url = string.format("http://%s:7705/mahjong.room.GetGameInfo_createRoomSetting.shtml",luaAppConfig.HallHost)
    --local url = string.format("http://%s:7705/mahjong.room.GetGameInfo_createRoomSetting.shtml",AppConst.Host)
    local www = WWW(url)--,from)
    coroutine.www(www)
    -- Go 后端没有 7705 的老建桌配置接口：请求失败时用本地默认配置继续渲染，
    -- 否则面板拿不到数据会空白、所有按钮点不动。
    local msg = nil
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local pok, decoded = pcall(function() return json.decode(www.text) end)
        if pok then msg = decoded end
    end
    if nil == msg then
        UnityEditorLog("[Mahjong] 老建桌配置接口不可用，使用本地默认配置")
        msg = {}
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    gameData.roomData = msg
    this.SetData()
    this.onValueChangedMaGenGang()

    toggleOwner.isOn = true

    if argTable ~= nil and argTable.clubId ~= nil then
        textOwnerPay.text = "群主付费"
        clubId = argTable.clubId
    end
    if argTable ~= nil and argTable.callFun ~= nil then
        callFun(msg)
    end
end

function JunLiMahjongCreatPanel.SetData()
    local val = localDataUtils.GetCreateRoomSelect("junlimahjongplayernum")
    this.SetPlayerNum(val)
    val = localDataUtils.GetCreateRoomSelect("junlimahjongpayment")
    this.SetPayMent(val)
    val = localDataUtils.GetCreateRoomSelect("junlimahjonground")
    this.SetRound(val)
    val = localDataUtils.GetCreateRoomSelect("junlimahjonggui")
    this.SetGui(val)
    val = localDataUtils.GetCreateRoomSelect("junlimahjongcard")
    this.SetCard(val)
    val = localDataUtils.GetCreateRoomSelect("junlimahjongdianpao")
    this.SetDianPao(val)
    val = localDataUtils.GetCreateRoomSelect("junlimahjongma")
    this.SetMa(val)

    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial1")
    if val == 1 then
        toggleSpecial1.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial2")
    if val == 1 then
        toggleSpecial2.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial3")
    if val == 1 then
        toggleSpecial3.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial4")
    if val == 1 then
        toggleSpecial4.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial5")
    if val == 1 then
        toggleSpecial5.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial6")
    if val == 1 then
        toggleSpecial6.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial7")
    if val == 1 then
        toggleSpecial7.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial8")
    if val == 1 then
        toggleSpecial8.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial9")
    if val == 1 then
        toggleSpecial9.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial10")
    if val == 1 then
        toggleSpecial10.isOn = false
    end
    val = localDataUtils.GetCreateRoomSelect("junlimahjongspecial11")
    if val == 1 then
        toggleSpecial11.isOn = false
    else
        toggleSpecial11.isOn = true
    end
    ------------------------------------------------------new----------------------------------------------------
    --local ToggleGroup_Fen = {}
    --local ToggleGroup_PlayType = {}
    --local ToggleGroup_ChaHua = {}
    --local ToggleGroup_TanPai = {}
    --local ToggleGroup_Sxe = {}
    val = localDataUtils.GetCreateRoomSelect("junlimahjongplaytype" )
    for k,v in ipairs(ToggleGroup_PlayType) do
        if k == val then
            v.isOn = true
        else
            v.isOn = false
        end
    end

    val = localDataUtils.GetCreateRoomSelect("junlimahjongfen")
    for k,v in ipairs(ToggleGroup_Fen) do
        if k == val then
            v.isOn = true
        else
            v.isOn = false
        end
    end

    val = localDataUtils.GetCreateRoomSelect("junlimahjongchahua")
    for k,v in ipairs(ToggleGroup_ChaHua) do
        if k == val then
            v.isOn = true
        else
            v.isOn = false
        end
    end

    val = localDataUtils.GetCreateRoomSelect("junlimahjongtanpai")
    for k,v in ipairs(ToggleGroup_TanPai) do
        if k == val then
            v.isOn = true
        else
            v.isOn = false
        end
    end

    val = localDataUtils.GetCreateRoomSelect("junlimahjongsxe")
    for k,v in ipairs(ToggleGroup_Sxe) do
        if k == val then
            v.isOn = true
        else
            v.isOn = false
        end
    end
end

function JunLiMahjongCreatPanel.SetPlayerNum(val)
    -- 漳浦两人麻将【写死 2 人】。忽略传入 val（历史可能存过 1=3人 的旧偏好），一律选 2 人。
    toggle4Player.isOn = false
    toggle3Player.isOn = false
    toggle2Player.isOn = true
end

function JunLiMahjongCreatPanel.SetPayMent(val)
    if val == 1 then
        toggleAA.isOn = true
    elseif val == 2 then
        toggleWinner = true
    end
end

function JunLiMahjongCreatPanel.SetRound(val)
    if val == 1 then
        toggle8Round.isOn = true
    elseif val == 2 then
        toggle16Round.isOn = true
    end
end

function JunLiMahjongCreatPanel.SetGui(val)
    if val == 1 then
        toggleNoGui.isOn = true
    end
end

function JunLiMahjongCreatPanel.SetCard(val)
    if val == 1 then
        toggle108Card.isOn = true
    end
end

function JunLiMahjongCreatPanel.SetDianPao(val)
    if val == 1 then
        toggleDianPao.isOn = true
    end
end

function JunLiMahjongCreatPanel.SetMa(val)
    if val == 1 then
        toggle4Ma.isOn = true
    elseif val == 2 then
        toggle6Ma.isOn = true
    elseif val == 3 then
        toggle8Ma.isOn = true
    elseif val == 4 then
        toggle16Ma.isOn = true
    elseif val == 5 then
        toggleFanMa.isOn = true
    end

end

function JunLiMahjongCreatPanel.SetRoomRate(playerNum)
    for k,v in pairs(gameData.roomData) do
        if v.playerNum == playerNum then
            if v.baNum == 4 then
                text4Round.text = string.format("%s局房卡x%s",tostring(v.baNum),tostring(v.roomFee))
            end
        end
    end
end

function JunLiMahjongCreatPanel.onValueChanged4Player()
    if toggle4Player.isOn == true then
        this.SetRoomRate(4)
    end
end

function JunLiMahjongCreatPanel.onValueChanged3Player()
    if toggle3Player.isOn == true then
        this.SetRoomRate(3)
    end
end


function JunLiMahjongCreatPanel.onValueChanged2Player()
    if toggle2Player.isOn == true then
        this.SetRoomRate(2)
    end
end

-----------------------------------------点击事件------------------------------------------------
function JunLiMahjongCreatPanel.GetValue(num, unit, isKeep)
    local value = 0
    if (nil ~= num) and (num > 0) and (nil ~= unit) and (unit > 0) then
        value = math.floor(num / unit + 0.5) * unit
    end
    if (nil ~= isKeep) and isKeep and (value < unit) then
        value = unit
    end
    return value
end

function JunLiMahjongCreatPanel.OnValueChangedRateNumSlider(num)
    UnityEditorLog("JunLiMahjongCreatPanel.OnValueChangedRateNumSlider(go) 改变："..num)
    Text_RateNum.text = this.GetValue(rateNumMax * num, 1)
end

function JunLiMahjongCreatPanel.GetChangeValueEvent(slider,text,maxValue)
    local fun = function (go)
        local value = slider.value
        value = value + (1/maxValue)
        slider.value = value
        text.text = this.GetValue(math.abs(maxValue*slider.value),1,true)
    end
    return fun
end

function JunLiMahjongCreatPanel.OnValueChangedRateTog(isOn)
    if isOn then
        LuaHelper.SetActive(ui.RatesTf, true);
        LuaHelper.SetActive(RateNum_Slider, false);
        LuaHelper.SetActive(RateNumSub_Img, false);
        LuaHelper.SetActive(RateNumAdd_Img, false);
    else
        LuaHelper.SetActive(ui.RatesTf, false);
        LuaHelper.SetActive(RateNum_Slider, true);
        LuaHelper.SetActive(RateNumSub_Img, true);
        LuaHelper.SetActive(RateNumAdd_Img, true);
    end
end


function JunLiMahjongCreatPanel.SetOpuions()
    ----------------------   create room   ----------------------------------------------

    local tbl = {}

    local payType = 1
    if toggleAA.isOn == true then
        payType = 2
        localDataUtils.SaveCreateRoomSelect("junlimahjongpayment" , 1)
    elseif toggleWinner.isOn == true then
        payType = 3
        localDataUtils.SaveCreateRoomSelect("junlimahjongpayment" , 2)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongpayment" , 0)
    end

    -- 漳浦两人麻将【写死 2 人局，不受任何配置/切换影响】。原逻辑按 toggle3/4/2 状态取 playerNum，
    -- 且默认 4，导致创建面板显示/传 4 人。现一律强制 2，杜绝误开成 4 人局。
    local playerNum = 2
    toggle4Player.isOn = false
    toggle3Player.isOn = false
    toggle2Player.isOn = true
    localDataUtils.SaveCreateRoomSelect("junlimahjongplayernum" , 2)

    local round = 4
    if toggle8Round.isOn == true then
        round = 8
        localDataUtils.SaveCreateRoomSelect("junlimahjonground" , 1)
    elseif toggle16Round.isOn == true then
        round = 16
        localDataUtils.SaveCreateRoomSelect("junlimahjonground" , 2)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjonground" , 0)
    end

    -- id 是旧 SFS 服务(7705)的配置表主键；深圳 Go 服务器不再查配置表(parseMJRuleInfo 直接读
    -- playType/difen/zhangfen/mapaiNum 等字段)，roomData 拉不到时 GetId 返回 0 也不影响建房，
    -- 故不再弹"创建房间配置不存在"。
    tbl.id = this.GetId(payType,playerNum,round)
    tbl.baNum = round -- 局数(4/8/16)直接传给深圳Go服务端(其不查7705配置表),服务端据此决定总局数与扣房卡

    tbl.gui = true
    if toggleNoGui.isOn == true then
        tbl.gui = false
        localDataUtils.SaveCreateRoomSelect("junlimahjonggui" , 1)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjonggui" , 0)
    end

    tbl.cardNum = 100
    if toggle108Card.isOn == true then
        tbl.cardNum = 108
        localDataUtils.SaveCreateRoomSelect("junlimahjongcard" , 1)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongcard" , 0)
    end

    tbl.ma = 0
    if toggle4Ma.isOn == true then
        tbl.ma = 4
        localDataUtils.SaveCreateRoomSelect("junlimahjongma" , 1)
    elseif toggle6Ma.isOn == true then
        tbl.ma = 6
        localDataUtils.SaveCreateRoomSelect("junlimahjongma" , 2)
    elseif toggle8Ma.isOn == true then
        tbl.ma = 8
        localDataUtils.SaveCreateRoomSelect("junlimahjongma" , 3)
    elseif toggle16Ma.isOn == true then
        tbl.ma = 16
        localDataUtils.SaveCreateRoomSelect("junlimahjongma" , 4)
    elseif toggleFanMa.isOn == true then
        tbl.ma = -1
        localDataUtils.SaveCreateRoomSelect("junlimahjongma" , 5)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongma" , 0)
    end

    tbl.maGenGang = false
    localDataUtils.SaveCreateRoomSelect("junlimahjongspecial11" , 1)
    if toggleSpecial11.isOn == true then
        tbl.maGenGang = true
        localDataUtils.SaveCreateRoomSelect("junlimahjongspecial11" , 0)
    end

    tbl.dianPao = false
    if toggleDianPao.isOn == true then
        tbl.dianPao = true
        localDataUtils.SaveCreateRoomSelect("junlimahjongdianpao" , 1)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongdianpao" , 0)
    end

    tbl.huTypes = this.GetHuTypes()
    tbl.clubId = clubId

    -------------------------------------------------new------------------------------------------
    tbl.playType = "";
    for k,v in ipairs(ToggleGroup_PlayType) do
        if (v.isOn) and (nil ~= playTypeConfig[k]) then
            tbl.playType = playTypeConfig[k]
            localDataUtils.SaveCreateRoomSelect("junlimahjongplaytype" , k)
        end
    end

    tbl.difen = 0;
    tbl.zhangfen = 0;
    for k,v in ipairs(ToggleGroup_Fen) do
        if v.isOn then
            if (nil ~= difenConfig[k]) then
                tbl.difen = difenConfig[k]
                localDataUtils.SaveCreateRoomSelect("junlimahjongfen" , k)
            end
            if (nil ~= zhangfenConfig[k]) then
                tbl.zhangfen = zhangfenConfig[k]
                localDataUtils.SaveCreateRoomSelect("junlimahjongfen" , k)
            end
        end
    end

    tbl.chahua = 1
    if ToggleGroup_ChaHua[1].isOn then
        tbl.chahua = 2;
        localDataUtils.SaveCreateRoomSelect("junlimahjongchahua" , 1)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongchahua" , 2)
    end


    tbl.tanpai = false
    if ToggleGroup_TanPai[1].isOn then
        tbl.tanpai = true;
        localDataUtils.SaveCreateRoomSelect("junlimahjongtanpai" , 1)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongtanpai" , 2)
    end

    tbl.sxe = false
    if ToggleGroup_Sxe[1].isOn then
        tbl.sxe = true;
        localDataUtils.SaveCreateRoomSelect("junlimahjongsxe" , 1)
    else
        localDataUtils.SaveCreateRoomSelect("junlimahjongsxe" , 2)
    end

    tbl.limitEnter = tonumber(ui.LimitEnter_InputF.text)
    if nil == tbl.limitEnter then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入进场限制~" })
        return
    end

    tbl.autoReady = tonumber(ui.AutoReady_InputF.text)
    if nil == tbl.autoReady then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入自动准备时间，0为不自动准备~" })
        return
    end

    tbl.limitEnterFaPai = tonumber(ui.LimitEnterFaPai_InputF.text)
    if nil == tbl.limitEnterFaPai then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入发牌限制~" })
        return
    end

    local commissionsMode = (ui.Rate_Tog.isOn) and 1 or 0
    local commissionsTab = {}
    for i = 1, 5 do
        local tab = {}
        local maxScore = tonumber(ui.Rates[i].Score1_InputF.text)
        if nil == maxScore then
            maxScore = 0
        end
        tab.maxScore = maxScore
        local score = tonumber(ui.Rates[i].Score2_InputF.text)
        if nil == score then
            score = 0
        end
        tab.score = score
        table.insert(commissionsTab,tab)
    end
    local commissions = json.encode(commissionsTab)
    ----------------------------------------------------------------------------------------------

    if nil ~= gameCode then
        --clubId,roomSoleId,id,playType,mapaiNum,difen,zhangfen,chahua,tanpai,sxe
        local rate = tonumber(Text_RateNum.text)
        if (nil == rate) then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "抽水数据有误~" })
            return
        end

        local canVoice = 0
        if ui.CanVoice_Tog.isOn then
            canVoice = canVoice + chatConfig[1]
        end
        if ui.CanUseInteractiveExpressions_Tog.isOn then
            canVoice = canVoice + chatConfig[2]
        end
        if ui.CanChat_Tog.isOn then
            canVoice = canVoice + chatConfig[3]
        end
        if ui.IsDissolve_Tog.isOn then
            tbl.isDissolve = 1
        else
            tbl.isDissolve = 0
        end

        cmd_1155MJ.request(clubId, roomSoleId, tbl.id, tbl.playType, tbl.ma, tbl.difen, tbl.zhangfen, tbl.chahua, tbl.tanpai, tbl.sxe, rate/100,tbl.limitEnter,tbl.autoReady,canVoice,tbl.limitEnterFaPai,commissionsMode,commissions,tbl.isDissolve,tbl.baNum)
    else
        cmd_1211.request(tbl)
    end
    --cmd_1211.request(tbl)

    --sfsObj:PutInt("id",params_table.id);            --配置项的id
    --sfsObj:PutUtfString("playType",params_table.playType);      --玩法，三三制:sansan  四八制：siba  八八制:baba
    --sfsObj:PutInt("mapaiNum",params_table.ma);    --抓花数量,例如4代表4码，8代表8码
    --sfsObj:PutInt("difen",params_table.difen);      --底分，例如m涨n,底分代指m
    --sfsObj:PutInt("zhangfen",params_table.zhangfen);        --涨分，例如m涨n,底分代指n
    --sfsObj:PutInt("chahua",params_table.chahua);       --是否可以插花(0未选,1不插花,2插花)
    --sfsObj:PutBool("tanpai",params_table.tanpai);       --是否可以探牌
    --sfsObj:PutBool("sxe",params_table.sxe);         --反作弊是否开启
end

function JunLiMahjongCreatPanel.GetHuTypes()
    local num = 0
    if toggleSpecial1.isOn == true then
        num = num + math.pow(10,0)
    end
    if toggleSpecial2.isOn == true then
        num = num + math.pow(10,1)
    end
    if toggleSpecial3.isOn == true then
        num = num + math.pow(10,2)
    end
    if toggleSpecial4.isOn == true then
        num = num + math.pow(10,3)
    end
    if toggleSpecial5.isOn == true then
        num = num + math.pow(10,4)
    end
    if toggleSpecial6.isOn == true then
        num = num + math.pow(10,5)
    end
    if toggleSpecial7.isOn == true then
        num = num + math.pow(10,6)
    end
    if toggleSpecial8.isOn == true then
        num = num + math.pow(10,7)
    end
    if toggleSpecial9.isOn == true then
        num = num + math.pow(10,8)
    end
    if toggleSpecial10.isOn == true then
        num = num + math.pow(10,9)
    end
    return tostring(num)

end


function JunLiMahjongCreatPanel.GetId(payType,playerNum,round)
    for k,v in pairs(gameData.roomData) do
        if v.payType == payType and v.playerNum == playerNum and v.baNum == round then
            return v.id
        end
    end
    return 0
end

function JunLiMahjongCreatPanel.GetGPS()
    if Application.platform == RuntimePlatform.WindowsEditor or Application.platform == RuntimePlatform.WindowsPlayer then
        local longitude = 38.897826
        local latitude = -77.036427
        -- 38.897826, -77.036427
        userData.longitude = longitude
        userData.latitude = latitude
        cmd_1209.request(tostring(longitude),tostring(latitude))
        return
    end
    local func = function(status , latitude , longitude , timestamp , altitude , horizontalAccuracy , verticalAccuracy)
        -- status   0-成功，1-未开启定位权限，2-获取位置信息超时，3-无法确定设备位置
        UnityEditorLog("status:   " .. status)
        UnityEditorLog("latitude:   " .. latitude)
        UnityEditorLog("longitude:   " .. longitude)
        -- UnityEditorLog("timestamp:   " .. timestamp)
        -- UnityEditorLog("altitude:   " .. altitude)
        -- UnityEditorLog("horizontalAccuracy:   " .. horizontalAccuracy)
        -- UnityEditorLog("verticalAccuracy:   " .. verticalAccuracy)
        if status == 0 then
            -- local str = string.format("N:%s,E:%s",latitude,longitude)
            -- Event.Brocast(GameEvent.ShowUI,"TipPanel",{content=str})
            userData.longitude = longitude
            userData.latitude = latitude
            cmd_1209.request(tostring(longitude),tostring(latitude))
        elseif status == 1 then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="未开启定位权限"})
        elseif status == 2 then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取位置信息超时"})
        elseif status == 3 then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="无法确定设备位置"})
        end
    end
    LuaHelper.GetGps(func)
end

function JunLiMahjongCreatPanel.OnClickCreate(go)
    creatRoomType = 1
    if userData.longitude == 0 and userData.latitude == 0 and (nil == gameCode) and (ToggleGroup_Sxe[1].isOn) then --没有定位信息 ，不是设置俱乐部房间，和开启了防作弊
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请开启定位权限" })
        this.GetGPS()
        return
    end
    -- 俱乐部房参数修改与大堂创建统一走 SetOpuions:gameCode 非空时发 11553(麻将俱乐部房参数)，
    -- 空时发 1211(大厅建房)。旧的两步走(先1152改游戏类型再1155MJ)已废弃，1152只改game_code不改规则。
    this.SetOpuions()
end

function JunLiMahjongCreatPanel.OnClickReplace(go)
    creatRoomType = 2
    if userData.longitude == 0 and userData.latitude == 0 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="请开启定位权限"})
        this.GetGPS()
        return
    end
    this.SetOpuions()
end

function JunLiMahjongCreatPanel.OnClickRooms(go)

end

function JunLiMahjongCreatPanel.OnClickClose(go)
    if nil ~= gameCode then

    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "JunLiMahjong" })
    end
    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongCreatPanel")
end


function JunLiMahjongCreatPanel.onValueChangedMaGenGang(go)
    if toggle108Card.isOn == true or toggle0Ma.isOn == true or toggleFanMa.isOn == true then
        toggleSpecial11.isOn = false
        LuaHelper.SetActive(toggleSpecial11,false)
    else
        LuaHelper.SetActive(toggleSpecial11,true)
        -- toggleSpecial11.isOn = true
    end
    if toggle100Card.isOn == true then
        toggleSpecial5.isOn = false
        toggleSpecial10.isOn = false
        LuaHelper.SetActive(toggleSpecial5,false)
        LuaHelper.SetActive(toggleSpecial10,false)
    else
        LuaHelper.SetActive(toggleSpecial5,true)
        LuaHelper.SetActive(toggleSpecial10,true)
        toggleSpecial5.isOn = true
        toggleSpecial10.isOn = true
    end
end

function JunLiMahjongCreatPanel.Callback_1209(msg)
    UnityEditorLog(string.format("-----s2c----1209msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then
        -- this.SetOpuions()
    end
end

function JunLiMahjongCreatPanel.CallBack1152(msg)
    UnityEditorLog(string.format("-----s2c----1152msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then
        this.SetOpuions()
    end
end

function JunLiMahjongCreatPanel.Callback_1155MJ(msg)
    UnityEditorLog(string.format("-----s2c----1155msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="修改房间参数成功~"})
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongCreatPanel")
        if callFun then
            callFun()
        end
    end
end


function JunLiMahjongCreatPanel.Callback_CreateRoom(msg)
    UnityEditorLog(string.format("-----s2c----1211msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then
        if msg.token ~= nil and msg.token ~= "" then
            cmd_1212.request(msg.roomId,msg.token)
            token = msg.token
        else
            cmd_1212.request(msg.roomId,nil)
        end
    end
end

function JunLiMahjongCreatPanel.Callback_Join(msg)
    UnityEditorLog(string.format("-----s2c----1212msg---->>:%s",getTableString(msg)))
    if msg.code == 0 then
        gameData.clubId = msg.clubId
        gameData.roomId = msg.roomId
        gameData.timeout = msg.timeout
        gameData.ruleInfo = msg.ruleInfo
        gameData.chahuaTimeout = msg.chahuaTimeout
        gameData.SetRuleInfo(msg.ruleInfo)
        gameData.roomType = msg.roomType
        for key,v in ipairs(msg.playerInfo) do
            local player = {SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status , Sex = v.sex ,Score = v.score ,OnlineStatus = v.onlineStatus}
            gameData.playerInfoByUserId[tostring(v.userId)] = player
            gameData.playerInfoBySeatId[tostring(v.sitDownIndex)] = player
        end
        gameData.IsOnRoom = true

        if IsPanelActive("ClubViewPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubViewPanel");
        end
        if IsPanelActive("ClubRoomPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel");
        end

        if not IsPanelActive("JunLiMahjongGamePanel") then
            msg.token = token
            Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGamePanel",msg)
        end
        if IsPanelActive("JunLiMahjongMainPanel") then
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel")
        end
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongCreatPanel")
    else
        --if nil ~= roomId then
        --    this.OnClickClose()
        --end
    end
end

