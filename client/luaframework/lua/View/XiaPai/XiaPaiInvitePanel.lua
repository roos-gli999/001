---
--- Created by Tool
--- DateTime: 
--- Des: 邀请 
---

require "Common.define"
local Event = require "events"
local luaAppConfig = require "Common.LuaAppConfig"
local json = require "cjson"
local userData = require "Common.UserData"

local cmd_1736 = require "Network.cmd.XiaPai.1736"
local cmd_1737 = require "Network.cmd.XiaPai.1737"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local InviteScrollView;

-------------------------------------------------------------------------
local clubId;
local roomId;
local roomToken;
local roomInfo;
local ScrollViewItem = {};

XiaPaiInvitePanel = {};
local this = XiaPaiInvitePanel;


--启动事件--
function XiaPaiInvitePanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiInvitePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1736.cmd, this.CallBack1736)
    Event.AddListener(cmd_1737.cmd, this.CallBack1737)
end

function XiaPaiInvitePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiInvitePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1736.cmd, this.CallBack1736)
    Event.RemoveListener(cmd_1737.cmd, this.CallBack1737)
end

function XiaPaiInvitePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil;
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    listener = UIEventListener.Get(Close_Btn.gameObject)
    listener.onClick = this.CloseBtnEvent

    InviteScrollView = LuaHelper.FindComponent(transform, "InviteScrollView", "ScrollRect")
end

function XiaPaiInvitePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if nil ~= argTable then
        if nil ~= argTable.clubId then
            clubId = argTable.clubId
        end
        if nil ~= argTable.roomId then
            roomId = argTable.roomId
        end
        if nil ~= argTable.roomToken then
            roomToken = argTable.roomToken
        end
        if nil ~= argTable.roomInfo then
            roomInfo = argTable.roomInfo
        end
    end
    -- 通过 WebSocket 拉取俱乐部在线成员（替代原 HTTP Http_coroutine 流程）
    cmd_1736.request()
end

function XiaPaiInvitePanel.OnDestroy()
    transform = nil;
    gameObject = nil;
    luaBehaviour = nil;

    Bg_Btn = nil;
    Close_Btn = nil;
    InviteScrollView = nil;

    clubId=nil;
    roomId=nil;
    roomToken=nil;
    roomInfo=nil;
    ScrollViewItem = {};
    --logWarn("XiaPaiInvitePanel.OnDestroy---->>>");
end

-----------------------------------------------------------------------------------------------
function XiaPaiInvitePanel.SetScrollViewData(go, data, fun)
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
                LuaHelper.SetActive(ScrollViewItem[name][i], false)
            end
        else
            for i = #ScrollViewItem[name]+1, count do
                local obj = LuaHelper.CloneRectTransform(Item,Content)
                table.insert(ScrollViewItem[name], obj)
            end
        end
        if count > 0 then
            for i = 1, count do
                fun(ScrollViewItem[name][i],data[i])
            end
        end
    else
        UnityEditorLog("SetScrollViewData Item 为空")
    end
end

function XiaPaiInvitePanel.InviteScrollView(go, data)
    local Head_RImg = LuaHelper.FindComponent(go.transform,"HeadBg_Img/Mask/Head_RImg", "RawImage")
    local Name_Txt = LuaHelper.FindComponent(go.transform,"Name_Txt","Text")
    local ID_Txt = LuaHelper.FindComponent(go.transform,"ID_Txt","Text")
    local Invite_Btn = LuaHelper.FindComponent(go.transform, "Invite_Btn", "Button")

    if nil ~= data then
        if nil ~= data.userId then
            local fun = function()
                -- 通过 WebSocket 发送邀请（替代原 HTTP Http_coroutine1 流程）
                cmd_1737.request(data.userId)
                LuaHelper.SetActive(Invite_Btn,false)
            end
            local listener = UIEventListener.Get(Invite_Btn.gameObject)
            listener.onClick = fun

            ID_Txt.text = "ID:"..tostring(data.userId)
        end
        if nil ~= data.nickName then
            Name_Txt.text = tostring(data.nickName)
        end
    end
    LuaHelper.SetActive(go, true)
