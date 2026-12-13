

require "Logic.Object.BaseGObject"
require "Common.define"
local uiUtils = require "Util.UiUtils"
local Event = require "events"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"
local junLiMahjongData = require "Logic.JunLiMahjong.JunLiMahjongData"
local mjUtils = require "Logic.JunLiMahjong.JunLiMahjongUtils"
local localDataUtils =  require "Util.LocalDataUtils"


JunLiMahjongPlayer = class(BaseGObject) 

function JunLiMahjongPlayer:InitUi(trans)
    self.trans = trans 
    self.rawImageHead = LuaHelper.FindComponent(self.trans, "Image_Head", "RawImage")
    --local listener = UIEventListener.Get(self.rawImageHead.gameObject)
    --listener.onClick = self.ShowPlayerInfo

    self.textName = LuaHelper.FindComponent(self.trans, "Text_Name", "Text") 
    self.textScore = LuaHelper.FindComponent(self.trans, "Text_Score", "Text") 
    self.imageReady = LuaHelper.FindComponent(self.trans, "Image_Ready", "Image") 
    self.imageZhuang = LuaHelper.FindComponent(self.trans, "Image_Zhuang", "Image") 
    self.textZhuang = LuaHelper.FindComponent(self.trans, "Image_Zhuang/Text_Zhuang", "Text")
    self.imageDisconnectBg = LuaHelper.FindComponent(self.trans, "Image_Disconnect_Bg", "Image")

    self.textChatWords = LuaHelper.FindComponent(self.trans, "Text_ChatWords", "Text") 
    self.imageTalking = LuaHelper.FindComponent(self.trans, "Image_Talking", "Image") 
    self.animFace = LuaHelper.FindComponent(self.trans,"Image_Face","AnimTools") 
    self.animEffectHu = LuaHelper.FindComponent(self.trans,"Image_EffectHu","AnimTools") 
    self.animEffectFangPao = LuaHelper.FindComponent(self.trans,"Image_EffectFangPao","AnimTools")
    self.animEffectPeng = LuaHelper.FindComponent(self.trans,"Image_EffectPeng","AnimTools")
    self.animEffectGang = LuaHelper.FindComponent(self.trans,"Image_EffectGang","AnimTools") 
    self.animEffectBuHua = LuaHelper.FindComponent(self.trans,"Image_EffectBuHua","AnimTools")
    self.animEffectChi = LuaHelper.FindComponent(self.trans,"Image_EffectChi","AnimTools")

    self.imageCountDown = LuaHelper.FindComponent(self.trans, "Image_CountDowm", "Image")
    self.textChaHua = LuaHelper.FindComponent(self.trans, "Text_ChaHua", "Text")
    self.imageTing = LuaHelper.FindComponent(self.trans, "Image_Ting", "Image")
    self.imageTrusteeship = LuaHelper.FindComponent(self.trans, "Image_Trusteeship", "Image")

end

function JunLiMahjongPlayer:InitData(tbl)
    -- { SeatId , NickName , UserId , Icon , Status  , Sex  ,Score  ,OnlineStatus }
    self.userId = tbl.UserId
    self.seatS = tbl.SeatId
    self.nickName = tbl.NickName

    self.headIcon = tbl.Icon
    if tbl.Status == 1 then 
        self.readyStatus = true
    else
        self.readyStatus = false
    end
    self.sex = tbl.Sex
    self.score = tbl.Score
    self.onlineStatus = tbl.OnlineStatus
    -- longitude
    -- latitude
    self.longitude = tbl.longitude
    self.latitude = tbl.latitude
    self.ip = tbl.ip
    self.chahua = tbl.chahua
    self.tingpai = tbl.tingpai
    self.lianzhuangTimes = tbl.lianzhuangTimes
    self.trusteeship = tbl.trusteeship

    self.ChatType = 1

    self.isZhuang = false

    self.countTimer = nil
end

