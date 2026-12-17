---
--- Created by Tool
--- DateTime: 
--- Des:  
---

require "Common.define"
local Event = require "events"
local globalData = require "Common.GlobalData"
local userData = require "Common.UserData"
local uiUtils = require "Util.UiUtils"
local json = require "cjson"
local luaAppConfig = require "Common.LuaAppConfig"

-- 俱乐部牌桌卡是否使用 custom/tableX.png(写实12座桌图)。原包用的是预制体自带的桌图+按人数显示座位,
-- 写实桌图会带固定12把椅子,与实际座位数(吓牌/麻将/十三水4人、跑得快3人、豹子12人)对不上,故默认关闭。
local CLUB_USE_CUSTOM_TABLE_ART = false

-- 原包牌桌图:custom/desk_样式_人数.png,来自原包 amgs 资源包的桌图预制体
-- (D:\baobao_game\unity\Assets\RefPrefabs\amgs\desk1.prefab,节点名格式 玩法_样式_人数,
--  图名见 D:\baobao_game\unity\Assets\RefData\amgs.json 的 desk1 树)。原包每种玩法每种人数只有一张桌图。
-- 玩法↔样式按原包同名图 MD5 逐字节比对确认(不是猜的):
--   麻将   desk_5_N == mj_N    跑得快 desk_6_N == pdk_N(跑得快只有2/3人图,原包 desk_6_4 缺失)
--   十三水 desk_2_N == zp_N(纸牌)  吓牌 desk_1_N(原包 2~4 人第1套,无语义命名)
-- 豹子 12 人:原包桌图最多 10 人(dn_6/8/10),没有 12 人图 → 沿用预制体自带桌图。
local CLUB_DESK_STYLE = { xiapai = 1, shisanshui = 2, paodekuai = 6, mahjong = 5 }

local function clubApplyDeskArt(img, gameCode, maxP)
    if not img then return end
    local style = CLUB_DESK_STYLE[gameCode]
    local n = tonumber(maxP) or 0
    if not style or n < 2 or n > 4 then return end -- 原包只出到4人桌,其余沿用预制体桌图
    uiUtils.SetCustomImage(img, string.format("desk_%d_%d.png", style, n))
    img.transform.sizeDelta = Vector2(318, 248) -- 原包桌图原始尺寸
end

local cmd_1097 = require "Network.cmd.1097"
local cmd_1105 = require "Network.cmd.1105"
-- local cmd_1107 = require "Network.cmd.1107"
local cmd_1108 = require "Network.cmd.1108"
local cmd_1110 = require "Network.cmd.1110"
local cmd_1111 = require "Network.cmd.1111"
local cmd_1112 = require "Network.cmd.1112"
local cmd_1113 = require "Network.cmd.1113"
local cmd_1116 = require "Network.cmd.1116"
local cmd_1126 = require "Network.cmd.1126"
local cmd_1130 = require "Network.cmd.1130"
local cmd_1131 = require "Network.cmd.1131"
local cmd_1153 = require "Network.cmd.1153"
local cmd_1135 = require "Network.cmd.1135"
local cmd_1146 = require "Network.cmd.1146"
local cmd_1147 = require "Network.cmd.1147"
local cmd_1149 = require "Network.cmd.1149"
local cmd_1150 = require "Network.cmd.1150"
local cmd_1200 = require "Network.cmd.1200"
local cmd_1301 = require "Network.cmd.1301"
local cmd_1154 = require "Network.cmd.1154"
local cmd_1155 = require "Network.cmd.1155"
local cmd_1155baozi = require "Network.cmd.1155BZ"
local cmd_1155shunzi = require "Network.cmd.1155SZ"
local cmd_1155MJ = require "Network.cmd.1155MJ"
local cmd_1155SSZ = require "Network.cmd.1155SSZ"
local cmd_1155paodekuai = require "Network.cmd.1155PDK"
local cmd_1192 = require "Network.cmd.1192"
local cmd_1193 = require "Network.cmd.1193"
local cmd_1161 = require "Network.cmd.1161"
local cmd_1162 = require "Network.cmd.1162"
local cmd_1500 = require "Network.cmd.1500"
local cmd_1174 = require "Network.cmd.1174"
local cmd_1178 = require "Network.cmd.1178"
local cmd_1180 = require "Network.cmd.1180"
local cmd_1181 = require "Network.cmd.1181"
local cmd_1706 = require "Network.cmd.XiaPai.1706"

local transform;
local gameObject;
local luaBehaviour;

ClubRoomPanel = {};
local this = ClubRoomPanel;

local ui = {} --ui

ui.Bg_Btn = nil;
ui.Close_Btn = nil;
ui.CilubInfo_Btn = nil;
ui.CilubGrade_Btn = nil;
ui.ClubShangFen_Btn = nil;
ui.ClubRoomScrollView = nil;
ui.textClubName = nil;
ui.textClubClubID = nil;
ui.textClubOwner = nil;
ui.textClubPlayerNum = nil;
ui.textClubNotice = nil;
ui.textClubDiamond = nil;
ui.imageNotEnough = nil;
ui.btnAddDiamond = nil;
ui.textSelfJiFen = nil;
ui.btnAddJiFen = nil;
ui.imageAddDiamond = nil;
ui.inputAddDiamond = nil;
ui.btnSureAddDiamond = nil;
ui.btnCloseAddDiamond = nil;

ui.CilubTableList_Btn = nil;
ui.CilubAllGrade_Btn = nil;
ui.Statistical_Btn = nil;
ui.Message_Btn = nil;
ui.MessageTips_Img = nil;
ui.Management_Btn = nil;
ui.PlayerList_Btn = nil;
ui.Set_Btn = nil;

ui.Canvas = nil;

ui.ClubResultScrollView = nil;
ui.ClubResultNum_Txt = nil;
ui.ClubResultNext_Btn = nil;
ui.ClubResultPrevious_Btn = nil;
--ui.ClubResultGame_Tog = nil;

ui.ClubAllResultScrollView = nil;
ui.ClubAllResultNum_Txt = nil;
ui.ClubAllResultNext_Btn = nil;
ui.ClubAllResultPrevious_Btn = nil;
ui.ClubAllResultGame_Tog = nil;
ui.ClubAllResultStart_InputF = nil;
ui.ClubAllResultEnd_InputF = nil;
ui.ClubAllResultSearch_Btn = nil;
ui.ClubAllResultPlayerID_InputF = nil;

ui.ClubManagementScrollView = nil;
ui.ClubManagementNum_Txt = nil;
ui.ClubManagementNext_Btn = nil;
ui.ClubManagementPrevious_Btn = nil;
ui.ClubManagementShangFen_Btn = nil;
ui.ClubManagementXiaFen_Btn = nil;
ui.ClubManagementPlayerID_InputF = nil;
ui.ClubManagementSearch_Btn = nil;
ui.ClubManagementReset_Btn = nil;

ui.ClubMemberScrollView = nil;
ui.ClubMemberNum_Txt = nil;
ui.ClubMemberNext_Btn = nil;
ui.ClubMemberPrevious_Btn = nil;
ui.ClubMemberAddMembers_Btn = nil;
ui.ClubMemberPlayerID_InputF = nil;
ui.ClubMemberSearch_Btn = nil;
ui.ClubMemberCount_Txt = nil;
ui.ClubMemberReset_Btn = nil;

ui.SwitchGame_Btn = nil;
ui.SwitchGame_Txt = nil;
ui.SwitchGameScrollView = nil;

ui.ClubManagementOtherPlayer_Tog = nil;
ui.ClubManagementOtherPlayer_Txt = nil;

ui.Set = nil;
ui.SetExit_Btn = nil;
ui.SetOpen_Btn = nil;
ui.SetInto_Btn = nil;
ui.SetDissolve_Btn = nil;
ui.SetName_Btn = nil;
ui.SetNotice_Btn = nil;
ui.MergerClub_Btn = nil;

ui.ShangFen = nil;
ui.ShangFenBg_Btn = nil;
ui.ShangFen_InputF = nil;
ui.ShangFenConfirm_Btn = nil;

ui.OpenSet = nil;
ui.OpenSetBg_Btn = nil;
ui.ToggleGroup_KouFangZhuFen = {};
ui.ToggleGroup_IsDaiFen = {};
ui.OpenSetClose_Btn = nil;
ui.OpenSetSave_Btn = nil;

ui.IntoSet = nil;
ui.IntoSetBg_Btn = nil;
ui.IntoSet_InputF = nil;
ui.IntoSetClose_Btn = nil;
ui.IntoSetSave_Btn = nil;

ui.SwitchClubBg_Btn = nil;
ui.SwitchClubScrollView = nil;

-----------------------------------------------------------------------------
local ScrollViewItem
-- 牌桌列表虚拟滚动(回收复用):3列网格,常驻只 ROOM_POOL_ROWS*3 个item,滚动时按行号回收重填。
-- 参数取自 clubroom prefab 的 GridLayoutGroup(cell 490x320, spacing 13.5/-12.2)。
local ROOM_COLS = 3
local ROOM_CELL_W, ROOM_CELL_H = 490, 320
local ROOM_STEP_X, ROOM_STEP_Y = 503.5, 307.8 -- 列距=490+13.5, 行距=320-12.2
local ROOM_OFF_X, ROOM_OFF_Y = 245, 160        -- 单元格中心相对左上角偏移(=cell/2)
local ROOM_POOL_ROWS = 4                         -- 常驻行数(可视~3行 + 1缓冲),共12个item
local roomVData = {}      -- 当前牌桌数据
local roomVItems = {}     -- item对象池
local roomVSlotRow = {}   -- [item下标]=当前显示的数据行(变化才重填,否则只挪位置)
local roomVContent        -- Content RectTransform
local roomVBoundScroll    -- 已绑定滚动回调的ScrollRect(每个面板实例绑一次)
local clubId
local clubName
local index
local isJurisdiction

local viewIndex = 1;    --当前界面 1为：牌桌列表，2为：查看战绩，3为：所有人战绩，4为：消息，5为：管理，6为：成员，7为：设置

local pageNo = 1; --通用的
local totalPage = 1; --通用的
local memberList = {};  --俱乐部成员列表
local otherMemberList = {};  --其他俱乐部成员列表
local position = 0;--职位 2:群主,1:管理员,0:成员  int
local mergeFlag = 0;        --是否合并了俱乐部 2为主俱乐部，1为副俱乐部

local shangFenFun; --上分界面执行函数
local isShangFenMode = true; --true为上分，false为下分

local IS_CLUB_MANGE_MESSAGE = false;  -- 是否有成员入会申请通知
local IS_CLUB_MERGE_MESSAGE = false;  -- 是否有合并申请通知

----------搜索战绩专用的------
local toUserId =nil;
local startTime = nil;
local endTime = nil;
--------------------------

local mahjongRoomData = {}

local sxe = nil; ---俱乐部的房间是否开启了防作弊 --有漏洞的
---
--local mahjongAndpaodekuaiData = {}

local gameCodeValue;
-- 牌桌列表"游戏分类tab":缓存全部牌桌 + 当前选中的游戏(all=全部),客户端过滤,保持虚拟列表结构
local allClubRooms = {}
local curGameTab = "all"

local subClubId = 0;--当前选择的副俱乐部
local cmd1174CallFun = nil;
--------------------------------------------------------------------------------------------------
-- 全量游戏列表（运行时根据globalData.EnabledGameZones过滤）
local allGameCodeConfigTab = {
    {name = "吓牌",value = "xiapai"},
    {name = "豹子",value = "baozi"},
    {name = "跑得快",value = "paodekuai"},
    {name = "麻将",value = "mahjong"},
    {name = "十三水",value = "shisanshui"},
}
local gameCodeConfigTab = {}

local function refreshGameCodeConfigTab()
    gameCodeConfigTab = {}
    local enabled = globalData.EnabledGameZones or {}
    for _, item in ipairs(allGameCodeConfigTab) do
        if enabled[item.value] then
            table.insert(gameCodeConfigTab, item)
        end
    end
    if #gameCodeConfigTab == 0 then
        gameCodeConfigTab = allGameCodeConfigTab
    end
end

--启动事件--
function ClubRoomPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function ClubRoomPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(GameEvent.NetReconnect, this.NetReconnect)
    Event.AddListener(cmd_1097.cmd, this.Callback1097)
    Event.AddListener(cmd_1105.cmd, this.Callback1105)
    -- Event.AddListener(cmd_1107.cmd, this.Callback1107)
    Event.AddListener(cmd_1108.cmd, this.Callback1108)
    Event.AddListener(cmd_1110.cmd, this.Callback1110)
    Event.AddListener(cmd_1111.cmd, this.Callback1111)
    Event.AddListener(cmd_1112.cmd, this.Callback1112)
    Event.AddListener(cmd_1113.cmd, this.Callback1113)
    Event.AddListener(cmd_1116.cmd, this.Callback1116)
    Event.AddListener(cmd_1126.cmd, this.Callback1126)
    Event.AddListener(cmd_1130.cmd, this.Callback1130)
    Event.AddListener(cmd_1131.cmd, this.Callback1131)
    Event.AddListener(cmd_1153.cmd, this.Callback1153)
    Event.AddListener(cmd_1135.cmd, this.Callback1135)
    Event.AddListener(cmd_1146.cmd, this.Callback1146)
    Event.AddListener(cmd_1147.cmd, this.Callback1147)
    Event.AddListener(cmd_1149.cmd, this.Callback1149)
    Event.AddListener(cmd_1150.cmd, this.Callback1150)
    Event.AddListener(cmd_1178.cmd, this.Callback1178)
    Event.AddListener(cmd_1200.cmd, this.Callback1200)
    Event.AddListener(cmd_1301.cmd, this.Callback1301)
    Event.AddListener(cmd_1154.cmd, this.Callback1154)
    Event.AddListener(cmd_1155.cmd, this.Callback1155)
    Event.AddListener(cmd_1155baozi.cmd, this.Callback1155)
    Event.AddListener(cmd_1155MJ.cmd, this.Callback1155)
    Event.AddListener(cmd_1155shunzi.cmd, this.Callback1155)
    Event.AddListener(cmd_1155SSZ.cmd, this.Callback1155)
    Event.AddListener(cmd_1155paodekuai.cmd, this.Callback1155)
    Event.AddListener(cmd_1192.cmd, this.Callback1192)
    Event.AddListener(cmd_1193.cmd, this.Callback1193)
    Event.AddListener(cmd_1161.cmd, this.Callback1161)
    Event.AddListener(cmd_1162.cmd, this.Callback1162)
    Event.AddListener(cmd_1500.cmd, this.Callback1500)
    Event.AddListener(cmd_1174.cmd, this.Callback1174)
    Event.AddListener(cmd_1180.cmd, this.Callback1180)
    Event.AddListener(cmd_1181.cmd, this.Callback1181)
    Event.AddListener(cmd_1706.cmd, this.Callback1706)

    -- 返回俱乐部面板时(如打完一局从游戏退回)主动刷新一次积分：
    -- 游戏中本面板被禁用、1162监听被移除，大结算那条1162刷新会被错过，
    -- 这里在重新启用时按当前俱乐部重新拉一次最新积分，避免显示陈旧分数。
    if nil ~= clubId then
        cmd_1162.request(clubId)
    end
end

function ClubRoomPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function ClubRoomPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(GameEvent.NetReconnect, this.NetReconnect)
    Event.RemoveListener(cmd_1097.cmd, this.Callback1097)
    Event.RemoveListener(cmd_1105.cmd, this.Callback1105)
    -- Event.RemoveListener(cmd_1107.cmd, this.Callback1107)
    Event.RemoveListener(cmd_1108.cmd, this.Callback1108)
    Event.RemoveListener(cmd_1110.cmd, this.Callback1110)
    Event.RemoveListener(cmd_1111.cmd, this.Callback1111)
    Event.RemoveListener(cmd_1112.cmd, this.Callback1112)
    Event.RemoveListener(cmd_1113.cmd, this.Callback1113)
    Event.RemoveListener(cmd_1116.cmd, this.Callback1116)
    Event.RemoveListener(cmd_1126.cmd, this.Callback1126)
    Event.RemoveListener(cmd_1130.cmd, this.Callback1130)
    Event.RemoveListener(cmd_1131.cmd, this.Callback1131)
    Event.RemoveListener(cmd_1153.cmd, this.Callback1153)
    Event.RemoveListener(cmd_1135.cmd, this.Callback1135)
    Event.RemoveListener(cmd_1146.cmd, this.Callback1146)
    Event.RemoveListener(cmd_1147.cmd, this.Callback1147)
    Event.RemoveListener(cmd_1149.cmd, this.Callback1149)
    Event.RemoveListener(cmd_1150.cmd, this.Callback1150)
    Event.RemoveListener(cmd_1178.cmd, this.Callback1178)
    Event.RemoveListener(cmd_1200.cmd, this.Callback1200)
    Event.RemoveListener(cmd_1301.cmd, this.Callback1301)
    Event.RemoveListener(cmd_1154.cmd, this.Callback1154)
    Event.RemoveListener(cmd_1155.cmd, this.Callback1155)
    Event.RemoveListener(cmd_1155baozi.cmd, this.Callback1155)
    Event.RemoveListener(cmd_1155MJ.cmd, this.Callback1155)
    Event.RemoveListener(cmd_1155shunzi.cmd, this.Callback1155)
    Event.RemoveListener(cmd_1155SSZ.cmd, this.Callback1155)
    Event.RemoveListener(cmd_1155paodekuai.cmd, this.Callback1155)
    Event.RemoveListener(cmd_1192.cmd, this.Callback1192)
    Event.RemoveListener(cmd_1193.cmd, this.Callback1193)
    Event.RemoveListener(cmd_1161.cmd, this.Callback1161)
    Event.RemoveListener(cmd_1162.cmd, this.Callback1162)
    Event.RemoveListener(cmd_1500.cmd, this.Callback1500)
    Event.RemoveListener(cmd_1174.cmd, this.Callback1174)
    Event.RemoveListener(cmd_1180.cmd, this.Callback1180)
    Event.RemoveListener(cmd_1181.cmd, this.Callback1181)
    Event.RemoveListener(cmd_1706.cmd, this.Callback1706)
end

function ClubRoomPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    UnityEditorLog("ClubRoomPanel.InitPanel() Start")
    local listener = nil;

    -- 俱乐部界面背景：club_bg2.jpg，并拉伸Bg_Img铺满整屏，避免边缘透出后面界面
    uiUtils.SetLocalBg(transform, {"Bg_Img"}, "club_bg2.jpg")
    uiUtils.StretchFull(transform, "Bg_Img")

    ui.Bg_Btn = LuaHelper.FindComponent(transform, "Bg_Btn", "Button")
    listener = UIEventListener.Get(ui.Bg_Btn.gameObject)
    listener.onClick = this.BgBtnEvent

    ui.Close_Btn = LuaHelper.FindComponent(transform, "Close_Btn", "Button")
    listener = UIEventListener.Get(ui.Close_Btn.gameObject)
    listener.onClick = this.CloseBtnEvent

    ui.CilubInfo_Btn = LuaHelper.FindComponent(transform, "CilubInfo_Btn", "Button")
    listener = UIEventListener.Get(ui.CilubInfo_Btn.gameObject)
    listener.onClick = this.CilubInfoBtnEvent

    ui.CilubGrade_Btn = LuaHelper.FindComponent(transform, "CilubGrade_Btn", "Button")
    listener = UIEventListener.Get(ui.CilubGrade_Btn.gameObject)
    listener.onClick = this.CilubGradeBtnEvent

    ui.ClubShangFen_Btn = LuaHelper.FindComponent(transform, "ClubShangFen_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubShangFen_Btn.gameObject)
    listener.onClick = this.ClubShangFenBtnEvent

    -- CilubCut_Btn= LuaHelper.FindComponent(transform, "CilubCut_Btn", "Button")
    -- listener = UIEventListener.Get(CilubCut_Btn.gameObject)
    -- listener.onClick = this.CilubCutBtnEvent

    ui.ClubRoomScrollView = LuaHelper.FindComponent(transform, "Canvas/ClubRoomScrollView", "ScrollRect")

    -- Title_Txt = LuaHelper.FindComponent(transform,"Title_Img/Title_Txt","Text")

    ui.textClubName = LuaHelper.FindComponent(transform, "Club_Info/Text_ClubName", "Text")
    ui.textClubClubID = LuaHelper.FindComponent(transform, "Club_Info/Text_ClubID", "Text")
    ui.textClubOwner = LuaHelper.FindComponent(transform, "Club_Info/Text_ClubOwner", "Text")
    ui.textClubPlayerNum = LuaHelper.FindComponent(transform, "Club_Info/Text_ClubPlayerNum", "Text")
    ui.textClubNotice = LuaHelper.FindComponent(transform, "Text_Notice", "Text")

    ui.textClubDiamond = LuaHelper.FindComponent(transform, "Image_ClubDiamond/Text_Num", "Text")

    ui.imageNotEnough = LuaHelper.FindComponent(transform, "Image_ClubDiamond/Image_NotEnough", "Image")

    ui.btnAddDiamond = LuaHelper.FindComponent(transform, "Image_ClubDiamond/Button_Add", "Button")
    listener = UIEventListener.Get(ui.btnAddDiamond.gameObject)
    listener.onClick = this.OnClickAddDiamond

    ui.textSelfJiFen = LuaHelper.FindComponent(transform, "Image_SelfJiFen/Text_Num", "Text")

    ui.btnAddJiFen = LuaHelper.FindComponent(transform, "Image_SelfJiFen/Button_Add", "Button")
    listener = UIEventListener.Get(ui.btnAddJiFen.gameObject)
    listener.onClick = this.OnClickAddJiFen

    ui.imageAddDiamond = LuaHelper.FindComponent(transform, "Image_AddDiamond", "Image")
    ui.inputAddDiamond = LuaHelper.FindComponent(transform, "Image_AddDiamond/InputField_AddDiamond", "InputField")

    ui.btnSureAddDiamond = LuaHelper.FindComponent(transform, "Image_AddDiamond/Button_Sure", "Button")
    listener = UIEventListener.Get(ui.btnSureAddDiamond.gameObject)
    listener.onClick = this.OnClickSureAddDiamond

    ui.btnCloseAddDiamond = LuaHelper.FindComponent(transform, "Image_AddDiamond/Button_CloseAddDiamond", "Button")
    listener = UIEventListener.Get(ui.btnCloseAddDiamond.gameObject)
    listener.onClick = this.OnClickCloseAddDiamond

    ui.CilubTableList_Btn = LuaHelper.FindComponent(transform, "CilubTableList_Btn", "Button")
    listener = UIEventListener.Get(ui.CilubTableList_Btn.gameObject)
    listener.onClick = this.CilubTableListBtnEvent

    ui.CilubAllGrade_Btn = LuaHelper.FindComponent(transform, "CilubAllGrade_Btn", "Button")
    listener = UIEventListener.Get(ui.CilubAllGrade_Btn.gameObject)
    listener.onClick = this.CilubAllGradeBtnEvent

    ui.Statistical_Btn = LuaHelper.FindComponent(transform, "Statistical_Btn", "Button")
    listener = UIEventListener.Get(ui.Statistical_Btn.gameObject)
    listener.onClick = this.StatisticalBtnEvent

    ui.Message_Btn = LuaHelper.FindComponent(transform, "Message_Btn", "Button")
    listener = UIEventListener.Get(ui.Message_Btn.gameObject)
    listener.onClick = this.MessageBtnEvent

    ui.MessageTips_Img = LuaHelper.FindComponent(transform, "Message_Btn/MessageTips_Img", "Image")

    ui.Management_Btn = LuaHelper.FindComponent(transform, "Management_Btn", "Button")
    listener = UIEventListener.Get(ui.Management_Btn.gameObject)
    listener.onClick = this.ManagementBtnEvent

    ui.PlayerList_Btn = LuaHelper.FindComponent(transform, "PlayerList_Btn", "Button")
    listener = UIEventListener.Get(ui.PlayerList_Btn.gameObject)
    listener.onClick = this.PlayerListBtnEvent

    ui.Set_Btn = LuaHelper.FindComponent(transform, "Set_Btn", "Button")
    listener = UIEventListener.Get(ui.Set_Btn.gameObject)
    listener.onClick = this.SetBtnEvent

    ui.Canvas = LuaHelper.FindComponent(transform, "Canvas", "RectTransform")

    ui.ClubResultScrollView = LuaHelper.FindComponent(transform, "Canvas/ClubResultScrollView", "ScrollRect")
    ui.ClubResultNum_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubResultScrollView/Control/Num_Txt", "Text")
    ui.ClubResultNext_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubResultScrollView/Control/Next_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubResultNext_Btn.gameObject)
    listener.onClick = this.ClubResultNextBtnEvent
    ui.ClubResultPrevious_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubResultScrollView/Control/Previous_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubResultPrevious_Btn.gameObject)
    listener.onClick = this.ClubResultPreviousBtnEvent
    --ui.ClubResultGame_Tog = LuaHelper.FindComponent(transform, "Canvas/ClubResultScrollView/Control/Game_Tog", "Toggle");
    --ui.ClubResultGame_Tog.onValueChanged:AddListener(this.OnValueChangedClubResultGameTog)
    --ui.ClubResultGame_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubResultScrollView/Control/Game_Tog/Label", "Text");

    ui.ClubAllResultScrollView = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView", "ScrollRect")
    ui.ClubAllResultNum_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Control/Num_Txt", "Text")
    ui.ClubAllResultNext_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Control/Next_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubAllResultNext_Btn.gameObject)
    listener.onClick = this.ClubAllResultNextBtnEvent
    ui.ClubAllResultPrevious_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Control/Previous_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubAllResultPrevious_Btn.gameObject)
    listener.onClick = this.ClubAllResultPreviousBtnEvent
    --ui.ClubAllResultGame_Tog = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Control/Game_Tog", "Toggle");
    --ui.ClubAllResultGame_Tog.onValueChanged:AddListener(this.OnValueChangedClubAllResultGameTog)
    --ui.ClubAllResultGame_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Control/Game_Tog/Label", "Text");
    ui.ClubAllResultStart_InputF = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Search/Start_InputF", "InputField")
    listener = UIEventListener.Get(ui.ClubAllResultStart_InputF.gameObject)
    listener.onClick = this.ClubAllResultStartInputFEvent
    ui.ClubAllResultEnd_InputF = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Search/End_InputF", "InputField")
    listener = UIEventListener.Get(ui.ClubAllResultEnd_InputF.gameObject)
    listener.onClick = this.ClubAllResultEndInputFEvent
    ui.ClubAllResultSearch_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Search/Search_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubAllResultSearch_Btn.gameObject)
    listener.onClick = this.ClubAllResultSearchBtnEvent
    ui.ClubAllResultPlayerID_InputF = LuaHelper.FindComponent(transform, "Canvas/ClubAllResultScrollView/Search/PlayerID_InputF", "InputField")
    listener = UIEventListener.Get(ui.ClubAllResultPlayerID_InputF.gameObject)
    listener.onClick = this.ClubAllResultPlayerIDInputFEvent

    ui.ClubManagementScrollView = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView", "ScrollRect")
    ui.ClubManagementNum_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Control/Num_Txt", "Text")
    ui.ClubManagementNext_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Control/Next_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubManagementNext_Btn.gameObject)
    listener.onClick = this.ClubManagementNextBtnEvent
    ui.ClubManagementPrevious_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Control/Previous_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubManagementPrevious_Btn.gameObject)
    listener.onClick = this.ClubManagementPreviousBtnEvent
    ui.ClubManagementShangFen_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Control/ShangFen_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubManagementShangFen_Btn.gameObject)
    listener.onClick = this.ClubManagementShangFenBtnEvent
    ui.ClubManagementXiaFen_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Control/XiaFen_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubManagementXiaFen_Btn.gameObject)
    listener.onClick = this.ClubManagementXiaFenBtnEvent
    ui.ClubManagementPlayerID_InputF = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Search/PlayerID_InputF", "InputField")
    listener = UIEventListener.Get(ui.ClubManagementPlayerID_InputF.gameObject)
    listener.onClick = this.ClubManagementPlayerIDInputFEvent
    ui.ClubManagementSearch_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Search/Search_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubManagementSearch_Btn.gameObject)
    listener.onClick = this.ClubManagementSearchBtnEvent
    ui.ClubManagementReset_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubManagementScrollView/Search/Reset_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubManagementReset_Btn.gameObject)
    listener.onClick = this.ClubManagementResetBtnEvent

    ui.ClubMemberScrollView = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView", "ScrollRect")
    ui.ClubMemberNum_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Control/Num_Txt", "Text")
    ui.ClubMemberNext_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Control/Next_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubMemberNext_Btn.gameObject)
    listener.onClick = this.ClubMemberNextBtnEvent
    ui.ClubMemberPrevious_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Control/Previous_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubMemberPrevious_Btn.gameObject)
    listener.onClick = this.ClubMemberPreviousBtnEvent
    ui.ClubMemberAddMembers_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Control/AddMembers_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubMemberAddMembers_Btn.gameObject)
    listener.onClick = this.ClubMemberAddMembersBtnEvent
    ui.ClubMemberPlayerID_InputF = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Search/PlayerID_InputF", "InputField")
    listener = UIEventListener.Get(ui.ClubMemberPlayerID_InputF.gameObject)
    listener.onClick = this.ClubMemberPlayerIDInputFEvent
    ui.ClubMemberSearch_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Search/Search_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubMemberSearch_Btn.gameObject)
    listener.onClick = this.ClubMemberSearchBtnEvent
    ui.ClubMemberCount_Txt = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Search/Count_Img/Count_Txt", "Text")
    ui.ClubMemberReset_Btn = LuaHelper.FindComponent(transform, "Canvas/ClubMemberScrollView/Search/Reset_Btn", "Button")
    listener = UIEventListener.Get(ui.ClubMemberReset_Btn.gameObject)
    listener.onClick = this.ClubMemberResetBtnEvent

    ui.SwitchGame_Btn = LuaHelper.FindComponent(transform, "SwitchGame_Btn", "Button")
    listener = UIEventListener.Get(ui.SwitchGame_Btn.gameObject)
    listener.onClick = this.SwitchGameBtnEvent
    ui.SwitchGame_Txt = LuaHelper.FindComponent(transform, "SwitchGame_Btn/Text", "Text")
    ui.SwitchGameScrollView = LuaHelper.FindComponent(transform, "SwitchGame_Btn/SwitchGameScrollView", "ScrollRect")

    -- 牌桌列表游戏分类tab(纯代码生成,无需改Unity预制体):在"我的积分"右侧生成 全部/吓牌/十三水/豹子/跑得快
    this.BuildGameTabs()

    ui.ClubManagementOtherPlayer_Tog = LuaHelper.FindComponent(transform, "OtherPlayer_Tog", "Toggle")
    ui.ClubManagementOtherPlayer_Tog.onValueChanged:AddListener(this.OnValueChangedClubManagementOtherPlayerTog)
    ui.ClubManagementOtherPlayer_Txt = LuaHelper.FindComponent(transform, "OtherPlayer_Tog/Label", "Text")
    
    -- 文案改回: 主、副
    if ui.ClubManagementOtherPlayer_Txt ~= nil then
        ui.ClubManagementOtherPlayer_Txt.text = "副"
    end
    local selfPlayerTxt = LuaHelper.FindComponent(transform, "SelfPlayer_Tog/Label", "Text")
    if selfPlayerTxt ~= nil then
        selfPlayerTxt.text = "主"
    end
    local oldSelfPlayerTxt = LuaHelper.FindComponent(transform, "MainPlayer_Tog/Label", "Text")
    if oldSelfPlayerTxt ~= nil then
        oldSelfPlayerTxt.text = "主"
    end

    ui.Set = LuaHelper.FindComponent(transform, "Set", "RectTransform")
    ui.SetExit_Btn = LuaHelper.FindComponent(transform, "Set/Exit_Btn", "Button")
    listener = UIEventListener.Get(ui.SetExit_Btn.gameObject)
    listener.onClick = this.SetExitBtnEvent
    ui.SetOpen_Btn = LuaHelper.FindComponent(transform, "Set/SetOpen_Btn", "Button")
    listener = UIEventListener.Get(ui.SetOpen_Btn.gameObject)
    listener.onClick = this.SetOpenBtnEvent
    ui.SetInto_Btn = LuaHelper.FindComponent(transform, "Set/SetInto_Btn", "Button")
    listener = UIEventListener.Get(ui.SetInto_Btn.gameObject)
    listener.onClick = this.SetIntoBtnEvent
    ui.SetDissolve_Btn = LuaHelper.FindComponent(transform, "Set/Dissolve_Btn", "Button")
    listener = UIEventListener.Get(ui.SetDissolve_Btn.gameObject)
    listener.onClick = this.SetDissolveBtnEvent
    ui.SetName_Btn = LuaHelper.FindComponent(transform, "Set/SetName_Btn", "Button")
    listener = UIEventListener.Get(ui.SetName_Btn.gameObject)
    listener.onClick = this.SetNameBtnEvent
    ui.SetNotice_Btn = LuaHelper.FindComponent(transform, "Set/SetNotice_Btn", "Button")
    listener = UIEventListener.Get(ui.SetNotice_Btn.gameObject)
    listener.onClick = this.SetNoticeBtnEvent
    ui.MergerClub_Btn = LuaHelper.FindComponent(transform, "Set/MergerClub_Btn", "Button")
    listener = UIEventListener.Get(ui.MergerClub_Btn.gameObject)
    listener.onClick = this.MergerClubBtnEvent
    -- 将合并俱乐部按钮移到已隐藏的"设置开放设置"按钮的位置
    local mergerRect = ui.MergerClub_Btn:GetComponent("RectTransform")
    local openRect   = ui.SetOpen_Btn:GetComponent("RectTransform")
    mergerRect.anchoredPosition = openRect.anchoredPosition

    ui.ShangFen = LuaHelper.FindComponent(transform, "ShangFen", "RectTransform")
    ui.ShangFenBg_Btn = LuaHelper.FindComponent(transform, "ShangFen/ShangFenBg_Btn", "Button")
    listener = UIEventListener.Get(ui.ShangFenBg_Btn.gameObject)
    listener.onClick = this.ShangFenBgBtnEvent

    ui.ShangFen_InputF = LuaHelper.FindComponent(transform, "ShangFen/ShangFen_InputF", "InputField")
    listener = UIEventListener.Get(ui.ShangFen_InputF.gameObject)
    listener.onClick = this.ShangFenInputFEvent
    ui.ShangFenConfirm_Btn = LuaHelper.FindComponent(transform, "ShangFen/Confirm_Btn", "Button")
    listener = UIEventListener.Get(ui.ShangFenConfirm_Btn.gameObject)
    listener.onClick = this.ShangFenConfirmBtnEvent

    ui.OpenSet = LuaHelper.FindComponent(transform, "OpenSet", "RectTransform")
    ui.OpenSetBg_Btn = LuaHelper.FindComponent(transform, "OpenSet/OpenSetBg_Btn", "Button")
    listener = UIEventListener.Get(ui.OpenSetBg_Btn.gameObject)
    listener.onClick = this.OpenSetBgBtnEvent
    ui.ToggleGroup_KouFangZhuFen = {};
    for i = 1, 2 do
        local temp = LuaHelper.FindComponent(transform, string.format("OpenSet/ToggleGroup_KouFangZhuFen/Toggle%d", i), "Toggle")
        table.insert(ui.ToggleGroup_KouFangZhuFen, temp)
    end
    ui.ToggleGroup_IsDaiFen = {};
    for i = 1, 2 do
        local temp = LuaHelper.FindComponent(transform, string.format("OpenSet/ToggleGroup_IsDaiFen/Toggle%d", i), "Toggle")
        table.insert(ui.ToggleGroup_IsDaiFen, temp)
    end
    ui.OpenSetClose_Btn = LuaHelper.FindComponent(transform, "OpenSet/OpenSetClose_Btn", "Button")
    listener = UIEventListener.Get(ui.OpenSetClose_Btn.gameObject)
    listener.onClick = this.OpenSetCloseBtnEvent
    ui.OpenSetSave_Btn = LuaHelper.FindComponent(transform, "OpenSet/OpenSetSave_Btn", "Button")
    listener = UIEventListener.Get(ui.OpenSetSave_Btn.gameObject)
    listener.onClick = this.OpenSetSaveBtnEvent

    ui.IntoSet = LuaHelper.FindComponent(transform, "IntoSet", "RectTransform")
    ui.IntoSetBg_Btn = LuaHelper.FindComponent(transform, "IntoSet/IntoSetBg_Btn", "Button")
    ui.IntoSet_InputF = LuaHelper.FindComponent(transform, "IntoSet/IntoSet_InputF", "InputField")
    listener = UIEventListener.Get(ui.IntoSet_InputF.gameObject)
    listener.onClick = this.IntoSetInputFEvent
    ui.IntoSetClose_Btn = LuaHelper.FindComponent(transform, "IntoSet/IntoSetClose_Btn", "Button")
    listener = UIEventListener.Get(ui.IntoSetClose_Btn.gameObject)
    listener.onClick = this.IntoSetCloseBtnEvent
    ui.IntoSetSave_Btn = LuaHelper.FindComponent(transform, "IntoSet/IntoSetSave_Btn", "Button")
    listener = UIEventListener.Get(ui.IntoSetSave_Btn.gameObject)
    listener.onClick = this.IntoSetSaveBtnEvent

    ui.SwitchClubBg_Btn = LuaHelper.FindComponent(transform, "SwitchClubBg_Btn", "Button")
    listener = UIEventListener.Get(ui.SwitchClubBg_Btn.gameObject)
    listener.onClick = this.SwitchClubBgBtnEvent
    ui.SwitchClubScrollView = LuaHelper.FindComponent(transform, "SwitchClubBg_Btn/SwitchClubScrollView", "ScrollRect")

    UnityEditorLog("ClubRoomPanel.InitPanel() End")
    --this.SetScrollViewData(ui.SwitchClubScrollView, {1,2,3,4,5,6,7,8,9}, this.SwitchClubScrollView)
    --LuaHelper.SetActive(ui.SwitchClubBg_Btn, true)
end

function ClubRoomPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    refreshGameCodeConfigTab()
    if nil ~= gameCodeConfigTab[1] then
        gameCodeValue = gameCodeConfigTab[1].value
        ui.SwitchGame_Txt.text = gameCodeConfigTab[1].name
    end
    this.SetScrollViewData(ui.SwitchGameScrollView, gameCodeConfigTab, this.SwitchGameScrollView)

    if argTable ~= nil then
        UnityEditorLog(string.format("-------ClubRoomPanel.ShowViewByArgs---->>:%s", getTableString(argTable)))
    end
    LuaHelper.SetActive(ui.btnAddDiamond, false)
    isJurisdiction = false
    --if argTable ~= nil and argTable.clubInfo ~= nil then
    --    local tbl = this.SplitString(argTable.clubInfo, ",")
    --    clubId = tonumber(tbl[1])
    --    clubName = tbl[2]
    --    -- Title_Txt.text = clubName
    --    --UnityEditorLog(clubId)
    --    cmd_1105.request(clubId, 0)
    --    --cmd_1200.request(clubId)
    --    --Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time = 5, cmd = cmd_1200})
    --end
    if (argTable ~= nil) and (argTable.clubId ~= nil) then
        clubId = argTable.clubId
        cmd_1105.request(clubId, 0)
        cmd_1500.request(clubId)
        -- 大结算关闭回俱乐部时本面板常是新建的:OnEnableView 早于此执行(那时 clubId 还是 nil,1162被跳过),
        -- 这里 clubId 确定后再主动拉一次积分(1162)+消息(1153),否则积分/消息通知显示为空。
        cmd_1162.request(clubId)
        cmd_1153.request(clubId)
    end

    this.SetViewIndex(1)

    LuaHelper.SetActive(ui.Canvas,true)

    Event.Brocast(GameEvent.PlayBGM,3)
end

function ClubRoomPanel.SplitString(str, reps)
    local resultStrList = {}
    string.gsub(str, '[^' .. reps .. ']+', function(w)
        table.insert(resultStrList, w)
    end)
    return resultStrList
end

function ClubRoomPanel.OnDestroy()
    transform = nil;
    gameObject = nil;
    luaBehaviour = nil;

    ui = {}

    ScrollViewItem = {}
    -- 重置牌桌虚拟滚动状态(面板销毁后item已被销毁,清掉旧引用,下次重建)
    roomVData = {}
    roomVItems = {}
    roomVSlotRow = {}
    roomVContent = nil
    roomVBoundScroll = nil
    clubId = nil
    clubName = nil
    index = nil
    isJurisdiction = nil

    viewIndex = 1;    --当前界面 1为：牌桌列表，2为：查看战绩，3为：所有人战绩，4为：消息，5为：管理，6为：成员，7为：设置
    pageNo = 1; --通用的
    totalPage = 1; --通用的
    memberList = {};  --俱乐部成员列表
    position = 0;--职位 2:群主,1:管理员,0:成员  int
    mergeFlag = nil;
    shangFenFun = nil; --上分界面执行函数
    isShangFenMode = true; --true为上分，false为下分

    IS_CLUB_MANGE_MESSAGE = false;
    IS_CLUB_MERGE_MESSAGE = false;

    ----------搜索战绩专用的------
    toUserId =nil;
    startTime = nil;
    endTime = nil;
    --------------------------

    mahjongRoomData = {};

    sxe = nil;

    --mahjongAndpaodekuaiData = {}

    gameCodeValue = nil;

    subClubId = 0;
    cmd1174CallFun = nil;

    Event.Brocast(GameEvent.PlayBGM,1)
    --logWarn("ClubRoomPanel.OnDestroy---->>>");
end

------------------------------------------内部事件----------------------------------------------
---@param msg table
function ClubRoomPanel.NetReconnect(msg)
    -- 断线重连成功：面板全程未关闭时不会走 OnEnableView，牌桌列表/战绩等数据停留在断线前的旧状态。
    -- 重新按当前 tab 拉一次数据，避免列表长期空白/陈旧。
    if nil ~= clubId then
        this.SetViewIndex(viewIndex)
    end
end

