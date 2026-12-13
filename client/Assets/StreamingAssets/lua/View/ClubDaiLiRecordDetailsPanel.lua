---
--- Created by Tool
--- DateTime:
--- Des: daili
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local userData = require "Common.UserData"
local Cmd_1141 = require "Network.cmd.1141"
local Cmd_1142 = require "Network.cmd.1142"
local Cmd_1143 = require "Network.cmd.1143"
local cmd_1162 = require "Network.cmd.1162"

local transform;
local gameObject;
local luaBehaviour;

ClubDaiLiRecordDetailsPanel = {};
local this = ClubDaiLiRecordDetailsPanel;

local btnClose
local toggleTuiJian
local toggleFanYong
local toggleTiQu
local tuijianScrollView
local fanyongScrollView
local tiquScrollView
local textZongFanYong
local textKeTiQu
local btnTiQu
local imageTiQu
local inputTiQuNum
local btnY
local btnN


local ScrollViewItem;
local clubId
local canExtract
local totalFund
local totalRebate7d

--启动事件--
function ClubDaiLiRecordDetailsPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubDaiLiRecordDetailsPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(Cmd_1141.cmd, this.Callback1141)
    Event.AddListener(Cmd_1142.cmd, this.Callback1142)
    Event.AddListener(Cmd_1143.cmd, this.Callback1143)
    Event.AddListener(cmd_1162.cmd, this.Callback1162)
end

function ClubDaiLiRecordDetailsPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubDaiLiRecordDetailsPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(Cmd_1141.cmd, this.Callback1141)
    Event.RemoveListener(Cmd_1142.cmd, this.Callback1142)
    Event.RemoveListener(Cmd_1143.cmd, this.Callback1143)
    Event.RemoveListener(cmd_1162.cmd, this.Callback1162)
end

function ClubDaiLiRecordDetailsPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button");
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    toggleTuiJian = LuaHelper.FindComponent(transform,"Image_Group/Toggle_TuiJian","Toggle")
    toggleTuiJian.onValueChanged:AddListener(this.OnValueChangedView)
    toggleFanYong = LuaHelper.FindComponent(transform,"Image_Group/Toggle_FanYong","Toggle")
    toggleFanYong.onValueChanged:AddListener(this.OnValueChangedView)
    toggleTiQu = LuaHelper.FindComponent(transform,"Image_Group/Toggle_TiQu","Toggle")
    toggleTiQu.onValueChanged:AddListener(this.OnValueChangedView)

    tuijianScrollView = LuaHelper.FindComponent(transform, "ScrollView_TuiJian", "ScrollRect");
    fanyongScrollView = LuaHelper.FindComponent(transform, "ScrollView_FanYong", "ScrollRect");
    tiquScrollView = LuaHelper.FindComponent(transform, "ScrollView_TiQu", "ScrollRect");

    textZongFanYong = LuaHelper.FindComponent(transform, "Image_Down/Text_ZongFanYong", "Text")
    textKeTiQu = LuaHelper.FindComponent(transform, "Image_Down/Text_KeTiQu", "Text")

    btnTiQu = LuaHelper.FindComponent(transform, "Image_Down/Button_TiQu", "Button");
    listener = UIEventListener.Get(btnTiQu.gameObject)
    listener.onClick = this.OnClickTiQu

    imageTiQu = LuaHelper.FindComponent(transform, "Image_TiQu", "Image")

    inputTiQuNum = LuaHelper.FindComponent(transform, "Image_TiQu/InputField_Num", "InputField")

    btnY = LuaHelper.FindComponent(transform, "Image_TiQu/Button_Y", "Button");
    listener = UIEventListener.Get(btnY.gameObject)
    listener.onClick = this.OnClickY

    btnN = LuaHelper.FindComponent(transform, "Image_TiQu/Button_N", "Button");
    listener = UIEventListener.Get(btnN.gameObject)
    listener.onClick = this.OnClickN

    listener = nil

    -- 提取功能已下线：隐藏提取按钮、可提取文字、提取弹窗
    LuaHelper.SetActive(btnTiQu, false)
    LuaHelper.SetActive(textKeTiQu, false)
    LuaHelper.SetActive(imageTiQu, false)

    -- 提取tab文案「提取记录」改为「返佣统计」
    local labelTiQu = LuaHelper.FindComponent(transform, "Image_Group/Toggle_TiQu/Label (1)", "Text")
    if labelTiQu ~= nil then
        labelTiQu.text = "返佣统计"
    end

    -- 「返佣统计」借用返佣纪录的5列表格（Item + 表头）到提取tab
    this.InitTiQuRebateStat()
