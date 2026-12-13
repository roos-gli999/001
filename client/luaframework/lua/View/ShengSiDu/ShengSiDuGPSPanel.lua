---
--- Created by Tool
--- DateTime:
--- Des: 房间规则
---

require "Common.define"
local Event = require "events"
local gameData = require "Logic.ShengSiDu.ShengSiDuData"
local uiUtils = require "Util.UiUtils"

local transform
local gameObject
local luaBehaviour

ShengSiDuGPSPanel = {}
local this = ShengSiDuGPSPanel

local imageBG
local imageClose
local players
local images
local texts
local textInfo

--启动事件--
function ShengSiDuGPSPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name);
end

function ShengSiDuGPSPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function ShengSiDuGPSPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ShengSiDuGPSPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function ShengSiDuGPSPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil

    imageBG = LuaHelper.FindComponent(transform, "Image_Bg", "Image")
    listener = UIEventListener.Get(imageBG.gameObject)
    listener.onClick = this.OnClickClose

    imageClose = LuaHelper.FindComponent(transform, "Image_Close", "Image")
    listener = UIEventListener.Get(imageClose.gameObject)
    listener.onClick = this.OnClickClose

    players = {}
    for i = 1, 4 do
        local item = {}
        item.player = LuaHelper.FindTransform(transform, string.format("player%d", i))
        item.imageHead =
            LuaHelper.FindComponent(transform, string.format("player%s/RawImage_Head", tostring(i)), "RawImage")
        item.textName =
            LuaHelper.FindComponent(transform, string.format("player%s/Image_Info/Text_Name", tostring(i)), "Text")
        item.textID =
            LuaHelper.FindComponent(transform, string.format("player%s/Image_Info/Text_ID", tostring(i)), "Text")
        item.textIP = LuaHelper.FindComponent(transform, string.format("player%s/Text_IP", tostring(i)), "Text")
        item.isOn = false
        LuaHelper.SetActive(item.player, false)
        table.insert(players, item)
    end
    images = {}
    texts = {}
    images[12] = LuaHelper.FindComponent(transform, "Image_12", "Image")
    texts[12] = LuaHelper.FindComponent(transform, "Image_12/Text", "Text")
    images[34] = LuaHelper.FindComponent(transform, "Image_34", "Image")
    texts[34] = LuaHelper.FindComponent(transform, "Image_34/Text", "Text")
    images[14] = LuaHelper.FindComponent(transform, "Image_14", "Image")
    texts[14] = LuaHelper.FindComponent(transform, "Image_14/Text", "Text")
    images[23] = LuaHelper.FindComponent(transform, "Image_23", "Image")
    texts[23] = LuaHelper.FindComponent(transform, "Image_23/Text", "Text")
    images[13] = LuaHelper.FindComponent(transform, "Image_13", "Image")
    texts[13] = LuaHelper.FindComponent(transform, "Image_13/Text", "Text")
    images[24] = LuaHelper.FindComponent(transform, "Image_24", "Image")
    texts[24] = LuaHelper.FindComponent(transform, "Image_24/Text", "Text")

    textInfo = LuaHelper.FindComponent(transform, "Text_Info", "Text")

    listener = nil
end

function ShengSiDuGPSPanel.ShowViewByArgs(argTable)
    print("argTable=" .. getTableString(argTable))
    local aip = false
    for k, v in ipairs(argTable) do
        this.ShowPlayer(k, v)
        for i = k + 1, #argTable do
            -- 仅当双方 ip 都有值且相等才判"同一个网络"(服务端没下发 ip 时是 nil,不能用 nil==nil 误判)
            if v.ip and v.ip ~= "" and v.ip == argTable[i].ip then
                if not (aip) then
                    textInfo.text = "有两个或者以上玩家存在同一个网络中。。。"
                    LuaHelper.SetActive(textInfo, true)
                    aip = true
                end
                this.SetDistance(k, i, v, argTable[i], 0)
            else
                this.SetDistance(k, i, v, argTable[i])
            end
        end
    end
end

function ShengSiDuGPSPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil

    imageBG = nil
    imageClose = nil
    players = nil
    images = nil
    texts = nil
    textInfo = nil
    --logWarn("ShengSiDuGPSPanel.OnDestroy---->>>");
end

function ShengSiDuGPSPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuGPSPanel")
end

