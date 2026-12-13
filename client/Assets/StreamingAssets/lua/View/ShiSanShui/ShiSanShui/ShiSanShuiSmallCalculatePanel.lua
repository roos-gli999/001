---
--- Created by Tool
--- DateTime:
--- Des: 小结算
---

require "Common.define"
local Event = require "events"
local json = require "cjson"
local uiutil = require "Util.UiUtils"
local cmd_1732 = require "Network.cmd.ShiSanShui.3732" --洗牌
local cmd_1716 = require "Network.cmd.ShiSanShui.3716" --准备(小结算5秒后自动发,驱动开下一局)

local transform
local gameObject
local luaBehaviour
local isInGameSettle --本次是否为"游戏内小结算"(true=游戏内,手动关只关弹窗;false=大厅战绩,关闭回大厅)
-- 注:5秒倒计时和"开下一局"由游戏面板(桌面倒计时)统一驱动,本弹窗只负责展示

ShiSanShuiSmallCalculatePanel = {}
local this = ShiSanShuiSmallCalculatePanel

local btn_Close
local items
local dd_jushu
local txt_jushu
local img_mapai
local img_mapai2
local btn_rub
local recordmsg  --所有局数的数据
local lastDropdownValue  --下拉框的下标
local fileImage  --特殊牌
local img_title
local allcaluclate
local clubId

local dropdownValues

--启动事件--
function ShiSanShuiSmallCalculatePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
end

function ShiSanShuiSmallCalculatePanel.OnEnableView()
end

function ShiSanShuiSmallCalculatePanel.Start()
end

function ShiSanShuiSmallCalculatePanel.OnDisableView()
end

function ShiSanShuiSmallCalculatePanel.InitPanel()
    btn_Close = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    UIEventListener.Get(btn_Close.gameObject).onClick = this.onClickClose
    img_mapai = LuaHelper.FindComponent(transform, "MaPai_Img", "Image")
    img_mapai2 = LuaHelper.FindComponent(transform, "MaPai_Img/Poker_Img", "Image")
    img_title = LuaHelper.FindComponent(transform, "Bg_Img/Title_Img", "Image")
    LuaHelper.SetActive(img_mapai, false)
    btn_rub = LuaHelper.FindComponent(transform, "Rub_Btn", "Button")
    LuaHelper.SetActive(btn_rub, false)
    UIEventListener.Get(btn_rub.gameObject).onClick = this.onRubCard
    items = {}
    for i = 1, 10 do
        local item = {}
        item.transform = LuaHelper.FindRectTransform(transform, "Data/Item" .. i)
        item.head = LuaHelper.FindComponent(item.transform, "Head_Img/Mask_Img/RawImage", "RawImage")
        item.water = LuaHelper.FindComponent(item.transform, "Head_Img/Water_Img", "Image")
        LuaHelper.SetActive(item.water, false)
        item.score = LuaHelper.FindComponent(item.transform, "Score_Txt/Text", "Text")
        item.name = LuaHelper.FindComponent(item.transform, "Name_Txt", "Text")
        item.id = LuaHelper.FindComponent(item.transform, "ID_Txt", "Text")
        item.type = LuaHelper.FindComponent(item.transform, "TeShuPai_Img", "Image")
        LuaHelper.SetActive(item.type, false)
        item.pokers = {}
        item.horses = {}
        for j = 1, 3 do
            local maxk = 5
            if j == 1 then
                maxk = 3
            end
            for k = 1, maxk do
                local poker = LuaHelper.FindComponent(item.transform, "Pokers3/Ps" .. j .. "/Image" .. k, "Image")
                local horse = LuaHelper.FindRectTransform(poker.transform, "Image")
                LuaHelper.SetActive(horse, false)
                table.insert(item.pokers, poker)
                table.insert(item.horses, horse)
            end
        end
        item.pokers3 = LuaHelper.FindRectTransform(item.transform, "Pokers3")
        LuaHelper.SetActive(item.pokers3, false)
        LuaHelper.SetActive(item.transform, false)
        table.insert(items, item)
    end
    dd_jushu = LuaHelper.FindComponent(transform, "Dropdown", "Dropdown")
    txt_jushu = LuaHelper.FindComponent(transform, "Dropdown/Label", "Text")
    -- 切换历史局的下拉事件：原版用 UIEventListener.onSelect（本项目没这个字段），
    -- 尝试用 Dropdown 原生 onValueChanged。如果 tolua 没绑定 UnityEvent<int>.AddListener，
    -- 就静默跳过，小结算面板主要内容仍然可以显示
    if dd_jushu ~= nil then
        local ok, err = pcall(function()
            dd_jushu.onValueChanged:AddListener(function(value)
                this.onSelect(dd_jushu.gameObject)
            end)
        end)
        if not ok then
            print("[SSS] Dropdown onValueChanged 绑定失败（历史局切换暂不可用）: " .. tostring(err))
        end
    end
    lastDropdownValue = 0
    fileImage = {
        "paixinga-16", --三同花
        "paixinga-15", --三顺子
        "paixinga-14", --六对半
        "paixinga-13", --六对半含炸弹
        "paixinga-11", --三顺子含同花
        "paixinga-12", --三同花含同花顺
        "paixinga-10", --六对半带五同
        "paixinga-19", --凑一色
        "paixinga-18", --全小
        "paixinga-17", --全大
        "paixinga-09", --四套三条
        "paixinga-08", --六同
        "paixinga-07", --七同
        "paixinga-06", --八
        "paixinga-05", --三分天下
        "paixinga-04", --三同花顺
        "paixinga-03", --三分天下带五同
        "paixinga-20", --三皇五帝
        "paixinga-02", --是否一条龙
        "paixinga-21" --至尊一条龙
    }
