--
--require "event"
local Event = require "events"
--local cmdHandler = require "Network.CmdHandler"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"

local transform
local gameObject
local luaBehaviour

local textNickName
local textID
local textIP
local rawImageHead
local textRoomCard
local textTime
local imageBoy
local imageGirl
local textDiamond
local textGold
local textNiuDou
local textMaQuan

PlayerMsgsPanel = {}
local this = PlayerMsgsPanel

local btnClose

--启动事件--
function PlayerMsgsPanel.Init(obj)
	gameObject = obj
	transform = obj.transform
	luaBehaviour = transform:GetComponent("LuaBehaviour")

	this.InitPanel()
	--logWarn("Init lua--->>"..gameObject.name)
end

function PlayerMsgsPanel.OnDestroy()
	transform = nil
	gameObject = nil
	luaBehaviour = nil
	textNickName = nil
	textID = nil
	textIP = nil
	rawImageHead = nil
	textRoomCard = nil
	textTime = nil
	imageBoy = nil
	imageGirl = nil
	textDiamond = nil 
	textGold = nil 
	textNiuDou = nil 
	textMaQuan = nil
end

function PlayerMsgsPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name)
end

function PlayerMsgsPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name)
end

function PlayerMsgsPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name)
end



--初始化面板--
function PlayerMsgsPanel.InitPanel()
	btnClose = LuaHelper.FindComponent(transform, "Button_Close", "Button")
	local listener = UIEventListener.Get(btnClose.gameObject)
	listener.onClick = this.OnClickClose

	textNickName = LuaHelper.FindComponent(transform, "Text_NickName", "Text")
	textID = LuaHelper.FindComponent(transform, "Text_ID", "Text")
	textIP = LuaHelper.FindComponent(transform, "Text_IP", "Text")
	-- textRoomCard = LuaHelper.FindComponent(transform, "Image_RoomCarebg/Text_RoomCard", "Text")
	textTime =  LuaHelper.FindComponent(transform, "Text_Time", "Text")
	rawImageHead = LuaHelper.FindComponent(transform, "Head/RawImage_Head", "RawImage")

	imageBoy = LuaHelper.FindComponent(transform, "Image_Boy", "Image")
	imageGirl = LuaHelper.FindComponent(transform, "Image_Girl", "Image")

	textDiamond = LuaHelper.FindComponent(transform, "Image_Diamond/Text_Diamond", "Text")
	textGold = LuaHelper.FindComponent(transform, "Image_Gold/Text_Gold", "Text")
	textNiuDou = LuaHelper.FindComponent(transform, "Image_NiuDou/Text_NiuDou", "Text")
	textRoomCard = LuaHelper.FindComponent(transform, "Image_RoomCard/Text_RoomCard", "Text")
	textMaQuan = LuaHelper.FindComponent(transform, "Image_MaQuan/Text_MaQuan", "Text")
	-- this.UpdatePlayerMes()
end

function PlayerMsgsPanel.ShowViewByArgs(argTable)
	this.UpdatePlayerMes()
end

function PlayerMsgsPanel.OnClickClose(go)
	--logWarn("------------------------------>>>>>>>>>>>>>关闭玩家信息")
	Event.Brocast(GameEvent.CloseUI,"PlayerMsgsPanel")
end

function PlayerMsgsPanel.UpdatePlayerMes()
	textNickName.text = userData.NickName
	textID.text = userData.ID

	
	textIP.text = userData.clientIP
	-- textIP.text = AppConst.Host
	textTime.text = os.date("%Y/%m/%d",os.time())
	uiUtils.UpdateRawHead(userData.Head, rawImageHead)
	if userData.Sex == 1 then
		LuaHelper.SetActive(imageBoy, false)
		LuaHelper.SetActive(imageGirl, true)
	end
	textDiamond.text = userData.Diamond
	textGold.text = PecuniaryUnit(userData.NiuDou)
	textNiuDou.text = userData.NiuDou
	textRoomCard.text = userData.RoomCard
	textMaQuan.text = userData.MaQuan
end
