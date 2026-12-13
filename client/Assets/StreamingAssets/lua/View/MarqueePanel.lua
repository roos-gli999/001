---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 跑马灯
---
require "Common.define"
local Event = require "events"
local cmd_1002 = require "Network.cmd.1002"

MarqueePanel = {}
local this = MarqueePanel

local transform
local gameObject
local luaBehaviour

local broadcastCanvas
local textBroadcast
local tblBroadcast

local tweener

--启动事件--
function MarqueePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function MarqueePanel.OnEnableView()
    Event.AddListener(cmd_1002.cmd, this.Callback1002)
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function MarqueePanel.Start()

end

function MarqueePanel.OnDisableView()
    Event.RemoveListener(cmd_1002.cmd, this.Callback1002)
    -- --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function MarqueePanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    broadcastCanvas = nil
    textBroadcast = nil
    tblBroadcast = nil
    tweener = nil
end


--初始化面板--
function MarqueePanel.InitPanel()
    --logWarn("--------------------------------->>>>>>>>>>>>>>>>>>>>>>>进入广告界面初始化")
    broadcastCanvas = LuaHelper.FindRectTransform(transform,"Canvas")
    textBroadcast = LuaHelper.FindComponent(broadcastCanvas,"Image_Display/Text_Word","Text")
end

function MarqueePanel.ShowViewByArgs(argTable)

end

function MarqueePanel.OnClickClose(go)

end

function MarqueePanel.Callback1002(msg)
    --跑马灯(仅 type==0 处理；弹出框/维护由 Game.OnAnnouncement 处理)
    if nil == msg or msg.type ~= 0 then
        return
    end
    local content = msg.content or ""
    if content == "" then
        return
    end
    if not tblBroadcast then
        tblBroadcast = {}
    end
    if #tblBroadcast == 0 then
        table.insert(tblBroadcast,content)
        LuaHelper.SetActive(broadcastCanvas, true)
        this.ShowBroadcast()
    else
        table.insert(tblBroadcast,content)
    end
end


function MarqueePanel.ShowBroadcast()
    local marquee = tblBroadcast[1]
    textBroadcast.text = marquee
    local marqueeLen = textBroadcast.preferredWidth
    LuaHelper.SetSizeDelta(textBroadcast, marqueeLen, 80)
    LuaHelper.SetLocalPosX(textBroadcast, marqueeLen /2 + 500)

    tweener = LuaHelper.DOLocalMoveX(textBroadcast, -(marqueeLen /2 + 500), 15)
    tweener:SetEase(DG.Tweening.Ease.Linear)
    tweener:OnComplete(this.OnCompleteBroadcastMove)
end

function MarqueePanel.OnCompleteBroadcastMove()
    table.remove(tblBroadcast, 1)
    textBroadcast.text = ""
    if #tblBroadcast == 0 then
        LuaHelper.SetActive(broadcastCanvas, false)
    else
        this.ShowBroadcast()
    end
end

