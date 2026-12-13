require "Common.define"
require "Common.functions"
require "Common.GameEvent"
local globalData = require "Common.GlobalData"
local gameInfo = require "Common.GameInfo"
local luaConfig = require "Common.LuaAppConfig"
local Event = require "events"

local beatEvent = nil
local loopTime = 1
local loopTimer = 0.0

local lostPacketCountr = 0	--only handle heartbeatPacket
-- 原值1:心跳(1001)每10秒发一次,单次回包延迟超过5秒(网络抖动/GC卡顿/后台调度延迟等,不代表真断线)
-- 就立即整体断开重连(StartReconnect会清连接+回登录服重登)。这是"跑得快/十三水反复卡死/花屏"顽疾的
-- 上游放大器:生产日志显示同一玩家几分钟内反复触发十几次"重连",间隔多为12~30秒,与心跳周期吻合，
-- 远超真实手动断线重连频率。改成连续3次才判定真断线,减少误报。
local maxLostCount = 3
-- 单次心跳超时阈值跟着luaConfig.HeartbeatTimeout走(而不是写死数字)，
-- 保证它始终跟luaConfig.BeatTime(心跳发送间隔)是同一套配置改出来的，
-- 避免以后只改其中一个导致"感知时间"跟直觉公式对不上。
local heartbeatTimeout = luaConfig.HeartbeatTimeout or 6

local M = {}
M.cmdListener = {}
M.sendRequest = {}

-- 已被服务端废弃或未实现的协议号，不弹出超时提示、不弹遮罩
local ignoreTimeoutCmds = {
	["1002"]=true, ["1003"]=true, ["1005"]=true, ["1006"]=true, ["1007"]=true,
	["1009"]=true, ["1010"]=true, ["1012"]=true, ["1013"]=true, ["1014"]=true,
	["1015"]=true, ["1016"]=true, ["1017"]=true, ["1018"]=true, ["1019"]=true,
	["1020"]=true, ["1021"]=true, ["1022"]=true, ["1023"]=true, ["1024"]=true,
	["1025"]=true, ["1031"]=true, ["1033"]=true, ["1037"]=true, ["1038"]=true,
	["1097"]=true, ["1107"]=true, ["1109"]=true, ["1114"]=true, ["1120"]=true, 
	["1121"]=true, ["1122"]=true, ["1123"]=true, ["1124"]=true, ["1127"]=true, 
	["1131"]=true, ["1132"]=true, ["1133"]=true, ["1149"]=true, ["1150"]=true,
	["1156"]=true, ["1161"]=true, ["1180"]=true, ["1190"]=true, ["1300"]=true,
	-- 麻将(12xx)「发后不回包」的请求：1231(出牌/吃碰杠胡过)服务端只在失败时回包、成功走1232广播；
	-- 1216(插花)只广播1217。二者若不忽略会每步操作 6 秒后误弹「网络超时,code:1231/1216」。
	["1216"]=true, ["1231"]=true,
}

function M.Init()

	M.cmdListener = {}
	M.sendRequest = {}

	local cmd_socket_error = require "Network.cmd.socket_error"
	local cmd_connection = require "Network.cmd.connection"
	local cmd_connection_lost = require "Network.cmd.connection_lost"
	local cmd_connection_retry = require "Network.cmd.connection_retry"
	local cmd_connection_resume = require "Network.cmd.connection_resume"
	local cmd_ping_pong = require "Network.cmd.ping_pong"
	local cmd_login = require "Network.cmd.login"
	local cmd_login_error = require "Network.cmd.login_error"
	networkMgr:AddEventListener(cmd_socket_error.cmd, Sfs2X.Core.EventListenerDelegate(cmd_socket_error.listener))
	networkMgr:AddEventListener(cmd_connection.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection.listener))
	networkMgr:AddEventListener(cmd_connection_lost.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection_lost.listener))
	networkMgr:AddEventListener(cmd_connection_retry.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection_retry.listener))
	networkMgr:AddEventListener(cmd_connection_resume.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection_resume.listener))
	networkMgr:AddEventListener(cmd_ping_pong.cmd, Sfs2X.Core.EventListenerDelegate(cmd_ping_pong.listener))
	networkMgr:AddEventListener(cmd_login.cmd, Sfs2X.Core.EventListenerDelegate(cmd_login.listener))
	networkMgr:AddEventListener(cmd_login_error.cmd, Sfs2X.Core.EventListenerDelegate(cmd_login_error.listener))
	networkMgr:AddEventListener(Sfs2X.Core.SFSEvent.EXTENSION_RESPONSE, Sfs2X.Core.EventListenerDelegate(M.OnExtensionResponse))

	M.AddHall()
	-- M.AddDouDiZhu()

	-- M.AddNiuNiu()
	-- M.AddWuRenNiuNiu()

	 --M.AddJunLiMahjong()

	-- M.AddPaiJiu()
	--M.AddXiaPai()
	--
	--M.AddShunZi()
	--
	--M.AddChuanZhen()

	if beatEvent ~= nil then
		UpdateBeat:RemoveListener(beatEvent)
	end
	beatEvent = UpdateBeat:CreateListener(M.LoopCheck)
	UpdateBeat:AddListener(beatEvent)
	--logNet("CmdHandler.Init!!")
end

