---
--- Created by Tool
--- DateTime: 
--- Des: 牌局结束 
---

require "Common.define"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local shareUtils = require "Util.ShareUtils"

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

XiaPaiResultPanel = {};
local this = XiaPaiResultPanel;


--启动事件--
function XiaPaiResultPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function XiaPaiResultPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
end

function XiaPaiResultPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function XiaPaiResultPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
end

function XiaPaiResultPanel.InitPanel()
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
end

function XiaPaiResultPanel.ShowViewByArgs(argTable)
	--logWarn("ShowViewByArgs---->>>"..gameObject.name);
	-- 隐藏微信/闲聊分享按钮
	LuaHelper.SetActive(WeChat_Btn, false)
	LuaHelper.SetActive(XianLiao_Btn, false)
	-- 返回按钮居中显示
	Return_Btn.transform.localPosition = Vector3.New(0, Return_Btn.transform.localPosition.y, 0)

	if (nil ~= argTable) then
		if (nil ~= argTable.playerInfo) then
			-- local bigWinnerList = {}
			local bigWinner = nil
			for k, v in ipairs(argTable.playerInfo) do
				if v.isBinWinner == 1 then
					-- table.insert(bigWinnerList,v)
					bigWinner = v
					break ;
				end
			end
			this.SetScrollViewData(ResultScrollView, argTable.playerInfo, this.ResultScrollView)
			if nil ~= bigWinner then
				this.InitBigWinner(bigWinner)
			end
		end
		if (nil ~= argTable.clubId) and (0 ~= argTable.clubId) then
			clubId = argTable.clubId
			Return_Txt.text = "返回俱乐部"
		else
			Return_Txt.text = "返回大厅"
		end
	end
end

function XiaPaiResultPanel.OnDestroy()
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
  --logWarn("XiaPaiResultPanel.OnDestroy---->>>");
end

-------------------------------------------------------------------------------------------------
function XiaPaiResultPanel.SetScrollViewData(go, data, fun)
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

function XiaPaiResultPanel.ResultScrollView(go, data)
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
		if nil ~= data.nickName then
			Name_Txt.text = data.nickName
		end
		if nil ~= data.userId then
			ID_Txt.text = data.userId
		end
		if nil ~= data.score then
			Result_Txt.text = data.score
		end
		if nil ~= data.head then
			uiUtils.UpdateRawHead(data.head, Head_RImg);
		end
		if (nil ~= data.isBinWinner) and (1 == data.isBinWinner) then
			LuaHelper.SetActive(IsBigWinner_Img, true)
		else
			LuaHelper.SetActive(IsBigWinner_Img, false)
		end

	end
    LuaHelper.SetActive(go, true)
end

function XiaPaiResultPanel.InitBigWinner(data)
	if nil ~= data.nickName then
		Name_Txt.text = data.nickName
	end
	if nil ~= data.userId then
		ID_Txt.text = data.userId
	end
	if nil ~= data.score then
		Result_Txt.text = tostring(data.score)
	end
	if nil ~= data.head then
		uiUtils.UpdateRawHead(data.head, Head_RImg);
	end
end

-----------------------------------------点击事件------------------------------------------------

function XiaPaiResultPanel.BgBtnEvent(go)
	UnityEditorLog("XiaPaiResultPanel.BgBtnEvent(go) 点击")

end

function XiaPaiResultPanel.WeChatBtnEvent(go)
	UnityEditorLog("XiaPaiResultPanel.WeChatBtnEvent(go) 点击")
	--Application.CaptureScreenshot("shotShare.png")
	--
	--local content = cn.sharesdk.unity3d.ShareContent.New()
	--content:SetText("{欢乐吓牌}")
	--content:SetTitle("[欢乐吓牌]")
	--content:SetImagePath(Application.persistentDataPath .. "/shotShare.png")
	--content:SetUrl("https://cap.dfabu.com/ZBvu")
	--content:SetShareType(cn.sharesdk.unity3d.ContentType.Image)
	--shareUtils.ShareWeChat(content)

	-- 截图分享功能需要Application和ShareSDK，桌面端跳过
	-- if (Application.platform == RuntimePlatform.Android)  then
	-- 	LuaHelper.ScreenShotFull("shotShare.png")
	-- elseif (Application.platform == RuntimePlatform.IPhonePlayer) then
	-- 	Application.CaptureScreenshot("shotShare.png")
	-- end

	local fun = function()
		-- ShareSDK分享功能桌面端不可用
	end
	local timer = Timer.New(fun, 1, 1, false)
	timer:Start()
end

function XiaPaiResultPanel.XianLiaoBtnEvent(go)
	UnityEditorLog("XiaPaiResultPanel.XianLiaoBtnEvent(go) 点击")
end

function XiaPaiResultPanel.ReturnBtnEvent(go)
	UnityEditorLog("XiaPaiResultPanel.ReturnBtnEvent(go) 点击")
	-- 先保存clubId，因为CloseUI会触发OnDestroy清空它
	-- 优先返回"来源俱乐部"(合并俱乐部里 server 给的 clubId 是牌桌所属副俱乐部,中途加入者可能非其成员→积分报"未知错误"且为空)
	local savedClubId = clubId
	local globalData = require "Common.GlobalData"
	if globalData.CurClubId and globalData.CurClubId ~= 0 then
		savedClubId = globalData.CurClubId
	end
	if not IsPanelActive("MainPanel") then
	    Event.Brocast(GameEvent.ShowUI, "MainPanel", { from = "XiaPai" ,clubId = savedClubId})
	end
	if IsPanelActive("XiaPaiGamePanel") then
		Event.Brocast(GameEvent.CloseUI, "XiaPaiGamePanel")
	end
	Event.Brocast(GameEvent.CloseUI, "XiaPaiResultPanel")
	-- MainPanel已存在时ShowViewByArgs不会被调用，需要手动跳转到俱乐部
	if savedClubId ~= nil and savedClubId ~= 0 then
		Event.Brocast(GameEvent.ShowUI, "ClubViewPanel", {clubId = savedClubId})
	end
end