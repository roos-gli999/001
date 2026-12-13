local M = {}

function M.Reset()
	M.ID = 0
	M.Name = "Name"
	M.Phone = "13800138000"
	M.NickName = "NickName"
	M.Sex = 0	--0男,1女
	M.Token = ""--
	M.Agents = 0
	M.Gold = 0
	M.Diamond = 0		--房卡数目
	M.RoomCard = 0
	M.MaQuan = 0
	M.Head = ""
	M.HeadSprite = nil
	M.FreeRewardCoin = 0
	M.BankCoin = 0
	M.InviteCode = 0
	M.NiuDou = 0;		--牛豆
	M.longitude = 0     --经度
	M.latitude = 0      --纬度
	M.language = 0		--语言   0-> 普通话  1->方言
end

M.Reset()

M.Sex = 0	--0男,1女
M.Account = ""
M.Passwd = ""
M.AccountType = 0	-- 0试玩，1正式
M.Language = 1
M.LoginType = 0	--0手机，1微信
M.verifyCode = ""
M.loginToken = ""
M.reconnectToken = ""
M.sessionVer = 0
M.longitude = 0     --经度
M.latitude = 0      --纬度
M.language = 0		--语言   0-> 普通话  1->方言

return M

--[[
{
"NickName":"t1700",
"Coin":10000000,
"CurZoomId":0,
"CurRoomId":0,
"Token":"6c3l36ac322864b38340a27cbaad535f42ae",
"TokenTime":"2018-01-14T16:55:43.248923+08:00",
"SignCount":5,
"LastSignDate":"2018-01-13T11:54:11",
"PlayingGame":null,
"Diamond":0,
"Head":"1",
"Agents":2,
"BelongAgent":null,
"Phone":null,
"WxAccount":null,
"RecommenderId":0,
"Recommender":null,
"FreeRewardCoin":0.0,
"BankCoin":0,
"ActionId":0,
"Action":null,
"NetEaseAccount":null,
"RecommendQR":null,
"BlocId":0,
"BelongBloc":null,
"RoomCard":999,
"Sex":0,
"ParentName":null,
"TypeName":"普通玩家",
"MessageTime":"2018-01-14T16:55:43.2333222+08:00",
"QRUrl":"http://119.23.144.219/GBAPI/QRCode/QR.png",
"Name":"t1700",
"Id":1731,
"CreateDate":"2017-11-09T16:14:34"
}
]]

