---
--- 吓牌 Lua 配置文件（修改版 - 对接Go后端）
---
require "Common.define"

local M = {}

M.OpenIphoneLogin = false  -- 关闭手机登陆，使用账号登陆

-- ===== Go后端地址 =====
-- 【无感切换】域名不再硬编码：C# 启动时已从 OSS 的 domain.json 拉取当前域名写入 AppConst.Host，
--   这里直接读 AppConst.Host。迁移服务器/换域名时只改 OSS 上的 domain.json，玩家无需重装/热更。
--   本地调试连 127.0.0.1 时仍可临时把 useLocal 改成 true(勿提交)。
-- 【血泪坑】不要用 AppConst.DebugMode 之类的 C# const 来自动切换环境:它在 tolua wrap 里被
--   RegConstant 按"生成时的值"(编辑器=true)烤死成固定值,打包真机后 Lua 读到的仍是 true,
--   会误判成本地环境去连 127.0.0.1,导致真机点登录无反应(连的是手机自己,根本到不了服务器)。
--   Application.isEditor / Application.platform 在本项目的 wrap 里都没注册,Lua 取不到。
local useLocal = true
local LOCAL_HOST  = "47.243.106.169" -- 阿里云正式服；编辑器本机调试改回 "127.0.0.1"，安卓模拟器用 "10.0.2.2"
local host = useLocal and LOCAL_HOST or AppConst.Host
M.LocalMode = useLocal

-- 【仅本机联调用】允许"本地模拟微信登录"(会登录到所有设备共用的 local-demo 测试账号)。
-- 线上包必须保持 false：开着它时，一旦服务端微信配置没拉到时玩家点微信就会被静默塞进测试号，
-- 自己俱乐部的牌桌全看不到，且没有任何提示。
M.AllowLocalDemoLogin = false

M.HallHost = host
M.HallPort = 9100
M.HallZone = "xiapai"
M.ApiBaseUrl = useLocal and ("http://" .. host .. ":9100") or ("https://" .. host)
M.RegistUrl = M.ApiBaseUrl .. "/api/register"
M.LoginUrl  = M.ApiBaseUrl .. "/api/login"
M.WechatLoginUrl = M.ApiBaseUrl .. "/api/wechat/login"
-- 公开的微信登录配置(是否启用/当前平台是否已配 AppID)，用来决定微信按钮走真实授权还是本地模拟
M.WechatConfigUrl = M.ApiBaseUrl .. "/api/wechat/config"
-- 微信登录平台标识：服务端按此选 AppID(android/ios/web)。iOS 打包时改成 "ios"
M.Platform = "android"
M.RefreshTokenUrl = M.ApiBaseUrl .. "/api/auth/refresh"
-- 登录前拉取的运营提示(服务器维护/强更新)，公开无鉴权；两者互斥
M.NoticeUrl = M.ApiBaseUrl .. "/api/notice"

-- 心跳间隔缩短为5秒(原10秒)，配合下面的超时阈值同步收紧，把断线感知时间从
-- 原来的约26~36秒降到约16秒，同时保留连续3次丢包容错(见CmdHandler.maxLostCount)
-- 避免网络抖动/GC卡顿被单次误判。HeartbeatTimeout留1秒余量给正常网络往返，
-- 不能等于BeatTime本身(否则还没到下一次心跳发送时间前一个就先被判超时,逻辑上没问题但没有余量)。
M.BeatTime = 5
M.HeartbeatTimeout = 6
M.CheckNetTime = 1

-- 以下为stub（暂不使用）
M.VersionUrl = ""
M.DownloadUrl = ""
M.GCloundVoiceAppId = ""
M.GCloundVoiceAppKey = ""
M.GCloundVoiceUrl = ""
M.GCloundVoiceLocalPath = ""
M.Endpoint = ""
M.AccessKeyId = ""
M.AccessKeySecret = ""
M.CaptureFileName = "screenShot.png"
M.CaptureFilePath = ""
M.ADImageUrl = ""
M.DownloadImageUrl = ""
M.RewardImageUrl = ""
M.LogoImageUrl = ""
M.ActivityImageUrl = ""

return M
