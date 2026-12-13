---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 充值界面
---

require "Common.define"
local Event = require "events"
local userData = require "Common.UserData"
local luaAppConfig = require "Common.LuaAppConfig"
local netUtils = require "Util.NetUtils"
local json = require "cjson"
local cmd_1009 = require "Network.cmd.1009"
local cmd_1015 = require "Network.cmd.1015"
local cmd_1020 = require "Network.cmd.1020"

local cmd_1031 = require "Network.cmd.1031"
local cmd_1033 = require "Network.cmd.1033"


RechargePanel = {}
local this = RechargePanel

local transform
local gameObject
local luaBehaviour

local btnClose
local imageRechargeRecord

local btnZengSong
-- local btnZuanShi
-- local btnDuiHuan
local imageZengSong
-- local chongZhiView
-- local duiHuanView
-- local zengSongView
-- local btnHuoBi
-- local btnShiWu
-- local imageHuoBi
-- local imageShiWu
-- local huoBiView
-- local shiWuView
-- local btnExchangeFangKa
-- local btnExchangeJinBi
-- local btnExchangeNiuDou

-- local inputFangKaZuanShi
-- local inputJinBiZuanShi
-- local inputNiuDouZuanShi
-- local textFangKa
-- local textJinBi
-- local textNiuDou

local inputID
local inputNum
local btnZengSongHaoYou


local textKeFu1
local btnCopy1
local textKeFu2
local btnCopy2
local textKeFu3
local btnCopy3
local textKeFu4
local btnCopy4

local tblItems = nil
local curIndex = nil

--启动事件--
function RechargePanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()
    --logWarn("Init lua--->>"..gameObject.name)
end

function RechargePanel.OnEnableView()
    Event.AddListener(cmd_1009.cmd, this.Callback1009)
    Event.AddListener(cmd_1015.cmd, this.Callback1015)
    Event.AddListener(cmd_1020.cmd, this.Callback1020)
    Event.AddListener(cmd_1031.cmd, this.Callback1031)
    Event.AddListener(cmd_1033.cmd, this.Callback1033)
    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function RechargePanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function RechargePanel.OnDisableView()
    Event.RemoveListener(cmd_1009.cmd, this.Callback1009)
    Event.RemoveListener(cmd_1015.cmd, this.Callback1015)
    Event.RemoveListener(cmd_1020.cmd, this.Callback1020)
    Event.RemoveListener(cmd_1031.cmd, this.Callback1031)
    Event.RemoveListener(cmd_1033.cmd, this.Callback1033)
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function RechargePanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    btnClose= nil
    imageRechargeRecord= nil

    tblItems = nil
    -- curIndex = nil
    btnZengSong = nil
    -- btnZuanShi = nil
    -- btnDuiHuan = nil
    imageZengSong = nil
    -- chongZhiView = nil
    -- duiHuanView = nil
    -- zengSongView = nil
    -- btnHuoBi = nil
    -- btnShiWu = nil
    -- imageHuoBi = nil
    -- imageShiWu = nil
    -- huoBiView = nil
    -- shiWuView = nil
    -- btnExchangeFangKa = nil
    -- btnExchangeJinBi = nil
    -- btnExchangeNiuDou = nil

    -- inputFangKaZuanShi = nil
    -- inputJinBiZuanShi = nil
    -- inputNiuDouZuanShi = nil
    -- textFangKa = nil
    -- textJinBi = nil
    -- textNiuDou = nil

    textKeFu1 = nil 
    btnCopy1 = nil 
    textKeFu2 = nil 
    btnCopy2 = nil 
    textKeFu3 = nil 
    btnCopy3 = nil 
    textKeFu4 = nil 
    btnCopy4 = nil 

    inputID = nil
    inputNum = nil
    btnZengSongHaoYou = nil
end

