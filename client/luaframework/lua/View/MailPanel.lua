---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 邮件界面
---
require "Common.define"
local Event = require "events"
local cmd_1013 = require "Network.cmd.1013"
local cmd_1023 = require "Network.cmd.1023"
local cmd_1025 = require "Network.cmd.1025"



MailPanel = {}
local this = MailPanel

local transform
local gameObject
local luaBehaviour

local transMail
local btnClose
local transMailsRoot
local Mail1

local transDetail
local imageDetailBg
local textDetailTitle
local textDetailTime
local textDetailTerm
local textDetailContent
local imageDetailAccessory
local textDetailRoomCard
local imageDetailRoomCard
local textDetailDiamond
local imageDetailDiamond
local textDetailGold
local imageDetailGold
local textDetailHuaFei
local imageDetailHuaFei
local textDetailHongBao
local imageDetailHongBao
local textDetailShouJi
local imageDetailShouJi
local btnReceive
local imageReceive
local transPhone
local inputPhone
local btnSure

local tblMails
local mailIndex


local receive
local mailId

local tblReward

--启动事件--
function MailPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    tblReward = {
        huafei = 0,
        diamond = 0,
        hongbao = 0,
        rongyaoten = 0,
    }

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function MailPanel.OnEnableView()
    --logWarn("OnEnableView lua--->>"..gameObject.name)
    Event.AddListener(cmd_1013.cmd, this.Callback1013)
    Event.AddListener(cmd_1023.cmd, this.Callback1023)
    Event.AddListener(cmd_1025.cmd, this.Callback1025)

end

function MailPanel.Start()
    --logWarn("Start lua--->>"..gameObject.name)
end

function MailPanel.OnDisableView()
    --logWarn("OnDisableView lua--->>"..gameObject.name)
    Event.RemoveListener(cmd_1013.cmd, this.Callback1013)
    Event.RemoveListener(cmd_1023.cmd, this.Callback1023)
    Event.RemoveListener(cmd_1025.cmd, this.Callback1025)
end

function MailPanel.OnDestroy()
    transform = nil
    gameObject = nil
    luaBehaviour = nil
    transMail = nil
    btnClose = nil
    transMailsRoot = nil
    Mail1 = nil
    transDetail = nil
    textDetailTitle = nil
    textDetailTime = nil
    textDetailTerm = nil 
    textDetailContent = nil
    imageDetailAccessory = nil
    textDetailRoomCard = nil
    imageDetailRoomCard = nil
    textDetailDiamond = nil
    imageDetailDiamond = nil
    textDetailGold = nil
    imageDetailGold = nil
    textDetailHuaFei = nil 
    imageDetailHuaFei = nil 
    textDetailHongBao = nil 
    imageDetailHongBao = nil 
    textDetailShouJi = nil 
    imageDetailShouJi = nil 
    btnReceive = nil 
    imageReceive = nil 
    transPhone = nil 
    inputPhone = nil 
    btnSure = nil 

    tblMails = nil
    mailIndex = nil

    receive = nil 
    mailId = nil 
    tblReward = nil 
end

--初始化面板--
function MailPanel.InitPanel()

    btnClose =  LuaHelper.FindComponent(transform,"MailsPanel/Button_Close","Button")
    local listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickClose

    transMail = LuaHelper.FindRectTransform(transform,"MailsPanel")
    transMailsRoot = LuaHelper.FindRectTransform(transform,"MailsPanel/ScrollRectPanel/GridLayoutPanel")
    Mail1 = LuaHelper.FindRectTransform(transMailsRoot,"Image_Mail1")

    transDetail = LuaHelper.FindRectTransform(transform,"MailDetailsPanel")
    imageDetailBg = LuaHelper.FindComponent(transDetail,"Image_BlackBG","Image")
    listener = UIEventListener.Get(imageDetailBg.gameObject)
    listener.onClick = this.OnClickDetailBg
    textDetailTitle = LuaHelper.FindComponent(transDetail,"Text_Title","Text")

    textDetailTime = LuaHelper.FindComponent(transDetail,"Text_Time","Text")
    textDetailTerm = LuaHelper.FindComponent(transDetail,"Text_Term","Text")

    textDetailContent = LuaHelper.FindComponent(transDetail,"Text_Content","Text")
    imageDetailAccessory = LuaHelper.FindComponent(transDetail,"Image_Accessory","Image")
    -- textDetailRoomCard = LuaHelper.FindComponent(transDetail,"Text_RoomCard","Text")
    -- imageDetailRoomCard = LuaHelper.FindComponent(transDetail,"Image_RoomCard","Image")
    textDetailDiamond = LuaHelper.FindComponent(transDetail,"Text_Diamond","Text")
    imageDetailDiamond = LuaHelper.FindComponent(transDetail,"Image_Diamond","Image")
    -- textDetailGold = LuaHelper.FindComponent(transDetail,"Text_Gold","Text")
    -- imageDetailGold = LuaHelper.FindComponent(transDetail,"Image_Gold","Image")
    textDetailHuaFei = LuaHelper.FindComponent(transDetail,"Text_HuaFei","Text")
    imageDetailHuaFei = LuaHelper.FindComponent(transDetail,"Image_HuaFei","Image")

    textDetailHongBao = LuaHelper.FindComponent(transDetail,"Text_HongBao","Text")
    imageDetailHongBao = LuaHelper.FindComponent(transDetail,"Image_HongBao","Image")

    textDetailShouJi = LuaHelper.FindComponent(transDetail,"Text_ShouJi","Text")
    imageDetailShouJi = LuaHelper.FindComponent(transDetail,"Image_ShouJi","Image")

    btnReceive = LuaHelper.FindComponent(transDetail,"Button_Receive","Button")
    listener = UIEventListener.Get(btnReceive.gameObject)
    listener.onClick = this.OnClickReceive
    imageReceive = LuaHelper.FindComponent(transDetail,"Image_Receive","Image")

    transPhone = LuaHelper.FindRectTransform(transform,"PhonePanel")
    inputPhone = LuaHelper.FindComponent(transPhone,"InputField_Phone","InputField")
    btnSure = LuaHelper.FindComponent(transPhone,"Button_Sure","Button")
    listener = UIEventListener.Get(btnSure.gameObject)
    listener.onClick = this.OnClickSure
    