end
function ShiSanShuiSmallCalculatePanel.ShowViewByArgs(argTable)
    if argTable then
        isInGameSettle = false
        clubId = argTable.clubId
        for i = 1, 10 do
            LuaHelper.SetActive(items[i].transform, false)
        end
        print("argTable:" .. getTableString(argTable))
        if argTable.msg then
            --战绩详情
            if argTable.record and argTable.msg.code == 0 then
                -- 大厅战绩
                coroutine.start(this.InitVideoContent, argTable)
            elseif argTable.game and argTable.msg.code == 0 then
                -- 游戏内的
                this.ResultFun(argTable)
            end
        end
        --小结算
        if argTable.smallCalculateDate then
            --是否可以洗牌
            if argTable.shuffle and argTable.shuffle == 1 then
                LuaHelper.SetActive(btn_rub, true)
            end
            txt_jushu.text = "第" .. argTable.baNum .. "局"
            if argTable.horseCard and argTable.horseCard ~= 0 then
                uiutil.UpdateSprite(tostring(argTable.horseCard), img_mapai2, uiutil.Tiles)
                LuaHelper.SetActive(img_mapai, true)
            else
                argTable.horseCard = 0
            end
            local scripts = {}
            local images = {}
            for k, v in pairs(argTable.smallCalculateDate) do
                items[k].id.text = v.userId
                items[k].name.text = v.nickName
                uiutil.UpdateRawHead(v.icon, items[k].head)
                if v.totalScore > 0 then
                    items[k].score.text = "<color=#237B1C>+" .. v.totalScore .. "</color>"
                elseif v.totalScore < 0 then
                    items[k].score.text = "<color=#FF3C40>" .. v.totalScore .. "</color>"
                else
                    items[k].score.text = "0"
                end
                local pokserlist = v.cardInfo1 .. "," .. v.cardInfo2 .. "," .. v.cardInfo3
                for k3, v3 in pairs(string.split(pokserlist, ",")) do
                    LuaHelper.SetActive(
                        LuaHelper.FindRectTransform(items[k].pokers[k3].transform, "Image"),
                        argTable.horseCard == tonumber(v3)
                    )
                    table.insert(scripts, v3)
                end
                for k3, v3 in pairs(items[k].pokers) do
                    table.insert(images, v3)
                end
                LuaHelper.SetActive(items[k].pokers3, true)
                LuaHelper.SetActive(items[k].transform, true)
                if v.speType and v.speType > 0 then
                    uiutil.UpdateSprite(fileImage[v.speType], items[k].type, "atlas/shisanshuigame")
                    LuaHelper.SetActive(items[k].type, true)
                end
                if v.heShui then
                    LuaHelper.SetActive(items[k].water, true)
                else
                    LuaHelper.SetActive(items[k].water, false)
                end
            end
            uiutil.UpdateSprites(scripts, images, uiutil.Tiles)

            -- 游戏内小结算:倒计时和"开下一局"由游戏面板的桌面5秒倒计时统一驱动。
            -- 本弹窗只展示;手动点关闭只关弹窗,不影响桌面倒计时(其他人还在看,按倒计时走)。
            isInGameSettle = true
        end
    end
end

function ShiSanShuiSmallCalculatePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    btn_Close = nil
    dd_jushu = nil
    img_mapai = nil
    img_mapai2 = nil
    recordmsg = nil
    btn_rub = nil
    lastDropdownValue = nil
    txt_jushu = nil
    fileImage = nil
    allcaluclate = nil
    img_title = nil
    dropdownValues = nil
end