--初始化面板--
function RechargePanel.InitPanel()
    UnityEditorLog("InitPanel  start")
    btnClose = LuaHelper.FindComponent(transform,"Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose
    UnityEditorLog("1")
    -- imageRechargeRecord =LuaHelper.FindComponent(transform,"Image_RechargeRecord","Image")
    -- listener = UIEventListener.Get(imageRechargeRecord.gameObject)
    -- listener.onClick = this.OnClickRechargeRecord
    UnityEditorLog("2")
    tblItems = {}
    for i = 1, 6 do
        local item = {}
        item.btn = LuaHelper.FindComponent(transform,string.format("ChongZhi/Button_Price%d",(i-1)),"Button")
        listener = UIEventListener.Get(item.btn.gameObject)
        listener.onClick = this.OnClickItem
        item.imagePrice = LuaHelper.FindComponent(transform,string.format("ChongZhi/Image_RoomCard%d",(i-1)),"Image")
        item.textMoney = LuaHelper.FindComponent(transform,string.format("ChongZhi/Button_Price%d/Text",(i-1)),"Text")
        item.textRoomCard = LuaHelper.FindComponent(transform,string.format("ChongZhi/Image_RoomCard%d/Text_Number",(i-1)),"Text")
        item.imageGold = LuaHelper.FindComponent(transform,string.format("ChongZhi/Image_RoomCard%d/Image_Gold",(i-1)),"Image")
        item.imageDiamond = LuaHelper.FindComponent(transform,string.format("ChongZhi/Image_RoomCard%d/Image_Diamond",(i-1)),"Image")
        table.insert(tblItems, item)
    end
    UnityEditorLog("3")
    -- imageZengSong = LuaHelper.FindComponent(transform,"Image_ZengSong","Image")

    -- inputID = LuaHelper.FindComponent(transform,"Image_ZengSong/InputField_ID","InputField")
    -- inputNum = LuaHelper.FindComponent(transform,"Image_ZengSong/InputField_Num","InputField")

    -- btnZengSongHaoYou = LuaHelper.FindComponent(transform,"Image_ZengSong/Button_ZengSongHaoYou","Button")
    -- listener = UIEventListener.Get(btnZengSongHaoYou.gameObject)
    -- listener.onClick = this.OnClickBtnZengSongHaoYou

    -- textDiamond = LuaHelper.FindComponent(transform,"Text_ZuanShiNum","Text")
    

    -- btnZengSong = LuaHelper.FindComponent(transform,"Button_ZengSong","Button")
    -- listener = UIEventListener.Get(btnZengSong.gameObject)
    -- listener.onClick = this.OnClickBtnZengSong

    -- btnZuanShi = LuaHelper.FindComponent(transform,"Button_ZuanShi","Button")
    -- listener = UIEventListener.Get(btnZuanShi.gameObject)
    -- listener.onClick = this.OnClickBtnZuanShi

    -- btnDuiHuan = LuaHelper.FindComponent(transform,"Button_DuiHuan","Button")
    -- listener = UIEventListener.Get(btnDuiHuan.gameObject)
    -- listener.onClick = this.OnClickBtnDuiHuan

    -- imageZengSong = LuaHelper.FindComponent(transform,"Image_ZengSong","Image")
    -- imageZuanShi = LuaHelper.FindComponent(transform,"Image_ZuanShi","Image")
    -- imageDuiHuan = LuaHelper.FindComponent(transform,"Image_DuiHuan","Image")

    -- chongZhiView = LuaHelper.FindRectTransform(transform,"ChongZhi")
    -- duiHuanView = LuaHelper.FindRectTransform(transform,"DuiHuan")
    -- zengSongView = LuaHelper.FindRectTransform(transform,"ZengSong")

    -- ------------------------duihuan--------------------------------------
    -- btnHuoBi = LuaHelper.FindComponent(duiHuanView,"Button_HuoBi","Button")
    -- listener = UIEventListener.Get(btnHuoBi.gameObject)
    -- listener.onClick = this.OnClickBtnHuoBi

    -- btnShiWu = LuaHelper.FindComponent(duiHuanView,"Button_ShiWu","Button")
    -- listener = UIEventListener.Get(btnShiWu.gameObject)
    -- listener.onClick = this.OnClickBtnShiWu

    -- imageHuoBi = LuaHelper.FindComponent(duiHuanView,"Image_HuoBi","Image")
    -- imageShiWu = LuaHelper.FindComponent(duiHuanView,"Image_ShiWu","Image")

    -- huoBiView = LuaHelper.FindRectTransform(duiHuanView,"HuoBi")
    -- shiWuView = LuaHelper.FindRectTransform(duiHuanView,"ShiWu")

    -- btnExchangeFangKa = LuaHelper.FindComponent(huoBiView,"Button_ExchangeFangKa","Button")
    -- listener = UIEventListener.Get(btnExchangeFangKa.gameObject)
    -- listener.onClick = this.OnClickBtnExchangeFangKa

    -- btnExchangeJinBi = LuaHelper.FindComponent(huoBiView,"Button_ExchangeJinBi","Button")
    -- listener = UIEventListener.Get(btnExchangeJinBi.gameObject)
    -- listener.onClick = this.OnClickBtnExchangeJinBi

    -- btnExchangeNiuDou = LuaHelper.FindComponent(huoBiView,"Button_ExchangeNiuDou","Button")
    -- listener = UIEventListener.Get(btnExchangeNiuDou.gameObject)
    -- listener.onClick = this.OnClickBtnExchangeNiuDou
    -- inputFangKaZuanShi = LuaHelper.FindComponent(huoBiView,"FangKa/InputField_ZuanShi","InputField")
    -- inputFangKaZuanShi.onValueChanged:AddListener(this.OnChangeEventFangKaZuanShi)
    -- -- listener = UIEventListener.Get(inputFangKaZuanShi.gameObject)
    -- -- listener.OnChangeEvent = this.OnChangeEventFangKaZuanShi

    -- inputJinBiZuanShi = LuaHelper.FindComponent(huoBiView,"JinBi/InputField_ZuanShi","InputField")
    -- inputJinBiZuanShi.onValueChanged:AddListener(this.OnChangeEventJinBiZuanShi)
    -- -- listener = UIEventListener.Get(inputJinBiZuanShi.gameObject)
    -- -- listener.OnChangeEvent = this.OnChangeEventJinBiZuanShi

    -- inputNiuDouZuanShi = LuaHelper.FindComponent(huoBiView,"NiuDou/InputField_ZuanShi","InputField")
    -- inputNiuDouZuanShi.onValueChanged:AddListener(this.OnChangeEventNiuDouZuanShi)
    -- -- listener = UIEventListener.Get(inputNiuDouZuanShi.gameObject)
    -- -- listener.OnChangeEvent = this.OnChangeEventNiuDouZuanShi

    -- textFangKa = LuaHelper.FindComponent(huoBiView,"FangKa/Image_TextFangKa/Text_TextFangKa","Text")

    -- textJinBi = LuaHelper.FindComponent(huoBiView,"JinBi/Image_TextJinBi/Text_TextJinBi","Text")

    -- textNiuDou = LuaHelper.FindComponent(huoBiView,"NiuDou/Image_TextNiuDou/Text_TextNiuDou","Text")
    -- -------------------------end----------------------------------------------

    -- --------------------------zengsong---------------------------------------

    -- inputID = LuaHelper.FindComponent(zengSongView,"InputField_ID","InputField")
    -- inputNum = LuaHelper.FindComponent(zengSongView,"InputField_Num","InputField")

    -- btnZengSongHaoYou = LuaHelper.FindComponent(zengSongView,"Button_ZengSongHaoYou","Button")
    -- listener = UIEventListener.Get(btnZengSongHaoYou.gameObject)
    -- listener.onClick = this.OnClickBtnZengSongHaoYou
    -------------------------end----------------------------------------------


    textKeFu1 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu1/Text_KeFu","Text")
    btnCopy1 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu1/Button_Copy","Button")
    listener = UIEventListener.Get(btnCopy1.gameObject)
    listener.onClick = this.OnClickBtnCopy1

    textKeFu2 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu2/Text_KeFu","Text")
    btnCopy2 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu2/Button_Copy","Button")
    listener = UIEventListener.Get(btnCopy2.gameObject)
    listener.onClick = this.OnClickBtnCopy2

    textKeFu3 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu3/Text_KeFu","Text")
    btnCopy3 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu3/Button_Copy","Button")
    listener = UIEventListener.Get(btnCopy3.gameObject)
    listener.onClick = this.OnClickBtnCopy3

    textKeFu4 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu4/Text_KeFu","Text")
    btnCopy4 = LuaHelper.FindComponent(transform,"KeFu/Image_KeFu4/Button_Copy","Button")
    listener = UIEventListener.Get(btnCopy4.gameObject)
    listener.onClick = this.OnClickBtnCopy4

    UnityEditorLog("InitPanel  end")
end

function RechargePanel.ShowViewByArgs(argTable)
    -- cmd_1009.request()
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    -- LuaHelper.SetActive(imageZengSong,false)
    -- LuaHelper.SetActive(imageZuanShi,true)
    -- LuaHelper.SetActive(imageDuiHuan,false)

    -- LuaHelper.SetActive(zengSongView,false)
    -- LuaHelper.SetActive(chongZhiView,true)
    -- LuaHelper.SetActive(duiHuanView,false)

    -- textDiamond.text = tostring(userData.Diamond)
    for i=1,6 do
        LuaHelper.SetActive(tblItems[i].btn, false)
        LuaHelper.SetActive(tblItems[i].imagePrice, false)
        LuaHelper.SetActive(tblItems[i].imageGold, false)
    end
    -- coroutine.start(this.Http_coroutine)
    local tbl = {
        [1] = {id = 1 , price = 3 , name = "房卡x1"},
        [2] = {id = 2 , price = 15 , name = "房卡x5"},
        [3] = {id = 3 , price = 30 , name = "房卡x10"},
        [4] = {id = 4 , price = 60 , name = "房卡x20"},
        [5] = {id = 5 , price = 150 , name = "房卡x50"},
        [6] = {id = 6 , price = 300 , name = "房卡x100"},
    }
    this.SetItems(tbl)
    textKeFu1.text = "CPH88001"
    textKeFu2.text = "CPH88006"
    textKeFu3.text = "CPH888003"
    textKeFu4.text = ""
end

function RechargePanel.Http_coroutine()
    local url = string.format("http://%s:7701/hall.goods.GoodsInfo.shtml",luaAppConfig.HallHost)
    -- local url = "http://192.168.1.11:7070/hall.goods.GoodsInfo.shtml"
    UnityEditorLog(url)
    local www = WWW(url)--,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        UnityEditorLog(www.error)
        UnityEditorLog("url error :"..url)
    else
        local msg = json.decode(www.text)
        UnityEditorLog(string.format("----msg---->:%s",getTableString(msg)))
        this.SetItems(msg)
    end
end

function RechargePanel.SetItems(msg)
    for i, v in ipairs(msg) do
        if tblItems[i] ~= nil then 
            tblItems[i].id = v.id
            -- tblItems[i].money = v.money
            -- tblItems[i].card = v.card
            tblItems[i].textMoney.text = string.format("%s元",tostring(v.price)) 
            tblItems[i].textRoomCard.text = v.name
            LuaHelper.SetActive(tblItems[i].btn, true)
            LuaHelper.SetActive(tblItems[i].imagePrice, true)
        end
    end
end

function RechargePanel.Callback1015(msg)
    -- textDiamond.text = tostring(msg.diamond)
end

function RechargePanel.CheckAllNum(str)
    if str == "" then 
        return nil 
    end

    local n = tonumber(str)
    if n then
        -- n就是得到数字
        return n
    else
        -- 转数字失败,不是数字, 这时n == nil
        return nil 
    end
end

function RechargePanel.OnClickBtnZengSongHaoYou(go)
    print("OnClickBtnZengSongHaoYou")
    local num = this.CheckAllNum(inputNum.text)
    local id = this.CheckAllNum(inputID.text)
    if id == nil or num == nil then 
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="输入非法"})
        return 
    else
        cmd_1033.request(num,id)
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=3, cmd = cmd_1033})
    end
