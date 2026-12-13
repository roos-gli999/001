
---

require "Common.define"
local Event = require "events"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local userData = require "Common.UserData"
local luaAppConfig = require "Common.LuaAppConfig"
local json = require "cjson"

local cmd_1107 = require "Network.cmd.1107"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongRecordPanel = {};
local this = JunLiMahjongRecordPanel;

local scrollViewItems
local imageClose
local toggleZZMJ
local toggleHZB
local imageWaiting
-- local isFromClub

local ScrollViewItem
local clubId
local gameType
--启动事件--
function JunLiMahjongRecordPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongRecordPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1107.cmd, this.Callback1107)
end

function JunLiMahjongRecordPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongRecordPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1107.cmd, this.Callback1107)
end

function JunLiMahjongRecordPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 

    imageClose = LuaHelper.FindComponent(transform, "Image_Close", "Image")
    listener = UIEventListener.Get(imageClose.gameObject)
    listener.onClick = this.OnClickClose

    scrollViewItems = LuaHelper.FindComponent(transform, "ScrollView", "ScrollRect")

    toggleZZMJ = LuaHelper.FindComponent(transform,"ToggleGroup/Toggle_ZZMJ","Toggle")
    toggleZZMJ.onValueChanged:AddListener(this.onValueChangedGameType)
    toggleHZB = LuaHelper.FindComponent(transform,"ToggleGroup/Toggle_HZB","Toggle")
    -- toggleHZB.onValueChanged:AddListener(this.onValueChangedGameType)

    
    imageWaiting = LuaHelper.FindComponent(transform, "Waiting_Img", "Image")

    listener = nil 

end

function JunLiMahjongRecordPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    imageClose = nil 
    scrollViewItems = nil 
    toggleZZMJ = nil 
    toggleHZB = nil 
    imageWaiting = nil 

    -- isFromClub = nil 

    ScrollViewItem = {} 
    clubId = nil 
    gameType = nil 
    --logWarn("JunLiMahjongRecordPanel.OnDestroy---->>>");
end

function JunLiMahjongRecordPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    LuaHelper.SetActive(imageWaiting,false)
    if argTable ~= nil and argTable.clubId ~= nil then 
        clubId = argTable.clubId
    end
    this.onValueChangedGameType()
end


function JunLiMahjongRecordPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRecordPanel")
end

function JunLiMahjongRecordPanel.onValueChangedGameType(go)
    if toggleZZMJ.isOn == true then 
        gameType = 1
        -- this.SetScrollViewData(ClubRoomScrollView,zzmjRoomTbl,this.SetScrollViewItem)
        if clubId ~= nil then 
            cmd_1107.request(clubId,"zhuanzhuanmajiang")
            LuaHelper.SetActive(imageWaiting,true)
        else
            coroutine.start(this.Http_coroutine,"zhuanzhuanmajiang")
        end
    elseif toggleHZB.isOn == true then 
        gameType = 2
        -- this.SetScrollViewData(ClubRoomScrollView,hzbRoomTbl,this.SetScrollViewItem)
        if clubId ~= nil then 
            cmd_1107.request(clubId,"hongzhongbaomajiang")
            LuaHelper.SetActive(imageWaiting,true)
        else
            coroutine.start(this.Http_coroutine,"hongzhongbaomajiang")
        end
    end
end

function JunLiMahjongRecordPanel.Callback1107(msg)
    UnityEditorLog(string.format("-----s2c----1107msg---->>:%s",getTableString(msg)))
    LuaHelper.SetActive(imageWaiting,false)

    if msg.code ~= 0 then 
        return 
    end
    if msg.list ~= nil then 
        local data = {} --msg.list -- json.decode(msg.list)
        for i,v in ipairs(msg.list) do
            table.insert(data,v)
        end
        this.SetScrollViewData(scrollViewItems,data,this.ShangScrollView)
    end
end