end

-- 借用返佣纪录(5列)的Item与表头到「返佣统计」tab，并改表头文字为 玩家/日期/星期/返佣/当日笔数
-- 注意：全部判空，任一步失败都不抛异常，避免 Init 被 PanelManager 的 try-catch 吞掉后列表渲染失效
function ClubDaiLiRecordDetailsPanel.InitTiQuRebateStat()
    -- 隐藏提取tab原来的6列Item（改由返佣纪录的5列Item渲染）
    local tiquContent = tiquScrollView ~= nil and tiquScrollView.transform:Find("Viewport/Content") or nil
    if tiquContent ~= nil then
        local tiquOldItem = tiquContent:Find("Item")
        if tiquOldItem ~= nil then
            LuaHelper.SetActive(tiquOldItem.gameObject, false)
        end
    end

    -- 表头：克隆返佣纪录的5列表头，隐藏提取tab原来的6列表头，并改列名
    local fanYongTop = fanyongScrollView ~= nil and fanyongScrollView.transform:Find("Top") or nil
    local tiquTop = tiquScrollView ~= nil and tiquScrollView.transform:Find("Top") or nil
    if fanYongTop ~= nil and tiquTop ~= nil and tiquScrollView ~= nil then
        local newTop = LuaHelper.CloneRectTransform(fanYongTop, tiquScrollView.transform)
        if newTop ~= nil then
            LuaHelper.SetActive(tiquTop.gameObject, false)
            local labels = {
                {"Text_wanjia", "玩家"},
                {"Text_shangzhuangshijian", "日期"},
                {"Text_zongshangzhuang", "星期"},
                {"Text_zongchoushui", "返佣"},
                {"Text_zongfanyong", "当日笔数"},
            }
            for _, kv in ipairs(labels) do
                local t = LuaHelper.FindComponent(newTop.transform, kv[1], "Text")
                if t ~= nil then
                    t.text = kv[2]
                end
            end
        end
    end
end

function ClubDaiLiRecordDetailsPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnClose = nil
    toggleTuiJian = nil
    toggleFanYong = nil
    toggleTiQu = nil
    tuijianScrollView = nil
    fanyongScrollView = nil
    tiquScrollView = nil
    textZongFanYong = nil
    textKeTiQu = nil
    btnTiQu = nil
    imageTiQu = nil
    inputTiQuNum = nil
    btnY = nil
    btnN = nil

    ScrollViewItem = {}
    clubId = nil
    canExtract = nil
    totalFund = nil
    totalRebate7d = nil
    --logWarn("ClubDaiLiRecordDetailsPanel.OnDestroy---->>>");
end

function ClubDaiLiRecordDetailsPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil and argTable.clubId ~= nil then
        clubId = argTable.clubId
        Cmd_1143.request(argTable.clubId)
        Cmd_1142.request(argTable.clubId)
        cmd_1162.request(argTable.clubId,argTable.toUserId)
        --if argTable.tuijianArr ~= nil then
        --    this.SetScrollViewData(tuijianScrollView,argTable.tuijianArr,this.SetTuiJianScrollView)
        --end
        --if argTable.zongfanyong ~= nil then
        --    textZongFanYong.text = "总返佣:" .. argTable.zongfanyong
        --end
        --if argTable.ketiqu ~= nil then
        --    canExtract = tonumber(argTable.ketiqu)
        --    textKeTiQu.text = "可提取:" .. argTable.ketiqu
        --end
        --if userData.ID == argTable.dailiID then
        --    LuaHelper.SetActive(btnTiQu,true)
        --else
        --    LuaHelper.SetActive(btnTiQu,false)
        --end
        -- 提取功能已下线，提取按钮恒隐藏
        LuaHelper.SetActive(btnTiQu,false)
    end
