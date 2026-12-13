--
--
require "Logic.Object.BaseGObject"

local uiUtils = require "Util.UiUtils"
local Event = require "events"
local userData = require "Common.UserData";
require "Common.define"
require "Logic.XiaPai.XiaPaiDefine"
local localDataUtils =  require "Util.LocalDataUtils"
local xiaPaiData = require "Logic.XiaPai.XiaPaiData"

XiaPaiPlayer = class(BaseGObject);

function XiaPaiPlayer:InitUi(trans)
    UnityEditorLog("XiaPaiPlayer:InitUi(trans) Start")
    self.trans = trans;
    self.Name_Txt = LuaHelper.FindComponent(self.trans, "Name_Txt", "Text");
    self.Head_RImg = LuaHelper.FindComponent(self.trans, "HeadBg_Img/Mask/Head_RImg", "RawImage");
    self.Score_Txt = LuaHelper.FindComponent(self.trans, "Score_Img/Score_Txt", "Text");
    if self.Score_Txt ~= nil then self.Score_Txt.text = "0" end
    self.Bet_Img = LuaHelper.FindComponent(self.trans, "Bet_Img", "Image");
    self.Bet_Txt = LuaHelper.FindComponent(self.trans, "Bet_Img/Bet_Txt", "Text");
    if self.Bet_Txt ~= nil then self.Bet_Txt.text = "0" end
    self.Result_Img = LuaHelper.FindComponent(self.trans, "Result_Img", "Image");
    self.Result_Txt = LuaHelper.FindComponent(self.trans, "Result_Img/Result_Txt", "Text");
    self.BigWinner_Img = LuaHelper.FindComponent(self.trans, "Result_Img/BigWinner_Img", "Image");
    self.Cards = {}
    for i=1,5 do
        local temp = LuaHelper.FindComponent(self.trans, string.format("Info/Cards/Card%d_Img",i), "Image");
        table.insert(self.Cards,temp)
    end
    self.Points_Txt = LuaHelper.FindComponent(self.trans, "Info/Cards/Points_Txt", "Text");
    self.RubCard_Btn = LuaHelper.FindComponent(self.trans, "Info/RubCard_Btn", "Button");
    self.Fold_Img = LuaHelper.FindComponent(self.trans, "Info/Fold_Img", "Image");
    self.IsCall_Img = LuaHelper.FindComponent(self.trans, "Info/IsCall_Img", "Image");

    self.AllIn_Img = LuaHelper.FindComponent(self.trans, "Info/AllIn_Img", "AnimTools");
    self.Active_Img = LuaHelper.FindComponent(self.trans, "Info/Active_Img", "Image");

    self.IsOnLine_Img = LuaHelper.FindComponent(self.trans, "IsOnLine_Img", "Image");

    self.Talking_Img = LuaHelper.FindComponent(self.trans, "Talking_Img", "Image");

    self.Text_ChatWords = LuaHelper.FindComponent(self.trans, "Text_ChatWords", "Text");
    self.Image_Face = LuaHelper.FindComponent(self.trans, "Image_Face", "AnimTools");

    self.Status_Txt = LuaHelper.FindComponent(self.trans, "Status_Txt", "Text");

    self:Rest();
    UnityEditorLog("XiaPaiPlayer:InitUi(trans) End")
end

function XiaPaiPlayer:Rest()
    self:_StopActiveBidAnim()
end

function XiaPaiPlayer:EnterGame()
    LuaHelper.SetActive(self.trans, true)
end

function XiaPaiPlayer:QuitGame()
    self:_StopActiveBidAnim()
    LuaHelper.SetActive(self.trans, false)
    self.nickName = nil
    self.icon = nil
    self.score = nil
    self.onlineStatus = nil
    self.userId = nil
    self.sitDownIndex = nil
    self.status = nil
    -----------------------------------------------------------------------------------------
    self.cardsInfo = nil
    self.isActive = nil
    -----------------------------------------------------------------------------------
    if nil ~= self.cardRotateTween then
        DG.Tweening.Tween.Kill(self.cardRotateTween, false)
    end
    self.cardRotateTween = nil
    ----------------------------------------------------------------------------------
