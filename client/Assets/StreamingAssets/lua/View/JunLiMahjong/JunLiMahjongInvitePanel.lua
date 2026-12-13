---
--- Created by Tool
--- DateTime:
--- Des: 邀请
---

require "Common.define"
local Event = require "events"
local appconfig = require "Common.LuaAppConfig"
local json = require "cjson"
local userData = require "Common.UserData"
local errDefine = require "Common.ErrDefine"

local transform
local gameObject
local luaBehaviour

local Bg_Btn
local Close_Btn
local InviteScrollView

-------------------------------------------------------------------------
--local clubId;
local ScrollViewItem = {}

local clubId
local roomId
local token
local roomInfo
--local sxe

JunLiMahjongInvitePanel = {}
local this = JunLiMahjongInvitePanel

--启动事件--
function JunLiMahjongInvitePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongInvitePanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function JunLiMahjongInvitePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongInvitePanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function JunLiMahjongInvitePanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    listener = UIEventListener.Get(Close_Btn.gameObject)
    listener.onClick = this.CloseBtnEvent

    InviteScrollView = LuaHelper.FindComponent(transform, "InviteScrollView", "ScrollRect")
end

function JunLiMahjongInvitePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    --if nil ~= argTable then
    --    if nil ~= argTable.clubId then
    --        --clubId = argTable.clubId
    --        cmd_1425.request()
    --    end
    --end
    --cmd_1425.request()
    if argTable then
        clubId = argTable.clubId
        roomId = argTable.roomId
        token = argTable.token
        roomInfo = argTable.roomInfo
        if nil ~= argTable.sxe then
            roomInfo = tostring(roomInfo).."_false"
        end
        --sxe = argTable.sxe
        print("argTable=" .. getTableString(argTable))
        coroutine.start(this.initPlayers, clubId)
    end
end

function JunLiMahjongInvitePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    Bg_Btn = nil
    Close_Btn = nil
    InviteScrollView = nil

    --clubId=nil;
    ScrollViewItem = {}

    clubId = nil;
    roomId = nil;
    token = nil;
    roomInfo = nil;
    --sxe = nil;
    --logWarn("JunLiMahjongInvitePanel.OnDestroy---->>>");
end

-----------------------------------------------------------------------------------------------
function JunLiMahjongInvitePanel.initPlayers(clubId, remark)
    local url = string.format("http://%s:7701/hall.msg.HallGameMessageAction_clubMemberInfo.shtml", appconfig.HallHost)
    local from = WWWForm()
    from:AddField("clubId", clubId)
    if remark then
        from:AddField("remark", remark)
    end
    local www = WWW(url, from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        print("error,url=" .. url)
        return
    end
    print(www.text)
    local msg = json.decode(www.text)
    if 0 == msg.code then
        if nil ~= msg.clubManberInfos then
            this.SetScrollViewData(InviteScrollView, msg.clubManberInfos, this.InviteScrollView)
        end
    end
end
function JunLiMahjongInvitePanel.SetScrollViewData(go, data, fun)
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
            for i = #ScrollViewItem[name] + 1, count do
                local obj = LuaHelper.CloneRectTransform(Item, Content)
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

function JunLiMahjongInvitePanel.InviteScrollView(go, data)
    local Head_RImg = LuaHelper.FindComponent(go.transform, "HeadBg_Img/Mask/Head_RImg", "RawImage")
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local ID_Txt = LuaHelper.FindComponent(go.transform, "ID_Txt", "Text")
    local Invite_Btn = LuaHelper.FindComponent(go.transform, "Invite_Btn", "Button")

    if nil ~= data then
        if nil ~= data.userId then
            local fun = function()
                local successfun = function()
                    LuaHelper.SetActive(Invite_Btn, false)
                end
                coroutine.start(
                    this.InvitePlayer,
                    data.myClubId,
                    roomId,
                    data.userId,
                    userData.ID,
                    token,
                    tostring(userData.NickName).."(麻将:"..roomId..")",
                    nil,
                    roomInfo,
                    successfun
                )
            end
            local listener = UIEventListener.Get(Invite_Btn.gameObject)
            listener.onClick = fun

            ID_Txt.text = "ID:" .. tostring(data.userId)
        end
        if nil ~= data.nickName then
            Name_Txt.text = tostring(data.nickName)
        end
    end
    LuaHelper.SetActive(go, true)
end

function JunLiMahjongInvitePanel.InvitePlayer(
    clubId,
    roomId,
    toUserId,
    fromUserId,
    token,
    fromNickName,
    fromGameName,
    remark,
    callFun)
    local url = string.format("http://%s:7701/hall.msg.HallGameMessageAction_gameInvite.shtml", appconfig.HallHost)
    local from = WWWForm()
    from:AddField("clubId", clubId)
    from:AddField("roomId", roomId)
    from:AddField("toUserId", toUserId)
    from:AddField("fromUserId", fromUserId)
    if token then
        from:AddField("token", token)
    end
    if fromNickName then
        from:AddField("fromNickName", fromNickName)
    end
    if fromGameName then
        from:AddField("fromGameName", fromGameName)
    end
    if remark then
        from:AddField("remark", remark)
    end
    local www = WWW(url, from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        print("error,url=" .. url)
        return
    end
    print(www.text)
    local msg = json.decode(www.text)
    if msg.code then
        if msg.code == 0 and callFun then
            callFun()
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = errDefine.idToContent(msg.code)})
        end
    end
end

-----------------------------------------点击事件------------------------------------------------

function JunLiMahjongInvitePanel.BgBtnEvent(go)
    UnityEditorLog("JunLiMahjongInvitePanel.BgBtnEvent(go) 点击")
end

function JunLiMahjongInvitePanel.CloseBtnEvent(go)
    UnityEditorLog("JunLiMahjongInvitePanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "JunLiMahjongInvitePanel")
end

-------------------------------------------------------------------------------------------------
