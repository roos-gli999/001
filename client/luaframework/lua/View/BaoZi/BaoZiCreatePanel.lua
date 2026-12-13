---
--- Created by Tool
--- DateTime:
--- Des:
---

require "Common.define"
local Event = require "events"
local cmd_1404 = require "Network.cmd.BaoZi.1404"
local cmd_1414 = require "Network.cmd.BaoZi.1414"
local cmd_1152 = require "Network.cmd.1152"
local cmd_1155baozi = require "Network.cmd.1155BZ"

local transform
local gameObject
local luaBehaviour

BaoZiCreatePanel = {}
local this = BaoZiCreatePanel

--各种控件
local Param_Btn
local Create_Btn
local Create_Txt
local Close_Btn
local Param_maxRound_Togs
local Param_roomCardMode_Togs
local Param_minPlayerNum_Togs
local Param_maxPlayerNum_Togs
local Param_bankerMode_Togs
local Param_jinChang_Obj
local Param_jingChang_Togs
local BankerScore_Intxt
local BankerScore_Intxt2
local JoinScore_Intxt
local Param_voice_Tog
local Param_baseScore_Slider
local Param_water_Slider
local BaseScore_Txt
local BaseScoreAdd_Btn
local BaseScoreSub_Btn
local Water_Txt
local WaterAdd_Btn
local WaterSub_Btn
local MinScore_Intxt
local pclubId  --俱乐部id
local proomSoleId  --俱乐部房间的UUID
local pgameCode  --gameCode
local callFun  --点击创建房间或者修改参数按钮时回调的函数

--local UnChickText_Col = "#FFFFFF"			--没选中字体颜色
local OnChickText_Col = "#585531" --选中字体颜色

--启动事件--
function BaoZiCreatePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")
    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function BaoZiCreatePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1152.cmd, this.CallBack_1152)
    Event.AddListener(cmd_1155baozi.cmd, this.CallBack_1155baozi)
    Event.AddListener(cmd_1404.cmd, this.CallBack_1404)
    Event.AddListener(cmd_1414.cmd, this.CallBack_1414)
end

function BaoZiCreatePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function BaoZiCreatePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1152.cmd, this.CallBack_1152)
    Event.RemoveListener(cmd_1155baozi.cmd, this.CallBack_1155baozi)
    Event.RemoveListener(cmd_1404.cmd, this.CallBack_1404)
    Event.RemoveListener(cmd_1414.cmd, this.CallBack_1414)
end

--将按钮与字体颜色进行绑定(指定Togger，控件表1，字符串表2，控件下标)
--控件路径 = 指定Togger..控件下标,控件表和字符串表一一对应
local function toggersBingLabel(t, t1, num, onclickFun, otherchickFun, labels)
    local b2 = {}
    for i = 1, num do
        local temp = {}
        temp.fc = LuaHelper.FindComponent(transform, t .. i, "Toggle")
        table.insert(t1, temp)
        local listener = UIEventListener.Get(temp.fc.gameObject)
        local temp2 = LuaHelper.FindComponent(temp.fc.transform, "Label", "Text")
        if labels and labels[i] then temp2.text = labels[i] end -- 覆盖prefab文案(局数统一8/16/24)
        table.insert(b2, temp2.text)
        if temp.fc.isOn then
            temp2.text = "<color=" .. OnChickText_Col .. ">" .. temp2.text .. "</color>"
        end
        local fun = function(go)
            for j = 1, num do
                if i == j and temp.fc.isOn then
                    temp2.text = "<color=" .. OnChickText_Col .. ">" .. b2[j] .. "</color>"
                    if nil ~= onclickFun and #onclickFun >= j then
                        onclickFun[j]()
                    end
                else
                    local temp3 = LuaHelper.FindComponent(t1[j].fc.transform, "Label", "Text")
                    temp3.text = b2[j]
                    if nil ~= otherchickFun and #otherchickFun >= j then
                        otherchickFun[j]()
                    end
                end
            end
        end
        listener.onClick = fun
        temp.onClick = function()
            for j = 1, i do
                if j == i then
                    temp.fc.isOn = true
                else
                    temp.fc.isOn = false
                end
            end
            fun(nil)
        end
    end
end

