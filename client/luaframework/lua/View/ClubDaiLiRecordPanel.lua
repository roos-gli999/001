---
--- Created by Tool
--- DateTime: 
--- Des: daili 
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local userData = require "Common.UserData"
local Cmd_1133 = require "Network.cmd.1133"
local json = require "cjson"
local luaAppConfig = require "Common.LuaAppConfig"

local transform;
local gameObject;
local luaBehaviour;

ClubDaiLiRecordPanel = {};
local this = ClubDaiLiRecordPanel;

local btnClose
local RecordScrollView
local Total_Txt;


local ScrollViewItem;
local index;
local clubId
--启动事件--
function ClubDaiLiRecordPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubDaiLiRecordPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(Cmd_1133.cmd, this.Callback1133)
end

function ClubDaiLiRecordPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubDaiLiRecordPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(Cmd_1133.cmd, this.Callback1133)
end

function ClubDaiLiRecordPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button");
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    RecordScrollView = LuaHelper.FindComponent(transform, "ScrollView_Record", "ScrollRect");

    Total_Txt = LuaHelper.FindComponent(transform, "Total_Txt", "Text");

    listener = nil
end

function ClubDaiLiRecordPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnClose = nil 
    RecordScrollView = nil
    Total_Txt = nil

    ScrollViewItem = {}
    index = nil 
    clubId = nil 
    --logWarn("ClubDaiLiRecordPanel.OnDestroy---->>>");
end

function ClubDaiLiRecordPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil and argTable.clubId ~= nil then 
        --Cmd_1133.request(argTable.clubId)
        coroutine.start(this.Http_coroutine1,argTable.clubId,userData.ID)
        clubId = argTable.clubId
    end
end

function ClubDaiLiRecordPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"ClubDaiLiRecordPanel")
end

function ClubDaiLiRecordPanel.Callback1133(msg)
    UnityEditorLog("------------------------------1133----->>:" .. getTableString(msg))
    if msg.code ~= 0 then
        return 
    end
    index = 0
    this.SetScrollViewData(RecordScrollView,msg.clubProxyWaterList,this.ShangScrollView)

    if (nil ~= msg.totalProfit) and (nil ~= msg.notExtract)and (nil ~= msg.totalCommission)and (nil ~= msg.totalWaterFee)and (nil ~= msg.totalExtract) then
        local str = "俱乐部总计   盈利：%d   总抽水：%d   总返佣：%d   总抽取：%d   未提取：%d"
        Total_Txt.text = string.format(str, tonumber(tostring(msg.totalProfit)), tonumber(tostring(msg.totalWaterFee)), tonumber(tostring(msg.totalCommission)), tonumber(tostring(msg.totalExtract)), tonumber(tostring(msg.notExtract)))
    else
        Total_Txt.text = ""
    end
end


function ClubDaiLiRecordPanel.SetScrollViewData(go, data, fun)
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

function ClubDaiLiRecordPanel.ShangScrollView(go, data)

    local imageHead = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    local textName = LuaHelper.FindComponent(go.transform,"Text_Name","Text");
    local textID = LuaHelper.FindComponent(go.transform,"Text_ID","Text");
    local textIndex = LuaHelper.FindComponent(go.transform,"Text_Index","Text");
    local btnCheck = LuaHelper.FindComponent(go.transform, "Button_Check", "Button")
    local texts = {}
    for i=1,5 do
        local temp = {} 
        temp.textInfo = LuaHelper.FindComponent(go.transform, string.format("Text_%d", i), "Text");
        table.insert(texts,temp)
    end

    index = index + 1
    ----------------------------------------------------------------------------------------
    if nil ~= data then

        uiUtils.UpdateRawHead(data.head, imageHead)
        textName.text = tostring(data.nickName)
        textID.text = "ID:" .. tostring(data.beanId)

        texts[1].textInfo.text = tostring(data.count)
        texts[2].textInfo.text = tostring(data.applyBankerTotalNum)
        texts[3].textInfo.text = tostring(data.totalWaterFee)
        texts[4].textInfo.text = tostring(data.totalCommissino)
        texts[5].textInfo.text = tostring(data.totalExtract)
        textIndex.text = index

        local fun = function()
            local tbl = {}
            tbl.clubId = clubId
            tbl.dailiID = tonumber(data.beanId)
            tbl.zongfanyong = tostring(data.totalCommissino)
            tbl.ketiqu = tostring(data.canExtract)
            tbl.tuijianArr = data.suborArr
            Event.Brocast(GameEvent.ShowUI,"ClubDaiLiRecordDetailsPanel",tbl)
            this.OnClickClose()
        end
        listener = UIEventListener.Get(btnCheck.gameObject)
        listener.onClick = fun

    end
    LuaHelper.SetActive(go, true)
end

function ClubDaiLiRecordPanel.Http_coroutine1(clubId,userId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=5})
    local url = string.format("http://%s:7701/hall.club.ClubProxyRecordHandler_proxyRecord.shtml",luaAppConfig.HallHost)
    print(url)
    local from = WWWForm()
    from:AddField("clubId", clubId)
    from:AddField("userId", userId)
    local www = WWW(url,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
         UnityEditorLog("WWW msg:"..getTableString(msg))
        --print(string.format("----msg---->:%s",getTableString(msg)))
        if msg.code == 0 then
            if (nil ~= msg.clubProxyWaterList) then
                msg.clubProxyWaterList = json.decode(msg.clubProxyWaterList)
                index = 0
                this.SetScrollViewData(RecordScrollView,msg.clubProxyWaterList,this.ShangScrollView)
            end

            if (nil ~= msg.totalProfit) and (nil ~= msg.notExtract)and (nil ~= msg.totalCommission)and (nil ~= msg.totalWaterFee)and (nil ~= msg.totalExtract) then
                local str = "俱乐部总计   盈利：%d   总抽水：%d   总返佣：%d   总抽取：%d   未提取：%d"
                Total_Txt.text = string.format(str, tonumber(tostring(msg.totalProfit)), tonumber(tostring(msg.totalWaterFee)), tonumber(tostring(msg.totalCommission)), tonumber(tostring(msg.totalExtract)), tonumber(tostring(msg.notExtract)))
            else
                Total_Txt.text = ""
            end
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="俱乐部代理总览失败"})
        end
        if IsPanelActive("WaitingPanel") then
            Event.Brocast(GameEvent.CloseUI,"WaitingPanel")
        end
    end
end