function M.Unload()
	local cmd_socket_error = require "Network.cmd.socket_error"
	local cmd_connection = require "Network.cmd.connection"
	local cmd_connection_lost = require "Network.cmd.connection_lost"
	local cmd_connection_retry = require "Network.cmd.connection_retry"
	local cmd_connection_resume = require "Network.cmd.connection_resume"
	local cmd_ping_pong = require "Network.cmd.ping_pong"
	local cmd_login = require "Network.cmd.login"
	local cmd_login_error = require "Network.cmd.login_error"
	networkMgr:RemoveEventListener(cmd_socket_error.cmd, Sfs2X.Core.EventListenerDelegate(cmd_socket_error.listener))
	networkMgr:RemoveEventListener(cmd_connection.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection.listener))
	networkMgr:RemoveEventListener(cmd_connection_lost.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection_lost.listener))
	networkMgr:RemoveEventListener(cmd_connection_retry.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection_retry.listener))
	networkMgr:RemoveEventListener(cmd_connection_resume.cmd, Sfs2X.Core.EventListenerDelegate(cmd_connection_resume.listener))
	networkMgr:RemoveEventListener(cmd_ping_pong.cmd, Sfs2X.Core.EventListenerDelegate(cmd_ping_pong.listener))
	networkMgr:RemoveEventListener(cmd_login.cmd, Sfs2X.Core.EventListenerDelegate(cmd_login.listener))
	networkMgr:RemoveEventListener(cmd_login_error.cmd, Sfs2X.Core.EventListenerDelegate(cmd_login_error.listener))
	networkMgr:RemoveEventListener(Sfs2X.Core.SFSEvent.EXTENSION_RESPONSE, Sfs2X.Core.EventListenerDelegate(M.OnExtensionResponse))

	M.RemoveHall()

	M.RemoveJunLiMahjong()

	M.RemoveXiaPai()

	M.RemoveBaoZi()

	M.cmdListener = {}
	M.sendRequest = {}

	if beatEvent ~= nil then
		UpdateBeat:RemoveListener(beatEvent)
	end
	--logNet("CmdHandler.Unload!!")
end

--M.Init()

-- 登出/切换账号清理：停心跳 + 清空待回应请求队列 + 复位丢包计数 + 断开连接。
-- 否则旧连接关闭后心跳1001仍在发、旧请求5秒超时 → 误报"网络较差/与服务器断开"，导致无法切换账号。
function M.CleanupForLogout()
	Event.Brocast(GameEvent.StopBeat, {})
	M.sendRequest = {}
	lostPacketCountr = 0
	if nil ~= globalData then globalData.ReconnectLogin = false end
	if IsPanelActive("RequestingPanel") then Event.Brocast(GameEvent.CloseUI, "RequestingPanel") end
	if IsPanelActive("TipPanel") then Event.Brocast(GameEvent.CloseUI, "TipPanel") end
	networkMgr:Stop()
end

-- 重连前清理：停心跳 + 清空旧请求队列 + 断开旧连接，但不清 ReconnectLogin 标记。
-- 避免切后台前的旧请求/心跳回来后超时，干扰新的重连流程。
function M.CleanupForReconnect()
	Event.Brocast(GameEvent.StopBeat, {})
	M.sendRequest = {}
	lostPacketCountr = 0
	if IsPanelActive("RequestingPanel") then Event.Brocast(GameEvent.CloseUI, "RequestingPanel") end
	networkMgr:Stop()
end

-- 切后台10秒宽限期用：只停心跳发送 + 清空排队请求的墙钟计时，不动 socket。
-- M.sendRequest 里的超时判定用的是 os.time()(墙钟)而不是帧时间，如果不清空，
-- 后台呆几秒回来后 LoopCheck 一算"墙钟已过5秒"会把切后台前的请求误判成丢包，
-- 白白消耗 maxLostCount 的容错额度。socket 留着，宽限期内回来直接复用。
function M.PauseHeartbeatForBackground()
	Event.Brocast(GameEvent.StopBeat, {})
	M.sendRequest = {}
	lostPacketCountr = 0
end

function M.OnExtensionResponse(evt)
	--logNet("OnExtensionResponse")
	local cmd = LuaHelper.GetBaseEventParam(evt,"cmd")
	--logNet("OnExtensionResponse:"..cmd)
	-- 【根治·吓牌回放串局/错乱】回放是只读的,牌桌面板用的是同一套 1711/1716... 事件回调。
	-- "牌局结束马上看回放"时玩家仍连在直播房间(人机房持续发牌),服务器推来的实时吓牌消息(1703~1799)
	-- 会经此分发→广播到牌桌,与回放协程广播的消息交错 →"回放播着跳到第N局、像多个回放一起播、少牌乱牌"。
	-- 杀App后一切正常,正是因为杀进程断开了Socket、不再收实时消息。回放自身的消息是协程 Event.Brocast,
	-- 不经过本函数,因此这里只丢弃【实时】的吓牌对局消息,回放不受影响。
	-- 判据用"回放面板是否在显示"(IsPanelActive):自纠正、不依赖全局标记,面板池化关闭后即为 false,
	-- 退出回放返回直播房间立即恢复收实时消息,绝不会误伤直播。(1703~1799 已核实为吓牌独占,无其它游戏冲突)
	if IsPanelActive("XiaPaiReplayPanel") then
		local cmdNum = tonumber(cmd)
		if (nil ~= cmdNum) and (cmdNum >= 1703) and (cmdNum <= 1799) then
			return
		end
	end
	if M.cmdListener[cmd] ~= nil then
		M.CheckRequestTime(cmd)
		M.cmdListener[cmd](evt)
	else
		logNet("no cmd:"..cmd)
	end
end