function ClubRoomPanel.SetViewIndex(index)
    if nil ~= index then
        -- 游戏分类tab只在牌桌列表tab显示,先统一隐藏,index==1 分支里再打开
        this.ShowGameTabs(false)
        --当前界面 1为：牌桌列表，2为：查看战绩，3为：所有人战绩，4为：消息，5为：管理，6为：成员，7为：设置
        if 1 == index then
            viewIndex = index

            LuaHelper.SetActive(ui.ClubRoomScrollView, true)
            LuaHelper.SetActive(ui.ClubResultScrollView, false)
            LuaHelper.SetActive(ui.ClubAllResultScrollView, false)
            LuaHelper.SetActive(ui.ClubManagementScrollView, false)
            LuaHelper.SetActive(ui.ClubMemberScrollView, false)
            LuaHelper.SetActive(ui.Set, false)

            if nil ~= clubId then
                cmd_1200.request(clubId)
            end

            ui.CilubTableList_Btn.interactable = false
            ui.CilubGrade_Btn.interactable = true
            ui.CilubAllGrade_Btn.interactable = true
            ui.Message_Btn.interactable = true
            ui.Management_Btn.interactable = true
            ui.PlayerList_Btn.interactable = true
            ui.Set_Btn.interactable = true

            LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            LuaHelper.SetActive(ui.SwitchGame_Btn,false)
            -- 牌桌列表tab:显示游戏分类tab并高亮当前选中
            this.ShowGameTabs(true)
            this.SelectGameTab(curGameTab)
        elseif 2 == index then
            viewIndex = index
            LuaHelper.SetActive(ui.ClubRoomScrollView, false)
            LuaHelper.SetActive(ui.ClubResultScrollView, true)
            LuaHelper.SetActive(ui.ClubAllResultScrollView, false)
            LuaHelper.SetActive(ui.ClubManagementScrollView, false)
            LuaHelper.SetActive(ui.ClubMemberScrollView, false)
            LuaHelper.SetActive(ui.Set, false)

            if nil ~= clubId then
                --if ui.ClubResultGame_Tog.isOn then
                cmd_1301.request(clubId, 0,nil,gameCodeValue)
                Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1301 })
            end

            ui.CilubTableList_Btn.interactable = true
            ui.CilubGrade_Btn.interactable = false
            ui.CilubAllGrade_Btn.interactable = true
            ui.Message_Btn.interactable = true
            ui.Management_Btn.interactable = true
            ui.PlayerList_Btn.interactable = true
            ui.Set_Btn.interactable = true

            LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            LuaHelper.SetActive(ui.SwitchGame_Btn,true)
        elseif 3 == index then
            viewIndex = index
            LuaHelper.SetActive(ui.ClubRoomScrollView, false)
            LuaHelper.SetActive(ui.ClubResultScrollView, false)
            LuaHelper.SetActive(ui.ClubAllResultScrollView, true)
            LuaHelper.SetActive(ui.ClubManagementScrollView, false)
            LuaHelper.SetActive(ui.ClubMemberScrollView, false)
            LuaHelper.SetActive(ui.Set, false)
            if nil ~= clubId then
                --if ui.ClubAllResultGame_Tog.isOn then
                toUserId = nil;
                startTime = nil;
                endTime = nil;
                ui.ClubAllResultPlayerID_InputF.text = ""
                ui.ClubAllResultStart_InputF.text = ""
                ui.ClubAllResultEnd_InputF.text = ""

                local isOther = 0
                if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
                    isOther = 1
                end

                cmd_1154.request(clubId, toUserId, startTime, endTime, 0,isOther,gameCodeValue)
                Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
            end

            ui.CilubTableList_Btn.interactable = true
            ui.CilubGrade_Btn.interactable = true
            ui.CilubAllGrade_Btn.interactable = false
            ui.Message_Btn.interactable = true
            ui.Management_Btn.interactable = true
            ui.PlayerList_Btn.interactable = true
            ui.Set_Btn.interactable = true
            --elseif 4 == index then
            --viewIndex = index

            --LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            if ((2 == mergeFlag) or (3 == mergeFlag)) and (not (("mahjong" == gameCodeValue))) then
                LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, true)
            else
                LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            end
            LuaHelper.SetActive(ui.SwitchGame_Btn,true)
        elseif 5 == index then
            viewIndex = index
            LuaHelper.SetActive(ui.ClubRoomScrollView, false)
            LuaHelper.SetActive(ui.ClubResultScrollView, false)
            LuaHelper.SetActive(ui.ClubAllResultScrollView, false)
            LuaHelper.SetActive(ui.ClubManagementScrollView, true)
            LuaHelper.SetActive(ui.ClubMemberScrollView, false)
            LuaHelper.SetActive(ui.Set, false)

            --------------------------------------------------------------------------
            pageNo = 1;
            memberList = {};
            otherMemberList = {};
            if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
                --cmd_1174.request(clubId, nil, 0)
                subClubId = 0;
                cmd_1181.request(clubId, nil)
            else
                cmd_1108.request(clubId, 0)
            end
            --------------------------------------------------------------------------
            ui.CilubTableList_Btn.interactable = true
            ui.CilubGrade_Btn.interactable = true
            ui.CilubAllGrade_Btn.interactable = true
            ui.Message_Btn.interactable = true
            ui.Management_Btn.interactable = false
            ui.PlayerList_Btn.interactable = true
            ui.Set_Btn.interactable = true

            if ((2 == mergeFlag) or (3 == mergeFlag)) then
                -- 只有主俱乐部和中间层副俱乐部显示"主/副成员切换"按钮；末端副俱乐部隐藏
                LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, true)
            else
                LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            end
            LuaHelper.SetActive(ui.SwitchGame_Btn,false)
        elseif 6 == index then
            viewIndex = index
            LuaHelper.SetActive(ui.ClubRoomScrollView, false)
            LuaHelper.SetActive(ui.ClubResultScrollView, false)
            LuaHelper.SetActive(ui.ClubAllResultScrollView, false)
            LuaHelper.SetActive(ui.ClubManagementScrollView, false)
            LuaHelper.SetActive(ui.ClubMemberScrollView, true)
            LuaHelper.SetActive(ui.Set, false)
            --------------------------------------------------------------------------
            pageNo = 1;
            memberList = {};
            otherMemberList = {};
            ui.ClubManagementOtherPlayer_Tog.isOn = false
            ui.ClubManagementOtherPlayer_Txt.text = "主"
            if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
                --cmd_1174.request(clubId, nil, 0)
                subClubId = 0;
                cmd_1181.request(clubId, nil)
            else
                cmd_1108.request(clubId, 0)
            end
            --------------------------------------------------------------------------
            if true then
                    LuaHelper.SetActive(ui.ClubManagementXiaFen_Btn, true)
                    LuaHelper.SetActive(ui.ClubManagementShangFen_Btn, true)
            end

            ui.CilubTableList_Btn.interactable = true
            ui.CilubGrade_Btn.interactable = true
            ui.CilubAllGrade_Btn.interactable = true
            ui.Message_Btn.interactable = true
            ui.Management_Btn.interactable = true
            ui.PlayerList_Btn.interactable = false
            ui.Set_Btn.interactable = true

            --if ((2 == mergeFlag) or (1 == mergeFlag)) then
            --    LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, true)
            --else
            --    LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            --end
            LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            LuaHelper.SetActive(ui.SwitchGame_Btn,false)
        elseif 7 == index then
            viewIndex = index
            LuaHelper.SetActive(ui.ClubRoomScrollView, false)
            LuaHelper.SetActive(ui.ClubResultScrollView, false)
            LuaHelper.SetActive(ui.ClubAllResultScrollView, false)
            LuaHelper.SetActive(ui.ClubManagementScrollView, false)
            LuaHelper.SetActive(ui.ClubMemberScrollView, false)
            LuaHelper.SetActive(ui.Set, true)

            ----------------------------------------------------------------------------
            LuaHelper.SetActive(ui.SetOpen_Btn, false)
            if nil ~= position then
                if 2 == position then
                    LuaHelper.SetActive(ui.SetExit_Btn, false)
                    LuaHelper.SetActive(ui.SetInto_Btn, false)
                    LuaHelper.SetActive(ui.SetDissolve_Btn, true)
                    LuaHelper.SetActive(ui.SetName_Btn, true)
                    LuaHelper.SetActive(ui.SetNotice_Btn, true)
                    LuaHelper.SetActive(ui.MergerClub_Btn, true)
                elseif 1 == position then
                    LuaHelper.SetActive(ui.SetExit_Btn, true)
                    LuaHelper.SetActive(ui.SetInto_Btn, false)
                    LuaHelper.SetActive(ui.SetDissolve_Btn, false)
                    LuaHelper.SetActive(ui.SetName_Btn, true)
                    LuaHelper.SetActive(ui.SetNotice_Btn, true)
                    LuaHelper.SetActive(ui.MergerClub_Btn, true)
                else
                    LuaHelper.SetActive(ui.SetExit_Btn, true)
                    LuaHelper.SetActive(ui.SetInto_Btn, false)
                    LuaHelper.SetActive(ui.SetDissolve_Btn, false)
                    LuaHelper.SetActive(ui.SetName_Btn, false)
                    LuaHelper.SetActive(ui.SetNotice_Btn, false)
                    LuaHelper.SetActive(ui.MergerClub_Btn, false)
                end
            else
                LuaHelper.SetActive(ui.SetExit_Btn, true)
                LuaHelper.SetActive(ui.SetInto_Btn, false)
                LuaHelper.SetActive(ui.SetDissolve_Btn, false)
                LuaHelper.SetActive(ui.SetName_Btn, false)
                LuaHelper.SetActive(ui.SetNotice_Btn, false)
            end
            ui.CilubTableList_Btn.interactable = true
            ui.CilubGrade_Btn.interactable = true
            ui.CilubAllGrade_Btn.interactable = true
            ui.Message_Btn.interactable = true
            ui.Management_Btn.interactable = true
            ui.PlayerList_Btn.interactable = true
            ui.Set_Btn.interactable = false

            LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
            LuaHelper.SetActive(ui.SwitchGame_Btn,false)
        end
    end
    UnityEditorLog("viewIndex:"..viewIndex)
end

