---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 通用处理界面
---
require "Common.define"
require "Logic.SoundManager"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local userData = require "Common.UserData"

CommonDisposePanel = {};
local this = CommonDisposePanel;

local transform;
local gameObject;
local luaBehaviour;

local Close_Btn;
local Bg_Btn;
local Text_Content;
local Button_1;
local Button_0;
local Button;
local Button_1Txt;
local Button_0Txt;
local ButtonTxt;

local OnClickCloseEvent;
local OnButton_1Event;
local OnButton_0Event;
local OnButtonEvent;

local CommonTimer;
local TextList = {}

local CountDownData = {};
--启动事件--
function CommonDisposePanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");
    TableList = {};
    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function CommonDisposePanel.OnEnableView()

end

function CommonDisposePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function CommonDisposePanel.OnDisableView()

end

function CommonDisposePanel.OnDestroy()
    if CommonTimer ~= nil then
        CommonTimer:Stop()
        CommonTimer = nil
    end

    transform = nil;
    gameObject = nil;
    luaBehaviour = nil;

    Close_Btn = nil;
    Text_Content = nil;
    Button_1 = nil;
    Button_1Txt = nil;
    Button_0 = nil;
    Button_0Txt = nil;
    Button = nil;
    ButtonTxt = nil;

    OnClickCloseEvent = nil;
    OnButton_1Event = nil;
    OnButton_0Event = nil;
    OnButtonEvent = nil;

    CommonTimer = nil;
    TextList = {};
    if CountDownData ~= nil and CountDownData.timer ~= nil then
        CountDownData.timer:Stop()
        CountDownData.timer = nil
    end
    CountDownData = {};

    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

--初始化面板--
function CommonDisposePanel.InitPanel()
    Close_Btn =  LuaHelper.FindComponent(transform,"Button_Close","Button");
    local listener = UIEventListener.Get(Close_Btn.gameObject);
    listener.onClick = this.OnClickClose;

    Bg_Btn =  LuaHelper.FindComponent(transform,"Button_Bg","Button");
    local listener = UIEventListener.Get(Bg_Btn.gameObject);
    listener.onClick = this.OnClickClose;

    Text_Content = LuaHelper.FindComponent(transform,"Text_Content","Text");

    Button_1 =  LuaHelper.FindComponent(transform,"Button_1","Button");
    listener = UIEventListener.Get(Button_1.gameObject);
    listener.onClick = this.OnButton_1;

    Button_0 =  LuaHelper.FindComponent(transform,"Button_0","Button");
    listener = UIEventListener.Get(Button_0.gameObject);
    listener.onClick = this.OnButton_0;

    Button =  LuaHelper.FindComponent(transform,"Button","Button");
    listener = UIEventListener.Get(Button.gameObject);
    listener.onClick = this.OnButton;
    listener = nil;

    Button_1Txt = LuaHelper.FindComponent(Button_1.transform,"Text","Text");
    Button_0Txt = LuaHelper.FindComponent(Button_0.transform,"Text","Text");
    ButtonTxt = LuaHelper.FindComponent(Button.transform,"Text","Text");
end

function CommonDisposePanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);

    if nil ~= argTable then
        if nil ~= argTable.content then                                                 --显示文字内容
            Text_Content.text = argTable.content;

            if argTable.isAnima ~= nil and argTable.isAnima then                        --是否动画
                TextList = {
                    [1] = argTable.content.."\n",
                    [2] = argTable.content.."\n.",
                    [3] = argTable.content.."\n..",
                    [4] = argTable.content.."\n...",
                }
                local index = 1
                local fun = function()
                    if index > #TextList then
                        index = 1
                    end
                    Text_Content.text = TextList[index]
                    index = index + 1
                end
                CommonTimer = Timer.New(fun,1,-1,false)
                CommonTimer:Start()
            elseif argTable.countdown ~= nil and argTable.countdown then                        --是否倒计时
                local index = argTable.countdown
                Text_Content.text = argTable.content .. "\n(" .. index .. "s)"
                local fun = function()
                    if index > 0 then
                        index = index - 1
                    else
                        this.OnHide()
                    end
                    Text_Content.text = argTable.content .. "\n(" .. index .. "s)"
                end
                CommonTimer = Timer.New(fun, 1, -1, false)
                CommonTimer:Start()
            end
        else
            Text_Content.text = ""
        end

        if nil ~= argTable.btnData then                                                 --按键数据
            CountDownData = {}
            if #argTable.btnData == 1 then
                LuaHelper.SetActive(Button_0, false);
                LuaHelper.SetActive(Button_1, false);
                LuaHelper.SetActive(Button, true);
                if argTable.btnData[1].fun ~= nil then
                    OnButtonEvent = argTable.btnData[1].fun
                    if argTable.isCloseCall ~= nil and argTable.isCloseCall then        --点击关闭时是否也触发事件
                        OnClickCloseEvent = argTable.btnData[1].fun
                    end
                end
                if argTable.btnData[1].mess ~= nil then
                    ButtonTxt.text = argTable.btnData[1].mess
                else
                    ButtonTxt.text = "确定"
                end

                if argTable.isCountDown ~= nil then
                    CountDownData.txt = ButtonTxt
                    CountDownData.str = ButtonTxt.text;
                    CountDownData.fun = this.OnButton
                end
            else
                LuaHelper.SetActive(Button_0, true);
                LuaHelper.SetActive(Button_1, true);
                LuaHelper.SetActive(Button, false);
                if argTable.btnData[1].fun ~= nil then
                    OnButton_0Event = argTable.btnData[1].fun
                end
                if argTable.btnData[1].mess ~= nil then
                    Button_0Txt.text = argTable.btnData[1].mess
                else
                    Button_0Txt.text = "确定"
                end

                if argTable.btnData[2].fun ~= nil then
                    OnButton_1Event = argTable.btnData[2].fun
                    if argTable.isCloseCall ~= nil and argTable.isCloseCall then            --点击关闭时是否也触发左边按键的事件
                        OnClickCloseEvent = argTable.btnData[2].fun
                    end
                end
                if argTable.btnData[2].mess ~= nil then
                    Button_1Txt.text = argTable.btnData[2].mess
                else
                    Button_1Txt.text = "取消"
                end

                if argTable.isCountDown ~= nil then
                    CountDownData.txt = Button_0Txt;
                    CountDownData.str = ButtonTxt.text;
                    CountDownData.fun = this.OnButton_0
                end
            end

            if argTable.isCountDown ~= nil then                                     --定时器
                local count = tonumber(argTable.isCountDown)
                if nil ~= count then
                    local fun = function()
                            local str = CountDownData.str..string.format("(%ds)",count)
                            CountDownData.txt.text = str
                            if count > 0 then
                                count = count-1
                            else
                                CountDownData.timer:Stop()
                                CountDownData.fun()
                            end
                        end
                    CountDownData.timer = Timer.New(fun,1,-1,false)
                    CountDownData.timer:Start()
                end
            end

        else
            LuaHelper.SetActive(Button_0, false);
            LuaHelper.SetActive(Button_1, false);
            LuaHelper.SetActive(Button, true);
            ButtonTxt.text = "关闭"
        end
    end
end

function CommonDisposePanel.OnHide()
    if CommonTimer ~= nil then
        CommonTimer:Stop()
        CommonTimer = nil
    end
    if CountDownData ~= nil and CountDownData.timer ~= nil then
        CountDownData.timer:Stop()
        CountDownData.timer = nil
    end
    OnClickCloseEvent = nil;
    OnButton_1Event = nil;
    OnButton_0Event = nil;
    OnButtonEvent = nil;
    if IsPanelActive("CommonDisposePanel") then
        Event.Brocast(GameEvent.CloseUI,"CommonDisposePanel");
    end
end

function CommonDisposePanel.OnClickClose(go)
    if nil ~= OnClickCloseEvent then
        OnClickCloseEvent()
    end
    this.OnHide()
end

function CommonDisposePanel.OnButton_1(go)
    if nil ~= OnButton_1Event then
        OnButton_1Event()
    end
    this.OnHide()
end

function CommonDisposePanel.OnButton_0(go)
    if nil ~= OnButton_0Event then
        OnButton_0Event()
    end
    this.OnHide()
end

function CommonDisposePanel.OnButton(go)
    if nil ~= OnButtonEvent then
        OnButtonEvent()
    end
    this.OnHide()
end