end

function ClubDaiLiRecordDetailsPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"ClubDaiLiRecordDetailsPanel")
end

function ClubDaiLiRecordDetailsPanel.OnClickTiQu(go)
    LuaHelper.SetActive(imageTiQu,true)
end

function ClubDaiLiRecordDetailsPanel.OnClickY(go)
    if inputTiQuNum.text ~= nil and inputTiQuNum.text ~= "" then
        local numTQ = tonumber(inputTiQuNum.text)
        if numTQ > 0 and numTQ <= canExtract then
            Cmd_1141.request(clubId,numTQ)
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="输入错误"})
        end
    end
end

function ClubDaiLiRecordDetailsPanel.OnClickN(go)
    LuaHelper.SetActive(imageTiQu,false)
end


function ClubDaiLiRecordDetailsPanel.OnValueChangedView(go)
    --if toggleTuiJian.isOn == true then
    --    LuaHelper.SetActive(tuijianScrollView,true)
    --    LuaHelper.SetActive(fanyongScrollView,false)
    --    LuaHelper.SetActive(tiquScrollView,false)
    --elseif toggleFanYong.isOn == true then
    --    LuaHelper.SetActive(tuijianScrollView,false)
    --    LuaHelper.SetActive(fanyongScrollView,true)
    --    LuaHelper.SetActive(tiquScrollView,false)
    --elseif toggleTiQu.isOn == true then
    --    LuaHelper.SetActive(tuijianScrollView,false)
    --    LuaHelper.SetActive(fanyongScrollView,false)
    --    LuaHelper.SetActive(tiquScrollView,true)
    --end
    if toggleFanYong.isOn == true then
        LuaHelper.SetActive(tuijianScrollView,false)
        LuaHelper.SetActive(fanyongScrollView,true)
        LuaHelper.SetActive(tiquScrollView,false)
        this.UpdateTotalLabel()
    elseif toggleTiQu.isOn == true then
        LuaHelper.SetActive(tuijianScrollView,false)
        LuaHelper.SetActive(fanyongScrollView,false)
        LuaHelper.SetActive(tiquScrollView,true)
        this.UpdateTotalLabel()
    end
end

-- 底部返佣文案按当前 tab 切换：返佣纪录→总返佣，返佣统计→近7天总返佣
function ClubDaiLiRecordDetailsPanel.UpdateTotalLabel()
    if textZongFanYong == nil then
        return
    end
    if toggleTiQu ~= nil and toggleTiQu.isOn then
        textZongFanYong.text = "近7天总返佣:" .. tostring(totalRebate7d or 0)
    else
        textZongFanYong.text = "总返佣:" .. tostring(totalFund or 0)
    end
end

function ClubDaiLiRecordDetailsPanel.Callback1143(msg)
    UnityEditorLog("------------------------------1143----->>:" .. getTableString(msg))
    if msg.code ~= 0 then
        return
    end
    this.SetScrollViewData(fanyongScrollView,msg.clubRecommendList,this.SetFanYongScrollView)
end

function ClubDaiLiRecordDetailsPanel.Callback1162(msg)
    UnityEditorLog("------------------------------1162----->>:" .. getTableString(msg))
    if msg.code ~= 0 then
        return
    end

    totalFund = tonumber(tostring(msg.totalFund))
    canExtract = tonumber(tostring(msg.fund))
    -- 可提取文字已隐藏；底部返佣文案按当前 tab 切换
    this.UpdateTotalLabel()