function ClubRoomPanel.GetList(list, unit, pageNo, callFun)
    local tab = {}
    if (nil ~= list) and (nil ~= next(list)) and (nil ~= unit) and (nil ~= pageNo) then
        if pageNo >= 1 then
            local totalPage = math.ceil((#list) / unit)
            if pageNo <= totalPage then
                local startIndex = (pageNo - 1) * unit + 1
                for i = startIndex, (startIndex + unit - 1) do
                    if nil ~= list[i] then
                        table.insert(tab, list[i])
                    end
                end
                if nil ~= callFun then
                    callFun(tab, pageNo, totalPage)
                end
                return tab
            end
        end
    end
    -----------------------------------------------------------------
    if nil ~= callFun then
        callFun(tab, pageNo, 0)
    end
    return tab
end

-- 牌桌列表虚拟滚动:只给 ClubRoomScrollView 用。scrollGO 为 ScrollRect 组件。
function ClubRoomPanel.SetRoomListVirtual(scrollGO, data)
    roomVData = data or {}
    -- 必须取 RectTransform(Transform 没有 anchoredPosition/sizeDelta);取不到就回退全量渲染,保证列表不空
    local Item = LuaHelper.FindRectTransform(scrollGO.transform, "Viewport/Content/Item")
    roomVContent = LuaHelper.FindRectTransform(scrollGO.transform, "Viewport/Content")
    if Item == nil or roomVContent == nil then
        UnityEditorLog("SetRoomListVirtual: Item/Content 为空,回退全量渲染")
        this.SetScrollViewData(scrollGO, roomVData, this.SetScrollViewItem)
        return
    end

    -- 动态添加自定义的精致滚动条（香槟金+深色底，契合夜景UI）
    scrollGO.vertical = true
    scrollGO.movementType = UnityEngine.UI.ScrollRect.MovementType.Elastic

    if scrollGO.verticalScrollbar == nil then
        local scrollRectObj = scrollGO.gameObject
        local goBg = UnityEngine.GameObject("DynamicRoomScrollbar")
        goBg.transform:SetParent(scrollRectObj.transform, false)
        local rtBg = goBg:AddComponent(typeof(UnityEngine.RectTransform))
        rtBg.anchorMin = UnityEngine.Vector2(1, 0)
        rtBg.anchorMax = UnityEngine.Vector2(1, 1)
        rtBg.pivot = UnityEngine.Vector2(1, 0.5)
        rtBg.sizeDelta = UnityEngine.Vector2(24, 0)
        rtBg.anchoredPosition = UnityEngine.Vector2(20, 0) -- 往右边移避免误触牌桌
        
        local imgBg = goBg:AddComponent(typeof(UnityEngine.UI.Image))
        imgBg.color = UnityEngine.Color(0.05, 0.1, 0.2, 0.4)
        
        local goArea = UnityEngine.GameObject("Sliding Area")
        goArea.transform:SetParent(goBg.transform, false)
        local rtArea = goArea:AddComponent(typeof(UnityEngine.RectTransform))
        rtArea.anchorMin = UnityEngine.Vector2(0, 0)
        rtArea.anchorMax = UnityEngine.Vector2(1, 1)
        rtArea.sizeDelta = UnityEngine.Vector2(-6, -6)
        rtArea.anchoredPosition = UnityEngine.Vector2(0, 0)
        
        local goHandle = UnityEngine.GameObject("Handle")
        goHandle.transform:SetParent(goArea.transform, false)
        local rtHandle = goHandle:AddComponent(typeof(UnityEngine.RectTransform))
        rtHandle.sizeDelta = UnityEngine.Vector2(18, 20)
        local imgHandle = goHandle:AddComponent(typeof(UnityEngine.UI.Image))
        imgHandle.color = UnityEngine.Color(238/255, 233/255, 204/255, 1) -- #EEE9CC
        
        local scrollbar = goBg:AddComponent(typeof(UnityEngine.UI.Scrollbar))
        scrollbar.direction = UnityEngine.UI.Scrollbar.Direction.BottomToTop
        scrollbar.handleRect = rtHandle
        scrollbar.targetGraphic = imgHandle
        
        scrollGO.verticalScrollbar = scrollbar
    end

    -- 关掉 GridLayoutGroup(自动排版会和手动定位打架) + ContentSizeFitter(会覆盖我们手动设的Content高度)
    -- 注意:LuaHelper.GetComponent 入参是 GameObject,必须传 .gameObject(传 RectTransform 会报错→渲染中断→列表空白)
    local grid = LuaHelper.GetComponent(roomVContent.gameObject, "GridLayoutGroup")
    if grid then grid.enabled = false end
    local fitter = LuaHelper.GetComponent(roomVContent.gameObject, "ContentSizeFitter")
    if fitter then fitter.enabled = false end

    -- Content 高度撑到正确滚动范围(行数×行距)
    local count = #roomVData
    local rows = math.ceil(count / ROOM_COLS)
    local h = 0
    if rows > 0 then h = (rows - 1) * ROOM_STEP_Y + ROOM_CELL_H end
    LuaHelper.SetSizeDelta(roomVContent, 0, h)

    -- 懒建对象池(ROOM_POOL_ROWS*COLS 个),并隐藏模板 Item
    local poolCount = ROOM_POOL_ROWS * ROOM_COLS
    if #roomVItems < poolCount then
        for i = #roomVItems + 1, poolCount do
            local obj = LuaHelper.CloneRectTransform(Item, roomVContent)
            table.insert(roomVItems, obj)
            roomVSlotRow[i] = -1
        end
    end
    LuaHelper.SetActive(Item, false) -- 模板本身不显示

    -- 绑定滚动回调(每个面板实例绑一次)
    if roomVBoundScroll ~= scrollGO then
        roomVBoundScroll = scrollGO
        scrollGO.onValueChanged:RemoveAllListeners()
        scrollGO.onValueChanged:AddListener(function() this.RoomVRefresh(false) end)
    end

    this.RoomVRefresh(true) -- 强制重填(数据刷新);不重置滚动位置,避免实时刷新时跳回顶部
end

-- 按当前滚动位置回收复用 item。force=true 时全部重填(数据变化);否则只在可视行变化时重填。
function ClubRoomPanel.RoomVRefresh(force)
    if roomVContent == nil then return end
    local scrollY = roomVContent.anchoredPosition.y -- 向下滚为正(Content pivot在顶部)
    if scrollY < 0 then scrollY = 0 end
    local firstRow = math.floor(scrollY / ROOM_STEP_Y)
    if firstRow < 0 then firstRow = 0 end

    local count = #roomVData
    local totalRows = math.ceil(count / ROOM_COLS)
    for w = 0, ROOM_POOL_ROWS - 1 do
        local r = firstRow + w
        local slot = r % ROOM_POOL_ROWS
        for col = 0, ROOM_COLS - 1 do
            local k = slot * ROOM_COLS + col + 1
            local obj = roomVItems[k]
            if obj ~= nil then
                local dataIndex = r * ROOM_COLS + col + 1
                if r < totalRows and dataIndex <= count then
                    obj.anchoredPosition = Vector2(col * ROOM_STEP_X + ROOM_OFF_X, -(r * ROOM_STEP_Y + ROOM_OFF_Y))
                    LuaHelper.SetActive(obj, true)
                    if force or roomVSlotRow[k] ~= r then
                        this.SetScrollViewItem(obj, roomVData[dataIndex], dataIndex)
                        roomVSlotRow[k] = r
                    end
                else
                    LuaHelper.SetActive(obj, false)
                    roomVSlotRow[k] = -1
                end
            end
        end
    end
end

-- ============ 游戏分类tab 样式/位置(不想动Unity就改这里的数字) ============
local GAMETAB_W = 178          -- 每个tab宽
local GAMETAB_H = 66           -- 每个tab高
local GAMETAB_GAP = 10         -- tab之间间距(新增麻将后整排变长,略收紧间距把麻将往左带)
local GAMETAB_START_GAP = 50   -- 第一个tab距"我的积分"右边的距离(往右调大,往左调小/负)
local SELFJIFEN_LEFT_SHIFT = 90 -- 把"我的积分"整块左移的量:整排tab左移后会叠到"我的积分"上,故连它一起左移。
                                -- 配合 START_GAP 把 tab 绝对位置保持不变(见 BuildGameTabs:ref 左移 + startX 补偿)。
local GAMETAB_Y_OFFSET = -8     -- 上下微调(正=上移,负=下移)
local GAMETAB_FONT = 36        -- tab文字字号
-- =========================================================================
-- 【麻将原生版本门槛】麻将带 3D 牌桌/牌面/碰杠胡特效等原生(C#+bundle)资源;老版 App(仅热更了麻将 Lua、
-- 未装新 APK)点麻将桌会因缺这些资源崩溃。进麻将面板前,用本机【真实】原生版本(AppConst.NativeVersionCode,
-- APK 编译期固化、非热更 Lua)判断,低于门槛即提示下载新包、不进面板。服务端 1212 还有同款门槛兜底(防改包)。
-- 只拦麻将,不影响老玩家继续畅玩其它游戏——"想玩麻将的去装新包,不玩麻将的老玩家零打扰"。
local MJ_MIN_NATIVE = 8
local MJ_APK_URL = "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/download/xixiangfeng.apk"
local function mahjongNativeOk()
    local nv = 0
    pcall(function() nv = AppConst.NativeVersionCode or 0 end)
    return nv >= MJ_MIN_NATIVE
end
-- =========================================================================

-- 代码生成5个游戏分类tab(灰色默认/蓝色选中),放在"我的积分"右侧一排
function ClubRoomPanel.BuildGameTabs()
    if ui.gameTabsBuilt then
        return
    end
    local ref = LuaHelper.FindRectTransform(transform, "Image_SelfJiFen") -- "我的积分"容器
    if not ref or not ref.parent then
        return
    end
    -- 整排 tab 左移后会叠到"我的积分"上:把"我的积分"容器整块左移 SELFJIFEN_LEFT_SHIFT,
    -- 下面 startX 用左移后的位置 + START_GAP(50) 计算,净效果是 tab 绝对位置不变、只有"我的积分"左移,
    -- 恢复二者之间的正常间距。只执行一次(gameTabsBuilt 守卫)。
    local p0 = ref.localPosition
    ref.localPosition = { x = p0.x - SELFJIFEN_LEFT_SHIFT, y = p0.y, z = p0.z }
    local parent = ref.parent
    local startX = ref.localPosition.x + (ref.sizeDelta.x * 0.5) + GAMETAB_START_GAP
    local y = ref.localPosition.y + GAMETAB_Y_OFFSET
    -- 游戏tab按后台"游戏控制"开关(globalData.EnabledGameZones)过滤:关闭的游戏不生成tab。
    -- 后台未下发任何启用信息时(showAll)回退显示全部,兼容老服务端。
    local enabled = globalData.EnabledGameZones or {}
    local showAll = (next(enabled) == nil)
    local allDefs = {
        { code = "all", label = "全部游戏" },
        { code = "xiapai", label = "吓牌" },
        { code = "shisanshui", label = "十三水" },
        { code = "baozi", label = "豹子" },
        { code = "paodekuai", label = "跑得快" },
        { code = "mahjong", label = "麻将" },
    }
    local defs = {}
    for _, d in ipairs(allDefs) do
        if d.code == "all" or showAll or enabled[d.code] == true then
            table.insert(defs, d)
        end
    end
    ui.gameTabs = {}
    ui.gameTabList = {}
    for i, d in ipairs(defs) do
        local img = LuaHelper.CreateChildImage(parent, GAMETAB_W, GAMETAB_H)
        pcall(function() LuaHelper.ApplyRounded(img) end) -- 圆角(失败也无所谓)
        img.transform.localPosition = { x = startX + (i - 1) * (GAMETAB_W + GAMETAB_GAP) + GAMETAB_W * 0.5, y = y, z = 0 }
        local txt = LuaHelper.CreateChildTextLike(img.transform, ui.textSelfJiFen, d.label)
        txt.transform.sizeDelta = { x = GAMETAB_W, y = GAMETAB_H }
        txt.transform.localPosition = { x = 0, y = 0, z = 0 }
        txt.fontSize = GAMETAB_FONT
        txt.color = Color.New(1, 1, 1, 1)
        LuaHelper.SetTextCenter(txt)
        local code = d.code
        UIEventListener.Get(img.gameObject).onClick = function(go)
            this.SelectGameTab(code)
        end
        ui.gameTabs[code] = { img = img, txt = txt }
        table.insert(ui.gameTabList, img.gameObject)
    end
    ui.gameTabsBuilt = true
end

-- 显示/隐藏整排游戏tab(只在牌桌列表tab显示)
function ClubRoomPanel.ShowGameTabs(b)
    if ui.gameTabList then
        for _, go in ipairs(ui.gameTabList) do
            LuaHelper.SetActive(go, b)
        end
    end
end

-- 点击游戏分类tab:选中蓝色/其余灰色 + 按游戏过滤牌桌列表(客户端过滤,虚拟列表结构不变)
function ClubRoomPanel.SelectGameTab(code)
    -- 若当前选中的游戏已被后台关闭(tab已按EnabledGameZones过滤,不在ui.gameTabs里),回退到"全部游戏"
    if code and code ~= "all" and ui.gameTabs and not ui.gameTabs[code] then
        code = "all"
    end
    curGameTab = code or "all"
    if ui.gameTabs then
        for c, t in pairs(ui.gameTabs) do
            if t.img then
                if c == curGameTab then
                    t.img.color = Color.New(0.20, 0.52, 0.96, 1) -- 选中:蓝
                else
                    t.img.color = Color.New(0.45, 0.45, 0.45, 1) -- 默认:灰
                end
            end
        end
    end
    this.ApplyGameFilter()
end

-- 按当前选中的游戏tab过滤 allClubRooms,把过滤后的数组喂给同一个虚拟列表
function ClubRoomPanel.ApplyGameFilter()
    local data = allClubRooms or {}
    local filtered = data
    if curGameTab and curGameTab ~= "all" then
        filtered = {}
        for _, r in ipairs(data) do
            if r.gameCode == curGameTab then
                table.insert(filtered, r)
            end
        end
    end
    this.SetRoomListVirtual(ui.ClubRoomScrollView, filtered)
end

-- 老版 App 点麻将桌:弹"去下载新版"对话框(不打开麻将面板,避免加载缺失的 3D 牌桌/特效崩溃)。
-- "去下载"走 Application.OpenURL(define.lua 已 pcall 兜底,老包无该原生桥也不崩);URL 兜底硬编码,
-- 防老包 wrap 未注册 AppConst.ApkDownloadUrl 时按钮打不开。
function ClubRoomPanel.ShowMahjongNeedUpdate()
    local url = MJ_APK_URL
    pcall(function()
        if AppConst.ApkDownloadUrl and AppConst.ApkDownloadUrl ~= "" then url = AppConst.ApkDownloadUrl end
    end)
    local tab = {}
    tab.content = "麻将功能需要最新版 App。\n请下载安装最新版后再进入麻将牌桌，\n不影响您继续畅玩其它游戏。"
    tab.btnData = {
        [1] = { fun = function() pcall(function() Application.OpenURL(url) end) end, mess = "去下载" },
        [2] = { fun = function() end, mess = "取消" },
    }
    Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab)
end

function ClubRoomPanel.SetScrollViewData(go, data, fun)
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
            for i = #ScrollViewItem[name] + 1, count do
                local obj = LuaHelper.CloneRectTransform(Item, Content)
                table.insert(ScrollViewItem[name], obj)
            end
        end
        if count > 0 then
            for i = 1, count do
                LuaHelper.SetActive(ScrollViewItem[name][i], true)
                fun(ScrollViewItem[name][i], data[i], i)
            end
        end
    else
        UnityEditorLog("SetScrollViewData Item 为空")
    end
end

function ClubRoomPanel.SwitchGameScrollView(go, data)
    local Button = LuaHelper.FindComponent(go.transform, "Button", "Button")
    local Text = LuaHelper.FindComponent(go.transform, "Button/Text", "Text")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.name then
            Text.text = tostring(data.name)
        end
        if nil ~= data.value then
            local fun = function()
                ---------------------------------------------------------------------
                if nil ~= data.name then
                    ui.SwitchGame_Txt.text = tostring(data.name)
                end
                gameCodeValue = data.value
                LuaHelper.SetActive(ui.SwitchGameScrollView,false)
                ----------------------------------------------------------------------
                this.SetViewIndex(viewIndex)
                ----------------------------------------------------------------------
                --Event.Brocast(GameEvent.PlaySFX, 10)
            end
            local listener = UIEventListener.Get(Button.gameObject)
            listener.onClick = fun
        end
    end
    LuaHelper.SetActive(go, true)
end

function ClubRoomPanel.SetScrollViewItem(go, data, index)
    local Waiting_Btn = LuaHelper.FindComponent(go.transform, "Waiting_Btn", "Button")
    local Setting_Btn = LuaHelper.FindComponent(go.transform, "Setting_Btn", "Button")
    local Players = {}

    local ChuanZhen = LuaHelper.FindComponent(go.transform, "ChuanZhen", "RectTransform")
    local XiaPai = LuaHelper.FindComponent(go.transform, "XiaPai", "RectTransform")
    local ShunZi = LuaHelper.FindComponent(go.transform, "ShunZi", "RectTransform")
    local BaoZi = LuaHelper.FindComponent(go.transform, "BaoZi", "RectTransform")
    local ShengSiDu = LuaHelper.FindComponent(go.transform, "ShengSiDu", "RectTransform")
    local ShiSanShui = LuaHelper.FindComponent(go.transform, "ShiSanShui", "RectTransform")
    local Mahjong = LuaHelper.FindComponent(go.transform, "Mahjong", "RectTransform")

    if nil ~= data then
        if data.gameCode == "xiapai" then
            -- 座位数按原包=该玩法实际人数:吓牌四人桌,十座模板里只取四个对称位(贴合318x248桌图),其余座位隐藏
            local xpSlots = { 2, 5, 6, 9 }
            local xpMax = tonumber(data.maxPlayer) or 4
            if xpMax >= 10 then
                xpSlots = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }
            elseif xpMax == 3 then
                xpSlots = { 1, 5, 6 }
            elseif xpMax == 2 then
                xpSlots = { 1, 6 }
            end
            local xpKeep = {}
            for _, v in ipairs(xpSlots) do xpKeep[v] = true end
            for i = 1, 10 do
                local playerTf = LuaHelper.FindComponent(go.transform, string.format("XiaPai/Players/Player%d", i), "RectTransform")
                if xpKeep[i] then
                    local tab = {}
                    tab.PlayerTf = playerTf
                    tab.Head_RImg = LuaHelper.FindComponent(go.transform, string.format("XiaPai/Players/Player%d/HeadBg_Img/Image_Mask/RawImage_Head", i), "RawImage")
                    table.insert(Players, tab)
                else
                    LuaHelper.SetActive(playerTf, false)
                end
            end
            local Num_Txt = LuaHelper.FindComponent(go.transform, "XiaPai/Num_Txt", "Text")
            local Player_Txt = LuaHelper.FindComponent(go.transform, "XiaPai/Player_Txt", "Text")
            local DiFen_Txt = LuaHelper.FindComponent(go.transform, "XiaPai/DiFen_Txt", "Text")

            LuaHelper.SetActive(ChuanZhen, false)
            LuaHelper.SetActive(XiaPai, true)
            LuaHelper.SetActive(ShunZi, false)
            LuaHelper.SetActive(BaoZi, false)
            LuaHelper.SetActive(ShengSiDu, false)
            LuaHelper.SetActive(ShiSanShui, false)
            LuaHelper.SetActive(Mahjong, false)

            -- 吓牌:牌桌图按原包 desk_样式_人数 显示,标题图用 custom/title_xiapai.png
            local xpDesk = LuaHelper.FindComponent(go.transform, "XiaPai/Image_BG", "Image")
            clubApplyDeskArt(xpDesk, "xiapai", data.maxPlayer)
            local xpName = LuaHelper.FindComponent(go.transform, "XiaPai/Name_Img", "Image")
            if xpName then uiUtils.SetCustomImage(xpName, "title_xiapai.png"); xpName.preserveAspect = true; xpName.transform.sizeDelta = Vector2(160, 38) end -- 吓牌标题图大小(约4.25:1)

            -------------------------------------------------------------------------------------------------------------------------------
            if (nil ~= data.ruleInfo) then
                ------------------------------------------------------------------------------------------------------------
                -- 原"硬叫/软叫"位置改为显示进场限制分数(joinGameScore)
                local yingCall = ""
                if (nil ~= data.ruleInfo.joinGameScore) and (data.ruleInfo.joinGameScore > 0) then
                    yingCall = "  " .. tostring(data.ruleInfo.joinGameScore) .. "进"
                end
                if (nil ~= data.ruleInfo.baNum) and (nil ~= data.currentBaNo) then
                    Num_Txt.text = "局数：" .. tostring(data.currentBaNo) .. "/" .. tostring(data.ruleInfo.baNum) .. yingCall
                elseif (nil ~= data.ruleInfo.maxRound) and (nil ~= data.currentBaNo) then
                    Num_Txt.text = "局数：" .. tostring(data.currentBaNo) .. "/" .. tostring(data.ruleInfo.maxRound) .. yingCall
                end

                --------------------------------------------------------------------------------
                if (nil ~= data.ruleInfo.difen) then
                    DiFen_Txt.text = "底分:" .. tostring(data.ruleInfo.difen) .. "分" -- 英文冒号+分,与十三水一致
                end
                --------------------------------------------------------------------------------
            end
            -------------------------------------------------------------------------------------------
            if (nil ~= data.maxPlayer) and (nil ~= data.currentPlayers) then
                Player_Txt.text = tostring(data.currentPlayers) .. "/" .. tostring(data.maxPlayer)
            end
        elseif data.gameCode == "baozi" then
            for i = 1, 12 do
                local tab = {}
                tab.PlayerTf = LuaHelper.FindComponent(go.transform, string.format("BaoZi/BaoZiPlayers/Player%d", i), "RectTransform")
                tab.Head_RImg = LuaHelper.FindComponent(go.transform, string.format("BaoZi/BaoZiPlayers/Player%d/HeadBg_Img/Image_Mask/RawImage_Head", i), "RawImage")
                table.insert(Players, tab)
            end

            local bzBanker_Txt = LuaHelper.FindComponent(go.transform, "BaoZi/BaoZi_Obj/Banker_Txt", "Text")
            local bzBaseScore_Txt = LuaHelper.FindComponent(go.transform, "BaoZi/BaoZi_Obj/BaseScore_Txt", "Text")
            local bzNum_Txt = LuaHelper.FindComponent(go.transform, "BaoZi/BaoZi_Obj/Num_Txt", "Text")
            local bzPlayer_Txt = LuaHelper.FindComponent(go.transform, "BaoZi/BaoZi_Obj/Player_Txt", "Text")
            -- 原"庄"的位置改为显示入场分数(xxx进);没设进场限制则留空
            if bzBanker_Txt then
                LuaHelper.SetActive(bzBanker_Txt, true)
                if data.ruleInfo.joinScore and data.ruleInfo.joinScore > 0 then
                    bzBanker_Txt.text = tostring(data.ruleInfo.joinScore) .. "进"
                else
                    bzBanker_Txt.text = ""
                end
                -- 入场分数往右移,缩小与底分的间距(BZ_BANKER_RIGHT 越大越往右);记录原始X一次防虚拟列表复用累积
                local BZ_BANKER_RIGHT = 60
                CLUB_BZBANKER_X0 = CLUB_BZBANKER_X0 or bzBanker_Txt.transform.anchoredPosition.x
                bzBanker_Txt.transform.anchoredPosition = Vector2(CLUB_BZBANKER_X0 + BZ_BANKER_RIGHT, bzBanker_Txt.transform.anchoredPosition.y)
            end
            bzBaseScore_Txt.text = "底分:" .. (data.ruleInfo.baseScore or 1) .. "分"
            bzNum_Txt.text = "局数：" .. (data.currentBaNo or 0) .. "/" .. (data.ruleInfo.maxRound or 0)
            bzPlayer_Txt.text = (data.currentPlayers or 0) .. "/" .. (data.maxPlayer or 0)

            LuaHelper.SetActive(ChuanZhen, false)
            LuaHelper.SetActive(XiaPai, false)
            LuaHelper.SetActive(ShunZi, false)
            LuaHelper.SetActive(BaoZi, true)
            LuaHelper.SetActive(ShengSiDu, false)
            LuaHelper.SetActive(ShiSanShui, false)
            LuaHelper.SetActive(Mahjong, false)

            -- 豹子 12 人:原包桌图最多 10 人(dn_6/8/10),没有 12 人图,不换图,沿用预制体自带桌图
        elseif data.gameCode == 'mahjong' then
            for i = 1, 4 do
                local tab = {}
                tab.PlayerTf = LuaHelper.FindComponent(go.transform, string.format("Mahjong/Players/Player%d", i), "RectTransform")
                tab.Head_RImg = LuaHelper.FindComponent(go.transform, string.format("Mahjong/Players/Player%d/HeadBg_Img/Image_Mask/RawImage_Head", i), "RawImage")
                table.insert(Players, tab)
            end
            local Ma_Txt = LuaHelper.FindComponent(go.transform, "Mahjong/Ma_Txt", "Text")
            local Num_Txt = LuaHelper.FindComponent(go.transform, "Mahjong/Num_Txt", "Text")
            local Fen_Txt = LuaHelper.FindComponent(go.transform, "Mahjong/Fen_Txt", "Text")
            local MahjongBGs = {}
            for i = 2, 4 do
                local temp = LuaHelper.FindComponent(go.transform, string.format("Mahjong/BG/Image%d_BG", i), "Image")
                MahjongBGs[i] = temp
                clubApplyDeskArt(temp, "mahjong", i) -- 麻将桌图按2/3/4人分别用原包 desk_2_N
            end
            ------------------------------------------------------------------------------------------------
            LuaHelper.SetActive(ChuanZhen, false)
            LuaHelper.SetActive(XiaPai, false)
            LuaHelper.SetActive(ShunZi, false)
            LuaHelper.SetActive(BaoZi, false)
            LuaHelper.SetActive(ShengSiDu, false)
            LuaHelper.SetActive(ShiSanShui, false)
            LuaHelper.SetActive(Mahjong, true)
            --------------------------------------------------------------------------------------------
            local maStr = ""
            if (nil ~= data.ruleInfo.mapai) then
                if 0 == data.ruleInfo.mapai then
                    maStr = maStr .. "无花"
                else
                    maStr = maStr .. "抓花：" .. tostring(data.ruleInfo.mapai)
                end
            end
            if (nil ~= data.ruleInfo.tanpai) then
                if data.ruleInfo.tanpai then
                    maStr = maStr .. "   探牌"
                else
                    maStr = maStr .. ""
                end
            end
            Ma_Txt.text = maStr
            --------------------------------------------------------------------------
            if (nil ~= data.maxPlayer) and (nil ~= data.currentPlayers) then
                if (nil ~= MahjongBGs) and (nil ~= next(MahjongBGs)) then
                    for i = 2, 4 do
                        if nil ~= MahjongBGs[i] then
                            if i == data.maxPlayer then
                                LuaHelper.SetActive(MahjongBGs[i], true)
                            else
                                LuaHelper.SetActive(MahjongBGs[i], false)
                            end
                        end
                    end
                end
            end
            --------------------------------------------------------------------------
            if (nil ~= data.ruleInfo.baNum) and (nil ~= data.currentBaNo) then
                Num_Txt.text = "局数：" .. tostring(data.currentBaNo) .. "/" .. tostring(data.ruleInfo.baNum)
            end
            if (nil ~= data.ruleInfo.chahua) then
                if 2 == data.ruleInfo.chahua then
                    Num_Txt.text = tostring(Num_Txt.text) .. "   插花"
                end
            end
            --------------------------------------------------------------------------------
            if (nil ~= data.ruleInfo.difen) and (nil ~= data.ruleInfo.zhangfen) then
                Fen_Txt.text = tostring(data.ruleInfo.difen) .. "涨" .. tostring(data.ruleInfo.zhangfen)
            else
                Fen_Txt.text = ""
            end
            -- 进场限制分数(limitEnter)接在"X涨Y"右边同一行显示(xxx进);变量取自牌桌规则,没设(nil/<=0)则不显示。
            -- 对齐吓牌/十三水/跑得快的"xx进"进场限制展示。
            if (nil ~= data.ruleInfo.limitEnter) and (data.ruleInfo.limitEnter > 0) then
                Fen_Txt.text = tostring(Fen_Txt.text) .. "   " .. tostring(data.ruleInfo.limitEnter) .. "进"
            end
        elseif data.gameCode == 'shisanshui' then
            -- 十三水暂用【同花顺(ShunZi)】牌桌UI布局,以区别于吓牌牌桌(否则所有牌桌看起来一样)
            -- 座位数按原包=该玩法实际人数:十三水四人桌,十座模板只取四个对称位(贴合318x248桌图),其余座位隐藏
            local sssSlots = { 2, 5, 6, 9 }
            local sssMax = tonumber(data.maxPlayer) or 4
            if sssMax >= 10 then
                sssSlots = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }
            elseif sssMax == 3 then
                sssSlots = { 1, 5, 6 }
            elseif sssMax == 2 then
                sssSlots = { 1, 6 }
            end
            local sssKeep = {}
            for _, v in ipairs(sssSlots) do sssKeep[v] = true end
            for i = 1, 10 do
                local playerTf = LuaHelper.FindComponent(go.transform, string.format("ShunZi/Players/Player%d", i), "RectTransform")
                if sssKeep[i] then
                    local tab = {}
                    tab.PlayerTf = playerTf
                    tab.Head_RImg = LuaHelper.FindComponent(go.transform, string.format("ShunZi/Players/Player%d/HeadBg_Img/Image_Mask/RawImage_Head", i), "RawImage")
                    table.insert(Players, tab)
                else
                    LuaHelper.SetActive(playerTf, false)
                end
            end
            local Num_Txt = LuaHelper.FindComponent(go.transform, "ShunZi/Num_Txt", "Text")
            local Player_Txt = LuaHelper.FindComponent(go.transform, "ShunZi/Player_Txt", "Text")
            local DiFen_Txt = LuaHelper.FindComponent(go.transform, "ShunZi/DiFen_Txt", "Text")

            LuaHelper.SetActive(ChuanZhen, false)
            LuaHelper.SetActive(XiaPai, false)
            LuaHelper.SetActive(ShunZi, true)
            LuaHelper.SetActive(BaoZi, false)
            LuaHelper.SetActive(ShengSiDu, false)
            if ShiSanShui then LuaHelper.SetActive(ShiSanShui, false) end
            LuaHelper.SetActive(Mahjong, false)

            -- 十三水(暂借同花顺布局):牌桌图 + 标题图。显示大小=节点 sizeDelta(宽,高),太小就调大下面数字。
            local sssDesk = LuaHelper.FindComponent(go.transform, "ShunZi/Image_ShunZiBG", "Image")
            clubApplyDeskArt(sssDesk, "shisanshui", data.maxPlayer)
            local sssName = LuaHelper.FindComponent(go.transform, "ShunZi/Name_Img", "Image")
            if sssName then uiUtils.SetCustomImage(sssName, "title_shisanshui.png"); sssName.preserveAspect = true; sssName.transform.sizeDelta = Vector2(130, 35) end -- 十三水标题图大小(约5:1)

            -- 将标题改为十三水(Title_Txt 若存在)
            local titleTxt = LuaHelper.FindComponent(go.transform, "ShunZi/Title_Txt", "Text")
            if titleTxt then titleTxt.text = "十三水" end

            if (nil ~= data.ruleInfo) then
                if Num_Txt then
                    -- 局数右边显示进场限制分数(sitDownScore)
                    local jinChang = ""
                    if data.ruleInfo.sitDownScore and data.ruleInfo.sitDownScore > 0 then
                        jinChang = "  " .. tostring(data.ruleInfo.sitDownScore) .. "进"
                    end
                    Num_Txt.text = "局数：" .. (data.currentBaNo or 0) .. "/" .. (data.ruleInfo.baNum or 0) .. jinChang
                end
                if Player_Txt and data.maxPlayer then
                    Player_Txt.text = tostring(data.currentPlayers or 0) .. "/" .. tostring(data.maxPlayer)
                end
                if DiFen_Txt then
                    -- 去掉"八王/王数"显示,只保留底分
                    DiFen_Txt.text = "底分:" .. (data.ruleInfo.baseScore or 1) .. "分"
                end
            end
        elseif data.gameCode == 'paodekuai' then
            for i = 1, 4 do
                local playerTf = LuaHelper.FindComponent(go.transform, string.format("ShengSiDu/Players/Player%d", i), "RectTransform")
                -- 座位数按原包=该玩法实际人数(跑得快3人):不用的座位要显式隐藏,否则露出空头像
                local keep = false
                if i == 1 then
                    keep = true
                elseif data.maxPlayer == 2 and i == 3 then
                    keep = true
                elseif data.maxPlayer == 3 and i ~= 3 then
                    keep = true
                end
                if keep then
                    local tab = {}
                    tab.PlayerTf = playerTf
                    tab.Head_RImg = LuaHelper.FindComponent(go.transform, string.format("ShengSiDu/Players/Player%d/HeadBg_Img/Image_Mask/RawImage_Head", i), "RawImage")
                    table.insert(Players, tab)
                else
                    LuaHelper.SetActive(playerTf, false)
                end
            end
            if data.ruleInfo then
                local txtBaNum = LuaHelper.FindComponent(go.transform, "ShengSiDu/BaNum_Txt", "Text")
                local txtPlayerNum = LuaHelper.FindComponent(go.transform, "ShengSiDu/PlayerNum_Txt", "Text")
                local txtScore = LuaHelper.FindComponent(go.transform, "ShengSiDu/Score_Txt", "Text")
                -- 进场限制(gameScore)挪到"底分"右边同一行显示(见下方 txtScore),局数行只显示局数
                local ssdJin = ""
                if data.ruleInfo.gameScore and data.ruleInfo.gameScore > 0 then
                    ssdJin = "  " .. tostring(data.ruleInfo.gameScore) .. "进"
                end
                txtBaNum.text = "局数：" .. (data.currentBaNo or 0) .. "/" .. (data.ruleInfo.baNum or 0)
                if txtBaNum then
                    txtBaNum.resizeTextForBestFit = false
                end
                -- 人数上限按房间配置(maxPlayer)显示;跑得快标准为3人,不能写死/2
                local ssdMax = data.maxPlayer or (data.ruleInfo and data.ruleInfo.playerNum) or 3
                txtPlayerNum.text = (data.currentPlayers or 0) .. "/" .. tostring(ssdMax)
                -- 底分显示:选分档(5/10/20等)→显示"底分:5/10/20";选自定义→显示"底分:3分"(英文冒号,与十三水一致)
                -- 注意:自定义时服务端下发 defineScore="" (空串在lua里是真值),必须额外判空。
                local scoreTxt = "底分:"
                if data.ruleInfo.defineScore and data.ruleInfo.defineScore ~= "" then
                    local scoreType = string.split(data.ruleInfo.defineScore, ",")
                    local scoreTypeFlag = false
                    for k, v in pairs(scoreType) do
                        if scoreTypeFlag then
                            scoreTxt = scoreTxt .. "/" .. v
                        else
                            scoreTxt = scoreTxt .. v
                            scoreTypeFlag = true
                        end
                    end
                elseif data.ruleInfo.difen then
                    scoreTxt = scoreTxt .. tostring(data.ruleInfo.difen) .. "分"
                end
                -- 进场限制(xx进)接在底分右边,与底分同一行显示
                txtScore.text = scoreTxt .. ssdJin
                -- 局数/底分字体放大(SSD_FONT 可调)
                local SSD_FONT = 26
                if txtBaNum then txtBaNum.fontSize = SSD_FONT end
                if txtScore then txtScore.fontSize = SSD_FONT end
                -- 底分往左偏移(记录原始X一次,防虚拟列表复用累积);SSD_SCORE_LEFT 越大越往左
                local SSD_SCORE_LEFT = 0
                if txtScore then
                    -- 多了"xx进"会变长:关Best Fit(否则fontSize无效)并加宽文本框,防止被裁掉
                    txtScore.resizeTextForBestFit = false
                    CLUB_SSDSCORE_W0 = CLUB_SSDSCORE_W0 or txtScore.transform.sizeDelta.x
                    txtScore.transform.sizeDelta = Vector2(CLUB_SSDSCORE_W0 + 160, txtScore.transform.sizeDelta.y)
                    CLUB_SSDSCORE_X0 = CLUB_SSDSCORE_X0 or txtScore.transform.anchoredPosition.x
                    txtScore.transform.anchoredPosition = Vector2(CLUB_SSDSCORE_X0 - SSD_SCORE_LEFT, txtScore.transform.anchoredPosition.y)
                end
            end

            LuaHelper.SetActive(ChuanZhen, false)
            LuaHelper.SetActive(XiaPai, false)
            LuaHelper.SetActive(ShunZi, false)
            LuaHelper.SetActive(BaoZi, false)
            LuaHelper.SetActive(ShengSiDu, true)
            LuaHelper.SetActive(ShiSanShui, false)
            LuaHelper.SetActive(Mahjong, false)

            local ssdDesk = LuaHelper.FindComponent(go.transform, "ShengSiDu/Bg_Img", "Image")
            clubApplyDeskArt(ssdDesk, "paodekuai", data.maxPlayer)
            -- 跑得快标题"跑得快"实际是 Bg_Img 下的 Text 子节点(生死斗预制结构,节点名就叫 Text),
            -- 之前写死 ShengSiDu/Name_Img 找不到→标题一直没动。直接定位它上移。SSD_TITLE_UP 越大越往上。
            local SSD_TITLE_UP = 20
            local ssdTitle = LuaHelper.FindComponent(go.transform, "ShengSiDu/Bg_Img/Text", "Text")
            if ssdTitle then
                CLUB_SSDNAME_Y0 = CLUB_SSDNAME_Y0 or ssdTitle.transform.anchoredPosition.y
                ssdTitle.transform.anchoredPosition = Vector2(ssdTitle.transform.anchoredPosition.x, CLUB_SSDNAME_Y0 + SSD_TITLE_UP)
            end
            -- 跑得快牌桌整体(标题/局数/底分/人数/牌桌图/头像 都在 ShengSiDu 节点下)上下移动:
            -- 移动容器节点 ShengSiDu 即整体移动。SSD_ALL_DOWN 越大整体越往下,负数往上。记原始Y一次防虚拟列表复用累积。
            local SSD_ALL_DOWN = 16
            local ssdAllRt = LuaHelper.FindRectTransform(go.transform, "ShengSiDu")
            if ssdAllRt then
                CLUB_SSDALL_Y0 = CLUB_SSDALL_Y0 or ssdAllRt.anchoredPosition.y
                ssdAllRt.anchoredPosition = Vector2(ssdAllRt.anchoredPosition.x, CLUB_SSDALL_Y0 - SSD_ALL_DOWN)
            end
        end
        ----------------------------------------------------------------------------------------------------
        local listener = nil
        ----------------------------------------------------------------------------
        if (nil ~= data.roomSoleId) then
            local fun2 = function(go)
                if (nil ~= data.ruleInfo) and (nil ~= data.ruleInfo.sxe) then
                    --处理麻将是否开启反作弊的
                    sxe = data.ruleInfo.sxe
                else
                    sxe = nil
                end

                cmd_1126.request(clubId, data.roomSoleId)

                Event.Brocast(GameEvent.PlaySFX, 10)
            end
            listener = UIEventListener.Get(Waiting_Btn.gameObject)
            listener.onClick = fun2
        end
        ------------------------------------------------------------------------------------------------------------
        local callFun = function(gameCode)
            if (nil ~= gameCode) and (nil ~= data.roomSoleId) then
                local tab = {}
                tab.gameCode = gameCode
                tab.ruleInfo = data.ruleInfo
                tab.clubId = clubId
                tab.roomSoleId = data.roomSoleId
                tab.dataGameCode = data.gameCode
                tab.callFun = function()
                    this.SetViewIndex(1)
                end
                if 'xiapai' == gameCode then
                    Event.Brocast(GameEvent.ShowUI, "XiaPaiCreatePanel", tab);
                elseif 'baozi' == gameCode then
                    Event.Brocast(GameEvent.ShowUI, "BaoZiCreatePanel", tab);
                elseif 'mahjong' == gameCode then
                    -- 原生版本门槛:老包(无麻将3D/特效资源)直接提示下载新版,不打开麻将面板(否则加载缺失资源崩溃)。
                    if not mahjongNativeOk() then
                        this.ShowMahjongNeedUpdate()
                        return
                    end
                    Event.Brocast(GameEvent.ShowUI, "JunLiMahjongCreatPanel", tab);
                elseif 'shisanshui' == gameCode then
                    local cmdHandler2 = require "Network.CmdHandler"
                    cmdHandler2.AddShiSanShui()
                    Event.Brocast(GameEvent.ShowUI, "ShiSanShuiCreatePanel", tab);
                elseif 'paodekuai' == gameCode then
                    Event.Brocast(GameEvent.ShowUI, "ShengSiDuCreatePanel", tab);
                end
            end
        end
        -- 牌桌设置:群主(position==2)可切换牌桌类别(欢乐吓牌 / 十三水);其余角色直接进入当前类别配置。
        -- 服务端 1152 仅在【类别确实变更】时要求主俱乐部群主权限,客户端这里也只给群主展示选择。
        local fun = function()
            if (nil == data.roomSoleId) then
                return
            end
            Event.Brocast(GameEvent.PlaySFX, 10)
            local curGame = data.gameCode or 'xiapai'
            if 2 == position then
                -- 群主:弹出牌桌类别选择(吓牌/十三水/豹子,可扩展)。用 ClubWhichGamePanel(支持3+游戏单选),
                -- forceGames 只列已实现的游戏,预选中当前类别;选中后 callFun 打开对应创建面板(callFun 已支持 baozi)。
                Event.Brocast(GameEvent.ShowUI, "ClubWhichGamePanel", {
                    clubId = clubId,
                    gameCode = curGame,
                    roomSoleId = data.roomSoleId,
                    callFun = callFun,
                    forceGames = { "xiapai", "shisanshui", "baozi", "paodekuai", "mahjong" },
                })
            else
                -- 管理员等:不切换类别,直接进入当前牌桌类别的配置
                callFun(curGame)
            end
        end
        listener = UIEventListener.Get(Setting_Btn.gameObject)
        listener.onClick = fun
        -- 仅顶级联盟的群主 (mergeFlag==2或0 且 position==2) 可见并使用牌桌设置
        if (2 == position) and (mergeFlag == 0 or mergeFlag == 2) then
            LuaHelper.SetActive(Setting_Btn, true)
        else
            LuaHelper.SetActive(Setting_Btn, false)
        end
        -----------------------------------------------------------------------------
        if nil ~= data.playerList then
            for i = 1, #Players do
                if nil ~= data.playerList[i] then
                    LuaHelper.SetActive(Players[i].PlayerTf, true)
                    if nil ~= data.playerList[i].head then
                        uiUtils.UpdateRawHead(data.playerList[i].head, Players[i].Head_RImg);
                    end
                    if (nil ~= data.roomSoleId) and (nil ~= data.playerList[i].userId) and (nil ~= data.playerList[i].nickName) and (nil ~= position) and ((2 == position) or (1 == position)) then
                        local fun3 = function()
                            if (nil == position) or (not ((1 == position) or (2 == position))) then
                                return
                            end
                            local tab = {}
                            tab.content = "是否踢出玩家" .. tostring(data.playerList[i].nickName) .. "？";
                            --tab.isCloseCall = true
                            tab.btnData = {
                                [1] = { fun = function()
                                    cmd_1161.request(clubId, data.playerList[i].userId, data.roomSoleId)
                                end, mess = "确定" },
                                [2] = { fun = function()
                                    UnityEditorLog("取消")
                                end, mess = "取消" }
                            };
                            Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);

                            Event.Brocast(GameEvent.PlaySFX, 10)
                        end
                        listener = UIEventListener.Get(Players[i].Head_RImg.gameObject)
                        listener.onClick = fun3
                    end
                else
                    LuaHelper.SetActive(Players[i].PlayerTf, false)
                end
            end
        end
    end
    LuaHelper.SetActive(go, true)