function ShengSiDuGPSPanel.SetGps(msg)
    for i, v in ipairs(msg) do
        if v ~= nil and v.userId ~= nil then
            players[i].textName.text = v.nickName
            players[i].textID.text = "ID:" .. v.userId
            players[i].textIP.text = "IP:" .. v.ip
            uiUtils.UpdateRawHead(v.headIcon, players[i].imageHead)
            players[i].isOn = true
            LuaHelper.SetActive(players[i].player, true)
        end
    end
    UnityEditorLog("1")
    for i = 1, 3 do
        for j = i + 1, 4 do
            if players[i] ~= nil and players[j] ~= nil and players[i].isOn == true and players[j].isOn == true then
                UnityEditorLog("2")
                this.SetDistance(i, j, msg[i], msg[j])
            end
        end
    end
end

function ShengSiDuGPSPanel.SetDistance(a, b, playerA, playerB, num)
    UnityEditorLog("3")
    local index = tonumber(tostring(a) .. tostring(b))
    local tblA = {}
    local tblB = {}
    tblA.longitude = tonumber(playerA.longitude)
    tblA.latitude = tonumber(playerA.latitude)
    tblB.longitude = tonumber(playerB.longitude)
    tblB.latitude = tonumber(playerB.latitude)
    UnityEditorLog("4")
    UnityEditorLog(string.format("-----tblA---->>:%s", getTableString(tblA)))
    UnityEditorLog(string.format("-----tblB---->>:%s", getTableString(tblB)))
    local distance = num
    if not (distance) then
        this.CalculationDistance(tblA, tblB)
    end
    local _a
    num, _a = math.modf(distance * 10 / 10)
    UnityEditorLog("5")
    if num < 100 then
        -- A92A2AFF
        texts[index].text = string.format("<color=#A92A2AFF>%s米</color>", tostring(num))
    else
        -- 259000FF   千
        if num > 1000 then
            local t, _ = math.modf(num / 1000)
            texts[index].text = string.format("<color=#259000FF>%s千米</color>", tostring(t))
        else
            texts[index].text = string.format("<color=#259000FF>%s米</color>", tostring(num))
        end
    end
    UnityEditorLog("6")
    LuaHelper.SetActive(images[index], true)
end

function ShengSiDuGPSPanel.CalculationDistance(start, tail)
    local d1 = 0.01745329251994329
    local d2 = start.longitude
    local d3 = start.latitude
    local d4 = tail.longitude
    local d5 = tail.latitude
    d2 = d2 * d1
    d3 = d3 * d1
    d4 = d4 * d1
    d5 = d5 * d1
    local d6 = math.sin(d2)
    local d7 = math.sin(d3)
    local d8 = math.cos(d2)
    local d9 = math.cos(d3)
    local d10 = math.sin(d4)
    local d11 = math.sin(d5)
    local d12 = math.cos(d4)
    local d13 = math.cos(d5)
    local arrayOfDouble1 = {}
    local arrayOfDouble2 = {}
    arrayOfDouble1[0] = (d9 * d8)
    arrayOfDouble1[1] = (d9 * d6)
    arrayOfDouble1[2] = (d7)

    arrayOfDouble2[0] = (d13 * d12)
    arrayOfDouble2[1] = (d13 * d10)
    arrayOfDouble2[2] = (d11)
    local d14 =
        math.sqrt(
        (arrayOfDouble1[0] - arrayOfDouble2[0]) * (arrayOfDouble1[0] - arrayOfDouble2[0]) +
            (arrayOfDouble1[1] - arrayOfDouble2[1]) * (arrayOfDouble1[1] - arrayOfDouble2[1]) +
            (arrayOfDouble1[2] - arrayOfDouble2[2]) * (arrayOfDouble1[2] - arrayOfDouble2[2])
    )
    return (math.asin(d14 / 2.0) * 12742001.579854401)
end

function ShengSiDuGPSPanel.ShowPlayer(seat, player)
    players[seat].textName.text = player.nickName
    players[seat].textID.text = "ID:" .. player.userId
    players[seat].textIP.text = "IP:" .. player.ip
    uiUtils.UpdateRawHead(player.icon, players[seat].imageHead)
    players[seat].isOn = true
    LuaHelper.SetActive(players[seat].player, true)
end
