---
--- Created by Tool
--- DateTime: 
--- Des: GameEnd 
---

require "Common.define"
require "Logic.JunLiMahjong.JunLiMahjongEvent"
local Event = require "events"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"
local shareUtils = require "Util.ShareUtils"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongGameEndPanel = {};
local this = JunLiMahjongGameEndPanel;

local textRoomId
local textRound
local textTime
local players = {}
local btnShare
local btnReturn
local btnClose
local textInfo

-------------------------------------------------------------
local ScrollViewItem

--启动事件--
function JunLiMahjongGameEndPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongGameEndPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function JunLiMahjongGameEndPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongGameEndPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function JunLiMahjongGameEndPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 
    textRoomId = LuaHelper.FindComponent(transform, "Text_RoomId", "Text")
    textRound = LuaHelper.FindComponent(transform, "Text_Round", "Text")
    textTime = LuaHelper.FindComponent(transform, "Text_Time", "Text")

    btnShare = LuaHelper.FindComponent(transform,"Button_Share","Button")
    listener = UIEventListener.Get(btnShare.gameObject)
    listener.onClick = this.OnClickShare

    btnReturn = LuaHelper.FindComponent(transform,"Button_Return","Button")
    listener = UIEventListener.Get(btnReturn.gameObject)
    listener.onClick = this.OnClickReturn

    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickReturn

    players = {}
    for i=1,4 do
    	local item = {}
    	item.player = LuaHelper.FindComponent(transform,string.format("players/Image_List%d",i),"Image")
    	item.imageHead = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Image_HeadBg/Image_Head",i),"RawImage")
    	item.textName = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_Name",i),"Text")
    	item.textID = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_ID",i),"Text")
        item.scrollViewList = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/ScrollView_List%d",i,i),"ScrollRect")
    	item.textTotalLose = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_TotalLose",i),"Text")
    	item.textTotalWin = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_TotalWin",i),"Text")
    	--item.textZiMo = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_ZiMoNum",i),"Text")
    	--item.textDianPaoHu = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_DianPaoNum",i),"Text")
    	---- item.textZhongMa = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_ZhongMaNum",i),"Text")
    	---- item.textGang = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_GangNum",i),"Text")
    	--item.textJiFen = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_JiFenNum",i),"Text")
    	--item.textMaQuan = LuaHelper.FindComponent(transform,string.format("players/Image_List%d/Text_MaQuanNum",i),"Text")
    	table.insert(players,item)
    end

    textInfo= LuaHelper.FindComponent(transform, "Image_Info/Text_Info", "Text")
end

function JunLiMahjongGameEndPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    -- 大结算(正常结束/解散)弹出时停掉牌桌背景音乐，避免"打牌声还在"。
    Event.Brocast(GameEvent.PlayBGM,1)

    -- 只显示「返回大厅」：隐藏分享微信 + 关闭按钮，并把返回按钮水平居中。
    if btnShare ~= nil then
        LuaHelper.SetActive(btnShare.gameObject, false)
    end
    if btnClose ~= nil then
        LuaHelper.SetActive(btnClose.gameObject, false)
    end
    if btnReturn ~= nil then
        local pos = btnReturn.transform.anchoredPosition
        btnReturn.transform.anchoredPosition = Vector2(0, pos.y)
    end

    textTime.text = os.date("%Y-%m-%d %H:%M")
    textRoomId.text = string.format("房间号:%s",tostring(argTable.roomId))
    textRound.text = tostring(argTable.round)
    
    if (nil ~= argTable) then
        ---------------------------------------------------------------------------------------------
        local getInfoFun = function(userId)
            if (nil ~= argTable.playerInfo) then
                for k,v in ipairs(argTable.playerInfo) do
                    if v.userId == userId then
                        return v
                    end
                end
            end
            return {}
        end
        ---------------------------------------------------------------------------------------------
        -- 漳浦麻将 1264 的 totalCalculate 是平铺 [{userId, score}](每人最终总分,无逐局明细)，
        -- 直接按 userId 渲染；不再按逐局 currentBaNo/data 展开(那是其他四家游戏总结算的格式)。
        local index = 1
        if (nil ~= argTable.totalCalculate) then
            for k, v in ipairs(argTable.totalCalculate) do
                if (nil ~= v.userId) and (index >= 1) and (index <= 4) then
                    local tab = getInfoFun(v.userId)
                    players[index].textName.text = tab.nickName or ""
                    players[index].textID.text = string.format("ID:%s", tostring(v.userId))
                    uiUtils.UpdateRawHead(tab.icon, players[index].imageHead)

                    local total = v.score or 0
                    if total >= 0 then
                        players[index].textTotalWin.text = tostring(total)
                        LuaHelper.SetActive(players[index].textTotalWin, true)
                        LuaHelper.SetActive(players[index].textTotalLose, false)
                    else
                        players[index].textTotalLose.text = tostring(total)
                        LuaHelper.SetActive(players[index].textTotalLose, true)
                        LuaHelper.SetActive(players[index].textTotalWin, false)
                    end

                    -- 无逐局明细，隐藏逐局滚动列表
                    LuaHelper.SetActive(players[index].scrollViewList, false)

                    LuaHelper.SetActive(players[index].player, true)
                    index = index + 1
                end
            end
        end
        -- 隐藏未用到的玩家槽位(漳浦2人桌，第3/4槽留空)
        for i = index, 4 do
            LuaHelper.SetActive(players[i].player, false)
        end
        -----------------------------------------------------------------------------------------
        if (nil ~= argTable.rule) then
            local mapai = tostring(argTable.rule.mapai)
            local baNum = tostring(argTable.rule.baNum)
            local playerNum = tostring(argTable.rule.playerNum)
            local difen = tostring(argTable.rule.difen)
            local zhangfen = tostring(argTable.rule.zhangfen)
            local payType = "房主支付"
            local tanpai = "否"
            if (nil ~= argTable.rule.tanpai) and (argTable.rule.tanpai) then
                tanpai = "是"
            end
            local sxe = "否"
            if (nil ~= argTable.rule.sxe) and (argTable.rule.sxe) then
                sxe = "是"
            end
            textInfo.text = string.format("抓花:%s颗   局数:%s局\n人数:%s人   计分:%s涨%s\n支付:%s   探牌:%s\n防作弊:%s",
                    mapai,
                    baNum,
                    playerNum,
                    difen,
                    zhangfen,
                    payType,
                    tanpai,
                    sxe
            )
        end
    end