end

function RechargePanel.OnClickBtnExchangeFangKa(go)
    if inputFangKaZuanShi.text == "" then 
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="输入错误"})
        return
    end
    if tonumber(inputFangKaZuanShi.text) <= userData.Diamond then 
        cmd_1031.request(1,tonumber(textFangKa.text))
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=5, cmd = cmd_1031})
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="房卡不足"})
    end
end

function RechargePanel.OnClickBtnExchangeJinBi(go)
    if inputJinBiZuanShi.text == "" then 
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="输入错误"})
        return
    end
    if tonumber(inputJinBiZuanShi.text) <= userData.Diamond then 
        cmd_1031.request(2,tonumber(textJinBi.text))
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=5, cmd = cmd_1031})
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="房卡不足"})
    end
end

function RechargePanel.OnClickBtnExchangeNiuDou(go)
    if inputNiuDouZuanShi.text == "" then 
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="输入错误"})
        return
    end
    if tonumber(inputNiuDouZuanShi.text) <= userData.Diamond then 
        cmd_1031.request(3,tonumber(textNiuDou.text))
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=5, cmd = cmd_1031})
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="房卡不足"})
    end
end

function RechargePanel.OnClickBtnShiWu(go)
    LuaHelper.SetActive(imageHuoBi,false)
    LuaHelper.SetActive(imageShiWu,true)

    LuaHelper.SetActive(huoBiView,false)
    LuaHelper.SetActive(shiWuView,true)
