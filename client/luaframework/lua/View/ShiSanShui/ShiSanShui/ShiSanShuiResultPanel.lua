---
--- Created by Tool
--- DateTime:
--- Des: 总结算
---

require "Common.define"
local Event = require "events"
local uiutil = require "Util.UiUtils"

local transform
local gameObject
local luaBehaviour

ShiSanShuiResultPanel = {}
local this = ShiSanShuiResultPanel

local btn_close
local items
local clubId

--启动事件--
function ShiSanShuiResultPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShiSanShuiResultPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShiSanShuiResultPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShiSanShuiResultPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShiSanShuiResultPanel.InitPanel()
    btn_close = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    UIEventListener.Get(btn_close.gameObject).onClick = this.onClickClose
    items = {}
    for i = 1, 10 do
        local tf = LuaHelper.FindRectTransform(transform, "Data/Item" .. i)
        local item = {}
        item.tf = tf
        item.head = LuaHelper.FindComponent(tf, "Head_Img/Mask_Img/RawImage", "RawImage")
        item.water = LuaHelper.FindComponent(tf, "Head_Img/Water_Img", "Image")
        LuaHelper.SetActive(item.water, false)
        item.name = LuaHelper.FindComponent(tf, "Name_Txt", "Text")
        item.id = LuaHelper.FindComponent(tf, "ID_Txt", "Text")
        item.scoresub = LuaHelper.FindComponent(tf, "Score_Txt/TextSub", "Text")
        item.scoreadd = LuaHelper.FindComponent(tf, "Score_Txt/TextAdd", "Text")
        LuaHelper.SetActive(tf, false)
        table.insert(items, item)
    end
end

function ShiSanShuiResultPanel.ShowViewByArgs(argTable)
    --总结算
    if argTable.msg.scoreInfo and argTable.playerInfos then
        clubId = argTable.clubId
        for k, v in pairs(argTable.msg.scoreInfo) do
            for k2, v2 in pairs(argTable.playerInfos) do
                if v.userId == v2.userId then
                    items[k].id.text = v2.userId
                    items[k].name.text = v2.nickName
                    uiutil.UpdateRawHead(v2.icon, items[k].head)
                    if v.score >= 0 then
                        items[k].scoresub.text = ""
                        if v.score > 0 then
                            items[k].scoreadd.text = "+" .. v.score
                        else
                            items[k].scoreadd.text = v.score
                        end
                    else
                        items[k].scoreadd.text = ""
                        items[k].scoresub.text = v.score
                    end
                    LuaHelper.SetActive(items[k].tf, true)
                    break
                end
            end
        end
    end
end

function ShiSanShuiResultPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    --logWarn("ShiSanShuiResultPanel.OnDestroy---->>>");
    btn_close = nil
    items = nil
end
--关闭按钮:大结算关闭→返回【俱乐部牌桌列表】(不是停在大厅),并刷新牌桌信息(参考吓牌 XiaPaiResultPanel.ReturnBtnEvent)
function ShiSanShuiResultPanel.onClickClose(go)
    -- 重置当前游戏类型,防止残留 CurGameCode=31 导致下次进吓牌桌误开十三水面板(严重bug)
    local globalData = require "Common.GlobalData"
    -- 优先返回"来源俱乐部"(玩家进桌时所看的俱乐部);合并俱乐部里 server 给的 clubId 是牌桌所属副俱乐部,
    -- 中途加入者不一定是该副俱乐部成员,直接用它会报"未知错误"且积分/通知为空。
    local savedClubId = clubId -- 先存,CloseUI 会触发 OnDestroy 清空 clubId
    if globalData.CurClubId and globalData.CurClubId ~= 0 then
        savedClubId = globalData.CurClubId
    end
    globalData.CurGameCode = 0
    if IsPanelActive("ShiSanShuiSmallCalculatePanel") then
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiSmallCalculatePanel")
    end
    if IsPanelActive("ShiSanShuiGamePanel") then
        Event.Brocast(GameEvent.CloseUI, "ShiSanShuiGamePanel")
    end
    if not (IsPanelActive("MainPanel")) then
        Event.Brocast(GameEvent.ShowUI, "MainPanel", {from = "shisanshui", clubId = savedClubId})
    end
    Event.Brocast(GameEvent.CloseUI, "ShiSanShuiResultPanel")
    -- MainPanel 已存在时 ShowViewByArgs 不会触发,需手动跳回俱乐部牌桌列表(参考吓牌)
    if savedClubId ~= nil and savedClubId ~= 0 then
        Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
    end
end
