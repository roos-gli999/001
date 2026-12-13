---
--- Created by Tool
--- DateTime:
--- Des: 聊天界面
---

require "Common.define"
local Event = require "events"
local shengsiduData = require "Logic.ShengSiDu.ShengSiDuData"
local cmd_1017 = require "Network.cmd.1017"
local userData = require "Common.UserData"

local transform
local gameObject
local luaBehaviour

ShengSiDuChatPanel = {}
local this = ShengSiDuChatPanel

local imageBG

local toggleWord
local toggleFace

local transChat
local tblChat
local inputWord
local btnSend

local transFace
local tblFace

local index
local faceIndex

local chatCoolTab

--启动事件--
function ShengSiDuChatPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function ShengSiDuChatPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
    Event.AddListener(cmd_1017.cmd, this.Callback_1017)
end

function ShengSiDuChatPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function ShengSiDuChatPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
    Event.RemoveListener(cmd_1017.cmd, this.Callback_1017)
end

function ShengSiDuChatPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name)

    imageBG = LuaHelper.FindComponent(transform, "Image_Bg", "Image")
    local listener = UIEventListener.Get(imageBG.gameObject)
    listener.onClick = this.OnClickClose

    toggleWord = LuaHelper.FindComponent(transform, "Word_Menu/ToggleGroup_Button/Toggle_Word", "Toggle")
    listener = UIEventListener.Get(toggleWord.gameObject)
    listener.onClick = this.OnClickToggleWord
    toggleFace = LuaHelper.FindComponent(transform, "Word_Menu/ToggleGroup_Button/Toggle_Face", "Toggle")
    listener = UIEventListener.Get(toggleFace.gameObject)
    listener.onClick = this.OnClickToggleFace

    transChat = LuaHelper.FindRectTransform(transform, "Word_Menu/GridLayoutGroupWord")
    tblChat = {}
    for i = 1, 9 do
        local chat = {}
        chat.btnChat = LuaHelper.FindComponent(transChat, string.format("Content/Button_Chat%d", i), "Button")
        listener = UIEventListener.Get(chat.btnChat.gameObject)
        listener.onClick = this.OnClickChat
        chat.textChat = LuaHelper.FindComponent(transChat, string.format("Content/Button_Chat%d/Text", i), "Text")
        chat.textChat.text = shengsiduData.WordContent[i]
        chat.btnChat.name = tostring(i)
        table.insert(tblChat, chat)
    end
    inputWord = LuaHelper.FindComponent(transform, "Word_Menu/GridLayoutGroupWord/InputField_Word", "InputField")
    btnSend = LuaHelper.FindComponent(transform, "Word_Menu/GridLayoutGroupWord/Button_Send", "Button")
    listener = UIEventListener.Get(btnSend.gameObject)
    listener.onClick = this.OnClickSend

    transFace = LuaHelper.FindRectTransform(transform, "Word_Menu/GridLayoutGroupFace")
    tblFace = {}
    for i = 1, 14 do
        local face = {}
        face.imageFace = LuaHelper.FindComponent(transFace, string.format("Image_Face%d", i), "Image")
        listener = UIEventListener.Get(face.imageFace.gameObject)
        listener.onClick = this.OnClickFace
        face.animFace = LuaHelper.FindComponent(transFace, string.format("Image_Face%d", i), "AnimTools")
        face.animFace:PlayAnim(
            shengsiduData.FaceContent[i].abName,
            shengsiduData.FaceContent[i].fileName,
            shengsiduData.FaceContent[i].count,
            -1,
            shengsiduData.FaceContent[i].frame,
            nil
        )
        face.imageFace.name = tostring(i)
        table.insert(tblFace, face)
        LuaHelper.SetActive(face.imageFace, true)
    end
end

function ShengSiDuChatPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    if nil ~= argTable then
        if nil ~= argTable.chatCoolTab then
            chatCoolTab = argTable.chatCoolTab
        end
    end
end

function ShengSiDuChatPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    imageBG = nil
    toggleWord = nil
    toggleFace = nil
    transChat = nil
    tblChat = nil

    inputWord = nil
    btnSend = nil
    transFace = nil
    tblFace = nil

    --------------------------------------------------
    chatCoolTab = nil
    --logWarn("ShengSiDuChatPanel.OnDestroy---->>>")
end

function ShengSiDuChatPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI, "ShengSiDuChatPanel")
end

function ShengSiDuChatPanel.OnClickChat(go)
    if
        (nil ~= chatCoolTab) and
            (((nil ~= chatCoolTab[1]) and ((os.time() - chatCoolTab[1]) < 5)) or
                ((nil ~= chatCoolTab[6]) and ((os.time() - chatCoolTab[6]) < 5)))
     then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    -- Event.Brocast(JunLiMahjongEvent.SendChat,{type =1,content = go.name})
    -- Id :  gameType:2    sex:1nv or 2nan    type:1chat or 2pai or 3operation     num:01~99
    local soundId
    if userData.Sex == 0 then
        local boyID = userData.Sex + 2
        soundId = tonumber(string.format("30%d0%d", 1, tonumber(go.name)))
    else
        soundId = tonumber(string.format("30%d0%d", 2, tonumber(go.name)))
    end
    cmd_1017.request(6, tostring(soundId))
    -- Event.Brocast(GameEvent.PlaySFX,soundId)
end

function ShengSiDuChatPanel.OnClickSend(go)
    if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[1]) and ((os.time() - chatCoolTab[1]) < 5) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    cmd_1017.request(1, inputWord.text)
    -- Event.Brocast(JunLiMahjongEvent.SendChat,{type = 2,content = inputWord.text})
end

function ShengSiDuChatPanel.OnClickFace(go)
    if (nil ~= chatCoolTab) and (nil ~= chatCoolTab[2]) and ((os.time() - chatCoolTab[2]) < 5) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "发送频率过快~"})
        return
    end
    cmd_1017.request(2, go.name)
    -- Event.Brocast(JunLiMahjongEvent.SendChat,{type =3,content = go.name})
end

function ShengSiDuChatPanel.OnClickToggleWord(go)
    if toggleWord.isOn == true then
        LuaHelper.SetActive(transChat, true)
        LuaHelper.SetActive(transFace, false)
    end
end

function ShengSiDuChatPanel.OnClickToggleFace(go)
    if toggleFace.isOn == true then
        LuaHelper.SetActive(transChat, false)
        LuaHelper.SetActive(transFace, true)
    end
end

function ShengSiDuChatPanel.Callback_1017(msg)
    UnityEditorLog(string.format("----s2c---->  1017msg:%s", getTableString(msg)))
    if 0 == msg.code then
        this.OnClickClose()
    end
end