end

function MailPanel.ShowViewByArgs(argTable)
    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    cmd_1013.request()
end

function MailPanel.CheckPhoneNum(str)
    return string.match(str,"[1][3,4,5,7,8]%d%d%d%d%d%d%d%d%d") == str
end

function MailPanel.OnClickSure(go)
    if this.CheckPhoneNum(inputPhone.text) == true then 
        cmd_1023.request(mailId,inputPhone.text)
        Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=5, cmd = cmd_1023})
    else
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="手机号非法"})
    end
end

function MailPanel.OnClickClose(go)
    cmd_1025.request()
    Event.Brocast(GameEvent.CloseUI, "MailPanel")
end

function MailPanel.OnClickReceive(go)
    if receive ~= nil then 
        if receive == 21 then 
            --show phone panel 
            LuaHelper.SetActive(transPhone,true)
        else
            if mailId ~= nil then 
                cmd_1023.request(mailId)
                Event.Brocast(GameEvent.ShowUI,"WaitingPanel",{time=5, cmd = cmd_1023})
            end
        end
    end
end

function MailPanel.OnClickMail(go)
    mailIndex = tonumber(go.name)
    if nil ~= mailIndex then
        local mail = tblMails[mailIndex]
        if nil ~= mail then
            mailId = mail.id
            this.UpdateInfo(mail)
            LuaHelper.SetActive(transMail,false)
            LuaHelper.SetActive(transDetail,true)

            -- if #mail.annex > 0 and mail.receive == 1 then
            --     cmd_1023.request(mail.id)
            -- end
        end
    end
end

function MailPanel.OnClickDetailBg(go)
    LuaHelper.SetActive(transMail,true)
    LuaHelper.SetActive(transDetail,false)
    LuaHelper.SetActive(transPhone,false)
end