end

function RechargePanel.OnClickBtnHuoBi(go)
    LuaHelper.SetActive(imageHuoBi,true)
    LuaHelper.SetActive(imageShiWu,false)

    LuaHelper.SetActive(huoBiView,true)
    this.ResetInPut()
    LuaHelper.SetActive(shiWuView,false)
end

function RechargePanel.OnClickBtnZengSong(go)
    LuaHelper.SetActive(imageZengSong,true)
    -- LuaHelper.SetActive(imageZuanShi,false)
    -- LuaHelper.SetActive(imageDuiHuan,false)

    -- LuaHelper.SetActive(zengSongView,true)
    -- LuaHelper.SetActive(chongZhiView,false)
    -- LuaHelper.SetActive(duiHuanView,false)
    
end
function RechargePanel.OnClickBtnZuanShi(go)
    LuaHelper.SetActive(imageZengSong,false)
    LuaHelper.SetActive(imageZuanShi,true)
    LuaHelper.SetActive(imageDuiHuan,false)

    LuaHelper.SetActive(zengSongView,false)
    LuaHelper.SetActive(chongZhiView,true)
    LuaHelper.SetActive(duiHuanView,false)
    
end
function RechargePanel.OnClickBtnDuiHuan(go)
    LuaHelper.SetActive(imageZengSong,false)
    LuaHelper.SetActive(imageZuanShi,false)
    LuaHelper.SetActive(imageDuiHuan,true)

    LuaHelper.SetActive(zengSongView,false)
    LuaHelper.SetActive(chongZhiView,false)
    LuaHelper.SetActive(duiHuanView,true)
    this.ResetInPut()
    
