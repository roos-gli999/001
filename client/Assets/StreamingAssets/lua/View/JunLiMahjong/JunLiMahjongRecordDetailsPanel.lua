
---

require "Common.define"
local Event = require "events"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local userData = require "Common.UserData"
local luaAppConfig = require "Common.LuaAppConfig"
local json = require "cjson"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongRecordDetailsPanel = {};
local this = JunLiMahjongRecordDetailsPanel;

local scrollViewItems
local imageClose
local imageWaiting

-- local isFromClub

local ScrollViewItem
local gameType
--启动事件--
function JunLiMahjongRecordDetailsPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongRecordDetailsPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
end

function JunLiMahjongRecordDetailsPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongRecordDetailsPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
end

function JunLiMahjongRecordDetailsPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 

    imageClose = LuaHelper.FindComponent(transform, "Image_Close", "Image")
    listener = UIEventListener.Get(imageClose.gameObject)
    listener.onClick = this.OnClickClose

    scrollViewItems = LuaHelper.FindComponent(transform, "ScrollView", "ScrollRect")

    imageWaiting = LuaHelper.FindComponent(transform, "Image_Waiting", "Image")

    listener = nil 

end

function JunLiMahjongRecordDetailsPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    scrollViewItems = nil 
    imageClose = nil 
    imageWaiting = nil 

    -- isFromClub = nil 

    ScrollViewItem = {} 
    gameType = nil 
    --logWarn("JunLiMahjongRecordDetailsPanel.OnDestroy---->>>");
end

function JunLiMahjongRecordDetailsPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    -- if argTable.isFromClub ~= nil then 
    --     isFromClub = argTable.isFromClub
    -- else
    --     isFromClub = false
    -- end
    if argTable ~= nil and argTable.index ~= nil and argTable.gameType ~= nil then 
        gameType = argTable.gameType
        coroutine.start(this.Http_coroutine,argTable.index)
        LuaHelper.SetActive(imageWaiting, false)
    end
end


function JunLiMahjongRecordDetailsPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRecordDetailsPanel")
end