function MailPanel.UpdateInfo(msg)
    textDetailTitle.text = msg.title
    textDetailContent.text = msg.content
    textDetailTime.text = msg.time
    textDetailTerm.text = string.format("失效日期：%s",tostring(msg.term))
    tblReward.huafei = 0
    tblReward.diamond = 0
    tblReward.hongbao = 0
    tblReward.rongyaoten = 0
    if nil ~= msg.annex and next(msg.annex) ~= nil then 
        if msg.annex.diamond ~= 0 then 
            receive = 0 
            LuaHelper.SetActive(imageDetailDiamond,true)
            LuaHelper.SetActive(textDetailDiamond,true)
            tblReward.diamond = msg.annex.diamond
            textDetailDiamond.text = tostring(msg.annex.diamond)
        else
            LuaHelper.SetActive(imageDetailDiamond,false)
            LuaHelper.SetActive(textDetailDiamond,false)
        end
        if msg.annex.huafei ~= 0 then 
            receive = 21
            LuaHelper.SetActive(imageDetailHuaFei,true)
            LuaHelper.SetActive(textDetailHuaFei,true)
            tblReward.huafei = msg.annex.huafei
            textDetailHuaFei.text = string.format("%s元",tostring(msg.annex.huafei))
        else
            LuaHelper.SetActive(imageDetailHuaFei,false)
            LuaHelper.SetActive(textDetailHuaFei,false)
        end
        
        
        if msg.annex.hongbao ~= 0 then 
            receive = 31
            LuaHelper.SetActive(imageDetailHongBao,true)
            LuaHelper.SetActive(textDetailHongBao,true)
            tblReward.hongbao = msg.annex.hongbao
            textDetailHongBao.text = string.format("%s元",tostring(msg.annex.hongbao))
        else
            LuaHelper.SetActive(imageDetailHongBao,false)
            LuaHelper.SetActive(textDetailHongBao,false)
        end

        if msg.annex.rongyaoten ~= 0 then 
            receive = 2199
            LuaHelper.SetActive(imageDetailShouJi,true)
            LuaHelper.SetActive(textDetailShouJi,true)
            tblReward.rongyaoten = msg.annex.rongyaoten
            textDetailShouJi.text = string.format("%s",tostring(msg.annex.rongyaoten))
        else
            LuaHelper.SetActive(imageDetailShouJi,false)
            LuaHelper.SetActive(textDetailShouJi,false)
        end

        if msg.receive == 0 then
            --0-未领取
            LuaHelper.SetActive(imageDetailAccessory, true)
            LuaHelper.SetActive(btnReceive,true)
            LuaHelper.SetActive(imageReceive,false)
        else
            LuaHelper.SetActive(imageDetailAccessory, false)
            LuaHelper.SetActive(btnReceive,false)
            LuaHelper.SetActive(imageReceive,true)
        end
    else
        receive = nil 
        LuaHelper.SetActive(imageDetailAccessory, false)
        LuaHelper.SetActive(btnReceive,false)
        LuaHelper.SetActive(imageReceive,false)

        LuaHelper.SetActive(imageDetailDiamond,false)
        LuaHelper.SetActive(textDetailDiamond,false)
        LuaHelper.SetActive(imageDetailHuaFei,false)
        LuaHelper.SetActive(textDetailHuaFei,false)

        LuaHelper.SetActive(textDetailHongBao,false)
        LuaHelper.SetActive(imageDetailHongBao,false)
        LuaHelper.SetActive(textDetailShouJi,false)
        LuaHelper.SetActive(imageDetailShouJi,false)
    end

    -- for i, v in pairs(msg.annex) do
    --     if v.id == 1 then
    --         LuaHelper.SetActive(imageDetailRoomCard,true)
    --         LuaHelper.SetActive(textDetailRoomCard,true)
    --         textDetailRoomCard.text =v.count
    --     elseif v.id == 2 then
    --         LuaHelper.SetActive(imageDetailGold,true)
    --         LuaHelper.SetActive(textDetailGold,true)
    --         textDetailGold.text = v.count
    --     elseif v.id == 3 then
    --         LuaHelper.SetActive(imageDetailDiamond,true)
    --         LuaHelper.SetActive(textDetailDiamond,true)
    --         textDetailDiamond.text = v.count
    --     end
    -- end
end

function MailPanel.Callback1013(msg)
    print(string.format("----s2c---->  1013msg:%s",getTableString(msg)))
    if msg.code == 0 then
        if #msg.items > 0 then
            tblMails = {}
            for i, v in ipairs(msg.items) do
                local mail = {}
                mail.transform = LuaHelper.CloneRectTransform(Mail1,transMailsRoot)
                mail.transform.name = tostring(i)
                local listener = UIEventListener.Get(mail.transform.gameObject)
                listener.onClick = this.OnClickMail
                mail.textMailTitle = LuaHelper.FindComponent(mail.transform, "Text_MailTitle", "Text")
                mail.textMailTime = LuaHelper.FindComponent(mail.transform, "Text_MailTime", "Text")
                mail.textMailContent = LuaHelper.FindComponent(mail.transform, "Text_MailContent", "Text")
                mail.imageAccessory = LuaHelper.FindComponent(mail.transform, "Image_Accessory", "Image")
                mail.id = v.id
                mail.title = v.title
                mail.content = v.content
                mail.status = v.status
                mail.receive = v.receive
                mail.time = v.times
                mail.term = v.term
                if v.annex ~= nil then 
                    mail.annex = {}
                    mail.annex.diamond = v.annex.diamond
                    mail.annex.huafei = v.annex.huafei
                    mail.annex.hongbao = v.annex.hongbao
                    mail.annex.rongyaoten = v.annex.rongyaoten
                end
                
                -- for i1, v1 in ipairs(v.annex) do
                --     local annexItem = {}
                --     annexItem.id = v1.id
                --     annexItem.count = v1.count
                --     table.insert(mail.annex,annexItem)
                -- end
                table.insert(tblMails,mail)

                mail.textMailTitle.text = mail.title
                mail.textMailTime.text = mail.time
                mail.textMailContent.text = mail.content
                if mail.annex ~= nil and mail.receive == 0 then
                    LuaHelper.SetActive(mail.imageAccessory,true)
                else
                    LuaHelper.SetActive(mail.imageAccessory,false)
                end
                LuaHelper.SetActive(mail.transform, true)
            end
        end
    end
end

function MailPanel.Callback1023(msg)
    print(string.format("----s2c---->  1023msg:%s",getTableString(msg)))
    LuaHelper.SetActive(transPhone,false)
    if msg.code == 0 then
        -- mailOne.receive =0
        tblMails[mailIndex].receive = 1
        this.UpdateInfo(tblMails[mailIndex])
        LuaHelper.SetActive(transMail,false)
        LuaHelper.SetActive(transDetail,true)
        if tblReward ~= nil  then 
            if not IsPanelActive("RewardSharePanel") then 
                Event.Brocast(GameEvent.ShowUI,"RewardSharePanel",tblReward)
            end
            if IsPanelActive("MailPanel") then 
                Event.Brocast(GameEvent.CloseUI,"MailPanel")
            end
        end
    end
end
function MailPanel.Callback1025(msg)

end