--将按钮与字体颜色进行绑定(指定Togger，控件表1，字符串表2，控件下标)
--控件路径 = 指定Togger..控件下标,控件表和字符串表一一对应
local function toggersBingLabel2(t, t1, num)
    local b2 = {}
    for i = 1, num do
        local temp = {}
        temp.fc = LuaHelper.FindComponent(transform, t .. i, "Toggle")
        table.insert(t1, temp)
        local listener = UIEventListener.Get(temp.fc.gameObject)
        local temp2 = LuaHelper.FindComponent(temp.fc.transform, "Label", "Text")
        table.insert(b2, temp2.text)
        if temp.fc.isOn then
            temp2.text = "<color=" .. OnChickText_Col .. ">" .. temp2.text .. "</color>"
        end
        local fun = function(go)
            for j = 1, num do
                if i == j then
                    if temp.fc.isOn then
                        temp2.text = "<color=" .. OnChickText_Col .. ">" .. b2[j] .. "</color>"
                    else
                        temp2.text = b2[j]
                    end
                end
            end
        end
        listener.onClick = fun
        temp.onClick = function()
            for j = 1, i do
                if j == i then
                    temp.fc.isOn = true
                else
                    temp.fc.isOn = false
                end
            end
            fun(nil)
        end
    end
end

function BaoZiCreatePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    --选中事件
    Param_maxRound_Togs = {}
    toggersBingLabel(
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/JuShuChick_Obj/Toggle_",
        Param_maxRound_Togs,
        3,
        nil, nil,
        { "8局(每位1房卡)", "16局(每位2房卡)", "24局(每位3房卡)" } -- 局数统一 8/16/24,房卡⌈局数/8⌉
    )
    Param_roomCardMode_Togs = {}
    toggersBingLabel(
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/FangKaZhiFuChick_Obj/Toggle_",
        Param_roomCardMode_Togs,
        3
    )
    Param_minPlayerNum_Togs = {}
    toggersBingLabel(
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/KaiShiRenShuChick_Obj/Toggle_",
        Param_minPlayerNum_Togs,
        4
    )
    Param_maxPlayerNum_Togs = {}
    toggersBingLabel(
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/FengDingRenShuChick_Obj/Toggle_",
        Param_maxPlayerNum_Togs,
        4
    )
    Param_jingChang_Togs = {}
    toggersBingLabel2("GameRoomSetting/RoomSetting_SView/Viewport/Content/JinChang_Obj/Toggle_", Param_jingChang_Togs, 2)
    Param_bankerMode_Togs = {}
    -- 庄家选择的函数(实现显示隐藏输入框的效果)
    local onclickfun = {}
    local otherclickfun = {}
    local clickfun = function(show, i)
        if i >= 1 and i <= 2 then
            local inputfile =
                LuaHelper.FindComponent(
                transform,
                "GameRoomSetting/RoomSetting_SView/Viewport/Content/ZhuangJiaChick_Obj/Toggle_" .. i .. "/InputField",
                "InputField"
            )
            if (show and nil ~= pclubId and pclubId > 0) or not (show) then
                LuaHelper.SetActive(inputfile, show)
            end
        end
        if show then
            if i == 1 then
                LuaHelper.SetActive(Param_jingChang_Togs[1].fc, true)
            else
                LuaHelper.SetActive(Param_jingChang_Togs[1].fc, false)
            end
        elseif i == 1 then
            LuaHelper.SetActive(Param_jingChang_Togs[1].fc, false)
        end
    end
    for i = 1, 2 do
        table.insert(
            onclickfun,
            function()
                clickfun(true, i)
            end
        )
    end
    for i = 1, 3 do
        table.insert(
            otherclickfun,
            function()
                clickfun(false, i)
            end
        )
    end
    toggersBingLabel(
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/ZhuangJiaChick_Obj/Toggle_",
        Param_bankerMode_Togs,
        3,
        onclickfun,
        otherclickfun
    )
    Param_voice_Tog = {}
    toggersBingLabel2("GameRoomSetting/RoomSetting_SView/Viewport/Content/YuYinChick_Obj/Toggle_", Param_voice_Tog, 3)
    --输入框
    Param_jinChang_Obj =
        LuaHelper.FindRectTransform(transform, "GameRoomSetting/RoomSetting_SView/Viewport/Content/JinChang_Obj")
    BankerScore_Intxt =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/ZhuangJiaChick_Obj/Toggle_1/InputField",
        "InputField"
    )
    LuaHelper.SetActive(BankerScore_Intxt, false)
    BankerScore_Intxt2 =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/ZhuangJiaChick_Obj/Toggle_2/InputField",
        "InputField"
    )
    LuaHelper.SetActive(BankerScore_Intxt2, false)
    JoinScore_Intxt =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/JinChang_Obj/InputField",
        "InputField"
    )
    MinScore_Intxt =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/FaiPaiXianZhi_Obj/InputField",
        "InputField"
    )
    --底分相关(按键，滑杆)
    Param_baseScore_Slider =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/DiFenChick_Obj/Slider",
        "Slider"
    )
    Param_baseScore_Slider.onValueChanged:AddListener(this.onValueChanged_Param_baseScore_Slider)
    BaseScore_Txt =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/DiFenChick_Obj/Num_Txt",
        "Text"
    )
    BaseScoreAdd_Btn =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/DiFenChick_Obj/Add_Btn",
        "Button"
    )
    listener = UIEventListener.Get(BaseScoreAdd_Btn.gameObject)
    listener.onClick = this.BaseScoreAdd_BtnEvent
    BaseScoreSub_Btn =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/DiFenChick_Obj/Sub_Btn",
        "Button"
    )
    listener = UIEventListener.Get(BaseScoreSub_Btn.gameObject)
    listener.onClick = this.BaseScoreSub_BtnEvent
    --扣水相关(按键，滑杆)
    Param_water_Slider =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/KouShuiChick_Obj/Slider",
        "Slider"
    )
    Param_water_Slider.onValueChanged:AddListener(this.onValueChanged_Param_water_Slider)
    Water_Txt =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/KouShuiChick_Obj/Num_Txt",
        "Text"
    )
    WaterAdd_Btn =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/KouShuiChick_Obj/Add_Btn",
        "Button"
    )
    listener = UIEventListener.Get(WaterAdd_Btn.gameObject)
    listener.onClick = this.WaterAdd_BtnEvent
    WaterSub_Btn =
        LuaHelper.FindComponent(
        transform,
        "GameRoomSetting/RoomSetting_SView/Viewport/Content/KouShuiChick_Obj/Sub_Btn",
        "Button"
    )
    listener = UIEventListener.Get(WaterSub_Btn.gameObject)
    listener.onClick = this.WaterSub_BtnEvent
    --按键事件
    Create_Btn = LuaHelper.FindComponent(transform, "GameButton_Obj/CreateRoom_Btn", "Button")
    listener = UIEventListener.Get(Create_Btn.gameObject)
    listener.onClick = this.Create_BtnEvent
    Param_Btn = LuaHelper.FindComponent(transform, "GameButton_Obj/Param_Btn", "Button")
    listener = UIEventListener.Get(Param_Btn.gameObject)
    listener.onClick = this.Param_BtnEvent
    Close_Btn = LuaHelper.FindComponent(transform, "GameButton_Obj/Close_Btn", "Button")
    listener = UIEventListener.Get(Close_Btn.gameObject)
    listener.onClick = this.Close_BtnEvent
    --文本
    Create_Txt = LuaHelper.FindComponent(transform, "GameButton_Obj/CreateRoom_Btn/Text", "Text")
    --把房卡支付屏蔽掉
    LuaHelper.SetActive(
        LuaHelper.FindRectTransform(
            transform,
            "GameRoomSetting/RoomSetting_SView/Viewport/Content/FangKaZhiFuChick_Obj"
        ),
        false
    )