function JunLiMahjongRecordDetailsPanel.Http_coroutine(index)
    local url 
    if gameType == 1 then 
        url = string.format("http://%s:7707/mahjong.video.RecordInfo_myRecordRoomVideo.shtml",luaAppConfig.HallHost)
    elseif gameType == 2 then 
        url = string.format("http://%s:7708/mahjong.video.RecordInfo_myRecordRoomVideo.shtml",luaAppConfig.HallHost)
    end
    UnityEditorLog(url)
    UnityEditorLog("uniqueCode=" .. index)
    local from = WWWForm()
    from:AddField("uniqueCode", index)
    local www = WWW(url,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        if msg.code == 0 then
            if msg.list ~= nil then 
                local data = msg.list -- json.decode(msg.list)
                this.SetScrollViewData(scrollViewItems,data,this.ShangScrollView)
            end
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取战绩失败"})
        end
    end
end



function JunLiMahjongRecordDetailsPanel.SetScrollViewData(go, data, fun)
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
        print("SetScrollViewData Item 为空")
    end
end

function JunLiMahjongRecordDetailsPanel.ShangScrollView(go, data)
    -- print(string.format("----LoginPanel.ShangScrollView---->%s",getTableString(data)))
    -- local image1 = LuaHelper.FindComponent(go.transform,"Image_1","Image")
    -- local imagePicture = LuaHelper.FindComponent(go.transform,"Image_Picture","RawImage")

    local textRound = LuaHelper.FindComponent(go.transform,"Text_Round","Text")
    local textRoomId = LuaHelper.FindComponent(go.transform,"Text_RoomId","Text")
    local textTime = LuaHelper.FindComponent(go.transform,"Text_Time","Text")
    local click = LuaHelper.FindComponent(go.transform,"Image_Playback","Image")
    local textClick = LuaHelper.FindComponent(go.transform,"Image_Playback/Text","Text")
    local player = {}
    for i=1,4 do
        local item = {}
        item.player = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d",i),"Image")
        item.textName = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Text_Name",i),"Text")
        item.textID = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Text_ID",i),"Text")
        item.textScore = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Text_Score",i),"Text")
        LuaHelper.SetActive(item.player,false)
        table.insert(player,item)
    end

    if nil ~= data then
        textClick.text = data.id
        textRoomId.text = string.format("房号:%s" , data.roomId) 
        textRound.text = data.currentBaNo
        textTime.text = os.date("%Y/%m/%d  %H:%M:%S",(tonumber(data.createTime)/1000))
        if data.currentScoreInfo ~= nil then 
            local info = json.decode(data.currentScoreInfo)
            for i,v in ipairs(info) do
                player[i].textName.text = v.nickName
                player[i].textID.text = string.format("ID:%s" , v.userId)
                player[i].textScore.text = v.score
                if v.score >= 0 then 
                    player[i].textScore.text = string.format("<color=#2EB583FF>%d</color>",v.score)
                else
                    player[i].textScore.text = string.format("<color=#FF340CFF>%d</color>",v.score)
                end
                LuaHelper.SetActive(player[i].player,true)
            end
        end

        local listener = UIEventListener.Get(click.gameObject)
        listener.onClick = this.OnClickChoseItem
    end
    if data.haveVideoContent == "Y" then 
        LuaHelper.SetActive(click, true)
    else
        LuaHelper.SetActive(click, false)
    end
    -----Test-----
    -- if Application.platform == RuntimePlatform.WindowsEditor or Application.platform == RuntimePlatform.WindowsPlayer then 
    --     LuaHelper.SetActive(click, true)
    -- else
    --     LuaHelper.SetActive(click, false)
    -- end
    ----------------
    LuaHelper.SetActive(go, true)
end

function JunLiMahjongRecordDetailsPanel.OnClickChoseItem(go)
    local textClick = LuaHelper.FindComponent(go.transform,"Text","Text")
    if textClick == nil then 
        return 
    end
    if textClick.text == nil or textClick.text == "" then 
        return 
    end
    -- Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRecordDetailsPanel",textClick.text)
    LuaHelper.SetActive(imageWaiting, true)
    coroutine.start(this.Http_coroutine1,textClick.text)
end

function JunLiMahjongRecordDetailsPanel.Http_coroutine1(index)
    local url 
    if gameType == 1 then 
        url = string.format("http://%s:7707/mahjong.video.RecordInfo_recordRoomVideoById.shtml",luaAppConfig.HallHost)
    elseif gameType == 2 then 
        url = string.format("http://%s:7708/mahjong.video.RecordInfo_recordRoomVideoById.shtml",luaAppConfig.HallHost)
    end
    UnityEditorLog(url)
    UnityEditorLog("id=" .. index .. "&returnType=" .. "TEXT")
    local from = WWWForm()
    from:AddField("id", tonumber(index))
    from:AddField("returnType", "TEXT")
    local www = WWW(url,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        if msg.code == 0 then
            local fun = function()
                if IsPanelActive("ClubInfoPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubInfoPanel");
                end
                if IsPanelActive("ClubRoomPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel");
                end
                if IsPanelActive("ClubViewPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubViewPanel");
                end
                if IsPanelActive("JunLiMahjongMainPanel") then
                    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongMainPanel")
                end
                if not IsPanelActive("MainPanel") then
                    Event.Brocast(GameEvent.ShowUI,"MainPanel", {from = "JunLiMahjong"})
                end
                if IsPanelActive("JunLiMahjongRecordPanel") then
                    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRecordPanel")
                end
                Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGamePanel",msg)
                if IsPanelActive("JunLiMahjongRecordDetailsPanel") then
                    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRecordDetailsPanel")
                end
            end

            local tbl = {}
            if gameType == 1 then 
                tbl.game = "ZhuanZhuanMahjong"
            elseif gameType == 2 then 
                tbl.game = "HongZhongBaoMahjong"
            end
            tbl.callBackFun = fun
            Event.Brocast(GameEvent.PlayVideoFromClub,tbl)
        else
            LuaHelper.SetActive(imageWaiting, false)
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取战绩失败"})
        end
    end
end

function JunLiMahjongRecordDetailsPanel.PlayVideo()
    -- body
end