end

function ClubRoomPanel.ClubManagementScrollView(go, data, index)
    local ID_Txt = LuaHelper.FindComponent(go.transform, "ID_Txt", "Text")
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local Score_Txt = LuaHelper.FindComponent(go.transform, "Score_Txt", "Text")
    local Add_Btn = LuaHelper.FindComponent(go.transform, "Add_Btn", "Button")
    local Sub_Btn = LuaHelper.FindComponent(go.transform, "Sub_Btn", "Button")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.nickName then
            Name_Txt.text = tostring(data.nickName)
        end
        if nil ~= data.playerId then
            ID_Txt.text = tostring(data.playerId)
        end
        if nil ~= data.gold then
            Score_Txt.text = tostring(data.gold)
        end
        -----------------------------------------------------------------------------------
        local addBtnFun = function(go)
            isShangFenMode = true
            shangFenFun = function(num)
                if nil ~= data.playerId then
                    if nil ~= data.clubId then
                        cmd_1130.request(2, num, data.clubId, data.playerId,(ui.ClubManagementOtherPlayer_Tog.isOn and 1 or 0),"2025-12-16 15:00:00")
                    else
                        cmd_1130.request(2, num, clubId, data.playerId,(ui.ClubManagementOtherPlayer_Tog.isOn and 1 or 0),"2025-12-16 15:00:00")
                    end
                end
            end
            LuaHelper.SetActive(ui.ShangFen, true)
            ui.ShangFen_InputF.text = ""
            this.ShangFenInputFEvent()
        end
        local subBtnFun = function(go)
            isShangFenMode = false
            shangFenFun = function(num)
                --cmd_1130.request(2, -num, clubId, data.playerId)
                if nil ~= data.playerId then
                    if nil ~= data.clubId then
                        cmd_1130.request(2, -num, data.clubId, data.playerId,(ui.ClubManagementOtherPlayer_Tog.isOn and 1 or 0))
                    else
                        cmd_1130.request(2, -num, clubId, data.playerId,(ui.ClubManagementOtherPlayer_Tog.isOn and 1 or 0))
                    end
                end
            end
            LuaHelper.SetActive(ui.ShangFen, true)
            ui.ShangFen_InputF.text = ""
            this.ShangFenInputFEvent()
        end
        local listener = nil
        listener = UIEventListener.Get(Add_Btn.gameObject)
        listener.onClick = addBtnFun
        listener = UIEventListener.Get(Sub_Btn.gameObject)
        listener.onClick = subBtnFun

        -- 上下分按钮权限：
        -- 主俱乐部群主(mergeFlag==2)：不隐藏不限制，可给自己/本俱乐部/旗下副俱乐部所有人
        -- 副俱乐部/未合并俱乐部群主：隐藏自己那栏(不能给自己)
        -- 管理员：隐藏群主那栏和自己那栏
        -- 普通成员：全隐藏
        local isSelfRow = (nil ~= data.playerId) and (tostring(data.playerId) == tostring(userData.ID))
        local showScore = true
        if position == 2 then          -- 群主
            if mergeFlag ~= 2 and isSelfRow then showScore = false end
        elseif position == 1 then      -- 管理员
            if isSelfRow or data.position == 2 then showScore = false end
        else                            -- 普通成员无权上下分
            showScore = false
        end
        LuaHelper.SetActive(Add_Btn, showScore)
        LuaHelper.SetActive(Sub_Btn, showScore)
        ----------------------------------------------------------------------------------------------
    end
    LuaHelper.SetActive(go, true)
end

function ClubRoomPanel.ClubMemberScrollView(go, data, index)
    local Head_RImg = LuaHelper.FindComponent(go.transform, "HeadBg_Img/Mask/Head_RImg", "RawImage")
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local ID_Txt = LuaHelper.FindComponent(go.transform, "ID_Txt", "Text")
    local Score_Txt = LuaHelper.FindComponent(go.transform, "Score_Img/Score_Txt", "Text")
    local RoomCard_Txt = LuaHelper.FindComponent(go.transform, "RoomCard_Img/RoomCard_Txt", "Text")
    local Grades = {}
    for i = 1, 2 do
        local temp = LuaHelper.FindComponent(go.transform, string.format("Grades/Grade%d_Img", i), "RectTransform")
        table.insert(Grades, temp)
    end
    local Remove_Btn = LuaHelper.FindComponent(go.transform, "Remove_Btn", "Button")
    local Upgrade_Btn = LuaHelper.FindComponent(go.transform, "Upgrade_Btn", "Button")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.head then
            uiUtils.UpdateRawHead(data.head, Head_RImg);
        end
        if nil ~= data.nickName then
            Name_Txt.text = tostring(data.nickName)
        end
        if nil ~= data.playerId then
            ID_Txt.text = tostring(data.playerId)
        end
        if nil ~= data.gold then
            Score_Txt.text = "积分："..tostring(data.gold)
        end
        if nil ~= data.card then
            RoomCard_Txt.text = "房卡："..tostring(data.card)
        end
        if nil ~= data.position then
            if 1 == data.position then
                LuaHelper.SetActive(Grades[1], false)
                LuaHelper.SetActive(Grades[2], true)
                Upgrade_Btn.interactable = false
            elseif 2 == data.position then
                LuaHelper.SetActive(Grades[1], true)
                LuaHelper.SetActive(Grades[2], false)
                --Upgrade_Btn.interactable = false
            else
                LuaHelper.SetActive(Grades[1], false)
                LuaHelper.SetActive(Grades[2], false)
                Upgrade_Btn.interactable = true
            end
        else
            LuaHelper.SetActive(Grades[1], false)
            LuaHelper.SetActive(Grades[2], false)
            Upgrade_Btn.interactable = true
        end
        -----------------------------------------------------------------------------------
        local removeBtnFun = function(go)
            if (nil ~= data.clubMemberId) and (nil ~= data.playerId) then

                local tab = {}
                tab.content = "是否踢出玩家"..tostring(data.nickName).."？";
                --tab.isCloseCall = true
                tab.btnData = {
                    [1] = { fun = function() cmd_1112.request(data.clubMemberId,clubId,data.playerId) end, mess = "确定" },
                    [2] = { fun = function() UnityEditorLog("取消") end, mess = "取消" }
                };
                Event.Brocast(GameEvent.ShowUI,"CommonDisposePanel",tab);
            end
        end
        local upgradeBtnFun = function(go)
            if nil ~= data.clubMemberId then
                local isAdmin = ((Upgrade_Btn.interactable) and 1 or 0)
                cmd_1110.request(isAdmin, data.clubMemberId, clubId)
            end
        end
        local listener = nil
        listener = UIEventListener.Get(Remove_Btn.gameObject)
        listener.onClick = removeBtnFun
        listener = UIEventListener.Get(Upgrade_Btn.gameObject)
        listener.onClick = upgradeBtnFun
        -- 踢人：群主可踢 管理员和成员；管理员只能踢成员；都不能踢自己/群主
        local isSelfRow = (nil ~= data.playerId) and (tostring(data.playerId) == tostring(userData.ID))
        local canKick = false
        if position == 2 then          -- 群主
            canKick = (data.position ~= 2) and (not isSelfRow)
        elseif position == 1 then      -- 管理员
            canKick = (data.position == 0) and (not isSelfRow)
        end
        -- 提升/管理：只有群主能操作(且不能对群主/自己)，管理员一律隐藏
        local canPromote = (position == 2) and (data.position ~= 2) and (not isSelfRow)
        LuaHelper.SetActive(Remove_Btn, canKick)
        LuaHelper.SetActive(Upgrade_Btn, canPromote)
        ----------------------------------------------------------------------------------------------
    end
    LuaHelper.SetActive(go, true)
end

function ClubRoomPanel.ClubResultScrollView(go, data, index)
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local Num_Txt = LuaHelper.FindComponent(go.transform, "Num_Txt", "Text")
    local Round_Txt = LuaHelper.FindComponent(go.transform, "Round_Txt", "Text")
    local Time_Txt = LuaHelper.FindComponent(go.transform, "Time_Txt", "Text")
    local PlayerInfoList = {}
    for i = 1, 12 do
        local tab = {}
        tab.Player = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d", i), "RectTransform")
        tab.Name_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Name_Txt", i), "Text")
        tab.ID_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/ID_Txt", i), "Text")
        tab.Result_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Result_Txt", i), "Text")
        tab.Win_Img = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Win_Img", i), "Image")
        table.insert(PlayerInfoList, tab)
    end
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.gameCode then
            if "baozi" == data.gameCode then
                Name_Txt.text = "豹子"
            elseif "xiapai" == data.gameCode then
                Name_Txt.text = "吓牌"
            elseif "mahjong" == data.gameCode then
                Name_Txt.text = "麻将"
            elseif 'paodekuai' == data.gameCode then
                Name_Txt.text = "跑得快"
            elseif 'shisanshui' == data.gameCode then
                Name_Txt.text = "十三水"
            end
        else
            Name_Txt.text = ""
        end
        if nil ~= data.roomId then
            Num_Txt.text = tostring(data.roomId)
        end
        if nil ~= data.baNum then
            Round_Txt.text = tostring(data.baNum)
        else
            Round_Txt.text = ""
        end
        if nil ~= data.createTime then
            Time_Txt.text = os.date("%Y-%m-%d %H:%M:%S", (tonumber(tostring(data.createTime)) / 1000))
        end
        if nil ~= data.playerArrInfo then
            local bigWinPlayerData = {}
            for i = 1, 12 do
                if nil ~= data.playerArrInfo[i] then
                    LuaHelper.SetActive(PlayerInfoList[i].Player,true)
                    if data.playerArrInfo[i].playerId then
                        PlayerInfoList[i].ID_Txt.text = tostring(data.playerArrInfo[i].playerId)
                    end
                    if data.playerArrInfo[i].playerName then
                        PlayerInfoList[i].Name_Txt.text = tostring(data.playerArrInfo[i].playerName)
                    end
                    if data.playerArrInfo[i].gameScore then
                        local gs = data.playerArrInfo[i].gameScore
                        if gs > 0 then
                            PlayerInfoList[i].Result_Txt.text = string.format("<color=#1E8C45>+%d</color>", gs)
                        elseif gs < 0 then
                            PlayerInfoList[i].Result_Txt.text = string.format("<color=#D9001B>%d</color>", gs)
                        else
                            PlayerInfoList[i].Result_Txt.text = "0"
                        end
                        --------------------------------------------------------------------------------
                        if (nil == bigWinPlayerData.gameScore) or (data.playerArrInfo[i].gameScore > bigWinPlayerData.gameScore) then
                            bigWinPlayerData.gameScore = data.playerArrInfo[i].gameScore
                            bigWinPlayerData.playerInfo = PlayerInfoList[i]
                        end
                        ----------------------------------------------------------------------------------
                    end
                    LuaHelper.SetActive( PlayerInfoList[i].Win_Img,false)
                else
                    LuaHelper.SetActive(PlayerInfoList[i].Player,false)
                end
            end
            if nil ~= bigWinPlayerData.playerInfo then
                if nil ~= bigWinPlayerData.playerInfo.ID_Txt then
                    bigWinPlayerData.playerInfo.ID_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.ID_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Name_Txt then
                    bigWinPlayerData.playerInfo.Name_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Name_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Result_Txt then
                    bigWinPlayerData.playerInfo.Result_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Result_Txt.text)
                end
                LuaHelper.SetActive( bigWinPlayerData.playerInfo.Win_Img,true)
            end
        elseif nil ~= data.currentScoreInfo then --麻将的
            local bigWinPlayerData = {}
            for i = 1, 12 do
                if nil ~= data.currentScoreInfo[i] then
                    LuaHelper.SetActive(PlayerInfoList[i].Player,true)
                    if data.currentScoreInfo[i].userId then
                        PlayerInfoList[i].ID_Txt.text = tostring(data.currentScoreInfo[i].userId)
                    end
                    if data.currentScoreInfo[i].nickName then
                        PlayerInfoList[i].Name_Txt.text = tostring(data.currentScoreInfo[i].nickName)
                    end
                    if data.currentScoreInfo[i].score then
                        PlayerInfoList[i].Result_Txt.text = tostring(data.currentScoreInfo[i].score)
                        --------------------------------------------------------------------------------
                        if (nil == bigWinPlayerData.score) or (data.currentScoreInfo[i].score > bigWinPlayerData.score) then
                            bigWinPlayerData.score = data.currentScoreInfo[i].score
                            bigWinPlayerData.playerInfo = PlayerInfoList[i]
                        end
                        ----------------------------------------------------------------------------------
                    end
                    LuaHelper.SetActive( PlayerInfoList[i].Win_Img,false)
                else
                    LuaHelper.SetActive(PlayerInfoList[i].Player,false)
                end
            end
            if nil ~= bigWinPlayerData.playerInfo then
                if nil ~= bigWinPlayerData.playerInfo.ID_Txt then
                    bigWinPlayerData.playerInfo.ID_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.ID_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Name_Txt then
                    bigWinPlayerData.playerInfo.Name_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Name_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Result_Txt then
                    bigWinPlayerData.playerInfo.Result_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Result_Txt.text)
                end
                LuaHelper.SetActive( bigWinPlayerData.playerInfo.Player,true)
            end
        end
    end
    LuaHelper.SetActive(go, true)
end

