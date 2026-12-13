---
--- Created by Tool
--- DateTime: 
--- Des: RoundEnd 
---

require "Common.define"
require "Logic.JunLiMahjong.JunLiMahjongEvent"
local Event = require "events"
local uiUtils = require "Util.UiUtils"
local mjUtils = require "Logic.JunLiMahjong.JunLiMahjongUtils"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"


local cmd_1221 = require "Network.cmd.JunLiMahjong.1221"

local transform;
local gameObject;
local luaBehaviour;

JunLiMahjongRoundEndPanel = {};
local this = JunLiMahjongRoundEndPanel;

local imageClose
local btnNext
local txtNext
local btnExit
local imageMa
local imageMa2
local textRule
local imageLaiZi

local details
local maCards
local isEnding

local ruleInfo

---------------------------------------------------------
local readyTimer = nil;
------------------------------------------------------------const--------------------------------------------------
local huType = {
    --[1] = {key = "qixiaodui" , value = "七小对"},
    --[2] = {key = "hundui" , value = "混对"},
    --[3] = {key = "huanyise" , value = "混一色"},
    --[4] = {key = "qingyise" , value = "清一色"},
    --[5] = {key = "yaojiu" , value = "幺九"},
    --[6] = {key = "ziyise" , value = "字一色"},
    --[7] = {key = "shisanyao" , value = "十三幺"},
    --[8] = {key = "qingdui" , value = "清对"},
    --[9] = {key = "qingyao" , value = "清幺"},
    --[10] = {key = "duiduihu" , value = "对对胡"},
    --[11] = {key = "pinghu" , value = "平胡"},
    --[12] = {key = "siguipinghu" , value = "四鬼平胡"},
    --[13] = {key = "zimo" , value = "自摸"},
    --[14] = {key = "qiangganghu" , value = "抢杠胡"},
    --[15] = {key = "menqing" , value = "门清"},
    --[16] = {key = "haoqidui" , value = "豪七对"},
    --[17] = {key = "shuanghaoqi" , value = "双豪七"},
    --[18] = {key = "sanhaoqi" , value = "三豪七"},
    --[19] = {key = "quanfengtou" , value = "全风头"},
    --[20] = {key = "kankan" , value = "坎坎"},
    --[21] = {key = "shibaluohan" , value = "十八罗汉"},
    --[22] = {key = "tianhu" , value = "天胡"},
    --[23] = {key = "dihu" , value = "地胡"},
    [1] = {key = "dihua" , value = "底花"},
    [2] = {key = "zimo" , value = "自摸"},
    [3] = {key = "menqing" , value = "门清"},
    [4] = {key = "quanqiuren" , value = "全求人"},
    [5] = {key = "sananke" , value = "三暗刻"},
    [6] = {key = "sianke" , value = "四暗刻"},
    [7] = {key = "wuanke" , value = "五暗刻"},
    [8] = {key = "xiaosanyuan" , value = "小三元"},
    [9] = {key = "dasanyuan" , value = "大三元"},
    [10] = {key = "xiaosixi" , value = "小四喜"},
    [11] = {key = "dasixi" , value = "大四喜"},
    [12] = {key = "wuhuawuzi" , value = "无花无字"},
    [13] = {key = "bailiu" , value = "百六"},
    [14] = {key = "huayise" , value = "花一色"},
    [15] = {key = "ziyise" , value = "字一色"},
    [16] = {key = "hunyise" , value = "混一色"},
    [17] = {key = "qingyise" , value = "清一色"},
    [18] = {key = "duiduihu" , value = "碰碰胡"},
    [19] = {key = "quanqiududiao" , value = "全球独钓"},
    [20] = {key = "qidui" , value = "七对"},
    [21] = {key = "haoqidui" , value = "豪华七对"},
    [22] = {key = "shuanghaoqi" , value = "超豪华七对"},
    [23] = {key = "sanhaoqi" , value = "超超豪华七对"},
    [24] = {key = "yajue" , value = "压绝"},
    [25] = {key = "wuhuaguo" , value = "无花果"},
    [26] = {key = "haidilao" , value = "海底捞月"},
    [27] = {key = "xiaogangkaihua" , value = "补花自摸"},
    [28] = {key = "dagangkaihua" , value = "杠上开花"},
    [29] = {key = "qiangganghu" , value = "抢杠胡"},
    [30] = {key = "pinghu" , value = "平胡"},
    [31] = {key = "tianhu" , value = "天胡"},
    [32] = {key = "dihu" , value = "地胡"},
    [33] = {key = "huapai" , value = "花牌"},
    [34] = {key = "lianzhuang" , value = "连庄"},
    [35] = {key = "zhongke" , value = "中刻"},
    [36] = {key = "fake" , value = "发刻"},
    [37] = {key = "baike" , value = "白刻"},
    [38] = {key = "dongke" , value = "东刻"},
    [39] = {key = "nanke" , value = "南刻"},
    [40] = {key = "xike" , value = "西刻"},
    [41] = {key = "beike" , value = "北刻"},
    [42] = {key = "ditai" , value = "底台"},
}
--启动事件--
function JunLiMahjongRoundEndPanel.Init(obj)
    gameObject = obj;
    transform = obj.transform;
    luaBehaviour = transform:GetComponent("LuaBehaviour");

    this.InitPanel();

    --logWarn("Init lua--->>"..gameObject.name);
