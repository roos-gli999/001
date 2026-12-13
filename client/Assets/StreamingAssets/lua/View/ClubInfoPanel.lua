---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"

local cmd_1105 = require "Network.cmd.1105"
local cmd_1111 = require "Network.cmd.1111"
local cmd_1113 = require "Network.cmd.1113"
local cmd_1116 = require "Network.cmd.1116"
-- local cmd_1133 = require "Network.cmd.1133"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local Close_Btn;
local PlayerListScrollView;
local Num_Txt;
local Add_Btn;
local Name_Txt;
local ID_Txt;
local Advocate_Txt;
local Presentation_Input;
local Mask_Img
local MemberList_Img
local Dissolve_Btn;
local Quit_Btn
local Modify_Btn
local DaiLi_Btn

ClubInfoPanel = {};
local this = ClubInfoPanel;

local ScrollViewItem
local clubId
--启动事件--
function ClubInfoPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function ClubInfoPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1105.cmd, this.Callback1105)
    Event.AddListener(cmd_1111.cmd, this.Callback1111)
    Event.AddListener(cmd_1113.cmd, this.Callback1113)
    Event.AddListener(cmd_1116.cmd, this.Callback1116)
    -- Event.AddListener(cmd_1133.cmd, this.Callback1133)
end

function ClubInfoPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ClubInfoPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1105.cmd, this.Callback1105)
    Event.RemoveListener(cmd_1111.cmd, this.Callback1111)
    Event.RemoveListener(cmd_1113.cmd, this.Callback1113)
    Event.RemoveListener(cmd_1116.cmd, this.Callback1116)
    -- Event.RemoveListener(cmd_1133.cmd, this.Callback1133)
end

function ClubInfoPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil;
    Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    listener = UIEventListener.Get(Close_Btn.gameObject)
    listener.onClick = this.CloseBtnEvent
    
    PlayerListScrollView= LuaHelper.FindComponent(transform, "PlayerListScrollView", "ScrollRect")
    Num_Txt= LuaHelper.FindComponent(transform, "Num_Txt", "Text")

    Add_Btn= LuaHelper.FindComponent(transform, "Add_Btn", "Button")
    listener = UIEventListener.Get(Add_Btn.gameObject)
    listener.onClick = this.AddBtnEvent

    Name_Txt= LuaHelper.FindComponent(transform, "Name_Txt", "Text")
    ID_Txt = LuaHelper.FindComponent(transform, "ID_Txt", "Text")
    Advocate_Txt = LuaHelper.FindComponent(transform, "Advocate_Txt", "Text")
    Presentation_Input = LuaHelper.FindComponent(transform, "Presentation_Input", "InputField")

    Mask_Img = LuaHelper.FindComponent(transform, "Mask_Img", "Image")

    MemberList_Img = LuaHelper.FindComponent(transform, "MemberList_Img", "Image")
    listener = UIEventListener.Get(MemberList_Img.gameObject)
    listener.onClick = this.OnClickMemberList

    Dissolve_Btn= LuaHelper.FindComponent(transform, "Dissolve_Btn", "Button")
    listener = UIEventListener.Get(Dissolve_Btn.gameObject)
    listener.onClick = this.DissolveBtnEvent

    Quit_Btn= LuaHelper.FindComponent(transform, "Quit_Btn", "Button")
    listener = UIEventListener.Get(Quit_Btn.gameObject)
    listener.onClick = this.QuitBtnEvent

    Modify_Btn= LuaHelper.FindComponent(transform, "Modify_Btn", "Button")
    listener = UIEventListener.Get(Modify_Btn.gameObject)
    listener.onClick = this.ModifyBtnEvent

    DaiLi_Btn= LuaHelper.FindComponent(transform, "DaiLi_Btn", "Button")
    listener = UIEventListener.Get(DaiLi_Btn.gameObject)
    listener.onClick = this.DaiLiBtnEvent