end

function XiaPaiPlayer:InitData(tab)
    UnityEditorLog("XiaPaiPlayer:InitData Start")

    -- items.nickName = arrayObj:GetUtfString("nickName");--昵称,
    -- items.userId = arrayObj:GetInt("userId");--玩家id
    -- items.icon = arrayObj:GetUtfString("icon");--玩家头像url
    -- items.sitDownIndex = arrayObj:GetInt("sitDownIndex");--坐标下标
    -- items.score = arrayObj:GetInt("score");--分数
    -- items.status = arrayObj:GetInt("status");--玩家状态：0初始化，1准备，2战斗中
    -- items.onlineStatus = arrayObj:GetInt("onlineStatus");--在线状态:0在线,1离线

    self:UpdataName(tab.nickName)               --昵称
    self:UpdateHead(tab.icon)                   --头像url
    self:UpdataScore(tab.score)                --玩家牛豆数
    self:UpdataOnlineStatus(tab.onlineStatus)   --玩家在线状态

    self.userId = tab.userId                    --玩家的userId
    self.sitDownIndex = tab.sitDownIndex                    --坐标下标
    --self.status = tab.status                    --玩家状态：0初始化，1准备，2战斗中

    -- self.status = tab.status                    --玩家状态：0初始化，1准备，2战斗中

    -----------------------------------------------------------------------------------------
    self:SetCards(nil) -- 复用面板重新进桌/回放时先清上一局残留手牌(否则 ShowCards 不传牌会沿用旧 cardsInfo 致乱牌)
    self:ShowCards(tab.cardsInfo)
    self:IsActive(tab.isActive)
    self:IsShowBid(tab.isShowBid)
    self:IsShowBigWin(tab.isShowBigWin)
    self:ShowPoint(tab.point)
    self:ShowIsFold(tab.isFold)
    self:ShowWin(tab.win)
    self:UpdateTotalBetNum(tab.totalBetNum)
    self:UpdateStatus(tab.status)

    if tab.lowScore then
        self:ShowLowScore(true)                  --本局分数不足(回放 roomInfo 下发 lowScore 标记)
    end

    ---------------------------------------------------------------------
    self:ShowTalking(false)
    
    self:EnterGame()
    UnityEditorLog("XiaPaiPlayer:InitData End")
end

function XiaPaiPlayer:GetData()
    local tab = {}
    tab.userId = self.userId
    tab.nickName = self.nickName
    tab.identity = self.identity
    tab.score = self.score
    tab.status = self.status
    tab.onlineStatus = self.onlineStatus
    tab.icon = self.icon
    return tab
end

function XiaPaiPlayer:UpdataScore(score)
    if nil ~= score then
        self.score = tonumber(tostring(score))
    end
    self.Score_Txt.text = tostring(self.score)
end

-- function XiaPaiPlayer:UpdataIdentity(identity)
--     if nil ~= identity then
--         self.identity = identity
--     end
--     if self.identity == 1 then
--         LuaHelper.SetActive(self.Zhuang_Img, true)
--     else
--         LuaHelper.SetActive(self.Zhuang_Img, false)
--     end
-- end

function XiaPaiPlayer:UpdataName(name)
    if nil ~= name then
        self.nickName = name
    end
    self.Name_Txt.text = tostring(self.nickName)
end

function XiaPaiPlayer:UpdateHead(icon)
    if nil ~= icon then
        self.icon = icon
    end
    uiUtils.UpdateRawHead(self.icon,self.Head_RImg);
end

function XiaPaiPlayer:UpdataOnlineStatus(status)
    if nil ~= status then
        self.onlineStatus = status
    end
    if self.onlineStatus == 0 then
        LuaHelper.SetActive(self.IsOnLine_Img, false)
    elseif self.onlineStatus == 1 then
        LuaHelper.SetActive(self.IsOnLine_Img, true)
    end