end

function RechargePanel.OnClickClose(go)
    Event.Brocast(GameEvent.CloseUI,"RechargePanel")
end

function RechargePanel.OnClickRechargeRecord(go)
    -- Event.Brocast(GameEvent.ShowUI,"RechargeRecordPanel")
end

function RechargePanel.OnClickItem(go)
    local index = tonumber(string.sub(go.name, -1))
    if nil ~= index then
        curIndex = index+1
        -- cmd_1020.request(1, tblItems[(index+1)].typeId)
        -- local url = string.format("http://%s:7701/yinsheng_alipay?goodsId=%s&userId=%s",luaAppConfig.HallHost,tblItems[curIndex].id,userData.ID)
        -- UnityEditorLog(url)
        -- Application.OpenURL(url)
    else
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content="数据异常"})
    end
end

function RechargePanel.Callback1009(msg)
    for i, v in ipairs(msg) do
        tblItems[i].typeId = v.typeId
        tblItems[i].money = v.money
        tblItems[i].card = v.card
        tblItems[i].textMoney.text = string.format("%d元",v.money)
        tblItems[i].textRoomCard.text = string.format("%d张",v.card)
        LuaHelper.SetActive(tblItems[i].btn, true)
        LuaHelper.SetActive(tblItems[i].imagePrice, true)
    end
