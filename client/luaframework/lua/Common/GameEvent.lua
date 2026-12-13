GameEvent = {
	ShowUI	= "ShowUI",				--显示UI
	CloseUI	= "CloseUI",			--关闭UI
	SetScreenOrientation = "SetScreenOrientation",	--设置屏幕比例
	PlayBGM	= "PlayBGM",			--播放BGM
	PlaySFX	= "PlaySFX",			--播放SFX
	OpenBGM = "OpenBGM",			--开启BGM
	CloseBGM = "CloseBGM",			--关闭BGM
	OpenSFX = "OpenSFX",			--开启SFX
	CloseSFX = "CloseSFX",			--关闭SFX
	SFXVolume = "SFXVolume",		--设置SFX
	BGMVolume = "BGMVolume",		--设置BGM

	StartBeat = "StartBeat",		--开始发心跳包
	StopBeat = "StopBeat",			--停止发心跳包

	NetReconnect = "NetReconnect", --网络重连
	NetReconnectBySelf = "NetReconnectBySelf", --手动网络重连
	HeartbeatPong = "HeartbeatPong", --收到心跳(1001)回包,用于切后台10秒宽限期内回前台时主动验活

	RequestTimeOut = "RequestTimeOut",	--请求超时

	OnAuthResultHandler = "OnAuthResultHandler",	--第三方授权成功
	OnGetUserInfoResultHandler = "OnGetUserInfoResultHandler",	--第三方获取用户信息成功
		OnWechatAuthResp = "OnWechatAuthResp",	--微信授权回调(code/取消/失败)
	OnShareResultHandler = "OnShareResultHandler",	--第三方分享成功
	OnGetFriendsResultHandler = "OnGetFriendsResultHandler",	--第三方获取好友列表成功
	OnFollowFriendResultHandler = "OnFollowFriendResultHandler",	--第三方获取好友列表成功

	GCVoiceOnJoinRoomComplete = "GCVoiceOnJoinRoomComplete",	--语音加入房间回调
	GCVoiceOnQuitRoomComplete = "GCVoiceOnQuitRoomComplete",	--语音离开房间回调
	GCVoiceOnApplyMessageKeyComplete = "GCVoiceOnApplyMessageKeyComplete",	--语音应用消息key回调
	GCVoiceOnUploadReccordFileComplete = "GCVoiceOnUploadReccordFileComplete",	--语音上传录音文件回调
	GCVoiceOnDownloadRecordFileComplete = "GCVoiceOnDownloadRecordFileComplete",	--语音下载录音文件回调
	GCVoiceOnPlayRecordFilComplete = "GCVoiceOnPlayRecordFilComplete",	--语音播放完成回调

	URLACTIVE = "URLACTIVE",	--url唤醒

	MissionSignIn = "MissionTarget",	--去完成任务

	CreatRoomFromClub = "CreatRoomFromClub",
	JoinRoomFromClub = "JoinRoomFromClub",
	PlayVideoFromClub = "PlayVideoFromClub",
	
}