end

function ClubDaiLiRecordDetailsPanel.Callback1141(msg)
    UnityEditorLog("------------------------------1141----->>:" .. getTableString(msg))
    LuaHelper.SetActive(imageTiQu,false)
    if msg.code ~= 0 then
        return
    end
    Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="提取成功"})
    --canExtract = tonumber(tostring(msg.canExtract))
    --textKeTiQu.text = "可提取:" .. tostring(msg.canExtract)
    Cmd_1142.request(clubId)
    cmd_1162.request(clubId)
end

function ClubDaiLiRecordDetailsPanel.Callback1142(msg)
    UnityEditorLog("------------------------------1142----->>:" .. getTableString(msg))
    if msg.code ~= 0 then
        return
    end

    totalRebate7d = tonumber(tostring(msg.totalRebate7d))
    this.SetTiQuRebateStat(msg.dailyRebate)
    this.UpdateTotalLabel()
end

function ClubDaiLiRecordDetailsPanel.SetScrollViewData(go, data, fun)
    if ScrollViewItem == nil then
        ScrollViewItem = {}
    end
    local name = go.name
    if ScrollViewItem[name] == nil then
        ScrollViewItem[name] = {}
    end
    local Item = go.transform:Find("Viewport/Content/Item")
    local Content = go.transform:Find("Viewport/Content")
    if Item ~= nil then
        local count = #data
        if #ScrollViewItem[name] >= count then
            for i = #ScrollViewItem[name], 1, -1 do
                LuaHelper.SetActive(ScrollViewItem[name][i], false);
            end
        else
            for i = (#ScrollViewItem[name]) + 1, count do
                local obj = LuaHelper.CloneRectTransform(Item, Content);
                table.insert(ScrollViewItem[name], obj)
            end
        end
        if count > 0 then
            for i = 1, count do
                fun(ScrollViewItem[name][i], data[i])
            end
        end
    else
        UnityEditorLog("SetScrollViewData Item 为空")
    end
end

function ClubDaiLiRecordDetailsPanel.SetTuiJianScrollView(go, data)
    local imageTuiJianHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    local textTuiJianName = LuaHelper.FindComponent(go.transform,"Text_Name","Text");
    local textTuiJianID = LuaHelper.FindComponent(go.transform,"Text_ID","Text");
    local textTuiJianZSZ = LuaHelper.FindComponent(go.transform,"Text_zongshangzhuang","Text");
    local textTuiJianZCS = LuaHelper.FindComponent(go.transform,"Text_zongchoushui","Text");
    local textTuiJianZFY = LuaHelper.FindComponent(go.transform,"Text_zongfanyong","Text");
    ----------------------------------------------------------------------------------------
    if nil ~= data then
        uiUtils.UpdateRawHead(data.head, imageTuiJianHead)
        textTuiJianName.text = tostring(data.nickName)
        textTuiJianID.text = "ID:" .. tostring(data.player_id)
        textTuiJianZSZ.text = tostring(data.upBankerNum)
        textTuiJianZCS.text = tostring(data.waterFee)
        textTuiJianZFY.text = tostring(data.commission)
    end
    LuaHelper.SetActive(go, true)
end

function ClubDaiLiRecordDetailsPanel.SetFanYongScrollView(go, data)
    local imageFanYongHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    LuaHelper.SetActive(imageFanYongHead,false)
    local textFanYongName = LuaHelper.FindComponent(go.transform,"Text_Name","Text");
    --local textFanYongID = LuaHelper.FindComponent(go.transform,"Text_ID","Text");
    local textFanYongTime = LuaHelper.FindComponent(go.transform,"Text_Time","Text");
    local textFanYongZSZ = LuaHelper.FindComponent(go.transform,"Text_zongshangzhuang","Text");
    local textFanYongZCS = LuaHelper.FindComponent(go.transform,"Text_zongchoushui","Text");
    local textFanYongZFY = LuaHelper.FindComponent(go.transform,"Text_zongfanyong","Text");
    ----------------------------------------------------------------------------------------
    if nil ~= data then
        textFanYongTime.text = tostring(data.modifyTime) -- 服务器时间字符串，直接显示（与消息通知一致）
        --uiUtils.UpdateRawHead(data.head, imageFanYongHead)
        textFanYongName.text = tostring(data.nickName)
        --textFanYongID.text = "ID:" .. tostring(data.beanId)
        textFanYongZSZ.text = tostring(data.roomId)
        -- 游戏显示中文名,而不是 gameCode(paodekuai 等)
        local gameNameMap = {
            xiapai = "吓牌",
            shisanshui = "十三水",
            baozi = "豹子",
            paodekuai = "跑得快",
            mahjong = "麻将",
        }
        textFanYongZCS.text = gameNameMap[tostring(data.gameCode)] or tostring(data.gameCode)
        textFanYongZFY.text = tostring(data.modifyInfo)
    end
    LuaHelper.SetActive(go, true)
end

-- 填充「返佣统计」5列列表（借用返佣纪录的5列Item模板）
-- 每次渲染时重新取返佣纪录(5列)的Item模板并克隆到提取tab的Content，与 SetScrollViewData 同款，
-- 不再依赖 Init 时缓存的 tiQuItemTemplate（避免 Init 抛异常被吞后列表永远为空）。
function ClubDaiLiRecordDetailsPanel.SetTiQuRebateStat(data)
    if ScrollViewItem == nil then
        ScrollViewItem = {}
    end
    local name = "ScrollView_TiQu"
    if ScrollViewItem[name] == nil then
        ScrollViewItem[name] = {}
    end
    local Item = fanyongScrollView ~= nil and fanyongScrollView.transform:Find("Viewport/Content/Item") or nil
    local Content = tiquScrollView ~= nil and tiquScrollView.transform:Find("Viewport/Content") or nil
    if Item == nil or Content == nil then
        UnityEditorLog("SetTiQuRebateStat Item/Content 为空，无法渲染返佣统计")
        return
    end
    local count = data and #data or 0
    if #ScrollViewItem[name] >= count then
        for i = #ScrollViewItem[name], 1, -1 do
            LuaHelper.SetActive(ScrollViewItem[name][i], false)
        end
    else
        for i = (#ScrollViewItem[name]) + 1, count do
            local obj = LuaHelper.CloneRectTransform(Item, Content)
            table.insert(ScrollViewItem[name], obj)
        end
    end
    if count > 0 then
        for i = 1, count do
            this.SetTiQuScrollView(ScrollViewItem[name][i], data[i])
        end
    end
end

function ClubDaiLiRecordDetailsPanel.SetTiQuScrollView(go, data)
    local imageHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    if imageHead ~= nil then
        LuaHelper.SetActive(imageHead, false)
    end
    local textWanJia = LuaHelper.FindComponent(go.transform, "Text_Name", "Text")
    local textRiQi = LuaHelper.FindComponent(go.transform, "Text_Time", "Text")
    local textXingQi = LuaHelper.FindComponent(go.transform, "Text_zongshangzhuang", "Text")
    local textFanYong = LuaHelper.FindComponent(go.transform, "Text_zongchoushui", "Text")
    local textBiShu = LuaHelper.FindComponent(go.transform, "Text_zongfanyong", "Text")

    ----------------------------------------------------------------------------------------
    if nil ~= data then
        if textWanJia ~= nil then textWanJia.text = tostring(userData.NickName) end
        if textRiQi ~= nil then textRiQi.text = tostring(data.date) end
        if textXingQi ~= nil then textXingQi.text = tostring(data.weekday) end
        if textFanYong ~= nil then textFanYong.text = tostring(data.amount) end
        if textBiShu ~= nil then textBiShu.text = tostring(data.count) end
    end
    LuaHelper.SetActive(go, true)
end


