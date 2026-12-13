--
--- 南京麻将游戏数据
---
local M = {};
M.IsStartGame = false;
M.IsOnRoom = false;
M.clubId = 0;
M.isVideo = false;
M.isTing = false; --进入了听牌状态
M.videoSpeed = 1;
M.isVideoPause = false;
M.FangZhuUserId = nil; --fangzhu id 
M.roomType = 0; --房间模式（0-正常房间，1-匹配房间 ）
M.timeout = 15; -- 步时
M.laizi = nil;
M.tichuTimeout = 10;--叫/抢地主超时时间(秒)
M.voteTimeout = 60;--投票超时时间(秒)
M.roomCount = nil;
M.rankingList = {};
M.InvitationInfo = {};
M.gameModel = 1; -- 游戏模式 （0-谍兵，1-传统）
M.roomId = "0"; 
M.curOperator = 1;--当前谁可以操作
M.settlementMaxLimit = 100;
M.lastCard = 0;
M.playerInfoByUserId = {};  -- 玩家数据（通过ID获取）
M.playerInfoBySeatId = {}; -- 玩家数据（通过座位获取）
M.playerInfoByActionType = {}; -- 玩家行为
M.ruleInfo = {};--游戏规则
M.roomData = {};
M.cardTable = {};
M.OperationPlayerList = {};
M.isOperation = false;
M.pengGangParent = nil;
M.lastPengGangCard= nil;
M.ChuPaiCardIndex = nil;
M.wight_X = 0.034; --麻将子的宽
M.height_Z = 0.045;--麻将子的长
M.hou_Y = 0.023;--麻将子的厚度
M.destance_hand_X = M.wight_X/2; --手牌最后一张牌的间隙
M.destance_operation_X = M.wight_X/3;--操作后的牌的类型之间的间隙
M.rate = -0.273;--玩家自己的牌实际位置转化成屏幕位置的转化率
M.destance_startSelf = 0.165;--玩家自己最后一张牌离操作后的牌最后一张牌的距离
M.destance_startOther = 0.0628;--玩家对面的玩家最后一张牌离操作后的牌最后一张牌的距离
M.cardMaxNum = 144;--牌的总数量
M.PlayerNum = 4;
M.OtherShouPaiType = 61;--别人的牌显示春
M.ShouPaiStartNum = 17;--手牌开始13张
M.PaidunRowMaxX = 18;--牌墩最大18行，两列
M.PaidunColZ = 2;
M.chupaiStartRowX = 6;--出牌的开始行和列
M.chupaiStartColZ = 3;
M.chupaiLastRowX = 4;--超过后的行和列
M.chupaiLastColZ = 3;
M.huFrontAndBack_RowX = 4;--前后玩家胡行和列，高度不限制
M.huFrontAndBack_ColZ = 1;
M.huRightAndLeft_RowX = 2;--左右玩家胡行和列，高度不限制
M.huRightAndLeft_ColZ = 2;
-----------------------------------------------------------------------------------------
M.videoSpeed = 1;
M.huaList = {};
M.chahuaTimeout = 0;
function M.Destroy()
	M.timeout = nil;
	M.gameModel = nil;
	M.roomId = nil;
	M.playerInfoByUserId = {};
	M.playerInfoBySeatId = {};
	M.IsStartGame = false;
	M.FangZhuUserId = nil;
	M.laizi = nil;
	M.IsOnRoom = false;
	M.isVideo = false;
	M.videoSpeed = 1;
	M.isVideoPause = false;
	M.clubId = 0;
	M.roomClubId = 0;	 --当前房间的俱乐部
	------------------------------------------------------------------------------------------
	M.videoSpeed = 1;
	M.huaList = {};
	M.chahuaTimeout = 0;
end

