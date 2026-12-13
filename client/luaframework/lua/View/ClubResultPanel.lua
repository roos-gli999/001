--
-- record

require "Common.define"
require "Common.GameEvent"
require "Common.functions"
local List = require "Util.CSharpList"
local Event = require "events"
local uiUtils = require "Util.UiUtils"

local cmd_1123 = require "Network.cmd.1123"

local transform;
local gameObject;
local luaBehaviour;

ClubResultPanel = {};
local this = ClubResultPanel;


local btnExit
local ClubResultScrollView

local ScrollViewItem
--启动事件--
function ClubResultPanel.Init(obj)
	gameObject = obj;
	transform = obj.transform;
	luaBehaviour = transform:GetComponent("LuaBehaviour");

	this.InitPanel();

	--logWarn("Init lua--->>"..gameObject.name);
end

function ClubResultPanel.OnEnableView()
	--logWarn("OnEnableView lua--->>"..gameObject.name);
	Event.AddListener(cmd_1123.cmd,this.CallBack1123)
end

function ClubResultPanel.Start()
	--logWarn("Start lua--->>"..gameObject.name);
end

function ClubResultPanel.OnDisableView()
	--logWarn("OnDisableView lua--->>"..gameObject.name);
	Event.RemoveListener(cmd_1123.cmd,this.CallBack1123)
end

function ClubResultPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    btnExit = nil 
	ClubResultScrollView = nil 


    ScrollViewItem = nil 
    --logWarn("ClubResultPanel.OnDestroy---->>>");
end

function ClubResultPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil;
    btnExit = LuaHelper.FindComponent(transform, "Exit_Btn", "Button")
	listener = UIEventListener.Get(btnExit.gameObject)
	listener.onClick = this.OnClickExit

	ClubResultScrollView = LuaHelper.FindComponent(transform, "ClubResultScrollView", "ScrollRect")

    listener = nil 
end

function ClubResultPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    if argTable ~= nil and  argTable.clubId ~= nil  then
        cmd_1123.request(argTable.clubId)
    else
    	cmd_1123.request()
    end
    
end


function ClubResultPanel.OnClickExit(go)
	Event.Brocast(GameEvent.CloseUI,"ClubResultPanel")
end



function ClubResultPanel.CallBack1123(msg)
	UnityEditorLog("ClubResultPanel.CallBack1123(msg) msg:"..getTableString(msg))
	if msg.code ~= 0 then 
		return 
	end
	if (nil ~= msg.recordInfo) and (nil ~= next(msg.recordInfo)) then
		this.SetScrollViewData(ClubResultScrollView,msg.recordInfo,this.SetScrollViewRecord)
	end
end


function ClubResultPanel.SetScrollViewData(go, data, fun)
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

function ClubResultPanel.SetScrollViewRecord(go, data)
    -- item.roomSign = recordObj:GetInt("roomSign");
    -- item.clubId = recordObj:GetInt("clubId");
    -- item.roomId = recordObj:GetInt("roomId");
    -- item.timer = recordObj:GetUtfString("timer");
    -- item.consume = recordObj:GetInt("consume");
    -- item.ownerId = recordObj:GetInt("ownerId");
    -- item.ownerName = recordObj:GetUtfString("ownerName");
    -- item.userInfo = {};
    -- local userInfo = recordInfo:GetSFSArray("userInfo");

    

    local imageBG = LuaHelper.FindComponent(go.transform,"Bg_Img","Image")
	

	local textRoomId = LuaHelper.FindComponent(go.transform,"Num_Txt","Text")
    local textTimer = LuaHelper.FindComponent(go.transform,"Time_Txt","Text")
    local textConsume = LuaHelper.FindComponent(go.transform,"Consume_Txt","Text")
    local textID = LuaHelper.FindComponent(go.transform,"ID_Txt","Text")

	DetailsScrollView = LuaHelper.FindComponent(go.transform, "DetailsScrollView", "ScrollRect")

	DetailsScrollView.name = tostring(data.roomSign)

    if nil ~= data then
    	textRoomId.text = "房间号：".. tostring(data.roomId)
    	textTimer.text = "时间：" .. data.timer --os.date("%Y-%m-%d %H:%M:%S",(tonumber(data.timer)/1000))
    	textConsume.text = tostring(data.consume)
        textID.text = tostring(data.ownerId)
    	-- if (nil ~= data.userInfo) and (nil ~= next(data.userInfo)) then
    	-- 	this.SetScrollViewData(DetailsScrollView,data.userInfo,this.SetScrollViewUserInfo)
    	-- end

  --   	local func = function(go)
  --   	    local tbl = {}
  --   	    tbl.roomSign = data.roomSign
  --   		Event.Brocast(GameEvent.ShowUI,"ClubResultDetailsPanel",tbl)
  --   	end
  --   	local listener = UIEventListener.Get(imageBG.gameObject)
		-- listener.onClick = func
    end
    LuaHelper.SetActive(go, true)
end

-- function ClubResultPanel.SetScrollViewUserInfo(go, data)
-- 	-- tmp.userId = userObj:GetInt("userId");
-- 	-- tmp.name = userObj:GetUtfString("name");
-- 	-- tmp.score = userObj:GetInt("score");
-- 	-- tmp.icon = userObj:GetUtfString("icon");
--     local textOwnerId = LuaHelper.FindComponent(go.transform.parent.parent.parent.parent,"ID_Txt","Text")

-- 	local rawImageHead = LuaHelper.FindComponent(go.transform, "Image_HeadBG/Image_Mask/RawImage_Head", "RawImage")
-- 	local textName = LuaHelper.FindComponent(go.transform,"Text_Name","Text")
--     local textID = LuaHelper.FindComponent(go.transform,"Text_ID","Text")
--     local textScore = LuaHelper.FindComponent(go.transform,"Text_Score","Text")
--     local imageOwner = LuaHelper.FindComponent(go.transform,"Image_Owner","Image")

--     LuaHelper.SetActive(imageOwner,false)
--     local ownerId = tonumber(textOwnerId.text)
--     if nil ~= data then 
--     	textName.text = data.name
-- 		textID.text = "ID:" .. tostring(data.userId)
-- 		textScore.text = tostring(data.score)
-- 		uiUtils.UpdateRawHead(data.icon,rawImageHead);
--         if data.userId == ownerId then 
--             LuaHelper.SetActive(imageOwner,true)
--         end
--     end
--     LuaHelper.SetActive(go, true)
-- end
