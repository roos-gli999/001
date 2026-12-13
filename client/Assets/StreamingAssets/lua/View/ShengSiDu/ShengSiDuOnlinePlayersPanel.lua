---
--- Created by Tool
--- DateTime:
--- Des: 在线玩家
---

require "Common.define"
local Event = require "events"
local config = require "Common.LuaAppConfig"
local json = require "cjson"
local userData = require "Common.UserData"

local transform
local gameObject
local luaBehaviour

ShengSiDuOnlinePlayersPanel = {}
local this = ShengSiDuOnlinePlayersPanel

local Bg_Btn
local Close_Btn
local InviteScrollView

local ScrollViewItem = {}
local clubId
local roomId

--启动事件--
function ShengSiDuOnlinePlayersPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuOnlinePlayersPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuOnlinePlayersPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuOnlinePlayersPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuOnlinePlayersPanel.InitPanel()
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

function ShengSiDuOnlinePlayersPanel.ShowViewByArgs(argTable)
    if argTable and argTable.clubId then
        clubId = argTable.clubId
        roomId = argTable.roomId
        coroutine.start(this.getOnlinePlayer, argTable.clubId)
    end
end

function ShengSiDuOnlinePlayersPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShengSiDuOnlinePlayersPanel.OnDestroy---->>>");
    Bg_Btn = nil
    Close_Btn = nil
    InviteScrollView = nil

    --clubId=nil;
    ScrollViewItem = {}
    clubId = nil
    roomId = nil
end

function ShengSiDuOnlinePlayersPanel.BgBtnEvent(go)
    UnityEditorLog("ShengSiDuOnlinePlayersPanel.BgBtnEvent(go) 点击")
end

function ShengSiDuOnlinePlayersPanel.CloseBtnEvent(go)
    UnityEditorLog("ShengSiDuOnlinePlayersPanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuOnlinePlayersPanel")
end

function ShengSiDuOnlinePlayersPanel.getOnlinePlayer(clubId, remark)
    local url =
        string.format("%s:%s/hall.msg.HallGameMessageAction_clubMemberInfo.shtml", config.HallHost, config.HttpPort)
    local from = WWWForm()
    from:AddField("clubId", clubId)
    if remark then
        from:AddField("remark", remark)
    end
    local www = WWW(url, from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        logWarn("url error :" .. url)
    else
        print("www=" .. www.text)
        local msg = json.decode(www.text)
        if msg.code == 0 then
            -- msg.clubManberInfos = json.decode(msg.clubManberInfos)
            this.SetScrollViewData(InviteScrollView, msg.clubManberInfos, this.InviteScrollView)
        end
    end
end

function ShengSiDuOnlinePlayersPanel.SetScrollViewData(go, data, fun)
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

function ShengSiDuOnlinePlayersPanel.InviteScrollView(go, data)
    local Head_RImg = LuaHelper.FindComponent(go.transform, "HeadBg_Img/Mask/Head_RImg", "RawImage")
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local ID_Txt = LuaHelper.FindComponent(go.transform, "ID_Txt", "Text")
    local Invite_Btn = LuaHelper.FindComponent(go.transform, "Invite_Btn", "Button")

    if nil ~= data then
        if nil ~= data.userId then
            local fun = function()
                coroutine.start(this.InvitePlayer, data.userId)
                LuaHelper.SetActive(Invite_Btn, false)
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

function ShengSiDuOnlinePlayersPanel.InvitePlayer(toUserId, token, fromNickName, fromGameName, remark)
    local url = string.format("%s:%s/hall.msg.HallGameMessageAction_gameInvite.shtml", config.HallHost, config.HttpPort)
    local from = WWWForm()
    from:AddField("clubId", clubId)
    from:AddField("roomId", roomId)
    from:AddField("toUserId", toUserId)
    from:AddField("fromUserId", userData.ID)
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
        --url有误
        logWarn("url error :" .. url)
    else
        print("www=" .. www.text)
        local msg = json.decode(www.text)
        if msg.code == 0 then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送邀请成功~"})
        end
    end
end