function JunLiMahjongRecordPanel.Http_coroutine(zone)
    LuaHelper.SetActive(imageWaiting,true)
    local url
    if zone == "zhuanzhuanmajiang" then 
        url = string.format("http://%s:7707/mahjong.video.RecordInfo_myRecordRoom.shtml",luaAppConfig.HallHost)
    elseif zone == "hongzhongbaomajiang" then 
        url = string.format("http://%s:7708/mahjong.video.RecordInfo_myRecordRoom.shtml",luaAppConfig.HallHost)
    end
    UnityEditorLog(url)
    UnityEditorLog("?gameCode=" .. zone .. "&userId=" .. userData.ID)
    local from = WWWForm()
    from:AddField("gameCode", zone)
    from:AddField("userId", userData.ID)
    local www = WWW(url,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
        LuaHelper.SetActive(imageWaiting,false)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        if msg.code == 0 then
            if msg.list ~= nil then 
                local data = {} --msg.list -- json.decode(msg.list)
                for i,v in ipairs(msg.list) do
                    table.insert(data,1,v)
                end
                this.SetScrollViewData(scrollViewItems,data,this.ShangScrollView)
            end
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取战绩失败"})
        end
    end
end



function JunLiMahjongRecordPanel.SetScrollViewData(go, data, fun)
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

function JunLiMahjongRecordPanel.ShangScrollView(go, data)
    -- print(string.format("----LoginPanel.ShangScrollView---->%s",getTableString(data)))
    -- local image1 = LuaHelper.FindComponent(go.transform,"Image_1","Image")
    -- local imagePicture = LuaHelper.FindComponent(go.transform,"Image_Picture","RawImage")
    local imageCard = LuaHelper.FindComponent(go.transform,"Image_RoomCard","Image")
    local textCard = LuaHelper.FindComponent(go.transform,"Image_RoomCard/Text_RoomCard","Text")

    local textRoomId = LuaHelper.FindComponent(go.transform,"Text_RoomId","Text")
    local textTime = LuaHelper.FindComponent(go.transform,"Text_Time","Text")
    local click = LuaHelper.FindComponent(go.transform,"Image_Detail","Image")
    local textClick = LuaHelper.FindComponent(go.transform,"Image_Detail/Text","Text")
    local player = {}
    for i=1,4 do
        local item = {}
        item.player = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d",i),"Image")
        item.textName = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Text_Name",i),"Text")
        item.textID = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Text_ID",i),"Text")
        item.textScore = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Text_Score",i),"Text")
        item.imageFangZhu = LuaHelper.FindComponent(go.transform,string.format("Image_Player%d/Image_FangZhu",i),"Image")
        LuaHelper.SetActive(item.imageFangZhu,false)
        LuaHelper.SetActive(item.player,false)
        table.insert(player,item)
    end

    if nil ~= data then
        textClick.text = data.uniqueCode
        textRoomId.text =  string.format("房号:%s" , data.roomId) 
        textTime.text = os.date("%Y/%m/%d  %H:%M:%S",(tonumber(data.createTime)/1000))
        if data.xhcard ~= nil then 
            textCard.text = "x" .. data.xhcard
            LuaHelper.SetActive(imageCard, true)
        else
            LuaHelper.SetActive(imageCard, false)
        end
        if data.currentScoreInfo ~= nil then 
            local info = json.decode(data.currentScoreInfo)
            for i,v in ipairs(info) do
                if data.createUserId ~= nil then 
                    if data.createUserId == v.userId then 
                        LuaHelper.SetActive(player[i].imageFangZhu, true)
                    end
                end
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
    LuaHelper.SetActive(go, true)
end

function JunLiMahjongRecordPanel.OnClickChoseItem(go)
    local textClick = LuaHelper.FindComponent(go.transform,"Text","Text")
    if textClick == nil then 
        return 
    end
    if textClick.text == nil or textClick.text == "" then 
        return 
    end
    local temp = {}
    temp.index = textClick.text
    temp.gameType = gameType

    -- temp.isFromClub = isFromClub
    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRecordDetailsPanel",temp)
end