function ClubRoomPanel.ClubAllResultScrollView(go, data, index)
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local Num_Txt = LuaHelper.FindComponent(go.transform, "Num_Txt", "Text")
    local Round_Txt = LuaHelper.FindComponent(go.transform, "Round_Txt", "Text")
    local Time_Txt = LuaHelper.FindComponent(go.transform, "Time_Txt", "Text")
    local PlayerInfoList = {}
    for i = 1, 12 do
        local tab = {}
        tab.Player = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d", i), "RectTransform")
        tab.Name_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Name_Txt", i), "Text")
        tab.ID_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/ID_Txt", i), "Text")
        tab.Result_Txt = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Result_Txt", i), "Text")
        tab.Win_Img = LuaHelper.FindComponent(go.transform, string.format("PlayerInfoList/Player%d/Win_Img", i), "Image")
        table.insert(PlayerInfoList, tab)
    end
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if nil ~= data.gameCode then
            if "baozi" == data.gameCode then
                Name_Txt.text = "豹子"
            elseif "xiapai" == data.gameCode then
                Name_Txt.text = "吓牌"
            elseif "mahjong" == data.gameCode then
                Name_Txt.text = "麻将"
            elseif 'paodekuai' == data.gameCode then
                Name_Txt.text = "跑得快"
            elseif 'shisanshui' == data.gameCode then
                Name_Txt.text = "十三水"
            end
        else
            Name_Txt.text = ""
        end
        if nil ~= data.roomId then
            Num_Txt.text = tostring(data.roomId)
        end
        if nil ~= data.baNum then
            Round_Txt.text = tostring(data.baNum)
        else
            Round_Txt.text = ""
        end
        if nil ~= data.createTime then
            Time_Txt.text = os.date("%Y-%m-%d %H:%M:%S", (tonumber(tostring(data.createTime)) / 1000))
        end
        if nil ~= data.playerArrInfo then
            local bigWinPlayerData = {}
            for i = 1, 12 do
                if nil ~= data.playerArrInfo[i] then
                    LuaHelper.SetActive(PlayerInfoList[i].Player,true)
                    if data.playerArrInfo[i].playerId then
                        PlayerInfoList[i].ID_Txt.text = tostring(data.playerArrInfo[i].playerId)
                    end
                    if data.playerArrInfo[i].playerName then
                        PlayerInfoList[i].Name_Txt.text = tostring(data.playerArrInfo[i].playerName)
                    end
                    if data.playerArrInfo[i].gameScore then
                        local gs = data.playerArrInfo[i].gameScore
                        if gs > 0 then
                            PlayerInfoList[i].Result_Txt.text = string.format("<color=#1E8C45>+%d</color>", gs)
                        elseif gs < 0 then
                            PlayerInfoList[i].Result_Txt.text = string.format("<color=#D9001B>%d</color>", gs)
                        else
                            PlayerInfoList[i].Result_Txt.text = "0"
                        end
                        --------------------------------------------------------------------------------
                        if (nil == bigWinPlayerData.gameScore) or (data.playerArrInfo[i].gameScore > bigWinPlayerData.gameScore) then
                            bigWinPlayerData.gameScore = data.playerArrInfo[i].gameScore
                            bigWinPlayerData.playerInfo = PlayerInfoList[i]
                        end
                        ----------------------------------------------------------------------------------
                    end
                    LuaHelper.SetActive( PlayerInfoList[i].Win_Img,false)
                else
                    LuaHelper.SetActive(PlayerInfoList[i].Player,false)
                end
            end
            if nil ~= bigWinPlayerData.playerInfo then
                if nil ~= bigWinPlayerData.playerInfo.ID_Txt then
                    bigWinPlayerData.playerInfo.ID_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.ID_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Name_Txt then
                    bigWinPlayerData.playerInfo.Name_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Name_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Result_Txt then
                    bigWinPlayerData.playerInfo.Result_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Result_Txt.text)
                end
                LuaHelper.SetActive( bigWinPlayerData.playerInfo.Win_Img,true)
            end
        elseif nil ~= data.currentScoreInfo then --麻将的
            local bigWinPlayerData = {}
            for i = 1, 12 do
                if nil ~= data.currentScoreInfo[i] then
                    LuaHelper.SetActive(PlayerInfoList[i].Player,true)
                    if data.currentScoreInfo[i].userId then
                        PlayerInfoList[i].ID_Txt.text = tostring(data.currentScoreInfo[i].userId)
                    end
                    if data.currentScoreInfo[i].nickName then
                        PlayerInfoList[i].Name_Txt.text = tostring(data.currentScoreInfo[i].nickName)
                    end
                    if data.currentScoreInfo[i].score then
                        PlayerInfoList[i].Result_Txt.text = tostring(data.currentScoreInfo[i].score)
                        --------------------------------------------------------------------------------
                        if (nil == bigWinPlayerData.score) or (data.currentScoreInfo[i].score > bigWinPlayerData.score) then
                            bigWinPlayerData.score = data.currentScoreInfo[i].score
                            bigWinPlayerData.playerInfo = PlayerInfoList[i]
                        end
                        ----------------------------------------------------------------------------------
                    end
                    LuaHelper.SetActive( PlayerInfoList[i].Win_Img,false)
                else
                    LuaHelper.SetActive(PlayerInfoList[i].Player,false)
                end
            end
            if nil ~= bigWinPlayerData.playerInfo then
                if nil ~= bigWinPlayerData.playerInfo.ID_Txt then
                    bigWinPlayerData.playerInfo.ID_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.ID_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Name_Txt then
                    bigWinPlayerData.playerInfo.Name_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Name_Txt.text)
                end
                if nil ~= bigWinPlayerData.playerInfo.Result_Txt then
                    bigWinPlayerData.playerInfo.Result_Txt.text = string.format("<color=#%s>%s</color>", "0B0B0BFF", bigWinPlayerData.playerInfo.Result_Txt.text)
                end
                LuaHelper.SetActive( bigWinPlayerData.playerInfo.Win_Img,true)
            end
        end
    end
    LuaHelper.SetActive(go, true)
end

function ClubRoomPanel.GetSearchDataList(list,search,id)
    UnityEditorLog("获取搜索数据")
    local dataList = {}
    if (nil ~= list) and (nil ~= search) then
        for k, v in ipairs(list) do
            if (nil ~= id) and (id == v.playerId) then
                table.insert(dataList, v)
            elseif ("" ~= search) then
                local Id = tonumber(search)
                if (nil ~= Id) and (Id == v.playerId) then
                    table.insert(dataList, v)
                elseif (nil ~= string.find(v.nickName, search)) then
                    table.insert(dataList, v)
                end
            end
        end
    end
    return dataList
end

function ClubRoomPanel.SwitchClubScrollView(go, data, index)
    UnityEditorLog("SwitchClubScrollView data:"..getTableString(data))
    --clubName = 'fff1111'
    --clubIcon = 'animal1'
    --nickName = '25'
    --ownerId = 454
    --clubId = 628627
    local Button = LuaHelper.FindComponent(go.transform, "Button", "Button")
    --local Text = LuaHelper.FindComponent(go.transform, "Button/Text", "Text")
    local RawImage_Head = LuaHelper.FindComponent(go.transform, "Image_Head/Image_Mask/RawImage_Head", "RawImage")
    local PlayerName_Txt = LuaHelper.FindComponent(go.transform, "PlayerName_Txt", "Text")
    local PlayerID_Txt = LuaHelper.FindComponent(go.transform, "PlayerID_Txt", "Text")
    local Name_Txt = LuaHelper.FindComponent(go.transform, "Name_Txt", "Text")
    local ID_Txt = LuaHelper.FindComponent(go.transform, "ID_Txt", "Text")
    ----------------------------------------------------------------------------------------------------
    if nil ~= data then
        if data.clubId then
            local fun = function()
                subClubId = data.clubId
                cmd_1174.request(clubId, nil, 0,subClubId)
                Event.Brocast(GameEvent.PlaySFX, 10)
                LuaHelper.SetActive(ui.SwitchClubBg_Btn, false)
            end
            local listener = UIEventListener.Get(Button.gameObject)
            listener.onClick = fun
        end
        if nil ~= data.clubIcon then
            uiUtils.UpdateRawHead(data.clubIcon, RawImage_Head);
        end
        if nil ~= data.nickName then
            PlayerName_Txt.text = "群主："..data.nickName
        end
        if nil ~= data.ownerId then
            PlayerID_Txt.text = "群主ID："..data.ownerId
        end
        if nil ~= data.clubName then
            Name_Txt.text = "群名："..data.clubName
            -- 显示俱乐部层级(2/3/4级)，让主俱乐部能看清合并树结构
            if nil ~= data.level then
                Name_Txt.text = Name_Txt.text.."（"..data.level.."级）"
            end
        end
        if nil ~= data.clubId then
            ID_Txt.text = "群ID："..data.clubId
        end
    end
    LuaHelper.SetActive(go, true)
end

-----------------------------------------点击事件------------------------------------------------

function ClubRoomPanel.BgBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.BgBtnEvent(go) 点击")

end

function ClubRoomPanel.CloseBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.CloseBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.CilubInfoBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.CilubInfoBtnEvent(go) 点击")
    local tbl = {}
    tbl.clubId = clubId
    Event.Brocast(GameEvent.ShowUI, "ClubInfoPanel", tbl)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.CilubGradeBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.CilubGradeBtnEvent(go) 点击")
    -- 查看战绩：打开带回放功能的战绩面板(列表→点会话→每局明细→回放按钮)
    local tbl = {}
    tbl.clubId = clubId
    Event.Brocast(GameEvent.ShowUI, "RecordPanel", tbl)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubShangFenBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubShangFenBtnEvent(go) 点击")
    -- cmd_1107.request(clubId)
    local tbl = {}
    tbl.clubId = clubId
    tbl.isUpScore = 0 -- 0为上分查询
    if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
        tbl.isSubClub = 1
    end
    Event.Brocast(GameEvent.ShowUI, "ClubShangFenRecordPanel", tbl)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.CilubCutBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.CilubCutBtnEvent(go) 点击")
    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.OnClickAddDiamond(go)
    LuaHelper.SetActive(ui.imageAddDiamond, true)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.OnClickAddJiFen(go)
    local tbl = {}
    tbl.clubId = clubId
    Event.Brocast(GameEvent.ShowUI, "ClubMemberListPanel", tbl)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.OnClickSureAddDiamond(go)
    if tonumber(ui.inputAddDiamond.text) > 0 then
        cmd_1131.request(0, tonumber(ui.inputAddDiamond.text), clubId)
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入正确的数额" })
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.OnClickCloseAddDiamond(go)
    LuaHelper.SetActive(ui.imageAddDiamond, false)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.CilubTableListBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.CilubTableListBtnEvent(go) 点击")
    this.SetViewIndex(1)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.CilubAllGradeBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.CilubAllGradeBtnEvent(go) 点击")
    this.SetViewIndex(3)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.StatisticalBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.StatisticalBtnEvent(go) 点击")
    Event.Brocast(GameEvent.ShowUI, "ClubStatisticalPanel", { clubId = clubId ,position = position })
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.MessageBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.MessageBtnEvent(go) 点击")
    --this.SetViewIndex(4)
    --if (nil == position) or (0 == position) then
    --    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "权限不足~" })
    --    return
    --end
    Event.Brocast(GameEvent.ShowUI, "ClubApplyPanel", {
        clubId = clubId,
        position = position,
        IS_CLUB_MANGE_MESSAGE = IS_CLUB_MANGE_MESSAGE,
        IS_CLUB_MERGE_MESSAGE = IS_CLUB_MERGE_MESSAGE,
    })
    IS_CLUB_MERGE_MESSAGE = false
    LuaHelper.SetActive(ui.MessageTips_Img, false)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ManagementBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ManagementBtnEvent(go) 点击")
    this.SetViewIndex(5)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.PlayerListBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.PlayerListBtnEvent(go) 点击")
    this.SetViewIndex(6)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SetBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SetBtnEvent(go) 点击")
    this.SetViewIndex(7)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubResultNextBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubResultNextBtnEvent(go) 点击")
    if nil ~= clubId then
        if pageNo < totalPage then
            --cmd_1301.request(clubId, pageNo + 1)
            --Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1301 })
            cmd_1301.request(clubId, pageNo + 1,nil,gameCodeValue)
            Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1301 })
        end
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubResultPreviousBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubResultPreviousBtnEvent(go) 点击")
    if pageNo > 0 then
        --cmd_1301.request(clubId, pageNo - 1)
        --Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1200 })
        cmd_1301.request(clubId, pageNo - 1,nil,gameCodeValue)
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1301 })
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

--function ClubRoomPanel.OnValueChangedClubResultGameTog(isOn)
--    if isOn then
--        ui.ClubResultGame_Txt.text = "麻将"
--        this.SetViewIndex(2)
--    else
--        ui.ClubResultGame_Txt.text = "吓牌豹子"
--        this.SetViewIndex(2)
--    end
--end

function ClubRoomPanel.ClubAllResultNextBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubAllResultNextBtnEvent(go) 点击")
    if nil ~= clubId then
        if pageNo < totalPage then
            --cmd_1154.request(clubId, toUserId, startTime, endTime, pageNo + 1)
            --Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
            local isOther = 0
            if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
                isOther = 1
            end

            cmd_1154.request(clubId, toUserId, startTime, endTime, pageNo + 1,isOther,gameCodeValue)
            Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
        end
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubAllResultPreviousBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubAllResultPreviousBtnEvent(go) 点击")
    if pageNo > 0 then
        if nil ~= clubId then
            --cmd_1154.request(clubId, toUserId, startTime, endTime, pageNo - 1)
            --Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
            local isOther = 0
            if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
                isOther = 1
            end
            cmd_1154.request(clubId, toUserId, startTime, endTime, pageNo - 1, isOther,gameCodeValue)
            Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
        end
    end
    Event.Brocast(GameEvent.PlaySFX,10)
end

--function ClubRoomPanel.OnValueChangedClubAllResultGameTog(isOn)
--    --pageNo = 1;
--    if isOn then
--        ui.ClubAllResultGame_Txt.text = "麻将"
--        this.SetViewIndex(3)
--
--        -------------------------------------------------------------------------------
--        LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, false)
--    else
--        ui.ClubAllResultGame_Txt.text = "吓牌豹子"
--        this.SetViewIndex(3)
--
--        -------------------------------------------------------------------------------
--        if (2 == mergeFlag) then
--            LuaHelper.SetActive(ui.ClubManagementOtherPlayer_Tog, true)
--        end
--    end
--end

function ClubRoomPanel.ClubAllResultStartInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubAllResultStartInputFEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.ClubAllResultStart_InputF.text = num
    end
    tab.number = ui.ClubAllResultStart_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubAllResultEndInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubAllResultEndInputFEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.ClubAllResultEnd_InputF.text = num
    end
    tab.number = ui.ClubAllResultEnd_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubAllResultSearchBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubAllResultSearchBtnEvent(go) 点击")
    local toUserId1 = tonumber(ui.ClubAllResultPlayerID_InputF.text)
    if nil ~= toUserId1 then
        toUserId = toUserId1
    end

    local startTime1 = tonumber(ui.ClubAllResultStart_InputF.text)
    if nil ~= startTime1 then
        startTime = startTime1
    end

    local endTime1 = tonumber(ui.ClubAllResultEnd_InputF.text)
    if nil ~= endTime1 then
        endTime = endTime1
    end

    if (nil == toUserId) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入需要搜的玩家ID~" })
    end

    if ("mahjong" == gameCodeValue) then
        local isOther = 0
        if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
            isOther = 1
        end
        cmd_1154.request(clubId, toUserId, startTime, endTime, 0, isOther, gameCodeValue)
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
        Event.Brocast(GameEvent.PlaySFX,10)
        return
    end

    --if (nil == startTime) or (nil == endTime) then
    --    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "请输入需要搜的内容~" })
    --end

    local isOther = 0
    if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
        isOther = 1
    end

    cmd_1154.request(clubId, toUserId, startTime, endTime, 0,isOther)
    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5, cmd = cmd_1154 })
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubAllResultPlayerIDInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubAllResultPlayerIDInputFEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.ClubAllResultPlayerID_InputF.text = num
    end
    tab.number = ui.ClubAllResultPlayerID_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubManagementNextBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementNextBtnEvent(go) 点击")
    local list = memberList
    if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
        list = otherMemberList
    end
    -- 边界检查：不超过总页数
    local totalPage = math.ceil((#list) / 4)
    if pageNo >= totalPage then
        return
    end
    local fun = function(list, pageNo1,totalPage)
        pageNo = pageNo1
        ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
        this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
    end
    this.GetList(list, 4, pageNo + 1, fun)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubManagementPreviousBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementPreviousBtnEvent(go) 点击")
    -- 边界检查：不低于第1页
    if pageNo <= 1 then
        return
    end
    local list = memberList
    if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
        list = otherMemberList
    end
    local fun = function(list, pageNo1,totalPage)
        pageNo = pageNo1
        ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
        this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
    end
    this.GetList(list, 4, pageNo - 1, fun)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubManagementShangFenBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementShangFenBtnEvent(go) 点击")
    local tbl = {}
    tbl.clubId = clubId
    tbl.isUpScore = 0
    if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn)  then
        tbl.isSubClub = 1
    end
    Event.Brocast(GameEvent.ShowUI, "ClubShangFenRecordPanel", tbl)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubManagementXiaFenBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementXiaFenBtnEvent(go) 点击")
    local tbl = {}
    tbl.clubId = clubId
    tbl.isUpScore = 1
    if ((2 == mergeFlag) or (3 == mergeFlag)) and (ui.ClubManagementOtherPlayer_Tog.isOn)  then
        tbl.isSubClub = 1
    end
    Event.Brocast(GameEvent.ShowUI, "ClubShangFenRecordPanel", tbl)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubManagementPlayerIDInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementPlayerIDInputFEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.ClubManagementPlayerID_InputF.text = num
    end
    tab.number = ui.ClubManagementPlayerID_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubManagementSearchBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementSearchBtnEvent(go) 点击")
    local search = ui.ClubManagementPlayerID_InputF.text
    local fun = function()
        local tab = memberList
        if ui.ClubManagementOtherPlayer_Tog.isOn then
            tab = otherMemberList
        end
        --local search = ui.ClubManagementPlayerID_InputF.text
        if (nil == search) or ("" == search) then
            local fun = function(list, pageNo1,totalPage)
                pageNo = pageNo1
                ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
                this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
            end
            this.GetList(tab, 4, pageNo, fun)
            return
        end

        local list = this.GetSearchDataList(tab,search)
        ui.ClubManagementNum_Txt.text = "1/1"--pageNo .. "/" .. (#memberList)
        this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
        Event.Brocast(GameEvent.PlaySFX,10)
    end

    if ui.ClubManagementOtherPlayer_Tog.isOn and ((nil ~= search) and (("" ~= search))) then
        local toUserId = tonumber(search)
        if nil ~= toUserId then
            otherMemberList = {};
            cmd1174CallFun = fun
            subClubId = 0;
            cmd_1181.request(clubId, toUserId)
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "请输入正确ID"});
        end
        return
    end

    fun()

    --local search = ui.ClubManagementPlayerID_InputF.text
    --local fun = function()
    --    if (nil == search) or ("" == search) then
    --        local fun = function(list, pageNo1,totalPage)
    --            pageNo = pageNo1
    --            ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
    --            this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
    --        end
    --        this.GetList(tab, 4, pageNo, fun)
    --        return
    --    end
    --
    --    local list = this.GetSearchDataList(tab,search)
    --    ui.ClubManagementNum_Txt.text = "1/1"--pageNo .. "/" .. (#memberList)
    --    this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
    --    Event.Brocast(GameEvent.PlaySFX,10)
    --end
    --
    --local tab = memberList
    --if ui.ClubManagementOtherPlayer_Tog.isOn then
    --    --tab = otherMemberList
    --
    --    if (nil == search) or ("" == search) then
    --        tab = otherMemberList
    --    else
    --        local toUserId = tonumber(search)
    --        if nil ~= toUserId then
    --            cmd1174CallFun = fun
    --            subClubId = 0;
    --            cmd_1181.request(clubId, toUserId)
    --        else
    --            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "请输入正确ID"});
    --        end
    --        return
    --    end
    --end
    --
    --fun()
end

function ClubRoomPanel.ClubManagementResetBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubManagementResetBtnEvent(go) 点击")
    ui.ClubManagementPlayerID_InputF.text = ""
    local tab = memberList
    if ui.ClubManagementOtherPlayer_Tog.isOn then
        tab = otherMemberList
    end
    local fun = function(list, pageNo1,totalPage)
        pageNo = pageNo1
        ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
        this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
    end
    this.GetList(tab, 4, pageNo, fun)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.OnValueChangedClubManagementOtherPlayerTog(isOn)
    if viewIndex == 3 then
        this.SetViewIndex(3)
    elseif viewIndex == 5 then
        pageNo = 1;
        memberList = {};
        otherMemberList = {};
        if isOn then
            --cmd_1174.request(clubId, nil, 0)
            subClubId = 0;
            cmd_1181.request(clubId, nil)
            ui.ClubManagementOtherPlayer_Txt.text = "副"
        else
            cmd_1108.request(clubId, 0)
            ui.ClubManagementOtherPlayer_Txt.text = "主"
        end
    end
end

