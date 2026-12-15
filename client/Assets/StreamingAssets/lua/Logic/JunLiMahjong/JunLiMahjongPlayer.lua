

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
    self:StopIOSEffectTimer(nil) -- 停掉所有 iOS 逐帧特效定时器,避免引用已销毁的 transform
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

-- iOS 喊牌特效过大修复:iOS 包(Unity2022)打包时把喊牌序列帧按内容【逐帧紧裁】(安卓2019为整帧,
-- gang/hu/peng/bu/chi=512×512,zimo=646×526,fangpao=746×526),AnimTools 每帧把 Image.sprite 换成紧裁帧,
-- Image(Simple)把它铺满固定框 → 比安卓放大且盖住牌。关键:每帧紧裁尺寸不同(碰:峰值帧403、定格帧仅148),
-- 旧版用单一 0.79 只对准了"峰值帧",而玩家实际看到的是定格的那 11 帧(148/512≈0.29)→ 定格碰仍约 2.7 倍过大。
-- 正解:iOS 运行时【逐帧】把 localScale 设为「该帧紧裁尺寸 / 安卓整帧尺寸」(按 x/y 两轴,顺带修正拉伸变形),
-- 即可精确还原安卓观感;安卓完全不进此分支。下列系数由解包 ios/android bundle 的 sprite m_Rect 实测算出。
-- 彻底修复仍是下个大版本在 Unity2022 把图集重导为整帧后重打 iOS bundle(届时可删除本段)。
local IOS_EFFECT_FRAME_SCALE = {
    [1] = { -- gang  (安卓整帧 512x512)
        sx = {0.761,0.879,0.908,0.845,0.677,0.638,0.492,0.293,0.293,0.293,0.293,0.293,0.293,0.293,0.293,0.293,0.293,0.293,0.293},
        sy = {0.701,0.811,0.873,0.777,0.623,0.586,0.451,0.267,0.267,0.267,0.267,0.267,0.267,0.267,0.267,0.267,0.267,0.267,0.267},
    },
    [2] = { -- hu  (安卓整帧 512x512)
        sx = {0.523,0.574,0.650,0.582,0.488,0.488,0.318,0.242,0.242,0.242,0.242,0.242,0.242,0.242,0.242,0.242,0.242,0.242,0.242},
        sy = {0.619,0.678,0.767,0.687,0.576,0.576,0.377,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285},
    },
    [3] = { -- peng  (安卓整帧 512x512)
        sx = {0.580,0.693,0.787,0.683,0.633,0.574,0.385,0.385,0.289,0.289,0.289,0.289,0.289,0.289,0.289,0.289,0.289,0.289,0.289},
        sy = {0.531,0.635,0.722,0.627,0.580,0.527,0.353,0.353,0.265,0.265,0.265,0.265,0.265,0.265,0.265,0.265,0.265,0.265,0.265},
    },
    [4] = { -- buhua  (安卓整帧 512x512)
        sx = {0.543,0.631,0.701,0.631,0.519,0.545,0.363,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285,0.285},
        sy = {0.642,0.746,0.808,0.746,0.597,0.646,0.429,0.308,0.308,0.308,0.308,0.308,0.308,0.308,0.308,0.308,0.308,0.308,0.308},
    },
    [5] = { -- chi  (安卓整帧 512x512)
        sx = {0.654,0.785,0.887,0.826,0.736,0.691,0.592,0.488,0.301,0.301,0.301,0.301,0.301,0.301,0.301,0.301,0.301,0.301,0.301},
        sy = {0.471,0.564,0.629,0.594,0.527,0.496,0.426,0.351,0.275,0.275,0.275,0.275,0.275,0.275,0.275,0.275,0.275,0.275,0.275},
    },
    [6] = { -- zimo  (安卓整帧 646x526,共用 Hu 的 Image)
        sx = {0.650,0.791,0.987,0.915,0.833,0.749,0.325,0.325,0.325,0.325,0.325,0.325,0.325,0.325,0.325,0.325,0.325,0.325,0.325},
        sy = {0.618,0.747,0.943,0.876,0.798,0.705,0.258,0.258,0.258,0.258,0.258,0.258,0.258,0.258,0.258,0.258,0.258,0.258,0.258},
    },
    [7] = { -- fangpao  (安卓整帧 746x526)
        sx = {0.633,0.812,0.940,0.858,0.784,0.710,0.374,0.374,0.374,0.374,0.374,0.374,0.374,0.374,0.374,0.374,0.374,0.374,0.374},
        sy = {0.447,0.574,0.662,0.599,0.548,0.498,0.254,0.254,0.254,0.254,0.254,0.254,0.254,0.254,0.254,0.254,0.254,0.254,0.254},
    },
}
-- 判定是否 iOS 运行时。注意:本项目 `Application` 是 define.lua 里的 lua shim 表,
-- 其 `platform` 被硬编码成 RuntimePlatform.Android(wrap 未注册真实 Application.platform),
-- 用它判 iOS 恒为 false → 旧的 0.79 补偿在 iOS 上从来没生效过。改用真实信号 Util.DataPath:
-- iOS 沙盒路径形如 /var/mobile/Containers/Data/Application/<GUID>/Documents/...,安卓路径绝不含此段。
local _isIOSCached = nil
local function isIOSRuntime()
    if _isIOSCached ~= nil then return _isIOSCached end
    local ok, p = pcall(function() return Util.DataPath end)
    if ok and type(p) == "string"
        and (string.find(p, "/var/mobile/", 1, true) ~= nil
          or string.find(p, "Containers/Data/Application", 1, true) ~= nil) then
        _isIOSCached = true
    else
        _isIOSCached = false
    end
    return _isIOSCached