function M.Send(cmd, request)
	local tbl = {}
	tbl.cmd = cmd
	tbl.time = os.time()
	tbl.request = request
	table.insert(M.sendRequest,tbl)
	networkMgr:Send(request)
	-- 只在关键操作时显示RequestingPanel（原版用独立Canvas不挡点击，我们没有分层Canvas所以会挡住）
	-- 心跳(1001)、废弃协议、以及一些查询类请求不弹遮罩
	if not ignoreTimeoutCmds[tostring(cmd)] and cmd ~= "1001" and cmd ~= "1008" and cmd ~= "1160" and cmd ~= "1162" and cmd ~= "1715" and cmd ~= "1718" and cmd ~= "1720" and cmd ~= "1740" and cmd ~= "1200" and cmd ~= "1126" then
		UnityEditorLog("M.Send(cmd, request) ShowUI RequestingPanel")
		Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
	end
end

function M.CheckRequestTime(cmd)
	for i = #M.sendRequest, 1, -1 do
		local request = M.sendRequest[i]
		if request.cmd == cmd then
			table.remove(M.sendRequest,i)
			lostPacketCountr = 0
			--logNet(string.format("CheckRequestTime cmd:%s",request.cmd))
			if IsPanelActive("RequestingPanel") then
				UnityEditorLog("M.CheckRequestTime(cmd) CloseUI RequestingPanel")
				Event.Brocast(GameEvent.CloseUI,"RequestingPanel")
			end
		end
	end
end

function M.LoopCheck()
	local delta = Time.deltaTime or Time.unscaledDeltaTime
	loopTimer = loopTimer + delta
	if loopTimer >= loopTime then
		loopTimer = 0.0
		for i = #M.sendRequest, 1, -1 do
			local request = M.sendRequest[i]
			if os.time() - request.time > heartbeatTimeout then
				--超时未收到请求回调
				table.remove(M.sendRequest,i)
				if tostring(request.cmd) == "1001" then
					if not globalData.ReconnectLogin then   --如果当前正在重连就不要断网了~ --2021.1.19
						Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "当前网络状态较差，正在重连",time = 2})
						lostPacketCountr = lostPacketCountr + 1
						if lostPacketCountr >= maxLostCount then
							lostPacketCountr = 0
							Event.Brocast(GameEvent.NetReconnectBySelf,{})
						end
					end
				elseif ignoreTimeoutCmds[tostring(request.cmd)] then
					-- 忽略已被服务端废弃或未实现的指令的超时提示
				else
					Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("网络超时,code:%s",request.cmd)})
				end
				logNet(string.format("消息包超时[%s]",request.cmd))
				--Event.Brocast(GameEvent.RequestTimeOut, request)
				--Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=string.format("网络超时,code:%s",request.cmd)})
			end
		end
	end
end