function ClubRoomPanel.ClubMemberNextBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubMemberNextBtnEvent(go) 点击")
    local list = memberList
    if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
        list = otherMemberList
    end
    -- 边界检查：不超过总页数
    local totalPage = math.ceil((#list) / 5)
    if pageNo >= totalPage then
        return
    end
    local fun = function(list, pageNo1,totalPage)
        pageNo = pageNo1
        ui.ClubMemberNum_Txt.text = pageNo .. "/" .. totalPage
        ui.ClubMemberCount_Txt.text = (#memberList) .. "/" .. (9999)
        this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
    end
    this.GetList(list, 5, pageNo + 1, fun)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubMemberPreviousBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubMemberPreviousBtnEvent(go) 点击")
    -- 边界检查：不低于第1页
    if pageNo <= 1 then
        return
    end
    local list = memberList
    if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
        list = otherMemberList
    end
    local fun = function(list, pageNo1,totalPage)
        pageNo = pageNo1
        ui.ClubMemberNum_Txt.text = pageNo .. "/" .. totalPage
        ui.ClubMemberCount_Txt.text = (#memberList) .. "/" .. (9999)
        this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
    end
    this.GetList(list, 5, pageNo - 1, fun)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubMemberAddMembersBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubMemberAddMembersBtnEvent(go) 点击")
    Event.Brocast(GameEvent.ShowUI, "ClubAddMembersPanel",{clubId = clubId});
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubMemberPlayerIDInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubMemberPlayerIDInputFEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.ClubMemberPlayerID_InputF.text = num
    end
    tab.number = ui.ClubMemberPlayerID_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubMemberSearchBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubMemberSearchBtnEvent(go) 点击")
    local search = ui.ClubMemberPlayerID_InputF.text
    if (nil == search) or ("" == search) then
        local fun = function(list, pageNo1,totalPage)
            pageNo = pageNo1
            ui.ClubMemberNum_Txt.text = pageNo .. "/" .. totalPage
            ui.ClubMemberCount_Txt.text = (#memberList) .. "/" .. (9999)
            this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
        end
        this.GetList(memberList, 5, pageNo, fun)
        return
    end

    local list = this.GetSearchDataList(memberList,search)
    ui.ClubMemberNum_Txt.text = "1/1"
    this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ClubMemberResetBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ClubMemberResetBtnEvent(go) 点击")
    ui.ClubMemberPlayerID_InputF.text = ""
    local fun = function(list, pageNo1,totalPage)
        pageNo = pageNo1
        ui.ClubMemberNum_Txt.text = pageNo .. "/" .. totalPage
        ui.ClubMemberCount_Txt.text = (#memberList) .. "/" .. (9999)
        this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
    end
    this.GetList(memberList, 5, pageNo, fun)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SwitchGameBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SwitchGameBtnEvent(go)")
    LuaHelper.SetActive(ui.SwitchGameScrollView, not (ui.SwitchGameScrollView.gameObject.activeSelf))
    Event.Brocast(GameEvent.PlaySFX, 10)
end

function ClubRoomPanel.SetExitBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SetExitBtnEvent(go) 点击")
    local tab = {}
    tab.content = "是否退出俱乐部？";
    --tab.isCloseCall = true
    tab.btnData = {
        [1] = { fun = function() cmd_1111.request(clubId) end, mess = "确定" },
        [2] = { fun = function() UnityEditorLog("取消") end, mess = "取消" }
    };
    Event.Brocast(GameEvent.ShowUI,"CommonDisposePanel",tab);
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SetOpenBtnEvent(go)
    -- 已禁用：开放设置固定为群主付/带分入场
end

function ClubRoomPanel.SetIntoBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SetIntoBtnEvent(go) 点击")
    --LuaHelper.SetActive(ui.IntoSet,true)
    cmd_1150.request(clubId)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SetDissolveBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SetDissolveBtnEvent(go) 点击")
    local tab = {}
    tab.content = "是否解散俱乐部？";
    --tab.isCloseCall = true
    tab.btnData = {
        [1] = { fun = function() cmd_1113.request(clubId) end, mess = "确定" },
        [2] = { fun = function() UnityEditorLog("取消") end, mess = "取消" }
    };
    Event.Brocast(GameEvent.ShowUI,"CommonDisposePanel",tab);
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SetNameBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SetNameBtnEvent(go) 点击")
    Event.Brocast(GameEvent.ShowUI, "ClubChangeTextPanel", { clubId = clubId,type = 1})
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SetNoticeBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.SetNoticeBtnEvent(go) 点击")
    Event.Brocast(GameEvent.ShowUI, "ClubChangeTextPanel", { clubId = clubId,type = 2})
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.MergerClubBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.MergerClubBtnEvent(go) 点击")
    Event.Brocast(GameEvent.ShowUI, "ClubMergerPanel", { clubId = clubId, position = position })
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ShangFenBgBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ShangFenBgBtnEvent(go) 点击")
    LuaHelper.SetActive(ui.ShangFen, false)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ShangFenInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.ShangFenBgBtnEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.ShangFen_InputF.text = num
    end
    tab.number = ui.ShangFen_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.ShangFenConfirmBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.ShangFenConfirmBtnEvent(go) 点击")
    local num = tonumber(ui.ShangFen_InputF.text)
    if (nil == num) or (0 == num) then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "需要上下的分数有误~" })
    end
    if nil ~= shangFenFun then
        shangFenFun(num)
    end
    Event.Brocast(GameEvent.PlaySFX,10)
    ----------------------------预防发两遍----------------------------------
    ui.ShangFen_InputF.text = 0
end

function ClubRoomPanel.OpenSetBgBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.OpenSetBgBtnEvent(go) 点击")

end

function ClubRoomPanel.OpenSetCloseBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.OpenSetCloseBtnEvent(go) 点击")
    LuaHelper.SetActive(ui.OpenSet, false)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.OpenSetSaveBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.OpenSetSaveBtnEvent(go) 点击")
    --ui.ToggleGroup_KouFangZhuFen[1].isOn = true
    --ui.ToggleGroup_KouFangZhuFen[2].isOn = false
    if nil == clubId then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "俱乐部信息有误~" })
        return
    end
    local isOwnerPay = ((ui.ToggleGroup_KouFangZhuFen[1].isOn) and 1 or 0)
    local isDaiScore = ((ui.ToggleGroup_IsDaiFen[1].isOn) and 1 or 0)
    cmd_1147.request(clubId, isOwnerPay, isDaiScore)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.IntoSetInputFEvent(go)
    UnityEditorLog("ClubRoomPanel.IntoSetInputFEvent(go) 点击")
    local tab = {}
    tab.changeFun = function(num)
        ui.IntoSet_InputF.text = num
    end
    tab.number = ui.IntoSet_InputF.text
    Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.IntoSetCloseBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.IntoSetCloseBtnEvent(go) 点击")
    LuaHelper.SetActive(ui.IntoSet, false)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.IntoSetSaveBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.IntoSetSaveBtnEvent(go) 点击")
    if nil == clubId then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "俱乐部信息有误~" })
        return
    end
    local daiScore = tonumber(ui.IntoSet_InputF.text)
    if nil == daiScore or daiScore <= 0 then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "设置俱乐部进房门槛数据有误~" })
        return
    end
    cmd_1149.request(clubId, daiScore)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function ClubRoomPanel.SwitchClubBgBtnEvent(go)
    UnityEditorLog("ClubRoomPanel.IntoSetSaveBtnEvent(go) 点击")
    LuaHelper.SetActive(ui.SwitchClubBg_Btn, false)
    Event.Brocast(GameEvent.PlaySFX,10)

    ui.ClubManagementOtherPlayer_Tog.isOn = false
end
---------------------------------------------------------------------------------------------------------------

function ClubRoomPanel.Callback1097(msg)
    UnityEditorLog(string.format("-----s2c----1097msg---->>:%s", getTableString(msg)))
    if nil ~= msg.EVENT then
        if "PALYER_JOIN_CLUB_ROOM" == msg.EVENT then
            if (nil == msg.CONTENT) or (nil == msg.CONTENT.clubId) or (clubId == msg.CONTENT.clubId) then --是否当前俱乐部的玩家加入房间信息？
                if 1 == viewIndex then
                    this.SetViewIndex(1)
                end
            end
        elseif "ROOM_CURRENTBANO" == msg.EVENT then
            if 1 == viewIndex then
                this.SetViewIndex(1)
            end
        end
    end
end