end

function XiaPaiPlayer:UpdateStatus(status)
    if nil ~= status then
        self.status = status
    end
    if nil == self.Status_Txt then return end
    if 3 == self.status then
        LuaHelper.SetActive(self.Status_Txt,true)
    else
        LuaHelper.SetActive(self.Status_Txt,false)
    end
end

-- 分数不足(发牌限制：本局不发牌、只观战)：头像显示掉线样式 + 黄色"分数不足"文字覆盖；恢复时还原
function XiaPaiPlayer:ShowLowScore(isLow)
    self.isLowScore = isLow
    if isLow then
        -- 头像变掉线样式
        if nil ~= self.IsOnLine_Img then LuaHelper.SetActive(self.IsOnLine_Img, true) end
        -- 黄色"分数不足"覆盖在头像上
        if nil ~= self.Status_Txt then
            self.Status_Txt.text = "分数不足"
            self.Status_Txt.color = Color.New(1, 0.84, 0, 1)
            LuaHelper.SetActive(self.Status_Txt, true)
        end
        -- 本局观战：清掉牌面/点数/下注/回合等显示
        if nil ~= self.Cards then
            for _, c in ipairs(self.Cards) do
                if nil ~= c then LuaHelper.SetActive(c, false) end
            end
        end
        if nil ~= self.Points_Txt then LuaHelper.SetActive(self.Points_Txt, false) end
        if nil ~= self.Bet_Img then LuaHelper.SetActive(self.Bet_Img, false) end
        if nil ~= self.Fold_Img then LuaHelper.SetActive(self.Fold_Img, false) end
        if nil ~= self.IsCall_Img then LuaHelper.SetActive(self.IsCall_Img, false) end
        if nil ~= self.Active_Img then LuaHelper.SetActive(self.Active_Img, false) end
        if nil ~= self.RubCard_Btn then LuaHelper.SetActive(self.RubCard_Btn, false) end
    else
        if nil ~= self.Status_Txt then LuaHelper.SetActive(self.Status_Txt, false) end
        -- 恢复真实在线状态显示
        self:UpdataOnlineStatus(self.onlineStatus)
    end
end