end

-- 豹子默认配置(与服务端 defaultBaoZiRule 对齐):新建/从别的游戏切换过来时预填用,
-- 字段须覆盖下面 ShowViewByArgs 应用时读取的所有项(maxRound/roomCardType/min,maxPlayerNum/
-- bankerMode/bankerScore/joinScore/minScore/baseScore/water/banker0win/canQuit/voice/chat/emoji)。
function BaoZiCreatePanel.DefaultRule()
    return {
        maxRound = 8,        -- 局数:8局
        roomCardType = 1,    -- 房主支付
        minPlayerNum = 2,    -- 开始人数:2人
        maxPlayerNum = 12,   -- 封顶人数:12人
        bankerMode = 1,      -- 庄家模式:固定庄(达到上庄要求才能抢庄,上庄后一直坐到最后)
        bankerScore = 500,   -- 上庄要求:500积分才够格抢庄
        joinScore = 350,     -- 进场限制:350
        minScore = 150,      -- 发牌限制:150
        baseScore = 10,      -- 底分:10
        water = 7,           -- 扣水:7%
        banker0win = true,   -- 同0点庄家赢:勾选
        canQuit = true,
        voice = false,       -- 屏蔽语音
        chat = false,        -- 屏蔽聊天
        emoji = false,       -- 屏蔽互动表情
    }
end

function BaoZiCreatePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    --如果原本就是豹子的话
    if nil ~= argTable then
        print("豹子修改房间 >> " .. getTableString(argTable))
    else
        print("豹子创建普通房间 >> ")
        LuaHelper.SetActive(
            LuaHelper.FindRectTransform(
                transform,
                "GameRoomSetting/RoomSetting_SView/Viewport/Content/KouShuiChick_Obj"
            ),
            false
        )
        return
    end
    local rule
    -- 只有"拿到豹子自己的配置"才沿用;否则(无ruleInfo / 从别的游戏类别切过来)一律套用豹子默认配置,
    -- 保证创建面板始终有合理默认值(对齐吓牌/十三水/跑得快,避免空白面板)。
    if nil ~= argTable.ruleInfo and "baozi" == argTable.dataGameCode then
        rule = argTable.ruleInfo
    else
        rule = this.DefaultRule()
    end
    Create_Txt.text = "修改参数"
    proomSoleId = argTable.roomSoleId
    pclubId = argTable.clubId
    pgameCode = "baozi"
    callFun = argTable.callFun
    LuaHelper.SetActive(BankerScore_Intxt, true)
    LuaHelper.SetActive(Param_jinChang_Obj, true)
    --应用配置到界面
    local index = 1
    if rule.maxRound then
        if rule.maxRound == 16 then
            index = 2
        elseif rule.maxRound == 24 then
            index = 3
        end
    end
    Param_maxRound_Togs[index].onClick()
    if rule.roomCardType then
        Param_roomCardMode_Togs[rule.roomCardType].onClick()
    end
    if rule.minPlayerNum then
        Param_minPlayerNum_Togs[rule.minPlayerNum - 1].onClick()
    end
    if rule.maxPlayerNum then
        Param_maxPlayerNum_Togs[rule.maxPlayerNum - 8].onClick()
    end
    if rule.bankerMode then
        Param_bankerMode_Togs[rule.bankerMode].onClick()
        if nil ~= rule.bankerScore then
            if rule.bankerMode == 1 then
                BankerScore_Intxt.text = rule.bankerScore
            elseif rule.bankerMode == 2 then
                BankerScore_Intxt2.text = rule.bankerScore
                LuaHelper.SetActive(BankerScore_Intxt, false)
                LuaHelper.SetActive(BankerScore_Intxt2, true)
            else
                LuaHelper.SetActive(BankerScore_Intxt, false)
                LuaHelper.SetActive(BankerScore_Intxt2, false)
            end
        end
    end
    if nil ~= rule.joinScore then
        JoinScore_Intxt.text = rule.joinScore
    end
    if nil ~= rule.minScore then
        MinScore_Intxt.text = rule.minScore
    end
    if rule.voice then
        Param_voice_Tog[1].fc.isOn = false
    else
        Param_voice_Tog[1].fc.isOn = true
        Param_voice_Tog[1].onClick()
    end
    if rule.baseScore then
        Param_baseScore_Slider.value = rule.baseScore
    end
    if rule.water then
        Param_water_Slider.value = rule.water
    end
    if rule.banker0win then
        Param_jingChang_Togs[2].fc.isOn = true
        Param_jingChang_Togs[2].onClick()
    else
        Param_jingChang_Togs[2].fc.isOn = false
    end
    if rule.canQuit then
        Param_jingChang_Togs[1].fc.isOn = true
    else
        Param_jingChang_Togs[1].fc.isOn = false
    end
	if rule.emoji then
		Param_voice_Tog[2].fc.isOn = false
	else
        Param_voice_Tog[2].fc.isOn = true
		Param_voice_Tog[2].onClick()
	end
	if rule.chat then
		Param_voice_Tog[3].fc.isOn = false
	else
        Param_voice_Tog[3].fc.isOn = true
		Param_voice_Tog[3].onClick()
	end
    print("参数接受完整")
end

function BaoZiCreatePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    --各种控件
    Param_Btn = nil
    Create_Btn = nil
    Create_Txt = nil
    Close_Btn = nil
    Param_maxRound_Togs = nil
    Param_roomCardMode_Togs = nil
    Param_minPlayerNum_Togs = nil
    Param_maxPlayerNum_Togs = nil
    Param_bankerMode_Togs = nil
    Param_jinChang_Obj = nil
    Param_jingChang_Togs = nil
    BankerScore_Intxt = nil
    BankerScore_Intxt2 = nil
    JoinScore_Intxt = nil
    Param_voice_Tog = nil
    Param_baseScore_Slider = nil
    Param_water_Slider = nil
    BaseScore_Txt = nil
    BaseScoreAdd_Btn = nil
    BaseScoreSub_Btn = nil
    Water_Txt = nil
    WaterAdd_Btn = nil
    WaterSub_Btn = nil
    MinScore_Intxt = nil
    pclubId = nil
    proomSoleId = nil
    pgameCode = nil
    callFun = nil
    --logWarn("BaoZiCreatePanel.OnDestroy---->>>");