end

function ClubInfoPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    LuaHelper.SetActive(Add_Btn, false)
    LuaHelper.SetActive(Dissolve_Btn, false)
    LuaHelper.SetActive(Quit_Btn, false)
    LuaHelper.SetActive(Modify_Btn, false)
    if argTable ~= nil and argTable.clubId ~= nil then 
        cmd_1105.request(argTable.clubId)
        clubId = argTable.clubId
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1105})
    end
end

function ClubInfoPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    ScrollViewItem = {}
    clubId = nil 
    --logWarn("ClubInfoPanel.OnDestroy---->>>");
end

-----------------------------------------点击事件------------------------------------------------

function ClubInfoPanel.BgBtnEvent(go)
    UnityEditorLog("ClubInfoPanel.BgBtnEvent(go) 点击")
end

function ClubInfoPanel.CloseBtnEvent(go)
    UnityEditorLog("ClubInfoPanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI,"ClubInfoPanel")
end

function ClubInfoPanel.AddBtnEvent(go)
    UnityEditorLog("ClubInfoPanel.AddBtnEvent(go) 点击")
end

function ClubInfoPanel.DissolveBtnEvent(go)
    UnityEditorLog("ClubInfoPanel.DissolveBtnEvent(go) 点击")
    --jiesan 
    Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否解散俱乐部？",
                                                    funcCommit = function()
                                                        cmd_1113.request(clubId)
                                                        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1113})
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
    -- local fun = function()
    --     cmd_1113.request(clubId)
    --     Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1113})
    -- end
    -- local tbl = {}
    -- -- tbl.clubMemberId = tonumber(textInfo.text)
    -- -- tbl.clubId = clubId
    -- tbl.type = 5
    -- tbl.fun = fun
    -- Event.Brocast(GameEvent.ShowUI,"BaccaratClubDisposePanel",tbl)
end

function ClubInfoPanel.QuitBtnEvent(go)
    UnityEditorLog("ClubInfoPanel.QuitBtnEvent(go) 点击")
    --quit
    Event.Brocast(GameEvent.ShowUI, "DialogPanel", {content = "是否退出俱乐部？",
                                                    funcCommit = function()
                                                        cmd_1111.request(clubId)
                                                        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1111})
                                                    end,
                                                    funcCancel = function()
                                                        --Event.Brocast(GameEvent.CloseUI,"DialogPanel")
                                                    end}
    )
    -- local fun = function()
    --     cmd_1111.request(clubId)
    --     Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1111})
    -- end
    -- local tbl = {}
    -- -- tbl.clubMemberId = tonumber(textInfo.text)
    -- -- tbl.clubId = clubId
    -- tbl.type = 4
    -- tbl.fun = fun
    -- Event.Brocast(GameEvent.ShowUI,"BaccaratClubDisposePanel",tbl)
end

function ClubInfoPanel.OnClickMemberList(go)
    UnityEditorLog("ClubInfoPanel.OnClickMemberList(go) 点击")
    --member list
    local tbl = {}
    tbl.clubId = clubId
    Event.Brocast(GameEvent.ShowUI,"ClubMemberListPanel",tbl)
end

function ClubInfoPanel.ModifyBtnEvent(go)
    UnityEditorLog("ClubInfoPanel.ModifyBtnEvent(go) 点击")
    -- xiu gai gong gao
    cmd_1116.request(Presentation_Input.text,clubId)
    Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1116})
end

function ClubInfoPanel.DaiLiBtnEvent(go)
    local tbl = {}
    tbl.clubId = clubId
    Event.Brocast(GameEvent.ShowUI,"ClubDaiLiRecordPanel",tbl)
end