end

-- 停掉所有作用在同一 Image(animComp)上的旧逐帧定时器(hu 与 zimo 共用 animEffectHu,避免互相打架)。
function JunLiMahjongPlayer:StopIOSEffectTimer(animComp)
    if self._iosFxTimers == nil then return end
    for i = #self._iosFxTimers, 1, -1 do
        local e = self._iosFxTimers[i]
        if animComp == nil or e.comp == animComp then
            if e.timer then e.timer:Stop() end
            table.remove(self._iosFxTimers, i)
        end
    end
end

-- 仅 iOS:对该喊牌特效起一个 19fps 的逐帧定时器,与 AnimTools 同节拍逐帧设置 localScale;安卓直接返回不改。
-- Timer 用 Time.deltaTime 计时,与 AnimTools 同一驱动 → 缓存命中时严格同步;首次冷加载 AB 时过程帧或有极短
-- 偏差,但定格帧(9~19 帧为同一尺寸)一定收敛到正确值,也就是玩家看得最久、最在意的那一帧。
function JunLiMahjongPlayer:FixIOSEffectScale(animComp, effectId)
    if animComp == nil or not isIOSRuntime() then return end
    local tbl = IOS_EFFECT_FRAME_SCALE[effectId]
    if tbl == nil then return end
    self._iosFxTimers = self._iosFxTimers or {}
    self:StopIOSEffectTimer(animComp)
    local tr = animComp.transform
    local n = #tbl.sx
    tr.localScale = Vector3.New(tbl.sx[1], tbl.sy[1], 1) -- 立即应用首帧
    local idx = 1
    local entry = { comp = animComp }
    entry.timer = Timer.New(function()
        idx = idx + 1
        if idx > n then idx = n end
        tr.localScale = Vector3.New(tbl.sx[idx], tbl.sy[idx], 1)
        if idx >= n then
            self:StopIOSEffectTimer(animComp) -- 到定格帧即停,定格值保持不变
        end
    end, 1 / 19, n, false)
    table.insert(self._iosFxTimers, entry)
    entry.timer:Start()
end

function JunLiMahjongPlayer:Effect(EffectId)
    -- UnityEditorLog("JunLiMahjongPlayer:Effect(EffectId)1"..tostring(EffectId))
    if EffectId == 1 then
        LuaHelper.SetActive(self.animEffectGang,true)
        self:FixIOSEffectScale(self.animEffectGang, 1)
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
        self:FixIOSEffectScale(self.animEffectHu, 2)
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
        self:FixIOSEffectScale(self.animEffectPeng, 3)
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
        self:FixIOSEffectScale(self.animEffectBuHua, 4)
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
        self:FixIOSEffectScale(self.animEffectChi, 5)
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
        self:FixIOSEffectScale(self.animEffectHu, 6)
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
        self:FixIOSEffectScale(self.animEffectFangPao, 7)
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