------------------------------------------------------------------------------------
function XiaPaiPlayer:SetCards(arg, revealed) --为空为直接显示牌；revealed仅重连快照传入(false=玩家本人还没点搓牌)
    if (nil ~= arg) and (nil ~= next(arg)) then
        if #arg == 1 then
            if nil == self.cardsInfo then
                self.cardsInfo = {"520","520",arg[1]}
            else
                -------------------temp----------------------
                for i=#self.cardsInfo,1,-1 do
                    if (self.cardsInfo[i]==arg[1]) then
                        table.remove(self.cardsInfo,i)
                    end
                end
                ----------------------------------------------
                table.insert(self.cardsInfo,arg[1])
            end
        elseif #arg == 2 then
            if (nil ~= self.cardsInfo) and (#self.cardsInfo==3) then
                UnityEditorLog("XiaPaiPlayer:SetCards(arg)---- #arg == 2 self.cardsInfo:"..getTableString(self.cardsInfo))
                self.cardsInfo[1] = arg[1]
                self.cardsInfo[2] = arg[2]
            else
                self.cardsInfo = arg
            end
            self.isHideCard = true --是否已经隐藏自己的牌了
            LuaHelper.SetActive(self.RubCard_Btn,true)
        elseif #arg >= 3 then
            -- UnityEditorLog("XiaPaiPlayer:SetCards(arg)----arg:"..getTableString(arg))
            self.cardsInfo = arg
            if false == revealed then
                -- 重连快照：第1轮发牌本就是"2张暗牌+1张明牌"一起入手牌，手牌数早就>=3，
                -- 但玩家本人还没点"搓牌"；不能因为数量>=3就当成已搓牌，前两张仍要保持暗牌。
                self.isHideCard = true
                LuaHelper.SetActive(self.RubCard_Btn,true)
            else
                self.isHideCard = nil
                LuaHelper.SetActive(self.RubCard_Btn,false)
            end
        end
    else
        self.cardsInfo = nil
        self.isHideCard = nil
        self._lastFlipKey = nil -- 清牌(新一手)：重置翻牌标记，让新牌能正常翻
        -- 清牌时必须杀掉未完成的翻牌动画(cardRotateTween)：否则上一手/上一次回放发出的翻牌tween
        -- 其延迟回调(DOLocalRotate+AppendCallback设牌面)会在本次清牌/重置之后才晚到，把【旧牌】贴回牌位，
        -- 叠加到新回放上 → 表现为回放叠牌/多牌/少牌(被旧牌占位)、弃牌者牌后凭空多张、"像多个回放一起播"。
        -- 面板复用不销毁、玩家对象不重建，故旧tween能跨局/跨回放存活；杀App清内存才"恢复正常"即此根因。
        if nil ~= self.cardRotateTween then
            DG.Tweening.Tween.Kill(self.cardRotateTween, false)
            self.cardRotateTween = nil
        end
        LuaHelper.SetActive(self.RubCard_Btn,false)
    end
end

function XiaPaiPlayer:ShowCards(arg) --为空为直接显示牌
    if (nil ~= arg) and (nil ~= next(arg)) then
        self:SetCards(arg)
    end
    -- 压实 cardsInfo：去掉中间的 nil 空洞，避免 #cardsInfo 不可靠、以及某张牌位渲染成空位。
    if nil ~= self.cardsInfo then
        local dense = {}
        for i = 1, 5 do
            if nil ~= self.cardsInfo[i] then table.insert(dense, self.cardsInfo[i]) end
        end
        self.cardsInfo = dense
    end
    if (nil ~= self.cardsInfo) and (nil ~= next(self.cardsInfo)) then
        -- UnityEditorLog("XiaPaiPlayer:ShowCards(arg) self.cardsInfo:"..getTableString(self.cardsInfo))
        ----------------------------------------------------------------------------
        if nil ~= self.cardsInfo then
            local cardBack = localDataUtils.GetCardBack() 
            if (nil == cardBack) or ("" == cardBack) then
                cardBack = "521"
                localDataUtils.SaveCardBack("521") 
            end
            for i = 1, #self.Cards do
                if nil ~= self.cardsInfo[i] then
                    if self.cardsInfo[i] == "520" then
                        uiUtils.UpdatePokerSprite(cardBack, self.Cards[i], uiUtils.Tiles)
                    else
                        if (self.isHideCard) and (self.isHideCard) and (i <= 2) then
                            uiUtils.UpdatePokerSprite(cardBack, self.Cards[i], uiUtils.Tiles)
                        else
                            -- 翻牌动画只对明牌(第3张起 i>2)触发，底牌(前2张暗牌)直接正面平放。
                            -- 实战里暗牌发下本就是牌背(isHideCard遮蔽)、搓牌才翻，没有"发牌翻牌"动画；
                            -- 回放上帝视角应开局全亮，若暗牌也走翻牌动画，异步时序会把它卡在牌背——
                            -- 弃牌者要到小结算(1722)才补显、跟牌者下一轮明牌重渲染才补显。
                            -- _lastFlipKey + Kill(true) 兜底，防快速连发消息把翻牌tween卡在侧立(=空位)。
                            local flipKey = tostring(i).."_"..tostring(self.cardsInfo[i])
                            if (i == #self.cardsInfo)
                                and (i > 2)
                                and (self._lastFlipKey ~= flipKey)
                                and (not ((5 == i) and (self.Cards[i].gameObject.activeSelf))) then
                                -- 仅【新发出的最后一张牌】才走翻牌动画。
                                -- 关键修复：发牌动画/重渲染会对同一张最后牌多次调用 ShowCards，
                                -- 慢手机上翻牌tween还没转到"设正面"就被下一次重启，会卡在牌背(看着像多出一张520占位)。
                                -- 这里用 _lastFlipKey 保证同一张牌只翻一次，重复渲染直接平放正面；Kill用true(被打断也补完成到正面)。
                                self._lastFlipKey = flipKey
                                if nil ~= self.cardRotateTween then
                                    DG.Tweening.Tween.Kill(self.cardRotateTween, true)
                                end
                                self.cardRotateTween = LuaHelper.DOTweenSequence();
                                uiUtils.UpdatePokerSprite(cardBack, self.Cards[i], uiUtils.Tiles)
                                self.cardRotateTween:Append(self.Cards[i].transform:DOLocalRotate(Vector3.New(0,90,0),0.2));
                                local cardValue = self.cardsInfo[i]
                                local cardImg = self.Cards[i]
                                local fun = function()
                                    if cardValue and cardValue ~= "" then
                                        uiUtils.UpdatePokerSprite(cardValue, cardImg, uiUtils.Tiles)
                                    end
                                end
                                self.cardRotateTween:AppendCallback(fun)
                                self.cardRotateTween:Append(self.Cards[i].transform:DOLocalRotate(Vector3.New(0,0,0),0.3));
                                -- 兜底：动画结束(含被Kill(true)补完)后，强制正面+0度，杜绝卡在牌背/侧立
                                self.cardRotateTween:AppendCallback(function()
                                    cardImg.transform.localRotation = Vector3.zero
                                    if cardValue and cardValue ~= "" then
                                        uiUtils.UpdatePokerSprite(cardValue, cardImg, uiUtils.Tiles)
                                    end
                                end)
                                Event.Brocast(GameEvent.PlaySFX, 17008) --播放:发牌
                            else
                                self.Cards[i].transform.localRotation = Vector3.zero;
                                uiUtils.UpdatePokerSprite(self.cardsInfo[i], self.Cards[i], uiUtils.Tiles)
                            end
                            --uiUtils.UpdatePokerSprite(self.cardsInfo[i], self.Cards[i], uiUtils.Tiles)
                        end
                    end
                    LuaHelper.SetActive(self.Cards[i],true)
                else
                    LuaHelper.SetActive(self.Cards[i],false)
                end
            end
        end
    else
        local cardBack = localDataUtils.GetCardBack() 
        if (nil == cardBack) or ("" == cardBack) then
            cardBack = "521"
            localDataUtils.SaveCardBack("521") 
        end
        -- UnityEditorLog("cardBack:"..tostring(cardBack))
        for i = 1,#self.Cards do
            uiUtils.UpdatePokerSprite(cardBack, self.Cards[i], uiUtils.Tiles)
            LuaHelper.SetActive(self.Cards[i],false)
        end
    end
end

function XiaPaiPlayer:IsActive(isActive) --isActive为空为获取 ，不为空为设置
    if nil == isActive then
        if nil == self.isActive then
            return false
        else
            return self.isActive
        end
    else
        self.isActive = isActive
    end
end

-- 叫牌/喊牌时绕牌的"喊牌扑克底框"跑马灯动画(序列帧)。
-- 原版用 Active_Img(AnimTools):PlayAnim 播放;但重实现的 AnimTools.cs 用 fileName+i(0基、无补零)
-- 与图集实际命名 hanpaidikdongha-0001..0012(4位补零、1基)对不上 → 一帧都匹配不到 → 静态。
-- 这里改用与【豹子】完全一致的可靠方式:Timer + resMgr:SyncLoadSprite,按正确命名逐帧切换 Active_Img.sprite。
-- 纯 Lua 实现,可走热更,不依赖 AnimTools/不改 C#。
function XiaPaiPlayer:_StopActiveBidAnim()
    if nil ~= self._bidAnimTimer then
        self._bidAnimTimer:Stop()
        self._bidAnimTimer = nil
    end
end

function XiaPaiPlayer:IsShowBid(isShowBid)
    if nil == self.Active_Img then return end
    self:_StopActiveBidAnim()

    if (nil ~= isShowBid) and (isShowBid) then
        LuaHelper.SetActive(self.Active_Img, true)

        local cfg = xiaPaiData.EffectContent[1]            -- 喊牌扑克底框动画
        local ab = cfg.abName                              -- atlas/gamecommoneffecthanpaidikdongha
        local total = cfg.count                            -- 12 帧
        local interval = 1 / (cfg.frame or 6)              -- 帧率→间隔(秒)
        local img = self.Active_Img
        local idx = 1
        local playFrame = function()
            -- 图集实际命名为 4 位补零、从 1 开始:hanpaidikdongha-0001 .. hanpaidikdongha-0012
            local spriteName = string.format("%s%04d", cfg.fileName, idx)
            resMgr:SyncLoadSprite(ab, spriteName, function(args)
                -- 面板销毁(如退出回放)后，SyncLoadSprite 的异步回调仍可能晚到：此时 img 虽非 Lua nil，但其底层
                -- Unity 对象已销毁，直接赋值 img.sprite 会抛 "attempt to index sprite on a nil value"。pcall 兜底；
                -- 一旦赋值失败说明 img 已随面板销毁，顺手停掉本喊牌动画 Timer，避免它继续空转并反复报错。
                if img ~= nil and args ~= nil then
                    local ok = pcall(function() img.sprite = args[0] end)
                    if not ok then self:_StopActiveBidAnim() end
                end
            end)
            idx = idx + 1
            if idx > total then idx = 1 end
        end
        playFrame()                                        -- 立即显示首帧,避免第一个间隔的空帧
        self._bidAnimTimer = Timer.New(playFrame, interval, -1, false)  -- -1=无限循环
        self._bidAnimTimer:Start()
    else
        LuaHelper.SetActive(self.Active_Img, false)
    end
end

function XiaPaiPlayer:IsShowBigWin(isShowBigWin)
    if (nil ~= isShowBigWin) and (isShowBigWin) then
        if nil ~= self.Result_Img then LuaHelper.SetActive(self.Result_Img, true) end
        if nil ~= self.BigWinner_Img then LuaHelper.SetActive(self.BigWinner_Img, true) end
    else
        if nil ~= self.Result_Img then LuaHelper.SetActive(self.Result_Img, false) end
        if nil ~= self.BigWinner_Img then LuaHelper.SetActive(self.BigWinner_Img, false) end
    end
end

function XiaPaiPlayer:ShowPoint(point)
    if nil == self.Points_Txt then return end
    if (nil ~= point) then
        LuaHelper.SetActive(self.Points_Txt,true)
        self.Points_Txt.text = point
    else
        LuaHelper.SetActive(self.Points_Txt,false)
    end
end

function XiaPaiPlayer:ShowIsFold(isFold)
    if nil == self.Fold_Img then return end
    if (nil ~= isFold) and (isFold) then
        LuaHelper.SetActive(self.Fold_Img,true)
    else
        LuaHelper.SetActive(self.Fold_Img,false)
    end
end

function XiaPaiPlayer:ShowWin(win)
    if nil == self.Result_Img then return end
    if (nil ~= win) and (win) then
        LuaHelper.SetActive(self.Result_Img,true)
        if nil ~= self.Result_Txt then self.Result_Txt.text = win end
    else
        LuaHelper.SetActive(self.Result_Img,false)
    end
end

function XiaPaiPlayer:UpdateTotalBetNum(totalBetNum)
    if nil == self.Bet_Img then return end
    if (nil ~= totalBetNum) and (totalBetNum > 0) then
        if nil ~= self.Bet_Txt then self.Bet_Txt.text = totalBetNum end
        if not self.Bet_Img.gameObject.activeSelf then
            LuaHelper.SetActive(self.Bet_Img, true)
        end
    else
        LuaHelper.SetActive(self.Bet_Img, false)
    end
end

function XiaPaiPlayer:ShowIsCall(isCall)
    if nil == self.IsCall_Img then return end
    if (nil ~= isCall) and (isCall) then
        LuaHelper.SetActive(self.IsCall_Img,true)
    else
        LuaHelper.SetActive(self.IsCall_Img,false)
    end
end

function XiaPaiPlayer:ShowHideCard()
    self.isHideCard = nil
    LuaHelper.SetActive(self.RubCard_Btn,false)
    self:ShowCards()
end

-----------------------------------------------------------------------------
function XiaPaiPlayer:ShowTalking(isShow)          --语音聊天
    if nil ~= isShow then
        LuaHelper.SetActive(self.Talking_Img, isShow)
    end
end

function XiaPaiPlayer:ShowChatTextWord(wordStr)           --文本聊天
    if nil ~= wordStr then
        LuaHelper.SetActive(self.Text_ChatWords, true)
        self.Text_ChatWords.text = tostring(wordStr)
        if nil ~= self.textWordTimer then
            self.textWordTimer:Stop()
            self.textWordTimer = nil
        end
        self.textWordTimer = Timer.New(function()
            LuaHelper.SetActive(self.Text_ChatWords, false)
        end, 2, 1, false)
        self.textWordTimer:Start()
    end
end

function XiaPaiPlayer:ShowChatFace(tab)           --表情聊天
    if nil == self.Image_Face then return end
    if (nil ~= tab) and nil ~= next(tab) then
        LuaHelper.SetActive(self.Image_Face, true)
        self.Image_Face:PlayAnim(tab.abName, tab.fileName, tab.count, 2, tab.frame, function()
            LuaHelper.SetActive(self.Image_Face, false)
        end)
    end
end
------------------------------------------------------------------------------------
-- function XiaPaiPlayer:UpdateBetNum(betScore, isReturn) --更新下注的筹码 isReturn-是否不需要减去自身的总分
--     if self.betScore == nil then
--         self.betScore = 0
--     end
--     if nil ~= betScore then
--         if betScore == 0 then
--             return
--         end
--         self.betScore = self.betScore + betScore
--         if (nil ~= isReturn) and isReturn then
--             --不用减去自己的分数
--         else
--             self:UpdataScore(self.score - betScore)
--         end
--     end

--     self.Bet_Txt.text = self.betScore

--     if not self.Bet_Img.gameObject.activeSelf then
--         LuaHelper.SetActive(self.Bet_Img, true)
--     end
-- end

------------------------------------------------------------------------------------------------------
function XiaPaiPlayer:SetPlayerInfoFun(fun)
    if nil ~= fun then
        local listener = UIEventListener.Get(self.Head_RImg.gameObject)
        listener.onClick = fun
    end
end

function XiaPaiPlayer:SetRubCardFun(fun)
    if nil ~= fun then
        local listener = UIEventListener.Get(self.RubCard_Btn.gameObject)
        listener.onClick = fun
    end
end

-----------------------------------------------------------------------------------------------------------
function XiaPaiPlayer:IsVacancy()
    return self.userId == nil
end

function XiaPaiPlayer:IsObject(userId)
    return self.userId == userId
end

-- function XiaPaiPlayer:IsIdentity()
--     return self.identity == 1
-- end
function XiaPaiPlayer:IsEffective()
    return self.status ~= 3
end

function XiaPaiPlayer:GetUserId()
    return self.userId
end

function XiaPaiPlayer:GetLocalPostion()
    return self.trans.localPosition
end

function XiaPaiPlayer:GetRubCard()
    -- UnityEditorLog("XiaPaiPlayer:GetRubCard() self.cardInfo:"..getTableString(self.cardInfo))
    if (nil ~= self.cardsInfo) and (nil ~= self.cardsInfo[1]) and (nil ~= self.cardsInfo[2]) then
        return {self.cardsInfo[1],self.cardsInfo[2]}
    else
        return nil
    end
end