end

function JunLiMahjongRoundEndPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name);
    Event.AddListener(cmd_1221.cmd,this.Callback_1221)
end

function JunLiMahjongRoundEndPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name);
end

function JunLiMahjongRoundEndPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name);
    Event.RemoveListener(cmd_1221.cmd,this.Callback_1221)
end

function JunLiMahjongRoundEndPanel.InitPanel()
    --logWarn("InitPanel---->>>"..gameObject.name);
    local listener = nil 
    imageClose = LuaHelper.FindComponent(transform, "Image_Close", "Image")
    listener = UIEventListener.Get(imageClose.gameObject)
    listener.onClick = this.OnClickClose

    btnNext = LuaHelper.FindComponent(transform, "Button_Next", "Button")
    listener = UIEventListener.Get(btnNext.gameObject)
    listener.onClick = this.OnClickContinue

    txtNext = LuaHelper.FindComponent(transform, "Button_Next/Text", "Text")

    btnExit = LuaHelper.FindComponent(transform, "Button_Exit", "Button") 
    listener = UIEventListener.Get(btnExit.gameObject)
    listener.onClick = this.OnClickExit

    imageMa = LuaHelper.FindComponent(transform, "Image_Ma", "Image") 
    imageMa2 = LuaHelper.FindComponent(transform, "Image_Ma2", "Image") 

    textRule = LuaHelper.FindComponent(transform, "Text_Rule", "Text") 

    imageLaiZi = LuaHelper.FindComponent(transform, "Image_LaiZi", "Image") 

    details = {}
    for i=1,4 do
        local item = {}
        item.player = LuaHelper.FindComponent(transform, string.format("players/%d",i), "Image") 
        item.rawImageHead = LuaHelper.FindComponent(transform, string.format("players/%d/RawImage_Head",i), "RawImage") 
        item.imageZhuang = LuaHelper.FindComponent(transform, string.format("players/%d/Image_Zhuang",i), "Image") 
        item.imageHu = LuaHelper.FindComponent(transform, string.format("players/%d/Image_Hu",i), "Image")
        item.imageZiMo = LuaHelper.FindComponent(transform, string.format("players/%d/Image_ZiMo",i), "Image")
        item.imageDianPao = LuaHelper.FindComponent(transform, string.format("players/%d/Image_DianPao",i), "Image")
        item.textName = LuaHelper.FindComponent(transform, string.format("players/%d/Text_Name",i), "Text")
        item.textID = LuaHelper.FindComponent(transform, string.format("players/%d/Text_ID",i), "Text") 
        item.textScore = LuaHelper.FindComponent(transform, string.format("players/%d/Text_Score",i), "Text") 
        item.textDetails = LuaHelper.FindComponent(transform, string.format("players/%d/Text_Details",i), "Text") 
        item.mahjongCards = {}
        for j = 1, 27 do
            item.mahjongCards[j] = LuaHelper.FindComponent(transform, string.format("players/%d/Mahjong/%d", i, j), "Image")
        end
        table.insert(details, item)
    end
    maCards = {}
    for i=1,16 do
        local item = {}
        item.card = LuaHelper.FindComponent(transform, string.format("Image_Ma/%d",i), "Image") 
        item.mask = LuaHelper.FindComponent(transform, string.format("Image_Ma/%d/Image_Mask",i), "Image") 
        table.insert(maCards,item)
    end
    for i=1,16 do
        local item = {}
        item.card = LuaHelper.FindComponent(transform, string.format("Image_Ma2/%d",i), "Image") 
        item.mask = LuaHelper.FindComponent(transform, string.format("Image_Ma2/%d/Image_Mask",i), "Image") 
        table.insert(maCards,item)
    end

    isEnding = false