end

--底分滑动事件
function BaoZiCreatePanel.onValueChanged_Param_baseScore_Slider(num)
    BaseScore_Txt.text = num .. ""
end
--底分‘+’按钮之后，将滑杆调好并且将显示的文本调好
function BaoZiCreatePanel.BaseScoreAdd_BtnEvent(go)
    local num = Param_baseScore_Slider.value + 1
    if num > 500 then
        return
    end
    Param_baseScore_Slider.value = num
end
--底分‘-’按钮之后，将滑杆调好并且将显示的文本调好
function BaoZiCreatePanel.BaseScoreSub_BtnEvent(go)
    local num = Param_baseScore_Slider.value - 1
    if num < 1 then
        return
    end
    Param_baseScore_Slider.value = num
end

--扣水滑动事件
function BaoZiCreatePanel.onValueChanged_Param_water_Slider(num)
    Water_Txt.text = num .. "%"
end
--扣水‘+’按钮之后，将滑杆调好并且将显示的文本调好
function BaoZiCreatePanel.WaterAdd_BtnEvent(go)
    local num = Param_water_Slider.value + 1
    if num > 15 then
        return
    end
    Param_water_Slider.value = num
end
--扣水‘-’按钮之后，将滑杆调好并且将显示的文本调好
function BaoZiCreatePanel.WaterSub_BtnEvent(go)
    local num = Param_water_Slider.value - 1
    if num < 0 then
        return
    end
    Param_water_Slider.value = num
end

local function joinRoomOrUpdateRoomParams()
    local pmaxRound = {8, 16, 24} --回合数(局数统一 8/16/24,房卡⌈局数/8⌉)
    local proomCardMode = {1, 2, 3} --房卡支付：1-房主，2-AA，3-大赢家
    local pminPlayerNum = {2, 3, 4, 5} --开始人数
    local pmaxPlayerNum = {9, 10, 11, 12} --封顶人数
    local pbankerMode = {1, 2, 3} --选庄模式：1-固定庄，2-随机，3-通比

    local maxRound  --局数：12，24，36
    local roomCardType  --房卡支付类型：房主，AA，大赢家
    local minPlayerNum  --开始人数：2，3，4，5
    local maxPlayerNum  --封顶人数：9，10，11，12
    local bankerMode  --庄家：固定庄，随机，通比
    local voice  --是否语音
    local baseScore  --底分：1-500
    local water  --扣水：1%-15%
    local joinScore = 0 --入场分数
    local bankerScore = 0 --上庄分数
    local minScore = 0 --发牌分数
    local banker0win = false --同0庄家赢
    local canQuit = false --不允许退出
	local emoji --允许互动表情
	local chat --允许聊天
    for k, v in ipairs(Param_maxRound_Togs) do
        if v.fc.isOn then
            maxRound = pmaxRound[k]
            break
        end
    end
    for k, v in ipairs(Param_roomCardMode_Togs) do
        if v.fc.isOn then
            roomCardType = proomCardMode[k]
            break
        end
    end
    for k, v in ipairs(Param_minPlayerNum_Togs) do
        if v.fc.isOn then
            minPlayerNum = pminPlayerNum[k]
        end
    end
    for k, v in ipairs(Param_maxPlayerNum_Togs) do
        if v.fc.isOn then
            maxPlayerNum = pmaxPlayerNum[k]
        end
    end
    for k, v in ipairs(Param_bankerMode_Togs) do
        if v.fc.isOn then
            bankerMode = pbankerMode[k]
        end
    end
    if bankerMode == pbankerMode[1] then
        if nil ~= BankerScore_Intxt.text and nil ~= tonumber(BankerScore_Intxt.text) then
            bankerScore = tonumber(BankerScore_Intxt.text)
        end
    elseif bankerMode == pbankerMode[2] then
        if nil ~= BankerScore_Intxt2.text and nil ~= tonumber(BankerScore_Intxt2.text) then
            bankerScore = tonumber(BankerScore_Intxt2.text)
        end
    end
    if nil == bankerScore then
        bankerScore = 0
    end
    if nil ~= JoinScore_Intxt.text and nil ~= tonumber(JoinScore_Intxt.text) then
        joinScore = tonumber(JoinScore_Intxt.text)
    end
    if nil == joinScore then
        joinScore = 0
    end
    if nil ~= MinScore_Intxt.text and nil ~= tonumber(MinScore_Intxt.text) then
        minScore = tonumber(MinScore_Intxt.text)
    end
    if nil == minScore then
        minScore = 0
    end
    voice = not(Param_voice_Tog[1].fc.isOn)
    baseScore = tonumber(Param_baseScore_Slider.value)
    if nil == baseScore then
        baseScore = 0
    end
    water = Param_water_Slider.value
    banker0win = Param_jingChang_Togs[2].fc.isOn
    if Param_jingChang_Togs[1].fc.isOn then
        canQuit = true
    else
        canQuit = false
    end
	emoji =  not(Param_voice_Tog[2].fc.isOn)
	chat = not(Param_voice_Tog[3].fc.isOn)
    if nil == pclubId or pclubId == 0 then
        cmd_1404.request(
            maxRound,
            roomCardType,
            minPlayerNum,
            maxPlayerNum,
            bankerMode,
            baseScore,
            pclubId,
            joinScore,
            bankerScore,
            voice,
            water,
            minScore,
            banker0win,
            canQuit,
			emoji,
			chat
        )
    elseif nil ~= proomSoleId then
        cmd_1155baozi.request(
            pclubId,
            proomSoleId,
            pgameCode,
            maxRound,
            roomCardType,
            minPlayerNum,
            maxPlayerNum,
            bankerMode,
            baseScore,
            joinScore,
            bankerScore,
            voice,
            water,
            minScore,
            banker0win,
            canQuit,
			emoji,
			chat
        )
    else
        cmd_1155baozi.request(
            pclubId,
            nil,
            pgameCode,
            maxRound,
            roomCardType,
            minPlayerNum,
            maxPlayerNum,
            bankerMode,
            baseScore,
            joinScore,
            bankerScore,
            voice,
            water,
            minScore,
            banker0win,
            canQuit,
			emoji,
			chat
        )
    end
