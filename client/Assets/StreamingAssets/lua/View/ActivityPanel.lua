
--- Des activity界面
---

require "Common.define"
local Event = require "events"
local activityData = require "Logic.ActivityData"
local luaAppConfig = require "Common.LuaAppConfig"
local uiUtils = require "Util.UiUtils"

ActivityPanel = {}
local this = ActivityPanel

local transform
local gameObject
local luaBehaviour

local btnClose
-- local toggleScrollView
-- local toggle1
-- local toggle2
-- local textTittle
-- local textInfo
-- local imageAc
-- local imageFzb
local Activity_RImg


local ScrollViewItem
--启动事件--
function ActivityPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
    --logWarn("Init lua--->>"..gameObject.name)
end

function ActivityPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function ActivityPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function ActivityPanel.OnDisableView()

    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function ActivityPanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    btnClose= nil
    -- toggleScrollView = nil 
    -- toggle1 = nil 
    -- toggle2 = nil 
    -- textTittle = nil 
    -- textInfo = nil 
    -- imageAc = nil 
    -- imageFzb = nil 


    -- ScrollViewItem = {} 
    Activity_RImg = nil
end

--初始化面板--
function ActivityPanel.InitPanel()

    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    -- toggleScrollView = LuaHelper.FindComponent(transform, "ScrollView_Toggle", "ScrollRect")

    -- toggle1 = LuaHelper.FindComponent(transform,"Image_ToggleGroup/Toggle_1","Toggle")
    -- toggle1.onValueChanged:AddListener(this.onValueChangedView)
    -- toggle2 = LuaHelper.FindComponent(transform,"Image_ToggleGroup/Toggle_2","Toggle")

    -- textTittle = LuaHelper.FindComponent(transform, "Text_Title", "Text")

    -- textInfo = LuaHelper.FindComponent(transform, "ScrollView_Info/Viewport/Content", "Text")

    -- imageAc = LuaHelper.FindComponent(transform,"Image_BG/Image_AC","Image")
    -- imageFzb = LuaHelper.FindComponent(transform,"Image_BG/Image_FZB","Image")
    Activity_RImg = LuaHelper.FindComponent(transform,"Image_BG/Activity_RImg","RawImage");
end

function ActivityPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    -- this.SetAllFalse()
    -- LuaHelper.SetActive(imageAc,true)
    uiUtils.UpdateRawHead(luaAppConfig.ActivityImageUrl, Activity_RImg)
end

function ActivityPanel.SetAllFalse()
    LuaHelper.SetActive(imageAc,false)
    LuaHelper.SetActive(imageFzb,false)
end

function ActivityPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"ActivityPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ActivityPanel.onValueChangedView(go)
    textTittle.text = ""
    textInfo.text = ""
    if toggle1.isOn == true then 
        this.SetAllFalse()
        LuaHelper.SetActive(imageAc,true)
        this.SetScrollViewData(toggleScrollView,activityData.ActivityContent,this.SetScrollViewItem)
    elseif toggle2.isOn == true then 
        this.SetAllFalse()
        this.SetScrollViewData(toggleScrollView,activityData.NoticeContent,this.SetScrollViewItem)
    end
end


function ActivityPanel.SetScrollViewData(go, data, fun)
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

function ActivityPanel.SetScrollViewItem(go, data)
    local toggleSelf = LuaHelper.FindComponent(go.transform.parent,go.name,"Toggle")
    local toggleSelf = LuaHelper.FindComponent(go.transform,"","Toggle")
    toggleSelf.isOn = false
    local textName = LuaHelper.FindComponent(go.transform,"Label","Text")

    if nil ~= data then
        func = function()
            if toggleSelf.isOn == true then 
                textTittle.text = data.title
                textInfo.text = data.info
                this.SetAllFalse()
                if data.name == "反作弊公告" then 
                    LuaHelper.SetActive(imageFzb,true)
                end
            end
        end
        toggleSelf.onValueChanged:AddListener(func)
        textName.text = data.name
    end
    
    LuaHelper.SetActive(go, true)
end