function JunLiMahjongPlayer:Unload()
    self.trans = nil
    
    self.rawImageHead = nil 
    self.textName = nil 
    self.textScore = nil 
    self.imageReady = nil 
    self.imageZhuang = nil 
    self.textZhuang = nil
    self.imageDisconnectBg = nil
    self.textChatWords = nil 
    self.imageTalking = nil 
    self.animFace = nil 
    self.animEffectHu = nil 
    self.animEffectPeng = nil 
    self.animEffectGang = nil
    self.animEffectBuHua = nil
    self.animEffectChi = nil
    self.imageCountDown = nil
    self.textChaHua = nil
    self.imageTing = nil

    self.userId = nil 
    self.seatS = nil 
    self.nickName = nil 
    self.headIcon = nil 
    self.readyStatus = nil 
    self.sex = nil 
    self.score = nil 
    self.onlineStatus = nil 

    self.ChatType = nil

    self.isZhuang = nil 

    self.countTimer = nil

    self.naozhong1 = nil 

    self.naozhong2 = nil

end

function JunLiMahjongPlayer:SetNoBody()
    self.userId = nil
    self:HideHuType()
    LuaHelper.SetActive(self.trans, false)
end

function JunLiMahjongPlayer:SetJoin()
    self.textName.text = self.nickName
    self.textScore.text = tostring(self.score)
    uiUtils.UpdateRawHead(self.headIcon,self.rawImageHead)
    if self.onlineStatus == 0 then 
        self:ReConnect()
    else
        self:LostConnect()
    end
    self:UpDateReadyInfo()
    self:ShowChaHua()
    self:ShowTing()
    self:ShowTrusteeship()
    LuaHelper.SetActive(self.trans, true)
end

function JunLiMahjongPlayer:SetZhuang()
    LuaHelper.SetActive(self.imageZhuang, self.isZhuang)
    if (nil == self.lianzhuangTimes) or (0 == self.lianzhuangTimes) then
        self.lianzhuangTimes = 1
    end
    if self.lianzhuangTimes <= 1 then
        self.textZhuang.text = ""
    else
        self.textZhuang.text = tostring(self.lianzhuangTimes - 1)
    end
end

function JunLiMahjongPlayer:SetLianzhuangTimes(arg) -- arg：为空连庄归零  不为空连庄加一
    if nil == arg then
        self.lianzhuangTimes = 0
    else
        if nil ~= self.lianzhuangTimes then
            self.lianzhuangTimes = self.lianzhuangTimes + 1
        end
    end
end

function JunLiMahjongPlayer:ReConnect()
    LuaHelper.SetActive(self.imageDisconnectBg,false)
end

function JunLiMahjongPlayer:LostConnect()
    LuaHelper.SetActive(self.imageDisconnectBg,true)
end

function JunLiMahjongPlayer:UpDateReadyInfo(bo)
    if bo ~= nil then 
        self.readyStatus = bo
        LuaHelper.SetActive(self.imageReady,bo)
    else
        LuaHelper.SetActive(self.imageReady,self.readyStatus)
    end
end

function JunLiMahjongPlayer:UpDateScore()
    self.textScore.text = tostring(self.score)
end

function JunLiMahjongPlayer:ShowChatWord()
    -- UnityEditorLog("JunLiMahjongPlayer:ShowChatWord()_聊天 self.ChatType:"..tostring(self.ChatType))
    
    if (self.ChatType == 6) or (self.ChatType == 1) or (self.ChatType == 2) then
        LuaHelper.SetActive(self.textChatWords, true) 
        local timer = Timer.New(function() LuaHelper.SetActive(self.textChatWords,false)  end, 2, 1, false) 
        timer:Start() 
    elseif (self.ChatType == 3) then
        --LuaHelper.SetActive(self.animFace, true) 
        --local timer = Timer.New(function() LuaHelper.SetActive(self.animFace,false)  end, 2, 1, false) 
        --timer:Start() 

    elseif (self.ChatType == 4) then
        LuaHelper.SetActive(self.imageTalking, true) 
        -- local timer = Timer.New(function() LuaHelper.SetActive(self.imageTalking,false)  end, 2, 1, false) 
        -- timer:Start() 
    end