-- 大厅
function M.AddHall()
	local cmd_1001 = require "Network.cmd.1001"
	local cmd_1002 = require "Network.cmd.1002"
	local cmd_1003 = require "Network.cmd.1003"
	local cmd_1005 = require "Network.cmd.1005"
	local cmd_1006 = require "Network.cmd.1006"
	local cmd_1007 = require "Network.cmd.1007"
	local cmd_1008 = require "Network.cmd.1008"
	local cmd_1009 = require "Network.cmd.1009"
	local cmd_1010 = require "Network.cmd.1010"
	local cmd_1012 = require "Network.cmd.1012"
	local cmd_1013 = require "Network.cmd.1013"
	local cmd_1014 = require "Network.cmd.1014"
	local cmd_1015 = require "Network.cmd.1015"
	local cmd_1016 = require "Network.cmd.1016"
	local cmd_1017 = require "Network.cmd.1017"
	local cmd_1018 = require "Network.cmd.1018"
	local cmd_1019 = require "Network.cmd.1019"
	local cmd_1020 = require "Network.cmd.1020"
	local cmd_1021 = require "Network.cmd.1021"
	local cmd_1022 = require "Network.cmd.1022"
	local cmd_1023 = require "Network.cmd.1023"
	local cmd_1024 = require "Network.cmd.1024"
	local cmd_1025 = require "Network.cmd.1025"
	local cmd_1031 = require "Network.cmd.1031"
	local cmd_1033 = require "Network.cmd.1033"
	local cmd_1037 = require "Network.cmd.1037"
	local cmd_1038 = require "Network.cmd.1038"
	local cmd_1099 = require "Network.cmd.1099"
	local cmd_1101 = require "Network.cmd.1101"
	local cmd_1102 = require "Network.cmd.1102"
	local cmd_1103 = require "Network.cmd.1103"
	local cmd_1104 = require "Network.cmd.1104"
	local cmd_1105 = require "Network.cmd.1105"
	local cmd_1106 = require "Network.cmd.1106"
	local cmd_1107 = require "Network.cmd.1107"
	local cmd_1108 = require "Network.cmd.1108"
	local cmd_1110 = require "Network.cmd.1110"
	local cmd_1111 = require "Network.cmd.1111"
	local cmd_1112 = require "Network.cmd.1112"
	local cmd_1113 = require "Network.cmd.1113"
	local cmd_1114 = require "Network.cmd.1114"
	local cmd_1116 = require "Network.cmd.1116"
	local cmd_1120 = require "Network.cmd.1120"
	local cmd_1121 = require "Network.cmd.1121"
	local cmd_1122 = require "Network.cmd.1122"
	local cmd_1123 = require "Network.cmd.1123"
	local cmd_1124 = require "Network.cmd.1124"
	local cmd_1125 = require "Network.cmd.1125"
	local cmd_1126 = require "Network.cmd.1126"
	local cmd_1127 = require "Network.cmd.1127"
	local cmd_1129 = require "Network.cmd.1129"
	local cmd_1130 = require "Network.cmd.1130"
	local cmd_1131 = require "Network.cmd.1131"
	local cmd_1132 = require "Network.cmd.1132"
	local cmd_1133 = require "Network.cmd.1133"
	local cmd_1134 = require "Network.cmd.1134"
	local cmd_1140 = require "Network.cmd.1140"
	local cmd_1141 = require "Network.cmd.1141"
	local cmd_1142 = require "Network.cmd.1142"
	local cmd_1143 = require "Network.cmd.1143"

	local cmd_1146 = require "Network.cmd.1146"
	local cmd_1147 = require "Network.cmd.1147"
	local cmd_1149 = require "Network.cmd.1149"
	local cmd_1150 = require "Network.cmd.1150"
	local cmd_1153 = require "Network.cmd.1153"
	local cmd_1301 = require "Network.cmd.1301"
	local cmd_1154 = require "Network.cmd.1154"
	local cmd_1135 = require "Network.cmd.1135"
	local cmd_1155 = require "Network.cmd.1155"
	local cmd_1152 = require "Network.cmd.1152"
	local cmd_1155BZ = require "Network.cmd.1155BZ"
	local cmd_1155MJ = require "Network.cmd.1155MJ"
	local cmd_1155SZ = require "Network.cmd.1155SZ"
	local cmd_1155SSZ = require "Network.cmd.1155SSZ"
	local cmd_1155PDK = require "Network.cmd.1155PDK"
	local cmd_1155CZ = require "Network.cmd.1155CZ"
	local cmd_1156 = require "Network.cmd.1156"
	local cmd_1192 = require "Network.cmd.1192"
	local cmd_1193 = require "Network.cmd.1193"
	local cmd_1158 = require "Network.cmd.1158"
	local cmd_1097 = require "Network.cmd.1097"
	local cmd_1157 = require "Network.cmd.1157"
	local cmd_1159 = require "Network.cmd.1159"
	local cmd_1302 = require "Network.cmd.1302"
	local cmd_1160 = require "Network.cmd.1160"
	local cmd_1161 = require "Network.cmd.1161"
	local cmd_1162 = require "Network.cmd.1162"

	local cmd_1170 = require "Network.cmd.1170"
	local cmd_1171 = require "Network.cmd.1171"
	local cmd_1172 = require "Network.cmd.1172"
	local cmd_1173 = require "Network.cmd.1173"
	local cmd_1174 = require "Network.cmd.1174"
	local cmd_1175 = require "Network.cmd.1175"
	local cmd_1176 = require "Network.cmd.1176"
	local cmd_1177 = require "Network.cmd.1177"
	local cmd_1178 = require "Network.cmd.1178"
	local cmd_1181 = require "Network.cmd.1181"

	local cmd_1200 = require "Network.cmd.1200"
	local cmd_1300 = require "Network.cmd.1300"
	local cmd_1500 = require "Network.cmd.1500"

	local cmd_1180 = require "Network.cmd.1180"
	local cmd_1190 = require "Network.cmd.1190"

	M.cmdListener[cmd_1001.cmd] = cmd_1001.listener
	M.cmdListener[cmd_1002.cmd] = cmd_1002.listener
	M.cmdListener[cmd_1003.cmd] = cmd_1003.listener
	M.cmdListener[cmd_1005.cmd] = cmd_1005.listener
	M.cmdListener[cmd_1006.cmd] = cmd_1006.listener
	M.cmdListener[cmd_1007.cmd] = cmd_1007.listener
	M.cmdListener[cmd_1008.cmd] = cmd_1008.listener
	M.cmdListener[cmd_1009.cmd] = cmd_1009.listener
	M.cmdListener[cmd_1010.cmd] = cmd_1010.listener
	M.cmdListener[cmd_1012.cmd] = cmd_1012.listener
	M.cmdListener[cmd_1013.cmd] = cmd_1013.listener
	M.cmdListener[cmd_1014.cmd] = cmd_1014.listener
	M.cmdListener[cmd_1015.cmd] = cmd_1015.listener
	M.cmdListener[cmd_1016.cmd] = cmd_1016.listener
	M.cmdListener[cmd_1017.cmd] = cmd_1017.listener
	M.cmdListener[cmd_1018.cmd] = cmd_1018.listener
	M.cmdListener[cmd_1019.cmd] = cmd_1019.listener
	M.cmdListener[cmd_1020.cmd] = cmd_1020.listener
	M.cmdListener[cmd_1021.cmd] = cmd_1021.listener
	M.cmdListener[cmd_1022.cmd] = cmd_1022.listener
	M.cmdListener[cmd_1023.cmd] = cmd_1023.listener
	M.cmdListener[cmd_1024.cmd] = cmd_1024.listener
	M.cmdListener[cmd_1025.cmd] = cmd_1025.listener
	M.cmdListener[cmd_1031.cmd] = cmd_1031.listener
	M.cmdListener[cmd_1033.cmd] = cmd_1033.listener
	M.cmdListener[cmd_1037.cmd] = cmd_1037.listener
	M.cmdListener[cmd_1099.cmd] = cmd_1099.listener
	M.cmdListener[cmd_1101.cmd] = cmd_1101.listener
	M.cmdListener[cmd_1102.cmd] = cmd_1102.listener
	M.cmdListener[cmd_1103.cmd] = cmd_1103.listener
	M.cmdListener[cmd_1104.cmd] = cmd_1104.listener
	M.cmdListener[cmd_1105.cmd] = cmd_1105.listener
	M.cmdListener[cmd_1106.cmd] = cmd_1106.listener
	M.cmdListener[cmd_1107.cmd] = cmd_1107.listener
	M.cmdListener[cmd_1108.cmd] = cmd_1108.listener
	M.cmdListener[cmd_1110.cmd] = cmd_1110.listener
	M.cmdListener[cmd_1111.cmd] = cmd_1111.listener
	M.cmdListener[cmd_1112.cmd] = cmd_1112.listener
	M.cmdListener[cmd_1113.cmd] = cmd_1113.listener
	M.cmdListener[cmd_1114.cmd] = cmd_1114.listener
	M.cmdListener[cmd_1116.cmd] = cmd_1116.listener
	M.cmdListener[cmd_1120.cmd] = cmd_1120.listener
	M.cmdListener[cmd_1121.cmd] = cmd_1121.listener
	M.cmdListener[cmd_1122.cmd] = cmd_1122.listener
	M.cmdListener[cmd_1123.cmd] = cmd_1123.listener
	M.cmdListener[cmd_1124.cmd] = cmd_1124.listener
	M.cmdListener[cmd_1125.cmd] = cmd_1125.listener
	M.cmdListener[cmd_1126.cmd] = cmd_1126.listener
	M.cmdListener[cmd_1127.cmd] = cmd_1127.listener
	M.cmdListener[cmd_1129.cmd] = cmd_1129.listener
	M.cmdListener[cmd_1130.cmd] = cmd_1130.listener
	M.cmdListener[cmd_1131.cmd] = cmd_1131.listener
	M.cmdListener[cmd_1132.cmd] = cmd_1132.listener
	M.cmdListener[cmd_1133.cmd] = cmd_1133.listener
	M.cmdListener[cmd_1134.cmd] = cmd_1134.listener
	M.cmdListener[cmd_1140.cmd] = cmd_1140.listener
	M.cmdListener[cmd_1141.cmd] = cmd_1141.listener
	M.cmdListener[cmd_1142.cmd] = cmd_1142.listener
	M.cmdListener[cmd_1143.cmd] = cmd_1143.listener

	M.cmdListener[cmd_1146.cmd] = cmd_1146.listener
	M.cmdListener[cmd_1147.cmd] = cmd_1147.listener
	M.cmdListener[cmd_1149.cmd] = cmd_1149.listener
	M.cmdListener[cmd_1150.cmd] = cmd_1150.listener
	M.cmdListener[cmd_1153.cmd] = cmd_1153.listener
	M.cmdListener[cmd_1301.cmd] = cmd_1301.listener
	M.cmdListener[cmd_1154.cmd] = cmd_1154.listener
	M.cmdListener[cmd_1135.cmd] = cmd_1135.listener
	M.cmdListener[cmd_1155.cmd] = cmd_1155.listener
	M.cmdListener[cmd_1155BZ.cmd] = cmd_1155BZ.listener
	M.cmdListener[cmd_1155MJ.cmd] = cmd_1155MJ.listener
	M.cmdListener[cmd_1155SZ.cmd] = cmd_1155SZ.listener
	M.cmdListener[cmd_1155SSZ.cmd] = cmd_1155SSZ.listener
	M.cmdListener[cmd_1155PDK.cmd] = cmd_1155PDK.listener
	M.cmdListener[cmd_1155CZ.cmd] = cmd_1155CZ.listener
	M.cmdListener[cmd_1152.cmd] = cmd_1152.listener
	M.cmdListener[cmd_1156.cmd] = cmd_1156.listener
	M.cmdListener[cmd_1192.cmd] = cmd_1192.listener
	M.cmdListener[cmd_1193.cmd] = cmd_1193.listener
	M.cmdListener[cmd_1158.cmd] = cmd_1158.listener
	M.cmdListener[cmd_1097.cmd] = cmd_1097.listener
	M.cmdListener[cmd_1157.cmd] = cmd_1157.listener
	M.cmdListener[cmd_1159.cmd] = cmd_1159.listener
	M.cmdListener[cmd_1302.cmd] = cmd_1302.listener
	M.cmdListener[cmd_1160.cmd] = cmd_1160.listener
	M.cmdListener[cmd_1161.cmd] = cmd_1161.listener
	M.cmdListener[cmd_1162.cmd] = cmd_1162.listener

	M.cmdListener[cmd_1170.cmd] = cmd_1170.listener
	M.cmdListener[cmd_1171.cmd] = cmd_1171.listener
	M.cmdListener[cmd_1172.cmd] = cmd_1172.listener
	M.cmdListener[cmd_1173.cmd] = cmd_1173.listener
	M.cmdListener[cmd_1174.cmd] = cmd_1174.listener
	M.cmdListener[cmd_1175.cmd] = cmd_1175.listener
	M.cmdListener[cmd_1176.cmd] = cmd_1176.listener
	M.cmdListener[cmd_1177.cmd] = cmd_1177.listener
	M.cmdListener[cmd_1178.cmd] = cmd_1178.listener
	M.cmdListener[cmd_1181.cmd] = cmd_1181.listener

	M.cmdListener[cmd_1200.cmd] = cmd_1200.listener
	M.cmdListener[cmd_1300.cmd] = cmd_1300.listener
	M.cmdListener[cmd_1500.cmd] = cmd_1500.listener

	M.cmdListener[cmd_1190.cmd] = cmd_1190.listener
	M.cmdListener[cmd_1180.cmd] = cmd_1180.listener
