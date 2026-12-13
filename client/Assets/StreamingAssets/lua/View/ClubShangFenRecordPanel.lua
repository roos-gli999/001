---
--- Created by Tool
--- DateTime: 
--- Des: zoushi 
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local userData = require "Common.UserData"
local Cmd_1140 = require "Network.cmd.1140"

local transform;
local gameObject;
local luaBehaviour;

ClubShangFenRecordPanel = {};
local this = ClubShangFenRecordPanel;

local btnClose
local RecordScrollView

local Num_Txt;
local Next_Btn;
local Previous_Btn;

local ScrollViewItem;
local Image_TopShang;
local Image_TopXia;

-------------------------------------------------------------------------------------------
local clubId;
local isUpScore;
local isSubClub;

local pageNo = 1; --通用的
local totalPage = 1; --通用的

--启动事件--
function ClubShangFenRecordPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubShangFenRecordPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(Cmd_1140.cmd, this.Callback1140)
end

function ClubShangFenRecordPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubShangFenRecordPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(Cmd_1140.cmd, this.Callback1140)
end

function ClubShangFenRecordPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button");
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    RecordScrollView = LuaHelper.FindComponent(transform, "ScrollView_Record", "ScrollRect");

    Num_Txt = LuaHelper.FindComponent(transform, "Num_Txt", "Text");
    Next_Btn = LuaHelper.FindComponent(transform, "Next_Btn", "Button");
    listener = UIEventListener.Get(Next_Btn.gameObject)
    listener.onClick = this.NextBtnEvent
    Previous_Btn = LuaHelper.FindComponent(transform, "Previous_Btn", "Button");
    listener = UIEventListener.Get(Previous_Btn.gameObject)
    listener.onClick = this.PreviousBtnEvent

    Image_TopShang = LuaHelper.FindComponent(transform, "Image_TopShang", "Image");
    Image_TopXia = LuaHelper.FindComponent(transform, "Image_TopXia", "Image");

    listener = nil
end

function ClubShangFenRecordPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnClose = nil 
    RecordScrollView = nil 

    ScrollViewItem = {}

    Num_Txt = nil;
    Next_Btn = nil;
    Previous_Btn = nil;

    clubId = nil;
    isUpScore = nil;
    isSubClub = nil;

    pageNo = 1;
    totalPage = 1;

    --logWarn("ClubShangFenRecordPanel.OnDestroy---->>>");
end

function ClubShangFenRecordPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil and (argTable.clubId ~= nil) and (argTable.isUpScore ~= nil)  then
        clubId = argTable.clubId
        isUpScore = argTable.isUpScore
        if nil ~= argTable.isSubClub then
            isSubClub = argTable.isSubClub
        end
        UnityEditorLog("isSubClub:"..tostring(isSubClub))
        Cmd_1140.request(2,argTable.clubId,argTable.isUpScore,0,isSubClub)
        if 0 == isUpScore then
            LuaHelper.SetActive(Image_TopShang,true)
            LuaHelper.SetActive(Image_TopXia,false)
        elseif 1 == isUpScore then
            LuaHelper.SetActive(Image_TopShang,false)
            LuaHelper.SetActive(Image_TopXia,true)
        else
            LuaHelper.SetActive(Image_TopShang,false)
            LuaHelper.SetActive(Image_TopXia,false)
        end
    end
end

function ClubShangFenRecordPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"ClubShangFenRecordPanel")

    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubShangFenRecordPanel.Callback1140(msg)
    UnityEditorLog("------------------------------1140----->>:" .. getTableString(msg))
    if msg.code ~= 0 then
        return
    end
    pageNo = msg.pageNo or 0
    totalPage = msg.totalPage or 0
    Num_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
    local recordList = msg.recordList or {}
    this.SetScrollViewData(RecordScrollView, recordList, this.ShangScrollView)
end


function ClubShangFenRecordPanel.SetScrollViewData(go, data, fun)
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

function ClubShangFenRecordPanel.ShangScrollView(go, data)
    --modifyInfo :  long 修改的额度
    --beanId :   int  修改的玩家
    --toUserName：String  修改玩家的名字
    --modifyUserId  ： 操作人 int
    --modifyNickName ： 操作人的名字 string
    --modifyTime  :  操作时间 String
    --beforeModify  :  long  修改前的额度
    local textTime = LuaHelper.FindComponent(go.transform,"Text_Time","Text");
    local textCaoZuo = LuaHelper.FindComponent(go.transform,"Text_CaoZuo","Text");
    local textCaoZuoID = LuaHelper.FindComponent(go.transform,"Text_CaoZuoID","Text");
    local textShenQing = LuaHelper.FindComponent(go.transform,"Text_ShenQing","Text");
    local textShenQingID = LuaHelper.FindComponent(go.transform,"Text_ShenQingID","Text");
    local textNum = LuaHelper.FindComponent(go.transform,"Text_Num","Text");
    local textYuE = LuaHelper.FindComponent(go.transform,"Text_YuE","Text");

    ----------------------------------------------------------------------------------------
    if nil ~= data then
        textTime.text = os.date("%m/%d  %H:%M:%S",(tonumber(data.modifyTime)/1000))
        textCaoZuo.text = tostring(data.modifyNickName)
        textCaoZuoID.text = tostring(data.modifyUserId)
        textShenQing.text = tostring(data.toUserName)
        textShenQingID.text = tostring(data.beanId)
        textNum.text = tostring(data.modifyInfo)
        textYuE.text = tostring(data.afterModify)
    end
    LuaHelper.SetActive(go, true)
end

function ClubShangFenRecordPanel.NextBtnEvent(go)
    if pageNo < totalPage then
        --Cmd_1301.request(clubId, pageNo + 1)
        Cmd_1140.request(2, clubId, isUpScore,pageNo + 1,isSubClub)
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubShangFenRecordPanel.PreviousBtnEvent(go)
    if pageNo > 0 then
        --Cmd_1301.request(clubId, pageNo - 1)
        Cmd_1140.request(2, clubId, isUpScore,pageNo - 1,isSubClub)
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end


