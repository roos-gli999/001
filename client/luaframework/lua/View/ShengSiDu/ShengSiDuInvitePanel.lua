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

ShengSiDuInvitePanel = {}
local this = ShengSiDuInvitePanel

--启动事件--
function ShengSiDuInvitePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
end

function ShengSiDuInvitePanel.OnEnableView()
end

function ShengSiDuInvitePanel.Start()
end

function ShengSiDuInvitePanel.OnDisableView()
end

function ShengSiDuInvitePanel.InitPanel()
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

function ShengSiDuInvitePanel.ShowViewByArgs(argTable)
    if argTable then
        clubId = argTable.clubId
        roomId = argTable.roomId
        token = argTable.token
        roomInfo = argTable.roomInfo
        print("argTable=" .. getTableString(argTable))
        coroutine.start(this.initPlayers,clubId)
    end
end

function ShengSiDuInvitePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    Bg_Btn = nil
    Close_Btn = nil
    InviteScrollView = nil
    ScrollViewItem = {}
end

-----------------------------------------------------------------------------------------------
function ShengSiDuInvitePanel.initPlayers(p_clubId,p_remark)
    local url = string.format("http://%s:7701/hall.msg.HallGameMessageAction_clubMemberInfo.shtml", appconfig.HallHost)
    local from = WWWForm()
    from:AddField("clubId", p_clubId)
    if p_remark then
        from:AddField("remark", p_remark)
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
function ShengSiDuInvitePanel.SetScrollViewData(go, data, fun)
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

function ShengSiDuInvitePanel.InviteScrollView(go, data)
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
                    tostring(userData.NickName).."(跑得快:"..roomId..")",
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

function ShengSiDuInvitePanel.InvitePlayer(
    p_clubId,
    p_roomId,
    p_toUserId,
    p_fromUserId,
    p_token,
    p_fromNickName,
    p_fromGameName,
    p_remark,
    callFun)
    local url = string.format("http://%s:7701/hall.msg.HallGameMessageAction_gameInvite.shtml", appconfig.HallHost)
    local from = WWWForm()
    from:AddField("clubId", p_clubId)
    from:AddField("roomId", p_roomId)
    from:AddField("toUserId", p_toUserId)
    from:AddField("fromUserId", p_fromUserId)
    if p_token then
        from:AddField("token", p_token)
    end
    if p_fromNickName then
        from:AddField("fromNickName", p_fromNickName)
    end
    if p_fromGameName then
        from:AddField("fromGameName", p_fromGameName)
    end
    if p_remark then
        from:AddField("remark", p_remark)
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

function ShengSiDuInvitePanel.BgBtnEvent(go)
    UnityEditorLog("ShengSiDuInvitePanel.BgBtnEvent(go) 点击")
end

function ShengSiDuInvitePanel.CloseBtnEvent(go)
    UnityEditorLog("ShengSiDuInvitePanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuInvitePanel")
end

-------------------------------------------------------------------------------------------------