end

-- 点击 -> 创建房间
function BaoZiCreatePanel.Create_BtnEvent(go)
    if nil ~= pclubId and pclubId > 0 then
        if nil ~= proomSoleId then
            cmd_1152.request(pclubId, pgameCode, proomSoleId)
        else
            cmd_1152.request(pclubId, pgameCode)
        end
    else
        joinRoomOrUpdateRoomParams()
        if callFun then
            callFun()
        end
    end
end

--参数按键点击事件
function BaoZiCreatePanel.Param_BtnEvent(go)
    Event.Brocast(GameEvent.ShowUI, "BaoZiRulePanel")
end

--关闭
function BaoZiCreatePanel.Close_BtnEvent(go)
    UnityEditorLog(" BaoZiCreatePanel.Close_BtnEvent(go) 点击")
    if pclubId and pclubId > 0 then
        print("clubId = " .. pclubId)
        Event.Brocast(GameEvent.CloseUI, "BaoZiCreatePanel")
    else
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "BaoZi"})
        Event.Brocast(GameEvent.CloseUI, "BaoZiCreatePanel")
    end
end

-- 修改俱乐部房间所属
function BaoZiCreatePanel.CallBack_1152(msg)
    UnityEditorLog(string.format("-----s2c----1152msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        joinRoomOrUpdateRoomParams()
        if callFun then
            callFun()
            print("~~~~~~~~刷新俱乐部")
        end
    end
end

-- 参数设置 >> 1155baozi
function BaoZiCreatePanel.CallBack_1155baozi(msg)
    UnityEditorLog(string.format("-----s2c---- 1155baozi msg---->>:%s", getTableString(msg)))
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "修改房间参数成功~"})
        Event.Brocast(GameEvent.CloseUI, "BaoZiCreatePanel")
        if callFun then
            callFun()
            print("回调callFun")
        end
    end
end

-- 监听服务器推送的消息
-- 创建房间 >> 1404
function BaoZiCreatePanel.CallBack_1404(msg)
    --这里不需要做什么，房间创建成功会自动加入
end

-- 重新连接
function BaoZiCreatePanel.CallBack_1414(msg)
    if msg.code == 0 then
        Event.Brocast(GameEvent.ShowUI, "BaoZiGamePanel", {content = msg})
        Event.Brocast(GameEvent.CloseUI, "BaoZiCreatePanel")
    end
end