end

function JunLiMahjongRoundEndPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name);
    --UnityEditorLog("JunLiMahjongRoundEndPanel.ShowViewByArgs(argTable) Start argTable:"..getTableString(argTable))

    isEnding = argTable.isEnding
    if argTable.huangzhuang == true then

    else
        if nil ~= argTable.mapai and #argTable.mapai >= 1 then
            LuaHelper.SetActive(imageMa,true)
            if #argTable.mapai > 16 then
                LuaHelper.SetActive(imageMa2,true)
            end
            for i,v in ipairs(argTable.mapai) do
                if nil ~= maCards[i] then
                    local id = mjUtils.ConversionValue(v)
                    uiUtils.UpdatePokerSprite(id,maCards[i].card,uiUtils.MahjongCards)
                    -- 中马的牌高亮(去掉遮罩)、未中马保持遮罩暗显；先复位避免上一局的高亮残留。
                    if this.CheckValueInTable(v,argTable.zhongma) == true then
                        LuaHelper.SetActive(maCards[i].mask,false)
                    else
                        LuaHelper.SetActive(maCards[i].mask,true)
                    end
                end
            end
        end
    end
    this.SetPlayerData(argTable.playerData)

    --gameData.ruleInfo.maGenGang--是否花跟杠 bool
    local str = ""
    if nil == gameData.ruleInfo.mapai or gameData.ruleInfo.mapai == 0 then
        str = str .. "无花"
    elseif gameData.ruleInfo.mapai == -1 then
        str = str .. "翻花"
    elseif gameData.ruleInfo.mapai == 100 then
        str = str .. "翻花"
    else
        str = str .. string.format("%s花", tostring(gameData.ruleInfo.mapai))
    end
    if gameData.ruleInfo.maGenGang == true then
        str = str .. "    花跟杠"
    end
    textRule.text = str

    if nil ~= gameData.laizi and nil ~= gameData.laizi[1] then
        uiUtils.UpdatePokerSprite(gameData.laizi[1],imageLaiZi,uiUtils.MahjongCards)
        LuaHelper.SetActive(imageLaiZi,true)
    else
        LuaHelper.SetActive(imageLaiZi,false)
    end

    --UnityEditorLog("gameData.isVideo:"..tostring(gameData.isVideo))
    if gameData.isVideo == true then
        LuaHelper.SetActive(imageClose,true)
        LuaHelper.SetActive(btnNext,false)
    else
        LuaHelper.SetActive(btnNext,true)
        LuaHelper.SetActive(imageClose,false)
    end

    if nil ~= gameData.ruleInfo.autoReady then
        this.CountdownTxt(gameData.ruleInfo.autoReady)
    else
        this.CountdownTxt()
    end
end

function JunLiMahjongRoundEndPanel.OnDestroy()
    transform = nil;
    gameObject= nil;
    luaBehaviour= nil;

    imageClose = nil 
    btnNext = nil 
    btnExit = nil 
    imageMa = nil 
    imageMa2 = nil 
    textRule = nil 
    imageLaiZi = nil 

    details = {}
    maCards = {}
    isEnding = nil

    ruleInfo = nil

    if nil ~= readyTimer then
        readyTimer:Stop();
        readyTimer = nil;
    end
    --logWarn("JunLiMahjongRoundEndPanel.OnDestroy---->>>");