end

function JunLiMahjongPlayer:ShowChaHua(chahua)--为空只刷新 ，非空赋值刷新
    if nil ~= chahua then
        self.chahua = chahua
    end
    if 2 == self.chahua then
        LuaHelper.SetActive(self.textChaHua,true)
    else
        LuaHelper.SetActive(self.textChaHua,false)
    end
end

function JunLiMahjongPlayer:ShowTrusteeship(trusteeship)--是否显示托管 ，为空只刷新
    if nil ~= trusteeship then
        self.trusteeship = trusteeship
    end
    if self.trusteeship then
        LuaHelper.SetActive(self.imageTrusteeship,true)
    else
        LuaHelper.SetActive(self.imageTrusteeship,false)
    end
end

function JunLiMahjongPlayer:ShowTing(tingpai)
    --self.tingpai = (nil == tingpai) and false or tingpai
    if nil ~= tingpai then
        self.tingpai = tingpai
    end
    LuaHelper.SetActive(self.imageTing, self.tingpai)
end

function JunLiMahjongPlayer:PlaySound(id)

    if not self.sex then 
        return
    end
    local sexId = self.sex
    if self.sex == 0 then
        --男
        sexId = sexId + 2
    elseif self.sex == 1 then
        --女
    end
    local soundId = 0

    local languageVal = localDataUtils.GetJunLiMahjongLanguage()
    if languageVal == 1 then
        sexId = sexId + 2
    end


    if id == 1 then 
        --gang
        soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,2))
        self:Effect(id)
    elseif id == 2 then 
        --hu
        soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,3))
        self:Effect(id)
    elseif id == 3 then 
        --peng 
        soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,1))
        self:Effect(id)
    elseif id == 4 then
        --buhua
        soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,5))
        self:Effect(id)
    elseif id == 5 then
        --chi
        soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,4))
        self:Effect(id)
    elseif id == 6 then
        --zimo
        soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,6))
        self:Effect(id)
    elseif id == 7 then
        --dianpao
        --soundId = tonumber(string.format("%d%d%d%d%d",2,sexId,3,0,7))
        self:Effect(id)
    else
        local num = mjUtils.ConversionValue(id)
        soundId = tonumber(string.format("%d%d%d%d",2,sexId,2,num))
    end
    UnityEditorLog("soundId-->>:" .. tostring(soundId))
    Event.Brocast(GameEvent.PlaySFX,soundId)
end

function JunLiMahjongPlayer:Effect(EffectId)
    -- UnityEditorLog("JunLiMahjongPlayer:Effect(EffectId)1"..tostring(EffectId))
    if EffectId == 1 then
        LuaHelper.SetActive(self.animEffectGang,true)
        self.animEffectGang:PlayAnim("atlas/mahjongeffectgang",
            "gang-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectGang,false)
            end)
    elseif EffectId == 2 then
        LuaHelper.SetActive(self.animEffectHu,true)
        self.animEffectHu:PlayAnim("atlas/mahjongeffecthu",
            "hu-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectHu,false)
            end)
    elseif EffectId == 3 then
        LuaHelper.SetActive(self.animEffectPeng,true)
        self.animEffectPeng:PlayAnim("atlas/mahjongeffectpeng",
            "peng-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectPeng,false)
            end)
    elseif EffectId == 4 then
        LuaHelper.SetActive(self.animEffectBuHua,true)
        self.animEffectBuHua:PlayAnim("atlas/mahjongeffectbu",
            "bu-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectBuHua,false)
            end)
    elseif EffectId == 5 then
        LuaHelper.SetActive(self.animEffectChi,true)
        self.animEffectChi:PlayAnim("atlas/mahjongeffectchi",
            "chi-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectChi,false)
            end)
    elseif EffectId == 6 then
        LuaHelper.SetActive(self.animEffectHu,true)
        self.animEffectHu:PlayAnim("atlas/mahjongeffectzimo",
            "ZiMo-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectHu,false)
            end)
    elseif EffectId == 7 then
        LuaHelper.SetActive(self.animEffectFangPao,true)
        self.animEffectFangPao:PlayAnim("atlas/mahjongeffectfangpaodh",
            "fangpaodh-",
            19,
            1,
            19,
            function()
                LuaHelper.SetActive(self.animEffectFangPao,false)
            end)
    end