end

function RechargePanel.Callback1020(msg)
    local tableHelper = require "Util.TableHelper"
    print(string.format("cmd:%s,msg:%s","Callback1020",tableHelper.table_2_str(msg)))
    if msg.code == 0 then
        local urlParam = string.format("app_id=%s&client_ip=%s&money=%s&out_trade_no=%s&partner_id=%s&qn=%s&subject=%s&wap_type=%s",
        luaAppConfig.RechargeAppId,
        --networkMgr:GetIP(),
        msg.ip,
        (tblItems[curIndex].money*100),
        msg.orderId,
        luaAppConfig.RechargePartnerId,
        "zyap4548_57313_100",
        netUtils.urlEncode(string.format("%d元购买%d张",tblItems[curIndex].money,tblItems[curIndex].card)),
        "1")
        print("urlParam:"..urlParam)
        local signRes = string.format("%s&key=%s",urlParam,luaAppConfig.RechargeKey)
        print("signRes:"..signRes)
        local sign = Util.md5(signRes)
        print("sign:"..sign)
        local url = string.format("http://pay.cxsh2017.cn:8000/createOrder.e?%s&sign=%s",urlParam,string.upper(sign))
        print("url:"..url)
        Application.OpenURL(url)
    end
end
function RechargePanel.Callback1031(msg)

end
function RechargePanel.Callback1033(msg)

end

function RechargePanel.ResetInPut()
    inputFangKaZuanShi.text = ""
    inputJinBiZuanShi.text = ""
    inputNiuDouZuanShi.text = ""
    textFangKa.text = "0"
    textJinBi.text = "0"
    textNiuDou.text = "0"
end

function RechargePanel.OnChangeEventFangKaZuanShi()
    if inputFangKaZuanShi.text == "" then 
        textFangKa.text = "0"
    else
        textFangKa.text =  tostring(math.modf(tonumber(inputFangKaZuanShi.text) / 5))
    end
end

function RechargePanel.OnChangeEventJinBiZuanShi()
    if inputJinBiZuanShi.text == "" then 
        textJinBi.text = "0"
    else
        textJinBi.text =  tostring(tonumber(inputJinBiZuanShi.text) * 1000 )
    end
end

function RechargePanel.OnChangeEventNiuDouZuanShi()
    if inputNiuDouZuanShi.text == "" then 
        textNiuDou.text = "0"
    else
        textNiuDou.text =  tostring(tonumber(inputNiuDouZuanShi.text) * 1000 )
    end
end



function RechargePanel.OnClickBtnCopy1(go)
    LuaHelper.OnCopy(textKeFu1.text)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "复制成功"})
end

function RechargePanel.OnClickBtnCopy2(go)
    LuaHelper.OnCopy(textKeFu2.text)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "复制成功"})
end

function RechargePanel.OnClickBtnCopy3(go)
    LuaHelper.OnCopy(textKeFu3.text)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "复制成功"})
end

function RechargePanel.OnClickBtnCopy4(go)
    LuaHelper.OnCopy(textKeFu4.text)  -- OnCopy 只接受1个参数(文本)
    Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "复制成功"})
end