end

function JunLiMahjongRoundEndPanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
end

function JunLiMahjongRoundEndPanel.CheckValueInTable(index,tab)
    for k,v in pairs(tab) do
        if v == index then 
            return true 
        end
    end
    return false
end

function JunLiMahjongRoundEndPanel.OnClickContinue(go)
    if nil ~= isEnding and isEnding == true then 
        Event.Brocast(JunLiMahjongEvent.GameEnd)
    else
        cmd_1221.request()
    end
end

function JunLiMahjongRoundEndPanel.SetPlayerData(playerData)

    --     playerData = {
    --         [1] = {
    --             tbl.playerData[index] = {}
    --             tbl.playerData[index].isHu = false
    --             if currentZhuang == v.userId then 
    --                 tbl.playerData[index].isZhuang = true
    --             else
    --                 tbl.playerData[index].isZhuang = false
    --             end
    --             tbl.playerData[index].score = 0
    --             tbl.playerData[index].isZiMo = false
    --             tbl.playerData[index].wuguifanbei = false
    --             tbl.playerData[index].qiangganghu = false
    --             tbl.playerData[index].paixinghua = nil
    --             tbl.playerData[index].mapaiScore = 0
    --             tbl.playerData[index].mapaiNum = 0
    --             tbl.playerData[index].userId = v.userId
    --             tbl.playerData[index].nickName = this.GetPlayerByUserId(v.userId).nickName
    --             tbl.playerData[index].headIcon = this.GetPlayerByUserId(v.userId).headIcon
    --             tbl.playerData[index].card = {}
    --             tbl.playerData[index].card.angangCard = {}
    --             tbl.playerData[index].card.minggangCard = {}
    --             tbl.playerData[index].card.bugangCard = {}
    --             tbl.playerData[index].card.pengCard = {}
    --             tbl.playerData[index].card.handCard = {}
    --             tbl.playerData[index].angang = 0
    --             tbl.playerData[index].shougang = 0
    --             tbl.playerData[index].fanggang = 0
    --             tbl.playerData[index].jianshougang = 0
    --             tbl.playerData[index].jianfanggang = 0
    --             tbl.playerData[index].bugang = 0
    --             tbl.playerData[index].jian = ""           
    --         },

    for k,v in pairs(playerData) do
        details[k].textName.text = tostring(v.nickName)
        details[k].textID.text = string.format("ID:%d",tostring(v.userId))
        if v.score == 0 then 
            details[k].textScore.text = string.format("<color=#FFFFFFFF>%d</color>",v.score)
        elseif v.score > 0 then 
            details[k].textScore.text = string.format("<color=#FFFF00FF>+%d</color>",v.score)
        else
            details[k].textScore.text = string.format("<color=#FFFFFFFF>%d</color>",v.score)
        end
        if nil ~= v.scoreDetail then
            local str = this.GetTextDetails1(v.scoreDetail)
            details[k].textDetails.text = str
        else
            details[k].textDetails.text = ""
        end
        this.SetCards(details[k].mahjongCards,v.card)
        --if v.isHu == true then
        --    LuaHelper.SetActive(details[k].imageHu,true)
        --end
        if (v.isHu == true) and (nil ~= v.isZimo) then
            if v.isZimo == true then
                LuaHelper.SetActive(details[k].imageZiMo, true)
                LuaHelper.SetActive(details[k].imageDianPao, false)
            else
                LuaHelper.SetActive(details[k].imageDianPao, true)
                LuaHelper.SetActive(details[k].imageZiMo, false)
            end
        else
            LuaHelper.SetActive(details[k].imageZiMo, false)
            LuaHelper.SetActive(details[k].imageDianPao, false)
        end
        if (nil ~= v.isZhuang) and (v.isZhuang == true) then
            LuaHelper.SetActive(details[k].imageZhuang, true)
        end
        uiUtils.UpdateRawHead(v.headIcon, details[k].rawImageHead)
        LuaHelper.SetActive(details[k].player, true)
    end
end

function JunLiMahjongRoundEndPanel.GetTextDetails1(tbl)
    local str = ""
    local zhangfen = 0
    local difen = 0
    if (nil ~= gameData) and (nil ~= gameData.ruleInfo) then
        if nil ~= gameData.ruleInfo.zhangfen then zhangfen = gameData.ruleInfo.zhangfen end
        if nil ~= gameData.ruleInfo.difen then difen = gameData.ruleInfo.difen end
    end
    -- 漳浦无金：胡分基数=底分×总台数，不再使用钧利的底分+涨分公式。
    if (nil ~= tbl.totalTai) then
        local base = difen * tbl.totalTai
        str = str .. tostring(tbl.totalTai) .. "台  底分×台数=" .. tostring(base) .. "分"
    end
    if (nil ~= tbl.paixinghua) then
        for k, v in pairs(tbl.paixinghua) do
            str = str .. " " .. this.ChangeStr(k) .. "＋" .. tostring(v) .. "台"
        end
    end
    if (nil ~= tbl.huaTai) and (0 ~= tbl.huaTai) then
        str = str .. " 补花＋" .. tostring(tbl.huaTai) .. "台"
    end
    if (nil ~= tbl.zhuangTai) and (0 ~= tbl.zhuangTai) then
        str = str .. " 庄家＋" .. tostring(tbl.zhuangTai) .. "台"
    end
    if (nil ~= tbl.lianzhuangTai) and (0 ~= tbl.lianzhuangTai) then
        str = str .. " 连庄＋" .. tostring(tbl.lianzhuangTai) .. "台"
    end
    if (nil ~= tbl.zipaiTai) and (0 ~= tbl.zipaiTai) then
        str = str .. " 字牌＋" .. tostring(tbl.zipaiTai) .. "台"
    end
    if (nil ~= tbl.zhongmaTai) and (0 ~= tbl.zhongmaTai) then
        if (nil ~= gameData)and (nil ~= gameData.ruleInfo)and (nil ~= gameData.ruleInfo.zhangfen) then
            str = str .. " 抓花+" .. tostring(tbl.zhongmaTai * gameData.ruleInfo.zhangfen) .. "分"
        else
            str = str .. " 抓花×" .. tostring(tbl.zhongmaTai) .. ""
        end
    end
    if (nil ~= tbl.zhongdongTai) and (0 ~= tbl.zhongdongTai) then
        str = str .. " 中洞＋" .. tostring(tbl.zhongdongTai) .. "台"
    end
    if (nil ~= tbl.bianzhangTai) and (0 ~= tbl.bianzhangTai) then
        str = str .. " 边张＋" .. tostring(tbl.bianzhangTai) .. "台"
    end
    if (nil ~= tbl.chahua) and (0 ~= tbl.chahua) then
        str = str .. " 插花＋" .. tostring(tbl.chahua * zhangfen) .. "分"
    end
    if (nil ~= tbl.gangFan) and (0 ~= tbl.gangFan) then
        str = str .. " 暗杠+" .. tostring(tbl.gangFan * zhangfen) .. "分"
    end
    if (nil ~= tbl.yingzhuangTai) and (0 ~= tbl.yingzhuangTai) then
        str = str .. " 赢庄＋" .. tostring(tbl.yingzhuangTai) .. "台"
    end
    if (nil ~= tbl.angangTai) and (0 ~= tbl.angangTai) then
        str = str .. " 暗杠＋" .. tostring(tbl.angangTai) .. "台"
    end
    return str
end

function JunLiMahjongRoundEndPanel.GetTextDetails(tbl)
    local tmp = ""
    -- paixinghua = '{"hundui":"*4"}'
    -- gangScore = 0,
    --.mapaiNum = 0
    if tbl.paixinghua ~= nil then 
        local hutypes = this.SplitString(tbl.paixinghua,",")
        for k,v in pairs(hutypes) do
            local splTbl = this.SplitString(v,":")
            local name = this.ReplaceString(splTbl[1])
            local nameStr = this.ChangeStr(name)
            local score = this.ReplaceString(splTbl[2])
            tmp = tmp .. nameStr .. score .. "   "
        end
    end
    if tbl.gangScore ~= nil then 
        tmp = tmp .. "杠分:" .. tostring(tbl.gangScore) .. "   "
    end
    if tbl.mapaiNum ~= nil and tbl.mapaiNum ~= 0 then 
        tmp = tmp .. "中花x" .. tostring(tbl.mapaiNum) .. "   "
    end

    if tbl.wuguifanbei ~= nil and tbl.wuguifanbei == true then 
        tmp = tmp .. "无鬼翻倍" .. "   "
    end
    if tbl.qiangganghu ~= nil and tbl.qiangganghu == true then 
        tmp = tmp .. "抢杠胡" .. "   "
    end

    if nil ~= tbl.angang and tbl.angang ~= 0 then 
        tmp = tmp .. "暗杠x" .. tostring(tbl.angang) .. "   "
    end
    if nil ~= tbl.bugang and tbl.bugang ~= 0 then 
        tmp = tmp .. "明杠x" .. tostring(tbl.bugang) .. "   "
    end
    if nil ~= tbl.shougang and tbl.shougang ~= 0 then 
        tmp = tmp .. "收杠x" .. tostring(tbl.shougang) .. "   "
    end
    if nil ~= tbl.fanggang and tbl.fanggang ~= 0 then 
        tmp = tmp .. "放杠x" .. tostring(tbl.fanggang) .. "   "
    end

    if nil ~= tbl.jianshougang and tbl.jianshougang ~= 0 then 
        tmp = tmp .. "尖收杠x" .. tostring(tbl.jianshougang) .. "   "
    end
    if nil ~= tbl.jianfanggang and tbl.jianfanggang ~= 0 then 
        tmp = tmp .. "尖放杠x" .. tostring(tbl.jianfanggang) .. "   "
    end

    if nil ~= tbl.jian then 
        tmp = tmp .. tbl.jian
    end

    return tmp
end

function JunLiMahjongRoundEndPanel.ChangeStr(str)
    for k,v in pairs(huType) do
        if v.key == str then 
            return v.value
        end
    end
    return ""
end

function JunLiMahjongRoundEndPanel.SplitString(str,reps)
    local resultStrList = {}
    string.gsub(str,'[^'..reps..']+',function ( w )
        table.insert(resultStrList,w)
    end)
    return resultStrList
end

function JunLiMahjongRoundEndPanel.ReplaceString(str)
    if str == nil then 
        return ""
    end
    local tmp = string.gsub(str, "{", "")
    tmp = string.gsub(tmp, "}", "")
    tmp = string.gsub(tmp, '"', '')
    tmp = string.gsub(tmp, "*", "x")
    return tmp 
end

function JunLiMahjongRoundEndPanel.SetCards(imageTbl,dataTbl)
    -- tbl.playerData[index].card = {}
    -- tbl.playerData[index].card.angangCard = {}
    -- tbl.playerData[index].card.minggangCard = {}
    -- tbl.playerData[index].card.bugangCard = {}
    -- tbl.playerData[index].card.pengCard = {}
    -- tbl.playerData[index].card.handCard = {}
    local count = 0 
    for k,v in pairs(dataTbl.angangCard) do
        for i=1,3 do
            count = count + 1
            uiUtils.UpdatePokerSprite(999,imageTbl[count],uiUtils.MahjongCards)
            LuaHelper.SetActive(imageTbl[count],true)
        end
        count = count + 1
        local tmp = this.CheckIsGui(v)
        if tmp == true then 
            local imageGui = LuaHelper.FindComponent(imageTbl[count].transform, "Image", "Image") 
            LuaHelper.SetActive(imageGui,true)
        end
        uiUtils.UpdatePokerSprite(v,imageTbl[count],uiUtils.MahjongCards)
        LuaHelper.SetActive(imageTbl[count],true)
        count = count + 1
        LuaHelper.SetActive(imageTbl[count],false)
    end
    for k,v in pairs(dataTbl.minggangCard) do
        for i=1,3 do
            count = count + 1
            local tmp = this.CheckIsGui(v)
            if tmp == true then 
                local imageGui = LuaHelper.FindComponent(imageTbl[count].transform, "Image", "Image") 
                LuaHelper.SetActive(imageGui,true)
            end
            uiUtils.UpdatePokerSprite(v,imageTbl[count],uiUtils.MahjongCards)
            LuaHelper.SetActive(imageTbl[count],true)
        end
        count = count + 1
        uiUtils.UpdatePokerSprite(999,imageTbl[count],uiUtils.MahjongCards)
        LuaHelper.SetActive(imageTbl[count],true)

        count = count + 1
        LuaHelper.SetActive(imageTbl[count],false)
    end
    for k,v in pairs(dataTbl.bugangCard) do
        for i=1,4 do
            count = count + 1
            local tmp = this.CheckIsGui(v)
            if tmp == true then 
                local imageGui = LuaHelper.FindComponent(imageTbl[count].transform, "Image", "Image") 
                LuaHelper.SetActive(imageGui,true)
            end
            uiUtils.UpdatePokerSprite(v,imageTbl[count],uiUtils.MahjongCards)
            LuaHelper.SetActive(imageTbl[count],true)
        end

        count = count + 1
        LuaHelper.SetActive(imageTbl[count],false)
    end
    for k,v in pairs(dataTbl.pengCard) do
        local tmp = this.CheckIsBuGang(dataTbl.bugangCard,v)
        if tmp == false then 
            for i=1,3 do
                count = count + 1
                local tmp = this.CheckIsGui(v)
                if tmp == true then 
                    local imageGui = LuaHelper.FindComponent(imageTbl[count].transform, "Image", "Image") 
                    LuaHelper.SetActive(imageGui,true)
                end
                uiUtils.UpdatePokerSprite(v,imageTbl[count],uiUtils.MahjongCards)
                LuaHelper.SetActive(imageTbl[count],true)
            end
            count = count + 1
            LuaHelper.SetActive(imageTbl[count],false)
        end
    end
    for k, v in pairs(dataTbl.chiCard) do
        for i = 1, 3 do
            count = count + 1
            uiUtils.UpdatePokerSprite(v[i], imageTbl[count], uiUtils.MahjongCards)
            LuaHelper.SetActive(imageTbl[count], true)
        end
        count = count + 1
        LuaHelper.SetActive(imageTbl[count], false)
    end
    for k,v in pairs(dataTbl.handCard) do
        if v == 0 then 
            count = count + 1
            LuaHelper.SetActive(imageTbl[count],false)
        else
            count = count + 1
            local tmp = this.CheckIsGui(v)
            if tmp == true then 
                local imageGui = LuaHelper.FindComponent(imageTbl[count].transform, "Image", "Image") 
                LuaHelper.SetActive(imageGui,true)
            end
            uiUtils.UpdatePokerSprite(v,imageTbl[count],uiUtils.MahjongCards)
            LuaHelper.SetActive(imageTbl[count],true)
        end
    end
end

function JunLiMahjongRoundEndPanel.CheckIsBuGang(tbl,id)
    for k,v in pairs(tbl) do
        if v == id then 
            return true 
        end
    end
    return false
end

function JunLiMahjongRoundEndPanel.CheckIsGui(titleID)
    if nil == gameData.laizi then 
        return false
    end
    for k,v in pairs(gameData.laizi) do
        if v == titleID then 
            return true
        end
    end
    return false
end

function JunLiMahjongRoundEndPanel.CountdownTxt(readyTime)
    if nil ~= readyTimer then
        readyTimer:Stop();
        readyTimer = nil;
    end

    if (nil == readyTime) or(0 == readyTime) then
        txtNext.text = "准备游戏"
    else
        local index = readyTime
        txtNext.text = "准备游戏("..tostring(index)..")"
        local fun = function()
            if index <= 1 then
                readyTimer:Stop()
                readyTimer = nil
            end
            index = index - 1
            txtNext.text = "准备游戏(" .. tostring(index) .. ")"
        end
        readyTimer = Timer.New(fun,1,-1,false)
        readyTimer:Start()
    end
end

function JunLiMahjongRoundEndPanel.Callback_1221(msg)
    if msg.code == 1 then 
        if IsPanelActive("JunLiMahjongRoundEndPanel") then 
            Event.Brocast(GameEvent.CloseUI,"JunLiMahjongRoundEndPanel")
        end
    end
end