end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiInvitePanel.BgBtnEvent(go)
    UnityEditorLog("XiaPaiInvitePanel.BgBtnEvent(go) 点击")
end

function XiaPaiInvitePanel.CloseBtnEvent(go)
    UnityEditorLog("XiaPaiInvitePanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "XiaPaiInvitePanel")
end

-------------------------------------------------------------------------------------------------
function XiaPaiInvitePanel.CallBack1736(msg)
    UnityEditorLog("XiaPaiInvitePanel.CallBack1736(msg) msg:"..getTableString(msg))
    if 0 == msg.code then
        if nil ~= msg.clubManberInfos then
        --luaEditor-> 1736 listener 获取俱乐部在线成员信息
        --{
        --    code = 0
        --    clubManberInfos =
        --    {
        --        userArr =
        --        {
        --            [1] =
        --            {
        --                userId = 445
        --                nickName = '16'
        --            }
        --        }
        --        clubId = 770308
        --    code = 0
        --    }
        --}
            if nil ~= msg.clubManberInfos.userArr then
                this.SetScrollViewData(InviteScrollView,msg.clubManberInfos.userArr,this.InviteScrollView)
            end
        end
    end
end

function XiaPaiInvitePanel.CallBack1737(msg)
    UnityEditorLog("XiaPaiInvitePanel.CallBack1737(msg) msg:"..getTableString(msg))
    if 0 == msg.code then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "发送邀请成功~"})
    end
end

function XiaPaiInvitePanel.Http_coroutine(clubId,remark)
    Event.Brocast(GameEvent.ShowUI, "WaitingPanel")
    local url = string.format("http://%s:7701/hall.msg.HallGameMessageAction_clubMemberInfo.shtml",luaAppConfig.HallHost)
    local from = WWWForm()
    from:AddField("clubId", clubId)--俱乐部id
    if nil~= remark then
        -- 备注信息
        from:AddField("remark", remark)
    end
    local www = WWW(url, from)
    --local www = WWW(url)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        if (0 == msg.code) then
            --remark = ''
            --clubId = 265210
            --code = 0
            --clubManberInfos =
            --{
            --    [1] =
            --    {
            --        userId = 540590
            --        nickName = 'yeee'
            --    }
            --    [2] =
            --    {
            --    userId = 841053
            --    nickName = '行到水深处'
            --    }
            --}
            if nil ~= msg.clubManberInfos then
                this.SetScrollViewData(InviteScrollView,msg.clubManberInfos,this.InviteScrollView)
            end
        end
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
end

function XiaPaiInvitePanel.Http_coroutine1(clubId,roomId,toUserId,fromUserId,token,fromNickName,fromGameName,remark)
    Event.Brocast(GameEvent.ShowUI, "WaitingPanel")
    local url = string.format("http://%s:7701/hall.msg.HallGameMessageAction_gameInvite.shtml",luaAppConfig.HallHost)
    local from = WWWForm()
    from:AddField("clubId", clubId)--俱乐部id
    from:AddField("roomId", roomId)--房间号
    from:AddField("toUserId", toUserId)--要邀请的成员
    from:AddField("fromUserId", fromUserId)-- 发起邀请的玩家
    if nil~= token then
        --必传房间令牌
        from:AddField("token", token)
    end
    if nil~= fromNickName then
        --发起邀请的玩家昵称
        from:AddField("fromNickName", fromNickName)
    end
    if nil~= fromGameName then
        --发起邀请游戏名
        from:AddField("fromGameName", fromGameName)
    end
    if nil~= remark then
        -- 备注信息
        from:AddField("remark", remark)
    end
    local www = WWW(url, from)
    --local www = WWW(url)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        if (0 == msg.code) then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "发送邀请成功~"})
        end
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
end