end

function M.RemoveHall()
	local cmd_1001 = require "Network.cmd.1001"
	local cmd_1002 = require "Network.cmd.1002"
	local cmd_1003 = require "Network.cmd.1003"
	local cmd_1005 = require "Network.cmd.1005"
	local cmd_1006 = require "Network.cmd.1006"
	local cmd_1007 = require "Network.cmd.1007"
	local cmd_1008 = require "Network.cmd.1008"
	local cmd_1009 = require "Network.cmd.1009"
	local cmd_1010 = require "Network.cmd.1010"
	local cmd_1012 = require "Network.cmd.1012"
	local cmd_1013 = require "Network.cmd.1013"
	local cmd_1014 = require "Network.cmd.1014"
	local cmd_1015 = require "Network.cmd.1015"
	local cmd_1016 = require "Network.cmd.1016"
	local cmd_1017 = require "Network.cmd.1017"
	local cmd_1018 = require "Network.cmd.1018"
	local cmd_1019 = require "Network.cmd.1019"
	local cmd_1020 = require "Network.cmd.1020"
	local cmd_1021 = require "Network.cmd.1021"
	local cmd_1022 = require "Network.cmd.1022"
	local cmd_1023 = require "Network.cmd.1023"
	local cmd_1024 = require "Network.cmd.1024"
	local cmd_1025 = require "Network.cmd.1025"
	local cmd_1031 = require "Network.cmd.1031"
	local cmd_1033 = require "Network.cmd.1033"
	local cmd_1037 = require "Network.cmd.1037"
	local cmd_1038 = require "Network.cmd.1038"
	local cmd_1099 = require "Network.cmd.1099"
	local cmd_1101 = require "Network.cmd.1101"
	local cmd_1102 = require "Network.cmd.1102"
	local cmd_1103 = require "Network.cmd.1103"
	local cmd_1104 = require "Network.cmd.1104"
	local cmd_1105 = require "Network.cmd.1105"
	local cmd_1106 = require "Network.cmd.1106"
	local cmd_1107 = require "Network.cmd.1107"
	local cmd_1108 = require "Network.cmd.1108"
	local cmd_1110 = require "Network.cmd.1110"
	local cmd_1111 = require "Network.cmd.1111"
	local cmd_1112 = require "Network.cmd.1112"
	local cmd_1113 = require "Network.cmd.1113"
	local cmd_1114 = require "Network.cmd.1114"
	local cmd_1116 = require "Network.cmd.1116"
	local cmd_1120 = require "Network.cmd.1120"
	local cmd_1121 = require "Network.cmd.1121"
	local cmd_1122 = require "Network.cmd.1122"
	local cmd_1123 = require "Network.cmd.1123"
	local cmd_1124 = require "Network.cmd.1124"
	local cmd_1125 = require "Network.cmd.1125"
	local cmd_1126 = require "Network.cmd.1126"
	local cmd_1127 = require "Network.cmd.1127"
	local cmd_1129 = require "Network.cmd.1129"
	local cmd_1130 = require "Network.cmd.1130"
	local cmd_1131 = require "Network.cmd.1131"
	local cmd_1132 = require "Network.cmd.1132"
	local cmd_1133 = require "Network.cmd.1133"
	local cmd_1134 = require "Network.cmd.1134"
	local cmd_1140 = require "Network.cmd.1140"
	local cmd_1141 = require "Network.cmd.1141"
	local cmd_1142 = require "Network.cmd.1142"
	local cmd_1143 = require "Network.cmd.1143"

	local cmd_1146 = require "Network.cmd.1146"
	local cmd_1147 = require "Network.cmd.1147"
	local cmd_1149 = require "Network.cmd.1149"
	local cmd_1150 = require "Network.cmd.1150"
	local cmd_1153 = require "Network.cmd.1153"
	local cmd_1301 = require "Network.cmd.1301"
	local cmd_1154 = require "Network.cmd.1154"
	local cmd_1135 = require "Network.cmd.1135"
	local cmd_1155 = require "Network.cmd.1155"
	local cmd_1155BZ = require "Network.cmd.1155BZ"
	local cmd_1155MJ = require "Network.cmd.1155MJ"
	local cmd_1155SZ = require "Network.cmd.1155SZ"
	local cmd_1155SSZ = require "Network.cmd.1155SSZ"
	local cmd_1155PDK = require "Network.cmd.1155PDK"
	local cmd_1155CZ = require "Network.cmd.1155CZ"
	local cmd_1152 = require "Network.cmd.1152"
	local cmd_1156 = require "Network.cmd.1156"
	local cmd_1192 = require "Network.cmd.1192"
	local cmd_1193 = require "Network.cmd.1193"
	local cmd_1158 = require "Network.cmd.1158"
	local cmd_1097 = require "Network.cmd.1097"
	local cmd_1157 = require "Network.cmd.1157"
	local cmd_1159 = require "Network.cmd.1159"
	local cmd_1302 = require "Network.cmd.1302"
	local cmd_1160 = require "Network.cmd.1160"
	local cmd_1161 = require "Network.cmd.1161"
	local cmd_1162 = require "Network.cmd.1162"

	local cmd_1170 = require "Network.cmd.1170"
	local cmd_1171 = require "Network.cmd.1171"
	local cmd_1172 = require "Network.cmd.1172"
	local cmd_1173 = require "Network.cmd.1173"
	local cmd_1174 = require "Network.cmd.1174"
	local cmd_1175 = require "Network.cmd.1175"
	local cmd_1176 = require "Network.cmd.1176"
	local cmd_1177 = require "Network.cmd.1177"
	local cmd_1178 = require "Network.cmd.1178"
	local cmd_1181 = require "Network.cmd.1181"

	local cmd_1200 = require "Network.cmd.1200"
	local cmd_1300 = require "Network.cmd.1300"
	local cmd_1500 = require "Network.cmd.1500"

	local cmd_1180 = require "Network.cmd.1180"
	local cmd_1190 = require "Network.cmd.1190"

	M.cmdListener[cmd_1001.cmd] = nil
	M.cmdListener[cmd_1002.cmd] = nil
	M.cmdListener[cmd_1003.cmd] = nil
	M.cmdListener[cmd_1005.cmd] = nil
	M.cmdListener[cmd_1006.cmd] = nil
	M.cmdListener[cmd_1007.cmd] = nil
	M.cmdListener[cmd_1008.cmd] = nil
	M.cmdListener[cmd_1009.cmd] = nil
	M.cmdListener[cmd_1010.cmd] = nil
	M.cmdListener[cmd_1012.cmd] = nil
	M.cmdListener[cmd_1013.cmd] = nil
	M.cmdListener[cmd_1014.cmd] = nil
	M.cmdListener[cmd_1015.cmd] = nil
	M.cmdListener[cmd_1016.cmd] = nil
	M.cmdListener[cmd_1017.cmd] = nil
	M.cmdListener[cmd_1018.cmd] = nil
	M.cmdListener[cmd_1019.cmd] = nil
	M.cmdListener[cmd_1020.cmd] = nil
	M.cmdListener[cmd_1021.cmd] = nil
	M.cmdListener[cmd_1022.cmd] = nil
	M.cmdListener[cmd_1023.cmd] = nil
	M.cmdListener[cmd_1024.cmd] = nil
	M.cmdListener[cmd_1025.cmd] = nil
	M.cmdListener[cmd_1031.cmd] = nil
	M.cmdListener[cmd_1033.cmd] = nil
	M.cmdListener[cmd_1037.cmd] = nil
	M.cmdListener[cmd_1038.cmd] = nil
	M.cmdListener[cmd_1099.cmd] = nil
	M.cmdListener[cmd_1101.cmd] = nil
	M.cmdListener[cmd_1102.cmd] = nil
	M.cmdListener[cmd_1103.cmd] = nil
	M.cmdListener[cmd_1104.cmd] = nil
	M.cmdListener[cmd_1105.cmd] = nil
	M.cmdListener[cmd_1106.cmd] = nil
	M.cmdListener[cmd_1107.cmd] = nil
	M.cmdListener[cmd_1108.cmd] = nil
	M.cmdListener[cmd_1110.cmd] = nil
	M.cmdListener[cmd_1111.cmd] = nil
	M.cmdListener[cmd_1112.cmd] = nil
	M.cmdListener[cmd_1113.cmd] = nil
	M.cmdListener[cmd_1114.cmd] = nil
	M.cmdListener[cmd_1116.cmd] = nil
	M.cmdListener[cmd_1120.cmd] = nil
	M.cmdListener[cmd_1121.cmd] = nil
	M.cmdListener[cmd_1122.cmd] = nil
	M.cmdListener[cmd_1123.cmd] = nil
	M.cmdListener[cmd_1124.cmd] = nil
	M.cmdListener[cmd_1125.cmd] = nil
	M.cmdListener[cmd_1126.cmd] = nil
	M.cmdListener[cmd_1127.cmd] = nil
	M.cmdListener[cmd_1129.cmd] = nil
	M.cmdListener[cmd_1130.cmd] = nil
	M.cmdListener[cmd_1131.cmd] = nil
	M.cmdListener[cmd_1132.cmd] = nil
	M.cmdListener[cmd_1133.cmd] = nil
	M.cmdListener[cmd_1134.cmd] = nil
	M.cmdListener[cmd_1140.cmd] = nil
	M.cmdListener[cmd_1141.cmd] = nil
	M.cmdListener[cmd_1142.cmd] = nil
	M.cmdListener[cmd_1143.cmd] = nil

	M.cmdListener[cmd_1146.cmd] = nil
	M.cmdListener[cmd_1147.cmd] = nil
	M.cmdListener[cmd_1149.cmd] = nil
	M.cmdListener[cmd_1150.cmd] = nil
	M.cmdListener[cmd_1153.cmd] = nil
	M.cmdListener[cmd_1301.cmd] = nil
	M.cmdListener[cmd_1154.cmd] = nil
	M.cmdListener[cmd_1135.cmd] = nil
	M.cmdListener[cmd_1155.cmd] = nil
	M.cmdListener[cmd_1155BZ.cmd] = nil
	M.cmdListener[cmd_1155MJ.cmd] = nil
	M.cmdListener[cmd_1155SZ.cmd] = nil
	M.cmdListener[cmd_1155SSZ.cmd] = nil
	M.cmdListener[cmd_1155PDK.cmd] = nil
	M.cmdListener[cmd_1155CZ.cmd] = nil
	M.cmdListener[cmd_1152.cmd] = nil
	M.cmdListener[cmd_1156.cmd] = nil
	M.cmdListener[cmd_1192.cmd] = nil
	M.cmdListener[cmd_1193.cmd] = nil
	M.cmdListener[cmd_1158.cmd] = nil
	M.cmdListener[cmd_1097.cmd] = nil
	M.cmdListener[cmd_1157.cmd] = nil
	M.cmdListener[cmd_1159.cmd] = nil
	M.cmdListener[cmd_1302.cmd] = nil
	M.cmdListener[cmd_1160.cmd] = nil
	M.cmdListener[cmd_1161.cmd] = nil
	M.cmdListener[cmd_1162.cmd] = nil

	M.cmdListener[cmd_1170.cmd] = nil
	M.cmdListener[cmd_1171.cmd] = nil
	M.cmdListener[cmd_1172.cmd] = nil
	M.cmdListener[cmd_1173.cmd] = nil
	M.cmdListener[cmd_1174.cmd] = nil
	M.cmdListener[cmd_1175.cmd] = nil
	M.cmdListener[cmd_1176.cmd] = nil
	M.cmdListener[cmd_1177.cmd] = nil
	M.cmdListener[cmd_1178.cmd] = nil
	M.cmdListener[cmd_1181.cmd] = nil

	M.cmdListener[cmd_1200.cmd] = nil
	M.cmdListener[cmd_1300.cmd] = nil
	M.cmdListener[cmd_1500.cmd] = nil

	M.cmdListener[cmd_1190.cmd] = nil
	M.cmdListener[cmd_1180.cmd] = nil
