--
--
local M = {};

	M.roomId = ""             --房间号
	M.roomType = 0          --房间类型：0-大厅，1-俱乐部房间
	M.roomStatus = 0            --房间状态：0-初始化，1-准备，2-游戏中，3-结算，4-结束
	M.owner = 0          --房主的ID
	M.currentBaNo = 0          --当前把数

	M.playerInfo = {}      --玩家基本信息(参考下文示例)
	M.ruleInfo = {}          --规则信息(参考下文示例)

	M.toTalBet = 0			--桌面总投注
	M.bet = 0  					--跟注

	M.callBetNum = 0  --上一轮的叫牌金额

	M.advanceDirCard = false --本局是否弃牌了

	M.advanceAction = true --本局是否提前操作或者已经操作了, true的情况：没有资格下注，或者下注了~ false的情况，有资格下注，并没有操作

	M.clubId = 0;	--俱乐部ID不为0，为俱乐部房
	M.roomClubId = 0;	 --当前房间的俱乐部

function M.Destroy()
	M.roomId = ""             --房间号
	M.roomType = 0          --房间类型：0-大厅，1-俱乐部房间
	M.roomStatus = 0            --房间状态：0-初始化，1-准备，2-游戏中，3-结算，4-结束
	M.owner = 0          --房主的ID
	M.currentBaNo = 0          --当前把数

	M.playerInfo = {}      --玩家基本信息(参考下文示例)
	M.ruleInfo = {}          --规则信息(参考下文示例)

	M.toTalBet = 0			--桌面总投注
	M.bet = 0  					--跟注

	M.callBetNum = 0  --上一轮的叫牌金额

	M.advanceDirCard = false --本局是否弃牌了

	M.clubId = 0;	--俱乐部ID不为0，为俱乐部房
	M.roomClubId = 0;	 --当前房间的俱乐部

	M.advanceAction = true --本局是否提前操作/已操作(初始化默认 true=无下注资格或已操作)；此前漏重置，复用面板时残留上一局态
	M.roomToken = ""        --房间令牌(ShowViewByArgs 运行时赋值)
	M.chahuaTimeout = 0     --插花时间(运行时赋值)
	M.displayRoomId = ""    --显示用房间号(运行时赋值)
	M.isReplay = nil        --回放标记(运行时赋值)
end

return M;