function ClubRoomPanel.Callback1105(msg)
    UnityEditorLog(string.format("-----s2c----1105msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    ui.textClubName.text = tostring(msg.clubName)
    ui.textClubClubID.text = "ID:" .. tostring(msg.clubId)
    ui.textClubOwner.text = tostring(msg.ownerName)
    ui.textClubPlayerNum.text = tostring(msg.size)
    ui.textClubNotice.text = tostring(msg.clubInfo)
    --ui.textClubDiamond.text = tostring(msg.clubDiamond)
    --if tonumber(tostring(msg.clubDiamond)) < 200 then
    --    LuaHelper.SetActive(ui.imageNotEnough, true)
    --else
    --    LuaHelper.SetActive(ui.imageNotEnough, false)
    --end
    -----------------------------------------------------------------
    for k, v in pairs(msg.memberList) do
        if v.id == userData.ID then
            position = v.position
            ui.textSelfJiFen.text = tostring(v.gold)
        end
    end
    -- 职位兜底：成员列表(items)只返回前20名且未排序，群主/管理员可能不在其中导致 position 误判为0，
    -- 进而四级及更深副俱乐部的群主看不到提取按钮；改用服务端权威 clubPost 覆盖。
    if nil ~= msg.clubPost then
        position = msg.clubPost
    end
    ------------------------------------------------------------------
    if (2 == position) or (1 == position) then
        isJurisdiction = true
        LuaHelper.SetActive(ui.btnAddDiamond, (2 == position))
    else
        isJurisdiction = false
        LuaHelper.SetActive(ui.btnAddDiamond, false)
    end

    -- 规则7：群主/管理员可见 统计/成员/管理/战绩；普通成员一律隐藏(只剩 消息+设置)
    local isManager = (2 == position) or (1 == position)
    LuaHelper.SetActive(ui.Statistical_Btn, isManager)    -- 统计
    LuaHelper.SetActive(ui.Management_Btn, isManager)     -- 管理
    LuaHelper.SetActive(ui.PlayerList_Btn, isManager)    -- 成员
    LuaHelper.SetActive(ui.CilubAllGrade_Btn, isManager)  -- 所有人战绩
    -- 规则8：解散 只有群主可见可操作；改名/公告 群主+管理员；退出 所有人(不处理)
    LuaHelper.SetActive(ui.SetDissolve_Btn, (2 == position))  -- 解散俱乐部
    -- 合并俱乐部：群主+管理员都可进入(管理员进去只能【查看】合并返佣钱包数额，不能提取/分离/改返水比例)
    LuaHelper.SetActive(ui.MergerClub_Btn, isManager)         -- 合并俱乐部
    LuaHelper.SetActive(ui.SetName_Btn, isManager)           -- 修改名称
    LuaHelper.SetActive(ui.SetNotice_Btn, isManager)         -- 公告设置
    if (nil ~= msg.mergeFlag) then
        mergeFlag = msg.mergeFlag
    end
    cmd_1178.request(msg.clubId)
    --if (msg.pageNo < msg.totalPage) then
    --    UnityEditorLog("玩家数量大于200")
    --    cmd_1105.request(clubId, (msg.pageNo + 1))
    --end
end

-- function ClubRoomPanel.Callback1107(msg)
--     UnityEditorLog(string.format("-----s2c----1107msg---->>:%s",getTableString(msg)))
--     if msg.code ~= 0 then
--         return
--     end
--     Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRecordPanel",msg)
-- end

function ClubRoomPanel.Callback1108(msg)
    UnityEditorLog(string.format("-----s2c----1108msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        if nil ~= msg.itemList then
            for k, v in ipairs(msg.itemList) do
                table.insert(memberList, v)
                if v.playerId == userData.ID then
                    position = v.position
                    ui.textSelfJiFen.text = tostring(v.gold)
                end
            end
        end
        if (nil ~= msg.totalPage) and (nil ~= msg.pageNo) then
            if msg.totalPage > msg.pageNo then
                cmd_1108.request(clubId, (msg.pageNo + 1))
                return
            end
        end
        if nil ~= msg.size then

        end

        if 5 == viewIndex then
            --管理
            local fun = function(list, pageNo1,totalPage)
                pageNo = pageNo1
                ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
                this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
            end
            this.GetList(memberList, 4, pageNo, fun)
        elseif 6 == viewIndex then
            -- 成员
            local fun = function(list, pageNo1,totalPage)
                pageNo = pageNo1
                ui.ClubMemberNum_Txt.text = pageNo .. "/" .. totalPage
                ui.ClubMemberCount_Txt.text = (#memberList) .. "/" .. (9999)
                this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
            end
            this.GetList(memberList, 5, pageNo, fun)
        end
    end
end

function ClubRoomPanel.Callback1110(msg)
    UnityEditorLog(string.format("-----s2c----1110msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        --pageNo = 1;
        memberList = {};
        otherMemberList = {};
        if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
            if (nil ~= subClubId) and (0 ~= subClubId) then
                -- 当前停留在某副俱乐部：刷新该副俱乐部成员列表，保持停留，不弹选择俱乐部列表
                cmd_1174.request(clubId, nil, 0, subClubId)
            else
                subClubId = 0;
                cmd_1181.request(clubId, nil)
            end
        else
            cmd_1108.request(clubId, 0)
        end
    end
end

function ClubRoomPanel.Callback1111(msg)
    UnityEditorLog(string.format("-----s2c----1111msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
    end
end

function ClubRoomPanel.Callback1112(msg)
    UnityEditorLog(string.format("-----s2c----1112msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        pageNo = 1;
        memberList = {};
        otherMemberList = {};
        if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
            if (nil ~= subClubId) and (0 ~= subClubId) then
                -- 当前停留在某副俱乐部：刷新该副俱乐部成员列表，保持停留，不弹选择俱乐部列表
                cmd_1174.request(clubId, nil, 0, subClubId)
            else
                subClubId = 0;
                cmd_1181.request(clubId, nil)
            end
        else
            cmd_1108.request(clubId, 0)
        end
    end
end

function ClubRoomPanel.Callback1113(msg)
    UnityEditorLog(string.format("-----s2c----1113msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
    end
end

function ClubRoomPanel.Callback1706(msg)
    UnityEditorLog(string.format("-----s2c----1706msg(ClubRoom)---->>:%s", getTableString(msg)))
    if msg.code == 0 then
        -- 关闭俱乐部面板，打开游戏面板
        if IsPanelActive("ClubRoomPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
        end
        if IsPanelActive("ClubViewPanel") then
            Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
        end
        -- 根据当前游戏类型打开对应GamePanel
        if globalData and globalData.CurGameCode == 31 then
            Event.Brocast(GameEvent.ShowUI, "ShiSanShuiGamePanel", msg)
        elseif not IsPanelActive("XiaPaiGamePanel") then
            Event.Brocast(GameEvent.ShowUI, "XiaPaiGamePanel", msg)
        end
    end
end

function ClubRoomPanel.Callback1126(msg)
    UnityEditorLog(string.format("-----s2c----1126msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    -- 统一服务端：加载游戏协议模块后直接发1706加入房间
    local gameCode = msg.gameCode or "xiapai"
    local cmdHandler = require "Network.CmdHandler"

    -- 【严重bug修复】按本次进的牌桌类型重置 CurGameCode,绝不能沿用上一局残留值。
    -- 否则:玩完十三水(CurGameCode=31)后点吓牌桌,1706 回调里 CurGameCode 仍是31→
    -- 误开 ShiSanShuiGamePanel 进了十三水房,退出还报"未知错误"卡死。
    local gameCodeIdMap = { xiapai = 1, baozi = 28, mahjong = 29, shisanshui = 31, paodekuai = 32 }
    globalData.CurGameCode = gameCodeIdMap[gameCode] or 1
    -- 记住"来源俱乐部":合并俱乐部里牌桌归属创建者的副俱乐部,服务端返回的 clubId 是那个副俱乐部,
    -- 中途加入者可能属于树里另一个俱乐部,结算/退出后必须返回到这里(玩家正在看的俱乐部),否则积分查询报"未知错误"且为空。
    if clubId and clubId ~= 0 then
        globalData.CurClubId = clubId
    end

    -- 根据游戏类型加载对应协议模块（俱乐部统一用1706加入，需要同时注册吓牌协议）
    cmdHandler.AddXiaPai()
    if gameCode == "xiapai" then
        -- 已注册
    elseif gameCode == "baozi" then
        cmdHandler.AddBaoZi()
    elseif gameCode == "mahjong" then
        cmdHandler.AddJunLiMahjong()
    elseif gameCode == "shisanshui" then
        cmdHandler.AddShiSanShui()
    elseif gameCode == "paodekuai" then
        cmdHandler.AddShengSiDu()
    end

    -- 根据游戏类型发送对应的加入房间请求
    if gameCode == "baozi" then
        -- 豹子：直接发1405加入，服务端会自动推1414
        local cmd_1405 = require "Network.cmd.BaoZi.1405"
        local cmd_1414 = require "Network.cmd.BaoZi.1414"
        -- 临时监听1414，收到后打开BaoZiGamePanel
        local function onBaoZi1414(bzmsg)
            Event.RemoveListener(cmd_1414.cmd, onBaoZi1414)
            if bzmsg.code == 0 then
                if IsPanelActive("ClubRoomPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
                end
                if IsPanelActive("ClubViewPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
                end
                Event.Brocast(GameEvent.ShowUI, "BaoZiGamePanel", {content = bzmsg})
            end
        end
        Event.AddListener(cmd_1414.cmd, onBaoZi1414)
        cmd_1405.request(msg.roomId, msg.roomToken or "", clubId)
    elseif gameCode == "shisanshui" then
        -- 十三水：用3706加入，收到响应后打开ShiSanShuiGamePanel
        globalData.CurGameCode = 31
        local cmd_3706 = require "Network.cmd.ShiSanShui.3706"
        local function onSSS3706(sssmsg)
            Event.RemoveListener(cmd_3706.cmd, onSSS3706)
            if sssmsg.code == 0 then
                if IsPanelActive("ClubRoomPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
                end
                if IsPanelActive("ClubViewPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
                end
                -- 已拿到完整 3706,带 joined 直接灌桌;勿只传 roomId 再请求一次(空窗会露出预制体默认 10 座)
                sssmsg.joined = true
                Event.Brocast(GameEvent.ShowUI, "ShiSanShuiGamePanel", {msg = sssmsg})
            end
        end
        Event.AddListener(cmd_3706.cmd, onSSS3706)
        cmd_3706.request(msg.roomId, msg.roomToken or "", clubId)
    elseif gameCode == "paodekuai" then
        -- 跑得快(生死斗):用 6712 加入,收到响应后打开 ShengSiDuGamePanel
        globalData.CurGameCode = 32
        local cmd_6712 = require "Network.cmd.ShengSiDu.6712"
        local function onSSD6712(ssdmsg)
            Event.RemoveListener(cmd_6712.cmd, onSSD6712)
            if ssdmsg.code == 0 then
                if IsPanelActive("ClubRoomPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
                end
                if IsPanelActive("ClubViewPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
                end
                Event.Brocast(GameEvent.ShowUI, "ShengSiDuGamePanel", {msg = ssdmsg, token = msg.roomToken or ""})
            end
        end
        Event.AddListener(cmd_6712.cmd, onSSD6712)
        cmd_6712.request(msg.roomId, msg.roomToken or "", clubId)
    elseif gameCode == "mahjong" then
        -- 麻将:用1212加入,收到响应后打开JunLiMahjongGamePanel。
        -- 之前这里落到 else 走 xiapai 的1706,9号房前缀被 handleJoinRoom 拦成"房间不存在"。
        globalData.CurGameCode = 29
        local cmd_1212 = require "Network.cmd.JunLiMahjong.1212"
        local mjGameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
        local function onMJ1212(mjmsg)
            Event.RemoveListener(cmd_1212.cmd, onMJ1212)
            if mjmsg.code == 0 then
                -- 灌入 gameData(JunLiMahjongGamePanel 从它读玩家/规则),与 JunLiMahjongJoinPanel 保持一致
                mjGameData.clubId = mjmsg.clubId or 0
                mjGameData.roomClubId = mjmsg.roomClubId or 0
                mjGameData.roomId = mjmsg.roomId
                mjGameData.timeout = mjmsg.timeout
                mjGameData.SetRuleInfo(mjmsg.ruleInfo)
                mjGameData.roomType = mjmsg.roomType
                for _, v in ipairs(mjmsg.playerInfo) do
                    local player = { SeatId = v.sitDownIndex, NickName = v.nickName, UserId = v.userId, Icon = v.icon, Status = v.status, Sex = v.sex, Score = v.score, OnlineStatus = v.onlineStatus }
                    mjGameData.playerInfoByUserId[tostring(v.userId)] = player
                    mjGameData.playerInfoBySeatId[tostring(v.sitDownIndex)] = player
                end
                mjGameData.IsOnRoom = true
                if IsPanelActive("ClubRoomPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubRoomPanel")
                end
                if IsPanelActive("ClubViewPanel") then
                    Event.Brocast(GameEvent.CloseUI, "ClubViewPanel")
                end
                if not IsPanelActive("JunLiMahjongGamePanel") then
                    mjmsg.token = msg.roomToken or ""
                    Event.Brocast(GameEvent.ShowUI, "JunLiMahjongGamePanel", mjmsg)
                end
            end
        end
        Event.AddListener(cmd_1212.cmd, onMJ1212)
        cmd_1212.request(msg.roomId, msg.roomToken or "", clubId)
    else
        local cmd_1706 = require "Network.cmd.XiaPai.1706"
        cmd_1706.request(msg.roomId, msg.roomToken, clubId)
    end
end

function ClubRoomPanel.Callback1130(msg)
    UnityEditorLog(string.format("-----s2c----1130msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        LuaHelper.SetActive(ui.ShangFen, false)
        -- 实时刷新底部"我的积分"(主群主给副成员上下分会从自己扣/返)
        if (nil ~= msg.selfGold) and (nil ~= ui.textSelfJiFen) then
            ui.textSelfJiFen.text = tostring(msg.selfGold)
        end
        --pageNo = 1;
        memberList = {};
        otherMemberList = {};
        if (mergeFlag > 0) and (ui.ClubManagementOtherPlayer_Tog.isOn) then
            if (nil ~= subClubId) and (0 ~= subClubId) then
                -- 当前停留在某副俱乐部：刷新该副俱乐部成员列表，保持停留，不弹选择俱乐部列表
                cmd_1174.request(clubId, nil, 0, subClubId)
            else
                subClubId = 0;
                cmd_1181.request(clubId, nil)
            end
        else
            cmd_1108.request(clubId, 0)
        end
        -- 上下分成功提示
        if isShangFenMode then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "上分成功" })
        else
            Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "下分成功" })
        end
    end
end

function ClubRoomPanel.Callback1153(msg)
    UnityEditorLog(string.format("-----s2c----1153msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    -- 打开"消息"面板(ClubApplyPanel)时，这些分数记录由消息面板自己展示；
    -- 本面板不再弹提示、也不据此改积分，避免历史记录(如赢钱那局的afterModify)把当前积分覆盖成旧值。
    if IsPanelActive("ClubApplyPanel") then
        return
    end
    if nil ~= msg.RESULT then
        -- 只处理推送通知（少量记录），历史查询（大量记录）由ClubApplyPanel处理
        if #msg.RESULT <= 3 then
            -- 去掉"xxx给您上分xx分，当前分数xx"弹窗：
            -- 进俱乐部会主动请求 1153 拉取上下分记录，服务端每次都返回历史记录，
            -- 玩家记录较少(≤3)时每次进俱乐部都会把历史上分记录重复弹一遍，按需求不再弹提示。
            -- 仍以服务端实时余额(1162)刷新积分。
            -- for k, v in ipairs(msg.RESULT) do
            --     local shangXia = "上分"
            --     if (nil ~= v.modifyInfo) and (v.modifyInfo < 0) then
            --         shangXia = "下分"
            --     end
            --     local operatorName = v.modifyNickName or "系统"
            --     local amount = math.abs(v.modifyInfo or 0)
            --     local content = string.format("%s给您%s%d分，当前分数%d", operatorName, shangXia, amount, (v.afterModify or 0))
            --     Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = content })
            -- end
            -- 积分以服务端实时余额(1162)为准，不用历史记录的afterModify(可能是旧快照)覆盖当前积分
            if nil ~= clubId then
                cmd_1162.request(clubId)
            end
        end
    end
end

function ClubRoomPanel.Callback1131(msg)
    UnityEditorLog(string.format("-----s2c----1131msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    cmd_1105.request(clubId)
    LuaHelper.SetActive(ui.imageAddDiamond, false)
    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "修改成功" })
end

function ClubRoomPanel.Callback1146(msg)
    UnityEditorLog(string.format("-----s2c----1146msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    if nil ~= msg.isOwnerPay then
        if 1 == msg.isOwnerPay then
            ui.ToggleGroup_KouFangZhuFen[1].isOn = true
            ui.ToggleGroup_KouFangZhuFen[2].isOn = false
        elseif 0 == msg.isOwnerPay then
            ui.ToggleGroup_KouFangZhuFen[1].isOn = false
            ui.ToggleGroup_KouFangZhuFen[2].isOn = true
        end
    end
    if nil ~= msg.isDaiScore then
        if 1 == msg.isDaiScore then
            ui.ToggleGroup_IsDaiFen[1].isOn = true
            ui.ToggleGroup_IsDaiFen[2].isOn = false
        elseif 0 == msg.isDaiScore then
            ui.ToggleGroup_IsDaiFen[1].isOn = false
            ui.ToggleGroup_IsDaiFen[2].isOn = true
        end
    end
    LuaHelper.SetActive(ui.OpenSet, true)
end

function ClubRoomPanel.Callback1147(msg)
    UnityEditorLog(string.format("-----s2c----1147msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "设置俱乐部开房操作成功~" })
    LuaHelper.SetActive(ui.OpenSet, false)
end

function ClubRoomPanel.Callback1149(msg)
    UnityEditorLog(string.format("-----s2c----1149msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    Event.Brocast(GameEvent.ShowUI, "TipPanel", { content = "设置俱乐部进房门槛成功~" })
    LuaHelper.SetActive(ui.IntoSet, false)
end

function ClubRoomPanel.Callback1150(msg)
    UnityEditorLog(string.format("-----s2c----1150msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    if nil ~= msg.daiScore then
        ui.IntoSet_InputF.text = msg.daiScore
    end
    LuaHelper.SetActive(ui.IntoSet, true)
end

function ClubRoomPanel.Callback1178(msg)
    if position == 2 then
        LuaHelper.SetActive(ui.Statistical_Btn,true)
    elseif msg.code == 0 then
        if position == 1 and msg.closeScoreInfo == 0 then
            LuaHelper.SetActive(ui.Statistical_Btn,true)
        else
            LuaHelper.SetActive(ui.Statistical_Btn,false)
        end
    end
end

function ClubRoomPanel.Callback1200(msg)
    UnityEditorLog(string.format("-----s2c----1200msg---->>:%s", getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if msg.code ~= 0 then
        return
    end
    --index = 1
    local tbl = msg.clubRooms
    -- 缓存全部牌桌,按当前游戏tab过滤后再喂虚拟滚动(回收复用),保持筛选状态
    allClubRooms = tbl or {}
    this.ApplyGameFilter()
    -- 牌桌改为全部由群主新增后，俱乐部初始化时没有任何牌桌。
    -- 群主首次进入且列表为空时，自动弹出选玩法面板，否则没有任何入口能建第一张牌桌。
    if (2 == position) and (nil ~= clubId) and (#allClubRooms == 0) and (not ClubRoomPanel._autoTablePanelShown) then
        ClubRoomPanel._autoTablePanelShown = true
        local autoCallFun = function(gameCode)
            if nil == gameCode then return end
            local tab = {}
            tab.gameCode = gameCode
            tab.clubId = clubId
            if 'xiapai' == gameCode then
                Event.Brocast(GameEvent.ShowUI,"XiaPaiCreatePanel",tab)
            elseif 'baozi' == gameCode then
                Event.Brocast(GameEvent.ShowUI,"BaoZiCreatePanel",tab)
            elseif 'mahjong' == gameCode then
                Event.Brocast(GameEvent.ShowUI,"JunLiMahjongCreatPanel",tab)
            elseif 'shisanshui' == gameCode then
                Event.Brocast(GameEvent.ShowUI,"ShiSanShuiCreatePanel",tab)
            elseif 'paodekuai' == gameCode then
                Event.Brocast(GameEvent.ShowUI,"ShengSiDuCreatePanel",tab)
            end
        end
        Event.Brocast(GameEvent.ShowUI, "ClubWhichGamePanel", {
            clubId = clubId,
            gameCode = "xiapai",
            callFun = autoCallFun,
            canManage = true,
        })
    end
end

function ClubRoomPanel.Callback1301(msg)
    UnityEditorLog(string.format("-----s2c----1301msg---->>:%s", getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if 0 == msg.code then
        pageNo = msg.pageNo
        totalPage = msg.totalPage
        ui.ClubResultNum_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
        if nil ~= msg.RESULT then
            this.SetScrollViewData(ui.ClubResultScrollView, msg.RESULT, this.ClubResultScrollView)
        end
    end
end

function ClubRoomPanel.Callback1154(msg)
    UnityEditorLog(string.format("-----s2c----1154msg---->>:%s", getTableString(msg)))
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
    if 0 == msg.code then
        pageNo = msg.pageNo
        totalPage = msg.totalPage
        ui.ClubAllResultNum_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
        if nil ~= msg.RESULT then
            this.SetScrollViewData(ui.ClubAllResultScrollView, msg.RESULT, this.ClubAllResultScrollView)
        end
    end
end

function ClubRoomPanel.Callback1155(msg)
    UnityEditorLog(string.format("-----s2c----1155msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        this.SetViewIndex(viewIndex)
    end
end

-- 群主添加/删除牌桌(1192/1193)成功后刷新牌桌列表
function ClubRoomPanel.Callback1192(msg)
    UnityEditorLog(string.format("-----s2c----1192msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        this.SetViewIndex(viewIndex)
    end
end

function ClubRoomPanel.Callback1193(msg)
    UnityEditorLog(string.format("-----s2c----1193msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        this.SetViewIndex(viewIndex)
    end
end

function ClubRoomPanel.Callback1161(msg)
    UnityEditorLog(string.format("-----s2c----1161msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "踢出玩家成功~"})
    end
end

function ClubRoomPanel.Callback1162(msg)
    UnityEditorLog(string.format("-----s2c----1162msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        if ((nil == msg.toUserId) or (0 == msg.toUserId) or (msg.toUserId == userData.ID)) then
            ui.textSelfJiFen.text = tostring(msg.gold)
            -- 静默刷新积分，不再弹"货币数据更新了"提示(每次返回面板都会刷新，弹窗太吵)
            if nil ~= msg.diamond then
                userData.Diamond = msg.diamond
            end
        end
    end
end

function ClubRoomPanel.Callback1500(msg)
    UnityEditorLog(string.format("-----s2c----1500msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        if nil ~= msg.enentSet then
            IS_CLUB_MANGE_MESSAGE = false
            for k, v in ipairs(msg.enentSet) do
                if v.event then
                    if v.event == "CLUB_MANGE_MESSAGE" then
                        IS_CLUB_MANGE_MESSAGE = true
                        LuaHelper.SetActive(ui.MessageTips_Img, true)
                    elseif v.event == "CLUB_USER_SCORE_MESSAGAE" then
                        LuaHelper.SetActive(ui.MessageTips_Img, true)
                    elseif v.event == "CLUB_UPDATE_GOLD_MESSAGAE" then
                        cmd_1162.request(clubId)
                    elseif v.event == "CLUB_MERGE_APPLY_MESSAGE" then
                        -- 收到合并申请通知：点亮消息红点，设置标志（点消息按钮时会在 ClubApplyPanel 里展示）
                        IS_CLUB_MERGE_MESSAGE = true
                        LuaHelper.SetActive(ui.MessageTips_Img, true)
                    end
                end
            end
        end
    end
end

function ClubRoomPanel.Callback1174(msg)
    UnityEditorLog(string.format("-----s2c----1174msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        if nil ~= msg.items then
            for k, v in ipairs(msg.items) do
                table.insert(otherMemberList, v)
                --if v.playerId == userData.ID then
                --    position = v.position
                --end
            end
        end
        if (nil ~= msg.totalPage) and (nil ~= msg.pageNo) then
            if msg.totalPage > msg.pageNo then
                --cmd_1174.request(clubId, nil,(msg.pageNo + 1))
                if 0 ~= subClubId then
                    cmd_1174.request(clubId, nil,(msg.pageNo + 1),subClubId)
                else
                    subClubId = 0;
                    cmd_1181.request(clubId, nil)
                end
                return
            end
        end
        if nil ~= msg.size then

        end

        if nil ~= cmd1174CallFun then
            cmd1174CallFun()
            cmd1174CallFun = nil
            return
        end

        if 5 == viewIndex then
            --管理
            local fun = function(list, pageNo1,totalPage)
                pageNo = pageNo1
                ui.ClubManagementNum_Txt.text = pageNo .. "/" .. totalPage
                this.SetScrollViewData(ui.ClubManagementScrollView, list, this.ClubManagementScrollView)
            end
            this.GetList(otherMemberList, 4, pageNo, fun)
        elseif 6 == viewIndex then
            -- 成员
            local fun = function(list, pageNo1,totalPage)
                pageNo = pageNo1
                ui.ClubMemberNum_Txt.text = pageNo .. "/" .. totalPage
                ui.ClubMemberCount_Txt.text = (#memberList) .. "/" .. (9999)
                this.SetScrollViewData(ui.ClubMemberScrollView, list, this.ClubMemberScrollView)
            end
            this.GetList(otherMemberList, 5, pageNo, fun)
        end
    end
end

function ClubRoomPanel.Callback1180(msg)
    UnityEditorLog(string.format("-----s2c----1174msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        pageNo = 1;
        memberList = {};
        otherMemberList = {};
        cmd_1108.request(clubId, 0)
    end
end

function ClubRoomPanel.Callback1181(msg)
    UnityEditorLog(string.format("-----s2c----1181msg---->>:%s", getTableString(msg)))
    if 0 == msg.code then
        if nil ~= msg.result then
            this.SetScrollViewData(ui.SwitchClubScrollView, msg.result, this.SwitchClubScrollView)
            -- 修复副俱乐部列表无法滑动的问题：动态计算Content高度并开启垂直滑动
            local content = ui.SwitchClubScrollView.content
            local item = content:Find("Item")
            if item ~= nil then
                -- Disable ContentSizeFitter if it exists, otherwise it will overwrite sizeDelta!
                local csf = LuaHelper.GetComponent(content.gameObject, "ContentSizeFitter")
                if csf ~= nil then
                    csf.enabled = false
                end
                
                -- Ensure the ScrollRect has vertical scrolling enabled
                ui.SwitchClubScrollView.vertical = true
                ui.SwitchClubScrollView.movementType = UnityEngine.UI.ScrollRect.MovementType.Elastic
                
                -- 动态创建垂直滚动条
                if ui.SwitchClubScrollView.verticalScrollbar == nil then
                    local scrollRectObj = ui.SwitchClubScrollView.gameObject
                    local goBg = UnityEngine.GameObject("DynamicVerticalScrollbar")
                    goBg.transform:SetParent(scrollRectObj.transform, false)
                    local rtBg = goBg:AddComponent(typeof(UnityEngine.RectTransform))
                    rtBg.anchorMin = UnityEngine.Vector2(1, 0)
                    rtBg.anchorMax = UnityEngine.Vector2(1, 1)
                    rtBg.pivot = UnityEngine.Vector2(1, 0.5)
                    rtBg.sizeDelta = UnityEngine.Vector2(30, 0) -- 30宽便于按压
                    rtBg.anchoredPosition = UnityEngine.Vector2(0, 0)
                    
                    local imgBg = goBg:AddComponent(typeof(UnityEngine.UI.Image))
                    imgBg.color = UnityEngine.Color(0, 0, 0, 0.3)
                    
                    local goArea = UnityEngine.GameObject("Sliding Area")
                    goArea.transform:SetParent(goBg.transform, false)
                    local rtArea = goArea:AddComponent(typeof(UnityEngine.RectTransform))
                    rtArea.anchorMin = UnityEngine.Vector2(0, 0)
                    rtArea.anchorMax = UnityEngine.Vector2(1, 1)
                    rtArea.sizeDelta = UnityEngine.Vector2(-10, -10)
                    rtArea.anchoredPosition = UnityEngine.Vector2(0, 0)
                    
                    local goHandle = UnityEngine.GameObject("Handle")
                    goHandle.transform:SetParent(goArea.transform, false)
                    local rtHandle = goHandle:AddComponent(typeof(UnityEngine.RectTransform))
                    rtHandle.sizeDelta = UnityEngine.Vector2(20, 20)
                    local imgHandle = goHandle:AddComponent(typeof(UnityEngine.UI.Image))
                    imgHandle.color = UnityEngine.Color(238/255, 233/255, 204/255, 1) -- #EEE9CC
                    
                    local scrollbar = goBg:AddComponent(typeof(UnityEngine.UI.Scrollbar))
                    scrollbar.direction = UnityEngine.UI.Scrollbar.Direction.BottomToTop
                    scrollbar.handleRect = rtHandle
                    scrollbar.targetGraphic = imgHandle
                    
                    -- 拦截点击事件，防止穿透到底层背景按钮导致面板关闭
                    goBg:AddComponent(typeof(UnityEngine.UI.Button))
                    
                    ui.SwitchClubScrollView.verticalScrollbar = scrollbar
                end
                
                local itemRect = LuaHelper.GetComponent(item.gameObject, "RectTransform")
                if itemRect ~= nil then
                    local itemHeight = itemRect.sizeDelta.y
                    if itemHeight == nil or itemHeight <= 10 then
                        itemHeight = 160 
                    end
                    local h = #msg.result * (itemHeight + 5) + 30
                    local size = content.sizeDelta
                    size.y = h
                    content.sizeDelta = size
                end
            end
            LuaHelper.SetActive(ui.SwitchClubBg_Btn, true)
        end
    end
end

function ClubRoomPanel.Callback1135(msg)
    UnityEditorLog(string.format("-----s2c----1135msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    cmd_1105.request(clubId, 0)
end

function ClubRoomPanel.Callback1116(msg)
    UnityEditorLog(string.format("-----s2c----1116msg---->>:%s", getTableString(msg)))
    if msg.code ~= 0 then
        return
    end
    cmd_1105.request(clubId, 0)
end

function ClubRoomPanel.OnClickCreat(go)
    UnityEditorLog("Create Room From Club")
    local tbl = {}
    tbl.game = "XiaPai"
    tbl.clubId = clubId
    Event.Brocast(GameEvent.CreatRoomFromClub, tbl)
end

function ClubRoomPanel.OnClickJoin(go)
    UnityEditorLog("Join Room From Club")
    local textRoomId = LuaHelper.FindComponent(go.transform, "Text", "Text")
    if textRoomId == nil or textRoomId.text == "" then
        UnityEditorLog("textRoomId Id is nil")
        return
    end
    UnityEditorLog(string.format("-----ClubRoomPanel---->>:roomId:%s , clubId:%s", textRoomId.text, clubId))
    local tmp = this.SplitString(textRoomId.text, ",")
    if tmp[1] == nil or tmp[2] == nil then
        UnityEditorLog("tbl[index] is nil ")
        return
    end
    local tbl = {}
    tbl.roomId = tmp[1]
    tbl.token = tmp[2]
    tbl.clubId = clubId
    tbl.game = "XiaPai"
    Event.Brocast(GameEvent.JoinRoomFromClub, tbl)
end
--
--function ClubRoomPanel.Http_coroutine(callFun)
--    if (nil ~= mahjongRoomData) and (nil ~= next(mahjongRoomData)) then
--        if nil ~= callFun then
--            callFun(mahjongRoomData)
--        end
--        return
--    end
--    local url = string.format("http://%s:7705/mahjong.room.GetGameInfo_createRoomSetting.shtml",luaAppConfig.HallHost)
--    local www = WWW(url)--,from)
--    coroutine.www(www)
--    if nil ~= www.error and "" ~= www.error then
--        UnityEditorLog(www.error)
--        UnityEditorLog("url error :"..url)
--    else
--        local msg = json.decode(www.text)
--        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
--        if IsPanelActive("WaitingPanel") then
--            Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
--        end
--        mahjongRoomData = msg
--
--        if nil ~= callFun then
--            callFun(mahjongRoomData)
--        end
--    end
--end

function ClubRoomPanel.Http_coroutine1(clubId, gameCode, pageNo1,pageSize)
    UnityEditorLog("clubId:"..tostring(clubId).." gameCode:"..tostring(gameCode).." pageNo1:"..tostring(pageNo1).." pageSize:"..tostring(pageSize))
    --mahjongAndpaodekuaiData = {} --游戏数据
    --
    --local gameCodeTab = {}
    --if (nil == gameCode) or ("" == gameCode) then
    --    table.insert(gameCodeTab,"mahjong")
    --    table.insert(gameCodeTab,"paodekuai")
    --else
    --    table.insert(gameCodeTab,gameCode)
    --end

    --for k,v in ipairs(gameCodeTab) do
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5 })
        local url = string.format("http://%s:7701/hall.video.RecordInfo_myClubRoom.shtml", luaAppConfig.HallHost)
        print(url)
        local from = WWWForm()
        from:AddField("clubId", clubId)
        from:AddField("gameCode", gameCode)
        from:AddField("pageNo", pageNo1)
        from:AddField("pageSize", pageSize)
        local www = WWW(url, from)
        coroutine.www(www)
        if nil ~= www.error and "" ~= www.error then
            --url有误
            --logWarn("url error :"..url)
        else
            local msg = json.decode(www.text)
            if msg.code == 0 then
                pageNo = tonumber(msg.pageNo)
                totalPage = 999
                ui.ClubAllResultNum_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
                if nil ~= msg.list then
                    for k,v in ipairs(msg.list) do
                        if nil ~= v.currentScoreInfo then
                            v.currentScoreInfo = json.decode(v.currentScoreInfo)
                        end
                        --table.insert(mahjongAndpaodekuaiData,v)
                    end
                    this.SetScrollViewData(ui.ClubAllResultScrollView, msg.list, this.ClubAllResultScrollView)
                    --this.SetScrollViewData(ui.ClubAllResultScrollView, mahjongAndpaodekuaiData, this.ClubAllResultScrollView)
                end
            else
                --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="俱乐部代理总览失败"})
            end
            UnityEditorLog("ClubRoomPanel.Http_coroutine1 WWW msg:" .. getTableString(msg))
            if IsPanelActive("WaitingPanel") then
                Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
            end
        end
    --end
end

function ClubRoomPanel.Http_coroutine2(clubId, userId, gameCode, pageNo1, pageSize)
    UnityEditorLog("clubId:"..tostring(clubId).." userId:"..tostring(userId).." gameCode:"..tostring(gameCode).." pageNo1:"..tostring(pageNo1).." pageSize:"..tostring(pageSize))
    --mahjongAndpaodekuaiData = {} --游戏数据
    --
    --local gameCodeTab = {}
    --if (nil == gameCode) or ("" == gameCode) then
    --    table.insert(gameCodeTab,"mahjong")
    --    table.insert(gameCodeTab,"paodekuai")
    --else
    --    table.insert(gameCodeTab,gameCode)
    --end

    --for k,v in ipairs(gameCodeTab) do
        Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5 })
        local url = string.format("http://%s:7701/hall.video.RecordInfo_myClubRoom2.shtml", luaAppConfig.HallHost)
        print(url)
        local from = WWWForm()
        from:AddField("clubId", clubId)
        from:AddField("userId", userId)
        from:AddField("gameCode", gameCode)
        from:AddField("pageNo", pageNo1)
        from:AddField("pageSize", pageSize)
        local www = WWW(url, from)
        coroutine.www(www)
        if nil ~= www.error and "" ~= www.error then
            --url有误
            --logWarn("url error :"..url)
        else
            local msg = json.decode(www.text)
            if msg.code == 0 then
                pageNo = tonumber(msg.pageNo)
                totalPage = 999
                -----------------------------------------------------------------------------------
                if 3 == viewIndex then
                    ui.ClubAllResultNum_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
                    if nil ~= msg.list then
                        for k,v in ipairs(msg.list) do
                            if nil ~= v.currentScoreInfo then
                                v.currentScoreInfo = json.decode(v.currentScoreInfo)
                            end
                            --table.insert(mahjongAndpaodekuaiData,v)
                        end
                        this.SetScrollViewData(ui.ClubAllResultScrollView, msg.list, this.ClubAllResultScrollView)
                        --this.SetScrollViewData(ui.ClubAllResultScrollView, mahjongAndpaodekuaiData, this.ClubAllResultScrollView)
                    end
                elseif 2 == viewIndex then
                    ui.ClubResultNum_Txt.text = (pageNo + 1) .. "/" .. (totalPage + 1)
                    if nil ~= msg.list then
                        for k,v in ipairs(msg.list) do
                            if nil ~= v.currentScoreInfo then
                                v.currentScoreInfo = json.decode(v.currentScoreInfo)
                            end
                            --table.insert(mahjongAndpaodekuaiData,v)
                        end
                        this.SetScrollViewData(ui.ClubResultScrollView, msg.list, this.ClubResultScrollView)
                        --this.SetScrollViewData(ui.ClubResultScrollView, mahjongAndpaodekuaiData, this.ClubResultScrollView)
                    end
                end
                ------------------------------------------------------------------------------------
            else
                --Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="俱乐部代理总览失败"})
            end
            UnityEditorLog("ClubRoomPanel.Http_coroutine2 WWW msg:" .. getTableString(msg))
            if IsPanelActive("WaitingPanel") then
                Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
            end
        end
    --end
end


function ClubRoomPanel.Http_coroutine3(clubId, userId)
    UnityEditorLog("clubId:"..tostring(clubId).." userId:"..tostring(userId))
    Event.Brocast(GameEvent.ShowUI, "WaitingPanel", { time = 5 })
    local url = string.format("http://%s:7701/hall.room.ClubRoomAction_getClubRoomList.shtml", luaAppConfig.HallHost)
    print(url)
    local from = WWWForm()
    from:AddField("clubId", clubId)
    from:AddField("userId", userId)
    local www = WWW(url, from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
        if msg.code == 0 then
            if nil ~= msg.clubRooms then
                msg.clubRooms = json.decode(msg.clubRooms)
                for k, v in ipairs(msg.clubRooms) do
                    if nil ~= v.ruleInfo then
                        v.ruleInfo = json.decode(v.ruleInfo)
                    end
                end
            end
            this.Callback1200(msg)
        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取俱乐部房间列表失败~"})
        end
        UnityEditorLog("ClubRoomPanel.Http_coroutine3 WWW msg:" .. getTableString(msg))
     
    end
    if IsPanelActive("WaitingPanel") then
        Event.Brocast(GameEvent.CloseUI, "WaitingPanel")
    end
end