end


-- -- 斗地主
-- function M.AddDouDiZhu()
-- 	local douDiZhuCmds = require "Network.cmd.DouDiZhu.Cmds"
-- 	douDiZhuCmds.Add()
-- end

-- function M.RemoveDouDiZhu()
-- 	local douDiZhuCmds = require "Network.cmd.DouDiZhu.Cmds"
-- 	douDiZhuCmds.Remove()
-- end

-- -- 百人牛牛
-- function M.AddNiuNiu()
-- 	local niuNiuCmds = require "Network.cmd.NiuNiu.Cmds"
-- 	niuNiuCmds.Add()
-- end

-- function M.RemoveNiuNiu()
-- 	local niuNiuCmds = require "Network.cmd.NiuNiu.Cmds"
-- 	niuNiuCmds.Remove()
-- end

-- -- 五人牛牛
-- function M.AddWuRenNiuNiu()
-- 	local wuRenNiuNiuCmds = require "Network.cmd.WuRenNiuNiu.Cmds"
-- 	wuRenNiuNiuCmds.Add()
-- end

-- function M.RemoveWuRenNiuNiu()
-- 	local wuRenNiuNiuCmds = require "Network.cmd.WuRenNiuNiu.Cmds"
-- 	wuRenNiuNiuCmds.Remove()
-- end

 -- 钧利麻将
 function M.AddJunLiMahjong()
     local junLiMahjongCmds = require "Network.cmd.JunLiMahjong.Cmds"
     junLiMahjongCmds.Add()
 end

 function M.RemoveJunLiMahjong()
     local junLiMahjongCmds = require "Network.cmd.JunLiMahjong.Cmds"
     junLiMahjongCmds.Remove()
 end