function M.SetRuleInfo(rule)

	-- 【修复】原代码这里 GetRoomDataFromId(rule.id) 失败就提前 return,导致 ruleInfo.playerNum 等
	-- 字段不赋值 → 下游 JunLiMahjongGamePanel.GetSeatCBySeatS 报 "playerNum (a nil value)"。
	-- 但 tmp 依赖的字段(原95-104行)已全部注释掉,活跃字段(105行起)都用 rule 直接赋值,这个提前 return 是遗留 bug。去掉。
	-- local special = M.GetSpecialInfo(rule.huTypesStr)
	-- if special == nil then 
	-- 	return 
	-- end

	--M.ruleInfo.playerNum = tmp.playerNum 	--人数 int
	--M.ruleInfo.payType = tmp.payType 		--付费方式1房主付,2 AA付,3 大赢家付 int
	--M.ruleInfo.roomFee = tmp.roomFee  		--房费 int
	--M.ruleInfo.baNum = tmp.baNum  			--把数/局数 int
	--M.ruleInfo.gui = rule.laizi				--是否有鬼 bool
	--M.ruleInfo.maGenGang = rule.magengang 	--是否马跟杠 bool
	--M.ruleInfo.dianPao = rule.dianpao 		--能否点炮 bool
	--M.ruleInfo.cardNum = rule.cardNum 		--牌数 int
	--M.ruleInfo.ma = rule.mapai				--马牌 int
	-- M.ruleInfo.special = special 			--特殊玩法
	M.ruleInfo.difen = rule.difen
	M.ruleInfo.zhangfen = rule.zhangfen
	M.ruleInfo.id = rule.id
	M.ruleInfo.initialScore = rule.initialScore
	M.ruleInfo.chahua = rule.chahua
	M.ruleInfo.baNum = rule.baNum
	M.ruleInfo.limitEnter = rule.limitEnter
	M.ruleInfo.autoReady = rule.autoReady
	M.ruleInfo.tanpai = rule.tanpai
	M.ruleInfo.mapai = rule.mapai
	M.ruleInfo.playerNum = rule.playerNum
	M.ruleInfo.playType = rule.playType
	M.ruleInfo.trusteeshipTimeout = rule.trusteeshipTimeout
	M.ruleInfo.yiduidaodi = rule.yiduidaodi
	M.ruleInfo.waterRate = rule.waterRate
	M.ruleInfo.trusteeship = rule.trusteeship
	M.ruleInfo.roomFeeStr = rule.roomFeeStr
	M.ruleInfo.canNegativeScore = rule.canNegativeScore
	M.ruleInfo.settlementMaxLimit = rule.settlementMaxLimit
	M.ruleInfo.quanNum = rule.quanNum
	M.ruleInfo.sxe = rule.sxe
	M.ruleInfo.roomFee = rule.roomFee
	M.ruleInfo.dianpao = rule.dianpao
	M.ruleInfo.mustHu = rule.mustHu
	M.ruleInfo.huTypes = rule.huTypes
	M.ruleInfo.payType = rule.payType
	M.ruleInfo.huaza2 = rule.huaza2
	M.ruleInfo.laizi = rule.laizi
	M.ruleInfo.cardNum = rule.cardNum
	M.ruleInfo.canVoice = rule.canVoice
end

function M.GetSpecialInfo(str)
	local special = {}
	local num = tonumber(str)
	local p = math.modf(num / math.pow(10,0)) % 10
	if p == 1 then 
		special.duiduihu = true
	else
		special.duiduihu = false
	end

	p = math.modf(num / math.pow(10,1)) % 10
	if p == 1 then 
		special.hunyise = true
	else
		special.hunyise = false
	end

	p = math.modf(num / math.pow(10,2)) % 10
	if p == 1 then 
		special.hundui = true
	else
		special.hundui = false
	end

	p = math.modf(num / math.pow(10,3)) % 10
	if p == 1 then 
		special.qingyise = true
	else
		special.qingyise = false
	end

	p = math.modf(num / math.pow(10,4)) % 10
	if p == 1 then 
		special.qingyao = true
	else
		special.qingyao = false
	end

	p = math.modf(num / math.pow(10,5)) % 10
	if p == 1 then 
		special.qixiaodui = true
	else
		special.qixiaodui = false
	end

	p = math.modf(num / math.pow(10,6)) % 10
	if p == 1 then 
		special.yaojiu = true
	else
		special.yaojiu = false
	end

	p = math.modf(num / math.pow(10,7)) % 10
	if p == 1 then 
		special.qingdui = true
	else
		special.qingdui = false
	end

	p = math.modf(num / math.pow(10,8)) % 10
	if p == 1 then 
		special.ziyise = true
	else
		special.ziyise = false
	end

	p = math.modf(num / math.pow(10,9)) % 10
	if p == 1 then 
		special.shisanyao = true
	else
		special.shisanyao = false
	end

	return special
end

function M.GetRoomDataFromId(id)
	for k,v in pairs(M.roomData) do
		if v.id == id then 
			return v 
		end
	end
	return nil 
end

--[[
	roomData:
    {
        "roomFeeType":1,
        "enterMinCoin":0,
        "playerNum":4,  --人数
        "initScore":0,
        "payType":0,  --付费方式1房主付,2 AA付,3 大赢家付
        "enterMaxCoin":0,
        "roomFee":2,  --房费
        "baNum":0,  --把数/局数
        "name":"",
        "id":1,
        "roomType":1
    },
    {
        "roomFeeType":1,
        "enterMinCoin":0,
        "playerNum":4,
        "initScore":0,
        "payType":0,
        "enterMaxCoin":0,
        "roomFee":4,
        "baNum":0,
        "name":"",
        "id":2,
        "roomType":1
    },
--]]


return M;



