---
--- Created by Tool
--- DateTime: 
--- Des: 牌局结束 
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local shareUtils = require "Util.ShareUtils"
local cmd_1105 = require "Network.cmd.1105"
local luaAppConfig = require "Common.LuaAppConfig"
local cmd_connection = require "Network.cmd.connection"

local transform;
local gameObject;
local luaBehaviour;

local Bg_Btn;
local ResultScrollView;
local Head_RImg;
local Name_Txt;
local ID_Txt;
local Result_Txt;
local WeChat_Btn;
local XianLiao_Btn;
local Return_Btn;
local Return_Txt;

----------------------------------------------------------
local ScrollViewItem = {};

local clubId;

BaoZiResultPanel = {};
local this = BaoZiResultPanel;


--启动事件--
function BaoZiResultPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function BaoZiResultPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function BaoZiResultPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function BaoZiResultPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function BaoZiResultPanel.InitPanel()
  --logWarn("InitPanel---->>>"..gameObject.name);
  	local listener = nil;
	Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
	listener = UIEventListener.Get(Bg_Btn.gameObject)
	listener.onClick = this.BgBtnEvent

	ResultScrollView = LuaHelper.FindComponent(transform, "ResultScrollView", "ScrollRect")
	Head_RImg = LuaHelper.FindComponent(transform, "BigWinner/HeadBg_Img/Mask/Head_RImg", "RawImage");
	Name_Txt = LuaHelper.FindComponent(transform, "BigWinner/Name_Txt", "Text");
	ID_Txt = LuaHelper.FindComponent(transform, "BigWinner/ID_Txt", "Text");
	Result_Txt = LuaHelper.FindComponent(transform, "BigWinner/Result_Img/Result_Txt", "Text");

	WeChat_Btn = LuaHelper.FindComponent(transform, "WeChat_Btn", "Button")
	listener = UIEventListener.Get(WeChat_Btn.gameObject)
	listener.onClick = this.WeChatBtnEvent

	XianLiao_Btn = LuaHelper.FindComponent(transform, "XianLiao_Btn", "Button")
	listener = UIEventListener.Get(XianLiao_Btn.gameObject)
	listener.onClick = this.XianLiaoBtnEvent

	Return_Btn = LuaHelper.FindComponent(transform, "Return_Btn", "Button")
	listener = UIEventListener.Get(Return_Btn.gameObject)
	listener.onClick = this.ReturnBtnEvent

	Return_Txt = LuaHelper.FindComponent(transform, "Return_Btn/Text", "Text")

	-- 牌局结束只保留"返回俱乐部":隐藏微信分享和闲聊分享,并把返回按钮挪到闲聊分享原来的位置
	local xianliaoRt = LuaHelper.FindRectTransform(transform, "XianLiao_Btn")
	local returnRt = LuaHelper.FindRectTransform(transform, "Return_Btn")
	if xianliaoRt and returnRt then
		returnRt.anchoredPosition = xianliaoRt.anchoredPosition
	end
	LuaHelper.SetActive(WeChat_Btn.gameObject, false)
	LuaHelper.SetActive(XianLiao_Btn.gameObject, false)
end

function BaoZiResultPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	if (nil ~= argTable) then
		if (nil ~= argTable.info) then
			-- local bigWinnerList = {}
			local bigWinner = nil
			for k, v in ipairs(argTable.info) do
				if v.isBinWinner == 1 then
					-- table.insert(bigWinnerList,v)
					bigWinner = v
					break ;
				end
			end
			this.SetScrollViewData(ResultScrollView, argTable.info, this.ResultScrollView)
			if nil ~= bigWinner then
				this.InitBigWinner(bigWinner)
			end
		end
		if (nil ~= argTable.clubId) and (0 ~= argTable.clubId) then
			clubId = argTable.clubId
			Return_Txt.text = "返回俱乐部"
		else
			clubId = 0
			Return_Txt.text = "返回大厅"
		end
		-- 注意:不要再用 argTable.winScore(查看者自己的分)覆盖中间大赢家的分,
		-- 大赢家分数已在 InitBigWinner 里按大赢家自己的 winScore 设置。
	end
end

function BaoZiResultPanel.OnDestroy()
	transform = nil;
	gameObject= nil;
	luaBehaviour= nil;

	Bg_Btn = nil;
	ResultScrollView = nil;
	Head_RImg = nil;
	Name_Txt = nil;
	ID_Txt = nil;
	Result_Txt = nil;
	WeChat_Btn = nil;
	XianLiao_Btn = nil;
	Return_Btn = nil;

	----------------------------------------------------------
	ScrollViewItem = {};
	clubId = nil;
  --logWarn("BaoZiResultPanel.OnDestroy---->>>");
end

-------------------------------------------------------------------------------------------------
function BaoZiResultPanel.SetScrollViewData(go, data, fun)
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