-- pai jiu 
-- function M.AddPaiJiu()
--     local paijiuCmds = require "Network.cmd.PaiJiu.Cmds"
--     paijiuCmds.Add()
-- end

-- function M.RemovePaiJiu()
--     local paijiuCmds = require "Network.cmd.PaiJiu.Cmds"
--     paijiuCmds.Remove()
-- end

function M.AddXiaPai()
    local xiaPaiCmds = require "Network.cmd.XiaPai.Cmds"
    xiaPaiCmds.Add()
end

function M.RemoveXiaPai()
    local xiaPaiCmds = require "Network.cmd.XiaPai.Cmds"
    xiaPaiCmds.Remove()
end

function M.AddBaoZi()
	local baoZiCmds = require "Network.cmd.BaoZi.Cmds"
	baoZiCmds.Add()
end

function M.RemoveBaoZi()
	local baoZiCmds = require "Network.cmd.BaoZi.Cmds"
	baoZiCmds.Remove()
end

function M.AddShiSanShui()
    local shiSanShuiCmds = require "Network.cmd.ShiSanShui.Cmds"
    shiSanShuiCmds.Add()
end

function M.RemoveShiSanShui()
    local shiSanShuiCmds = require "Network.cmd.ShiSanShui.Cmds"
    shiSanShuiCmds.Remove()