end

function JunLiMahjongPlayer:HideHuType()
    LuaHelper.SetActive(self.animEffectHu,false)
    LuaHelper.SetActive(self.animEffectFangPao,false)
end

-- local funCountDown = function(imageA)
--     local index = 30.0
--     while index > 0 do
--         index = index - 0.04
--         imageA.fillAmount = (30 - index)/30
--         if index > 4.98 and index < 5.02 then 
--             Event.Brocast(GameEvent.PlaySFX,20301)
--         end
--         if index > 2.98 and index < 3.02 then 
--             Event.Brocast(GameEvent.PlaySFX,20301)
--         end
--         coroutine.wait(0.02/gameData.videoSpeed)
--     end
-- end

function JunLiMahjongPlayer:StartCountDown(func)

    --LuaHelper.SetActive(self.imageCountDown,true) temp 2020.7.23
    ---- coroutine.start(funCountDown,self.imageCountDown)
    --func(self.imageCountDown,self.userId)
    -- self.naozhong1 = true
    -- self.naozhong2 = true
    -- local fun = function()
    --     local delta = Time.deltaTime or Time.unscaledDeltaTime
    --     if self.imageCountDown == nil then
    --         if self.countTimer ~= nil then
    --             UpdateBeat:RemoveListener(self.countTimer)
    --         end
    --     else
    --         self.imageCountDown.fillAmount = self.imageCountDown.fillAmount + (delta/30.0)
    --         if self.imageCountDown.fillAmount >= (25/30) and self.naozhong1 == true then 
    --             self.naozhong1 = false
    --             Event.Brocast(GameEvent.PlaySFX,20301)
    --         end
    --         if self.imageCountDown.fillAmount >= (26/30) and self.naozhong2 == true then 
    --             self.naozhong2 = false
    --             Event.Brocast(GameEvent.PlaySFX,20301)
    --         end
    --         if self.imageCountDown.fillAmount >= 1 then
    --             self.imageCountDown.fillAmount = 1
    --             if self.countTimer ~= nil then
    --                 UpdateBeat:RemoveListener(self.countTimer)
    --             end
    --         end
    --     end
    -- end

    -- if self.countTimer == nil then
    --     self.countTimer = UpdateBeat:CreateListener(fun)
    -- end
    -- self.imageCountDown.fillAmount = 0
    -- UpdateBeat:AddListener(self.countTimer)
end

function JunLiMahjongPlayer:StopCountDown(func)
    LuaHelper.SetActive(self.imageCountDown,false)
    -- coroutine.stop(funCountDown,self.imageCountDown)
    -- func(self.imageCountDown)
    -- if self.countTimer ~= nil then
    --     UpdateBeat:RemoveListener(self.countTimer)
    -- end
end

------------------------------------------------------------------------------------------------------------------------
function JunLiMahjongPlayer:GetPlayerInfo()
    local playerInfo = {}
    playerInfo.toUserNickName = self.nickName
    playerInfo.toUserHead = self.headIcon
    playerInfo.toUserIp = self.ip
    return playerInfo
end

function JunLiMahjongPlayer:GetUserId()
    return self.userId
end

function JunLiMahjongPlayer:GetLocalPostion()
    return self.trans.localPosition
end

function JunLiMahjongPlayer:SetPlayerInfoFun(fun)
    if nil ~= fun then
        local listener = UIEventListener.Get(self.rawImageHead.gameObject)
        listener.onClick = fun
    end
end

-------------------------------------------------------判断事件------------------------------------------

function JunLiMahjongPlayer:IsVacancy()          --玩家是否为空
    return nil == self.userId
end