function ClubInfoPanel.Callback1105(msg)
    UnityEditorLog(string.format("-----s2c----1105msg---->>:%s",getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then 
        return 
    end

    Num_Txt.text = string.format("(%s)",tostring(msg.size))
    Name_Txt.text = msg.clubName
    ID_Txt.text = tostring(msg.clubId)
    clubId = msg.clubId
    Advocate_Txt.text = msg.ownerName
    Presentation_Input.text = msg.clubInfo
    -- if userData.ID == msg.ownerId then 
    --     LuaHelper.SetActive(Dissolve_Btn, true)
    --     LuaHelper.SetActive(Quit_Btn, false)
    --     -- LuaHelper.SetActive(Mask_Img, false)
    --     -- LuaHelper.SetActive(Modify_Btn, true)
    -- else
    --     LuaHelper.SetActive(Dissolve_Btn, false)
    --     LuaHelper.SetActive(Quit_Btn, true)
    -- end
    this.SetScrollViewData(PlayerListScrollView,msg.memberList,this.SetScrollViewItem)
end


function ClubInfoPanel.SetScrollViewData(go, data, fun)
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

function ClubInfoPanel.SetScrollViewItem(go, data)
    -- Head_RImg Name_Txt
    local head = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    local name = LuaHelper.FindComponent(go.transform,"Name_Txt","Text")

    if nil ~= data then
        uiUtils.UpdateRawHead(data.head, head)
        name.text = data.nickName
        if data.id == userData.ID then 
            if data.position == 2 then  
                LuaHelper.SetActive(Dissolve_Btn, true)
                LuaHelper.SetActive(Quit_Btn, false)
                LuaHelper.SetActive(Mask_Img, false)
                LuaHelper.SetActive(Modify_Btn, true)
            elseif data.position == 1 then  
                LuaHelper.SetActive(Dissolve_Btn, false)
                LuaHelper.SetActive(Quit_Btn, true)
                LuaHelper.SetActive(Mask_Img, false)
                LuaHelper.SetActive(Modify_Btn, true)
            else
                LuaHelper.SetActive(Dissolve_Btn, false)
                LuaHelper.SetActive(Quit_Btn, true)
                LuaHelper.SetActive(Mask_Img, true)
                LuaHelper.SetActive(Modify_Btn, false)
            end
            -- if userData.ID == msg.ownerId then 
            --     LuaHelper.SetActive(Dissolve_Btn, true)
            --     LuaHelper.SetActive(Quit_Btn, false)
            --     -- LuaHelper.SetActive(Mask_Img, false)
            --     -- LuaHelper.SetActive(Modify_Btn, true)
            -- else
            --     LuaHelper.SetActive(Dissolve_Btn, false)
            --     LuaHelper.SetActive(Quit_Btn, true)
            -- end

            -- if data.position == 1 or data.position == 2 then 
            --     LuaHelper.SetActive(Mask_Img, false)
            --     LuaHelper.SetActive(Modify_Btn, true)
            -- end
        end
    end
    LuaHelper.SetActive(go, true)
end

function ClubInfoPanel.Callback1111(msg)
    UnityEditorLog(string.format("-----s2c----1111msg---->>:%s",getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then 
        return 
    end
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="退出成功"})
    if IsPanelActive("ClubInfoPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubInfoPanel");
    end
    if IsPanelActive("ClubRoomPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel");
    end
    if IsPanelActive("ClubViewPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubViewPanel");
    end
end

function ClubInfoPanel.Callback1113(msg)
    UnityEditorLog(string.format("-----s2c----1113msg---->>:%s",getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then 
        return 
    end
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="解散成功"})
    if IsPanelActive("ClubInfoPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubInfoPanel");
    end
    if IsPanelActive("ClubRoomPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel");
    end
    if IsPanelActive("ClubViewPanel") then
        Event.Brocast(GameEvent.CloseUI, "ClubViewPanel");
    end
end

function ClubInfoPanel.Callback1116(msg)
    UnityEditorLog(string.format("-----s2c----1116msg---->>:%s",getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then 
        return 
    end
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="修改成功"})
end