end

function M.AddShengSiDu()
	local shengSiDuCmds = require "Network.cmd.ShengSiDu.Cmds"
	shengSiDuCmds.Add()
end

function M.RemoveShengSiDu()
	local shengSiDuCmds = require "Network.cmd.ShengSiDu.Cmds"
	shengSiDuCmds.Remove()
end


-- globalData.AddGameCmd[gameInfo.nameToId("DouDiZhu")] = M.AddDouDiZhu
-- globalData.AddGameCmd[gameInfo.nameToId("NiuNiu")] = M.AddNiuNiu
-- globalData.AddGameCmd[gameInfo.nameToId("WuRenNiuNiu")] = M.AddWuRenNiuNiu
-- globalData.AddGameCmd[gameInfo.nameToId("JunLiMahjong")] = M.AddJunLiMahjong
-- globalData.AddGameCmd[gameInfo.nameToId("PaiJiu")] = M.AddPaiJiu
globalData.AddGameCmd[gameInfo.nameToId("XiaPai")] = M.AddXiaPai
globalData.AddGameCmd[gameInfo.nameToId("BaoZi")] = M.AddBaoZi
globalData.AddGameCmd[gameInfo.nameToId("JunLiMahjong")] = M.AddJunLiMahjong
globalData.AddGameCmd[gameInfo.nameToId("ShiSanShui")] = M.AddShiSanShui
globalData.AddGameCmd[gameInfo.nameToId("ShengSiDu")] = M.AddShengSiDu




return M