end

function JunLiMahjongGameEndPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    textRoomId = nil 
    textRound = nil 
    textTime = nil 
    btnShare = nil 
    btnReturn = nil 
    btnClose = nil 
    players = nil

    ScrollViewItem = {}
    --logWarn("JunLiMahjongGameEndPanel.OnDestroy---->>>");
end

function JunLiMahjongGameEndPanel.SetScrollViewData(go, data, fun)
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


function JunLiMahjongGameEndPanel.SetScrollViewItem(go, data)
    local textScore = LuaHelper.FindComponent(go.transform,"Text_Score","Text")
    local textNum = LuaHelper.FindComponent(go.transform,"Text_Num","Text")

    if nil ~= data then
        if nil ~= data.currentBaNo then
            textNum.text = string.format("第%s局",tostring(data.currentBaNo))
        else
            textNum.text = ""
        end
        if nil ~= data.winScore then
            textScore.text = tostring(data.winScore)
        else
            textScore.text = ""
        end
    end
    LuaHelper.SetActive(go, true)
end

--function JunLiMahjongGameEndPanel.SetPlayerData(tbl)
--	for k,v in pairs(tbl) do
--		players[k].textName.text = v.nickName
--		players[k].textID.text = string.format("ID:%d",v.userId)
--		uiUtils.UpdateRawHead(v.headIcon,players[k].imageHead)
--
--		players[k].textZiMo.text = v.zimoNum
--		players[k].textDianPaoHu.text = v.dianpaohuNum
--		-- players[k].textZhongMa.text = v.zhongmaNum
--		-- players[k].textGang.text = v.gangNum
--        if v.score >= 0 then
--            players[k].textJiFen.text = string.format("<color=#2EB583FF>%d</color>",v.score)
--        else
--		    players[k].textJiFen.text = string.format("<color=#FF340CFF>%d</color>",v.score)
--        end
--		players[k].textMaQuan.text = v.maquan
--		LuaHelper.SetActive(players[k].player,true)
--	end
--end

function JunLiMahjongGameEndPanel.OnClickShare()
    --local shareName = string.format("zzmj%s.png",os.date("%m%d%H%M"))
    --Application.CaptureScreenshot(shareName)
    --
    --local content = cn.sharesdk.unity3d.ShareContent.New()
    --content:SetText("{转转麻将}")
    --content:SetTitle("[转转麻将]")
    --content:SetImagePath(Application.persistentDataPath .. "/" .. shareName)
    --content:SetUrl("https://fir.im/zzmjio")
    --content:SetShareType(cn.sharesdk.unity3d.ContentType.Image)
    --shareUtils.ShareWeChat(content)

    if (Application.platform == RuntimePlatform.Android)  then
        LuaHelper.ScreenShotFull("shotShare.png")
    elseif (Application.platform == RuntimePlatform.IPhonePlayer) then
        Application.CaptureScreenshot("shotShare.png")
    end

    local fun = function()
        local content = cn.sharesdk.unity3d.ShareContent.New()
        content:SetText("{漳浦麻将}")
        content:SetTitle("[漳浦麻将]")
        content:SetImagePath(Application.persistentDataPath .. "/shotShare.png")
        content:SetUrl("https://cap.dfabu.com/ZBvu")
        content:SetShareType(cn.sharesdk.unity3d.ContentType.Image)
        shareUtils.ShareWeChat(content)
    end
    local timer = Timer.New(fun, 1, 1, false)
    timer:Start()
end

function JunLiMahjongGameEndPanel.OnClickReturn()
    Event.Brocast(JunLiMahjongEvent.ReturnMain)

    if IsPanelActive("JunLiMahjongGameEndPanel") then
        Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGameEndPanel")
    end

    -- if IsPanelActive("JunLiMahjongRoundEndPanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
    -- end
    -- if IsPanelActive("JunLiMahjongVoteDissolvePanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongVoteDissolvePanel")
    -- end
    -- if IsPanelActive("JunLiMahjongRoomRulePanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoomRulePanel")
    -- end
    -- if IsPanelActive("JunLiMahjongChatPanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongChatPanel")
    -- end
    -- if IsPanelActive("SettingPanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"SettingPanel")
    -- end
    -- if IsPanelActive("JunLiMahjongDeskPanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongDeskPanel")
    -- end
    -- if IsPanelActive("JunLiMahjongGamePanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGamePanel")
    -- end
    -- if not IsPanelActive("JunLiMahjongMainPanel") then 
    --     Event.Brocast(GameEvent.ShowUI,"JunLiMahjongMainPanel")
    -- end
    -- if IsPanelActive("JunLiMahjongGameEndPanel") then 
    --     Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGameEndPanel")
    -- end
end