function ShiSanShuiSmallCalculatePanel.ResultFun(argTable)
    recordmsg = argTable.msg.list
    local labels = {}
    dropdownValues = {}
    for k, v in pairs(argTable.msg.list) do
        local label = "第" .. v.baNo .. "局"
        table.insert(labels, label)
        table.insert(dropdownValues, label)
        local scripts = {}
        local images = {}
        if k == 1 then
            for k2, v2 in pairs(v.RESULT) do
                items[k2].id.text = v2.userId
                items[k2].name.text = v2.nickName
                uiutil.UpdateRawHead(v2.icon, items[k2].head)
                if v2.totalScore > 0 then
                    items[k2].score.text = "<color=#237B1C>+" .. v2.totalScore .. "</color>"
                elseif v2.totalScore < 0 then
                    items[k2].score.text = "<color=#FF3C40>" .. v2.totalScore .. "</color>"
                else
                    items[k2].score.text = "0"
                end
                local pokserlist = v2.cardInfo1 .. "," .. v2.cardInfo2 .. "," .. v2.cardInfo3
                for k3, v3 in pairs(string.split(pokserlist, ",")) do
                    LuaHelper.SetActive(
                        LuaHelper.FindRectTransform(items[k2].pokers[k3].transform, "Image"),
                        v.horseCard == tonumber(v3)
                    )
                    table.insert(scripts, v3)
                end
                for k3, v3 in pairs(items[k2].pokers) do
                    table.insert(images, v3)
                end
                LuaHelper.SetActive(items[k2].pokers3, true)
                LuaHelper.SetActive(items[k2].transform, true)
                if v2.speType and v2.speType > 0 then
                    uiutil.UpdateSprite(fileImage[v2.speType], items[k2].type, "atlas/shisanshuigame")
                    LuaHelper.SetActive(items[k2].type, true)
                end
                if v2.heShui then
                    LuaHelper.SetActive(items[k2].water, true)
                else
                    LuaHelper.SetActive(items[k2].water, false)
                end
            end
        end
        uiutil.UpdateSprites(scripts, images, uiutil.Tiles)
    end
    LuaHelper.SetDropdownOptionsData(dd_jushu, labels)
end

function ShiSanShuiSmallCalculatePanel.onClickClose(go)
    -- 只关弹窗。游戏内:桌面5秒倒计时继续走,到点统一开下一局,不在这里发3716。
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel")
    if not isInGameSettle and clubId then
        -- 大厅战绩详情:关闭回大厅
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = clubId})
    end
end

function ShiSanShuiSmallCalculatePanel.onSelect(go)
    if dd_jushu.value == lastDropdownValue then
        return
    end
    lastDropdownValue = dd_jushu.value
    txt_jushu.text = dropdownValues[lastDropdownValue + 1]
    if recordmsg and recordmsg[lastDropdownValue + 1] then
        local scripts = {}
        local images = {}
        for i = 1, 10 do
            LuaHelper.SetActive(items[i].water, false)
            LuaHelper.SetActive(items[i].pokers3, false)
            for k = 1, 13 do
                LuaHelper.SetActive(items[i].horses[k], false)
            end
            LuaHelper.SetActive(items[i].transform, false)
        end
        print("RESULT=" .. getTableString(recordmsg[lastDropdownValue + 1].RESULT))
        for k2, v2 in pairs(recordmsg[lastDropdownValue + 1].RESULT) do
            items[k2].id.text = v2.userId
            items[k2].name.text = v2.nickName
            uiutil.UpdateRawHead(v2.icon, items[k2].head)
            if v2.totalScore > 0 then
                items[k2].score.text = "<color=#237B1C>+" .. v2.totalScore .. "</color>"
            elseif v2.totalScore < 0 then
                items[k2].score.text = "<color=#FF3C40>" .. v2.totalScore .. "</color>"
            else
                items[k2].score.text = "0"
            end
            local pokserlist = v2.cardInfo1 .. "," .. v2.cardInfo2 .. "," .. v2.cardInfo3
            for k3, v3 in pairs(string.split(pokserlist, ",")) do
                if recordmsg[lastDropdownValue + 1].horseCard == tonumber(v3) then
                    LuaHelper.SetActive(LuaHelper.FindRectTransform(items[k2].pokers[k3].transform, "Image"), true)
                end
                table.insert(scripts, v3)
            end
            for k3, v3 in pairs(items[k2].pokers) do
                table.insert(images, v3)
            end
            LuaHelper.SetActive(items[k2].pokers3, true)
            LuaHelper.SetActive(items[k2].transform, true)
            if v2.speType and v2.speType > 0 then
                uiutil.UpdateSprite(fileImage[v2.speType], items[k2].type, "atlas/shisanshuigame")
                LuaHelper.SetActive(items[k2].type, true)
            else
                LuaHelper.SetActive(items[k2].type, false)
            end
            if v2.heShui then
                LuaHelper.SetActive(items[k2].water, true)
            else
                LuaHelper.SetActive(items[k2].water, false)
            end
        end
        uiutil.UpdateSprites(scripts, images, uiutil.Tiles)
    end
end

function ShiSanShuiSmallCalculatePanel.onRubCard(go)
    cmd_1732.request()
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel")
end

function ShiSanShuiSmallCalculatePanel.InitVideoContent(argTable)
    xpcall(
        function()
            print("argTable=" .. GetTableCode(argTable))
            for k, v in pairs(argTable.msg.list) do
                local www = UnityEngine.WWW(v.videoContent)
                coroutine.www(www)
                if nil ~= www.error and "" ~= www.error then
                    logWarn("url error :" .. v.videoContent)
                end
                print("text=" .. www.text)

                local msg = json.decode(www.text)
                if msg.GAME_CALC and msg.GAME_CALC.RESULT then
                    msg.GAME_CALC.RESULT = json.decode(msg.GAME_CALC.RESULT)
                    v.RESULT = msg.GAME_CALC.RESULT
                end
                print("msg=" .. GetTableCode(msg))
            end
            this.ResultFun(argTable)
        end,
        function()
            print(debug.traceback())
        end
    )
end