function BaoZiResultPanel.ResultScrollView(go, data)
	local Head_RImg = LuaHelper.FindComponent(go.transform,"HeadBg_Img/Mask/Head_RImg","RawImage")
	local Name_Txt = LuaHelper.FindComponent(go.transform,"Name_Txt","Text")
	local ID_Txt = LuaHelper.FindComponent(go.transform,"ID_Txt","Text")
	local Result_Txt = LuaHelper.FindComponent(go.transform,"Result_Txt","Text")
	local IsBigWinner_Img = LuaHelper.FindComponent(go.transform,"IsBigWinner_Img","Image")
    if nil ~= data then
   			-- userId : int 玩家id
			-- score :int 玩家输赢分数
			-- head String 玩家头像
			-- isBinWinner  int    0不是大赢家 可能有多个   1大赢家可能也有多个
		if nil~=data.nickName then
			Name_Txt.text = data.nickName
		end
		if nil~=data.userId then
			ID_Txt.text = "ID:" .. data.userId
		end
    	if nil~=data.score then
    		Result_Txt.text = data.score
		end
		if nil~=data.head then
			uiUtils.UpdateRawHead(data.head,Head_RImg);
		end
		if (nil~=data.isBinWinner) and ( 1 == data.isBinWinner) then
			LuaHelper.SetActive(IsBigWinner_Img,true)	
		else
			LuaHelper.SetActive(IsBigWinner_Img,false)
		end

    end
    LuaHelper.SetActive(go, true)
end

function BaoZiResultPanel.InitBigWinner(data)
	if nil~=data.nickName then
		Name_Txt.text = data.nickName
	end
	if nil~=data.userId then
		ID_Txt.text = data.userId
	end
	if nil~=data.head then
		uiUtils.UpdateRawHead(data.head,Head_RImg);
	end
	-- 中间大赢家显示的分数要是【大赢家的分数】(不是查看者自己的)
	local ws = data.winScore or data.score
	if nil ~= ws then
		Result_Txt.text = (tonumber(ws) and tonumber(ws) > 0) and ("+" .. tostring(ws)) or tostring(ws)
	end
end

-----------------------------------------点击事件------------------------------------------------

function BaoZiResultPanel.BgBtnEvent(go)
	UnityEditorLog("BaoZiResultPanel.BgBtnEvent(go) 点击")

end

function BaoZiResultPanel.WeChatBtnEvent(go)
	UnityEditorLog("BaoZiResultPanel.WeChatBtnEvent(go) 点击")
	--Application.CaptureScreenshot("shotShare.png")
	--
	--local content = cn.sharesdk.unity3d.ShareContent.New()
	--content:SetText("{欢乐吓牌}")
	--content:SetTitle("[欢乐吓牌]")
	--content:SetImagePath(Application.persistentDataPath .. "/shotShare.png")
	--content:SetUrl("https://cap.dfabu.com/ZBvu")
	--content:SetShareType(cn.sharesdk.unity3d.ContentType.Image)
	--shareUtils.ShareWeChat(content)

	if (Application.platform == RuntimePlatform.Android)  then
		LuaHelper.ScreenShotFull("shotShare.png")
	elseif (Application.platform == RuntimePlatform.IPhonePlayer) then
		Application.CaptureScreenshot("shotShare.png")
	end

	local fun = function()
		local content = cn.sharesdk.unity3d.ShareContent.New()
		content:SetText("{欢乐吓牌}")
		content:SetTitle("[欢乐吓牌]")
		content:SetImagePath(Application.persistentDataPath .. "/shotShare.png")
		content:SetUrl("https://cap.dfabu.com/ZBvu")
		content:SetShareType(cn.sharesdk.unity3d.ContentType.Image)
		shareUtils.ShareWeChat(content)
	end
	local timer = Timer.New(fun, 1, 1, false)
	timer:Start()
end

function BaoZiResultPanel.XianLiaoBtnEvent(go)
	UnityEditorLog("BaoZiResultPanel.XianLiaoBtnEvent(go) 点击")
end

function BaoZiResultPanel.ReturnBtnEvent(go)
	UnityEditorLog("BaoZiResultPanel.ReturnBtnEvent(go) 点击")
	-- 返回来源俱乐部牌桌列表(参考吓牌/十三水):先存clubId(CloseUI会触发OnDestroy清空),优先用CurClubId
	local savedClubId = clubId
	local globalData = require "Common.GlobalData"
	if globalData.CurClubId and globalData.CurClubId ~= 0 then
		savedClubId = globalData.CurClubId
	end
	if not IsPanelActive("MainPanel") then
		Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "BaoZi" ,clubId = savedClubId})
	end
	if IsPanelActive("BaoZiGamePanel") then
		Event.Brocast(GameEvent.CloseUI, "BaoZiGamePanel")
	end
	Event.Brocast(GameEvent.CloseUI, "BaoZiResultPanel")
	-- MainPanel已存在时ShowViewByArgs不会被调用,需手动跳到俱乐部牌桌列表(ClubViewPanel内部会打开ClubRoomPanel)
	if savedClubId ~= nil and savedClubId ~= 0 then
		Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
	end
end