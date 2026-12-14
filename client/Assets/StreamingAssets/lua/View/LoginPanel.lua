---
--- Created by Administrator.
--- DateTime: 2018/3/27 18:07
--- Des 登陆界面逻辑
---

require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local userData = require "Common.UserData"
local globalData = require "Common.GlobalData"
local json = require "cjson"
local luaAppConfig = require "Common.LuaAppConfig"
local localDataUtils =  require "Util.LocalDataUtils"
local uiUtils = require "Util.UiUtils"
local animationData = require "Logic.AnimationData"

local cmd_connection = require "Network.cmd.connection"
local cmd_login = require "Network.cmd.login"

LoginPanel = {}
local this = LoginPanel

local transform
local gameObject
local luaBehaviour

-- local imageLogo

-- 登录
local loginView
local btnLogin
local btnWechatLogin
local btnXianLiaoLogin
local btnLoginRegist
local inputLoginAccount
local inputLoginPassword
local btnAgreement
local toggleAgree
local textVersion


local btnPhoneLogin
local verificationView
local btnClose
local inputPhone
local inputVerification
local btnGetVerification
local imageCountDown
local textCountDown
local btnVerificationLogin
-- local imageAnim
--注册
local registerView

--找回密码
local retrievePsdView

local saveAccount
local savePassword
local saveType

local wechatLoginning
local wechatLoginTimer
-- 服务端（管理后台「微信登录设置」）是否已开启微信登录并配好当前平台的 AppID/Secret。
-- 未配置时保留本地模拟登录，方便开放平台应用还没下来时联调。
local wechatServerEnabled = false
-- 服务端下发的当前平台微信 AppID（安卓端会动态 registerApp，换 AppID 不用重新打包）
local wechatServerAppId = ""
-- 服务端下发的当前平台微信 Universal Link（iOS 专用，授权回跳域名）
local wechatServerUniversalLink = ""
local IsAgree = true

local timer
-- 在真机且没发现本地resver.txt记录时，当作此版本的初始安装包，这应与实际发布的APK携带的资源版本一致。
local DISPLAY_RES_VERSION = "1.4.52"

---------------------------------------------------------------------
local loginInfo = nil; --登录信息(微信登录时保存,下次直接连接到游戏)

-- 运营强提示遮罩(服务器维护/强更新)：全屏挡登录，非可跳过
local noticeMask = nil
local noticeRunning = false

--启动事件--
function LoginPanel.Init(obj)
    gameObject = obj
    transform = obj.transform
    luaBehaviour = transform:GetComponent("LuaBehaviour")

    this.InitPanel()

    --logWarn("Init lua--->>"..gameObject.name)
end

function LoginPanel.OnEnableView()
    Event.AddListener(cmd_connection.cmd, this.CallbackConnection)
    Event.AddListener(cmd_login.cmd, this.CallbackLogin)

    Event.AddListener(GameEvent.OnAuthResultHandler, this.OnAuthResultHandler)
    Event.AddListener(GameEvent.OnGetUserInfoResultHandler, this.OnGetUserInfoResultHandler)
    Event.AddListener(GameEvent.OnWechatAuthResp, this.OnWechatAuthResp)

    globalData.LoginViewShowing = true

    --logWarn("OnEnableView lua--->>"..gameObject.name)
end

function LoginPanel.OnDestroy()
    transform = nil
    gameObject= nil
    luaBehaviour= nil

    -- imageLogo = nil

    loginView= nil
    btnLogin= nil
    btnWechatLogin= nil
    btnXianLiaoLogin = nil
    btnLoginRegist = nil

    inputLoginAccount= nil
    inputLoginPassword= nil

    registerView= nil

    retrievePsdView= nil

    this.StopWechatLoginTimer()
    wechatLoginning = false

    btnPhoneLogin = nil
    verificationView = nil
    btnClose = nil
    inputPhone = nil
    inputVerification = nil
    btnGetVerification = nil

    imageCountDown = nil
    textCountDown = nil
    btnVerificationLogin = nil
    textVersion = nil
    -- imageAnim = nil
    if nil ~= timer then
        timer:Stop()
    end

    loginInfo = nil;
    noticeMask = nil
    noticeRunning = false
    --logWarn("LoginPanel.OnDestroy---->>>")
end


function LoginPanel.Start()
    logWarn("Start lua--->>"..gameObject.name)
    this.UpdateVersionText()
    -- 先拉运营提示(维护/强更新)：命中则弹强提示遮罩挡登录；未命中或拉取失败则照常静默免登
    this.CheckNotice()
    -- 禁用原版自动登录：现在改用服务端30天refresh_token免登录
    -- local saveLoginInfo = localDataUtils.GetLoginInfo()
    -- if saveLoginInfo ~= "" then
    --     AppConst.TcpPort = luaAppConfig.HallPort
    --     AppConst.Host = luaAppConfig.HallHost
    --     AppConst.Zone = luaAppConfig.HallZone
    --     userData.LoginType = 1 --微信
    --     loginInfo = json.decode(saveLoginInfo)
    --     this.OnGetUserInfoResultHandler(loginInfo)
    -- end
end


function LoginPanel.OnDisableView()
    Event.RemoveListener(cmd_connection.cmd, this.CallbackConnection)
    Event.RemoveListener(cmd_login.cmd, this.CallbackLogin)

    Event.RemoveListener(GameEvent.OnAuthResultHandler, this.OnAuthResultHandler)
    Event.RemoveListener(GameEvent.OnGetUserInfoResultHandler, this.OnGetUserInfoResultHandler)
    Event.RemoveListener(GameEvent.OnWechatAuthResp, this.OnWechatAuthResp)

    globalData.LoginViewShowing = false
    --logWarn("OnDisableView lua--->>"..gameObject.name)
end

function LoginPanel.GetResVersion()
    -- 编辑器不走线上热更(resver.txt可能不存在)，先显示本次将发布的资源版本，确保编辑器也能看见。
    local ver = DISPLAY_RES_VERSION
    if Util ~= nil and Util.DataPath ~= nil then
        local ok, txt = pcall(function() return Util.GetFileText(Util.DataPath .. "resver.txt") end)
        if ok and txt ~= nil and txt ~= "" then
            ver = tostring(txt):gsub("%s+", "")
        end
    end
    if ver == nil or ver == "" then
        ver = DISPLAY_RES_VERSION
    end
    return ver
end

function LoginPanel.UpdateVersionText()
    if textVersion ~= nil then
        textVersion.text = "版本号V:" .. this.GetResVersion()
    end
end

function LoginPanel.InitVersionText()
    if textVersion ~= nil then
        this.UpdateVersionText()
        return
    end

    local fontSrc = nil
    local fontPaths = {
        "Login/Toggle_Agree/Label",
        "Login/Button_Agreement/Text",
        "Login/Button_Login/Text",
        "Login/Button_WechatLogin/Text",
        "Verification/Image_CountDown/Text_CountDown"
    }
    for _, p in ipairs(fontPaths) do
        fontSrc = LuaHelper.FindComponent(transform, p, "Text")
        if fontSrc ~= nil then break end
    end
    if fontSrc == nil then
        UnityEditorLog("[版本号] 未找到字体源，无法显示版本号")
        return
    end

    local ok, txt = pcall(function()
        return LuaHelper.CreateChildTextLike(transform, fontSrc, "")
    end)
    if not ok or txt == nil then
        UnityEditorLog("[版本号] 创建Text失败: " .. tostring(txt))
        return
    end

    textVersion = txt
    textVersion.gameObject.name = "Text_Version"
    textVersion.fontSize = 24
    textVersion.color = Color.New(1, 1, 1, 0.95)
    local rt = textVersion.transform
    rt.anchorMin = Vector2(1, 0)
    rt.anchorMax = Vector2(1, 0)
    rt.pivot = Vector2(1, 0)
    rt.sizeDelta = Vector2(460, 48)
    rt.anchoredPosition = Vector2(-30, 24)
    textVersion.transform:SetAsLastSibling()
    this.UpdateVersionText()
    UnityEditorLog("[版本号] 登录页显示 " .. tostring(textVersion.text))
end

--初始化面板--
function LoginPanel.InitPanel()
    -- imageLogo = LuaHelper.FindComponent(transform, "Image_Logo","Image")

    loginView = LuaHelper.FindRectTransform(transform,"Login")
    btnLogin = LuaHelper.FindComponent(loginView,"Button_Login","Button")
    local listener = UIEventListener.Get(btnLogin.gameObject)
    listener.onClick = this.OnClickLogin

    btnWechatLogin = LuaHelper.FindComponent(loginView,"Button_WechatLogin","Button")
    listener = UIEventListener.Get(btnWechatLogin.gameObject)
    listener.onClick = this.OnClickWechatLogin

    btnXianLiaoLogin = LuaHelper.FindComponent(loginView,"Button_XianLiaoLogin","Button")
    listener = UIEventListener.Get(btnXianLiaoLogin.gameObject)
    listener.onClick = this.OnClickXianLiaoLogin

    btnPhoneLogin = LuaHelper.FindComponent(loginView,"Button_PhoneLogin","Button")
    listener = UIEventListener.Get(btnPhoneLogin.gameObject)
    listener.onClick = this.OnClickPhoneLogin

    btnLoginRegist = LuaHelper.FindComponent(loginView,"Button_Regist","Button")
    listener = UIEventListener.Get(btnLoginRegist.gameObject)
    listener.onClick = this.OnClickLoginRegist
    inputLoginAccount = LuaHelper.FindComponent(loginView,"InputField_Account","InputField")
    inputLoginPassword = LuaHelper.FindComponent(loginView,"InputField_Password","InputField")
    -- 修复安卓点击输入框不弹软键盘：显示原生键盘 + 点击时强制激活输入框
    inputLoginAccount.shouldHideMobileInput = false
    inputLoginPassword.shouldHideMobileInput = false
    UIEventListener.Get(inputLoginAccount.gameObject).onClick = function() inputLoginAccount:ActivateInputField() end
    UIEventListener.Get(inputLoginPassword.gameObject).onClick = function() inputLoginPassword:ActivateInputField() end
    -- 修复点击被遮挡：背景图(射线目标)同级渲染在控件前面会吞掉点击。把账号/密码框、登录按钮提到最前，确保能收到触摸。
    inputLoginAccount.transform:SetAsLastSibling()
    inputLoginPassword.transform:SetAsLastSibling()
    btnLogin.transform:SetAsLastSibling()
    -- 同时关掉背景图的射线检测(背景不该吞点击)，pcall防属性未绑定报错
    local _bg = LuaHelper.FindComponent(loginView, "Image_Bg", "Image")
    if nil ~= _bg then pcall(function() _bg.raycastTarget = false end) end

    btnAgreement = LuaHelper.FindComponent(loginView,"Button_Agreement","Button")
    listener = UIEventListener.Get(btnAgreement.gameObject)
    listener.onClick = this.OnClickAgreement

    toggleAgree = LuaHelper.FindComponent(loginView,"Toggle_Agree","Toggle")
    toggleAgree.onValueChanged:AddListener(this.onValueChangedAgree)
    this.InitVersionText()

    -- 本地复刻版开放原预制体已有的账号登录/注册控件。
    LuaHelper.SetActive(btnLogin, luaAppConfig.LocalMode == true)
    LuaHelper.SetActive(inputLoginAccount, luaAppConfig.LocalMode == true)
    LuaHelper.SetActive(inputLoginPassword, luaAppConfig.LocalMode == true)
    LuaHelper.SetActive(btnWechatLogin, true)
    coroutine.start(this.LoadWechatConfig)
    LuaHelper.SetActive(btnXianLiaoLogin, false)
    LuaHelper.SetActive(btnPhoneLogin, false)
    LuaHelper.SetActive(btnLoginRegist, luaAppConfig.LocalMode == true)

    -- 补全登录界面缺失文案：重建版 prefab 里 Placeholder 与按钮都没有文字，界面只剩纯色块
    local function xxfFindText(node, childName)
        if nil == node then return nil end
        local child = node.transform:Find(childName)
        if nil == child then return nil end
        return child:GetComponent("Text")
    end
    local accountPlaceholder = xxfFindText(inputLoginAccount, "Placeholder")
    if nil ~= accountPlaceholder then accountPlaceholder.text = "请输入账号"; accountPlaceholder.color = UnityEngine.Color(1, 1, 1, 0.75); end
    local passwordPlaceholder = xxfFindText(inputLoginPassword, "Placeholder")
    if nil ~= passwordPlaceholder then passwordPlaceholder.text = "请输入密码"; passwordPlaceholder.color = UnityEngine.Color(1, 1, 1, 0.75); end

    local function xxfAddButtonLabel(btn, label, fontSize)
        if nil == btn or nil == accountPlaceholder then return end
        local existed = btn.transform:Find("Text_Label")
        if nil ~= existed then
            local existedText = existed:GetComponent("Text")
            if nil ~= existedText then existedText.text = label; end
            return
        end
        local go = UnityEngine.Object.Instantiate(accountPlaceholder.gameObject)
        go.name = "Text_Label"
        go.transform:SetParent(btn.transform, false)
        local rect = go:GetComponent("RectTransform")
        if nil ~= rect then
            rect.anchorMin = UnityEngine.Vector2(0, 0)
            rect.anchorMax = UnityEngine.Vector2(1, 1)
            rect.offsetMin = UnityEngine.Vector2(0, 0)
            rect.offsetMax = UnityEngine.Vector2(0, 0)
            rect.localScale = UnityEngine.Vector3(1, 1, 1)
        end
        local text = go:GetComponent("Text")
        if nil ~= text then
            text.text = label
            text.color = UnityEngine.Color(1, 1, 1, 1)
            if fontSize then text.fontSize = fontSize; end
            -- TextAnchor 未绑定 Lua，居中走 C# 辅助方法
            LuaHelper.SetTextCenter(text)
        end
    end
    xxfAddButtonLabel(btnLogin, "登  录", 40)
    xxfAddButtonLabel(btnLoginRegist, "注册账号", 34)
    -- 账号登录区补齐视觉：原版登录页只有微信登录，账号框与登录按钮没有配套美术
    local loginButtonImage = btnLogin:GetComponent("Image")
    if nil ~= loginButtonImage then
        loginButtonImage.color = UnityEngine.Color(0.3, 0.6, 0.98, 1)
        uiUtils.UpdateSprite("Function Button-01", loginButtonImage, "atlas/common")
    end
    local accountImage = inputLoginAccount:GetComponent("Image")
    if nil ~= accountImage then accountImage.color = UnityEngine.Color(0.07, 0.1, 0.15, 0.9); end
    local passwordImage = inputLoginPassword:GetComponent("Image")
    if nil ~= passwordImage then passwordImage.color = UnityEngine.Color(0.07, 0.1, 0.15, 0.9); end
    local registImage = btnLoginRegist:GetComponent("Image")
    if nil ~= registImage then
        registImage.color = UnityEngine.Color(0.3, 0.6, 0.98, 1)
        uiUtils.UpdateSprite("Function Button-05", registImage, "atlas/common")
    end

    verificationView = LuaHelper.FindRectTransform(transform,"Verification")
    btnClose = LuaHelper.FindComponent(verificationView,"Button_Close","Button")
    listener = UIEventListener.Get(btnClose.gameObject)
    listener.onClick = this.OnClickCloseVerification
    inputPhone = LuaHelper.FindComponent(verificationView,"InputField_Phone","InputField")
    inputVerification = LuaHelper.FindComponent(verificationView,"InputField_Verification","InputField")
    btnGetVerification = LuaHelper.FindComponent(verificationView,"Button_GetVerification","Button")
    listener = UIEventListener.Get(btnGetVerification.gameObject)
    listener.onClick = this.OnClickGetVerification

    imageCountDown = LuaHelper.FindComponent(verificationView,"Image_CountDown","Image")
    textCountDown = LuaHelper.FindComponent(verificationView,"Image_CountDown/Text_CountDown","Text")

    btnVerificationLogin = LuaHelper.FindComponent(verificationView,"Button_Login","Button")
    listener = UIEventListener.Get(btnVerificationLogin.gameObject)
    listener.onClick = this.OnClickVerificationLogin

    --UnityEditorLog("btnLogin:"..getTableString(btnLogin.transform.localPosition))
    -- imageAnim = LuaHelper.FindComponent(transform,"Image_Bg/Image_Anim","AnimTools")
    --logWarn("InitPanel---->>>"..gameObject.name)

    -- 保留原包预制体内的背景与 Logo，避免 ARM 翻译环境重复解码自定义图片。
    -- uiUtils.SetLocalBg(transform, {"Image_Bg"}, "login_bg.jpg")
    -- uiUtils.SetLocalImageKeepWidth(transform, "Image_Bg/Image_dong", "logo.png", 1200, 195)

end

function LoginPanel.ShowViewByArgs(argTable)
    -- CameraClearPanel(防花屏)：原版用独立Canvas不挡点击，桌面端不需要
    -- Event.Brocast(GameEvent.ShowUI,"CameraClearPanel")
    -- this.StartAnimation(imageAnim,1)
    wechatLoginning = false
    -- print(string.format("http://%s:7701/hall.verify.VerifyCodeServlet_getVerifyCode.shtml",luaAppConfig.HallHost))
    --saveAccount, savePassword, saveType = localDataUtils.GetAccount()

    --if saveAccount ~= "" then
    --  --有本地登陆数据
    --  userData.Account = saveAccount
    --  userData.Passwd = savePassword
    --
    --  if luaAppConfig.OpenIphoneLogin == true then
    --      inputLoginAccount.text = userData.Account
    --      inputLoginPassword.text = userData.Passwd
    --      LuaHelper.SetActive(loginView, true)
    --  else
    --      if Util.IsMobile == true then
    --          --auto connect
    --          AppConst.TcpPort = luaAppConfig.HallPort
    --          AppConst.Host = luaAppConfig.HallHost
    --          AppConst.Zone = luaAppConfig.HallZone
    --          userData.LoginType = saveType
    --          if userData.LoginType == 0 then
    --              cmd_connection.request()
    --          elseif userData.LoginType == 1 then
    --              --微信,判断登陆间隔
    --              local timestamp = localDataUtils.GetWechatLoginTime()
    --              if os.time() - timestamp < 172800 then
    --                  cmd_connection.request()
    --              else
    --                  LuaHelper.SetActive(loginView, true)
    --              end
    --          end
    --      else
    --          if saveType  == 0 then
    --              inputLoginAccount.text = userData.Account
    --              inputLoginPassword.text = userData.Passwd
    --          end
    --          LuaHelper.SetActive(loginView, true)
    --      end
    --  end
    --
    --
    --else
        LuaHelper.SetActive(loginView, true)
        UnityEditorLog("[LoginUI] ShowViewByArgs active=" .. tostring(loginView.gameObject.activeSelf) .. " root=" .. tostring(gameObject.activeSelf))
    --end

    --if nil == argTable or nil == argTable.from then
    --  --如果有url唤醒,直接登录
    --  if AppConst.gameCodeUrl ~= 0 then
    --      --自动登录
    --      Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = string.format("gameCode:%d,roomId:%s,ip:%s,port:%d",AppConst.gameCodeUrl,AppConst.roomIdUrl,AppConst.ipUrl,AppConst.portUrl),time = 10})
    --  end
    --elseif nil ~= argTable.from then
    --
    --end
    LuaHelper.SetActive(imageCountDown, false)

    --logWarn("ShowViewByArgs---->>>"..gameObject.name)
    --if (Application.platform == RuntimePlatform.Android)
    --        or (Application.platform == RuntimePlatform.IPhonePlayer) then
    --    coroutine.start(this.IsCheckVersion)
    --end
     -- 版本检查需要Application(未注册toLua)且连原版服务器，桌面端不需要
     -- coroutine.start(this.CheckVersion)


    -- local fun1 = function()
    --  UnityEditorLog("搞定1")
    -- end
    -- local fun2 = function()
    --  UnityEditorLog("搞定2")
    -- end
    -- tab = {}
    -- tab.pokerIds = {}
    -- table.insert(tab.pokerIds,403)
    -- table.insert(tab.pokerIds,311)
    -- -- local tab = {}
    -- -- tab.pokerData = { [1] = { pokerId = "403", callFun = fun1 },[2] = { pokerId = "303", callFun = fun2 } }
    --
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiRubCardPanel",tab)

     --Event.Brocast(GameEvent.ShowUI,"XiaPaiCreatePanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiJoinPanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiGamePanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiChatPanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiRubCardPanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiBetPanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiResultPanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiPlayerInfoPanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiRulePanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiSetPanel")
    -- Event.Brocast(GameEvent.ShowUI,"ClubWhichGamePanel")
    -- Event.Brocast(GameEvent.ShowUI,"XiaPaiReplayPanel")
    -- Event.Brocast(GameEvent.ShowUI,"RecordPanel")
    -- Event.Brocast(GameEvent.ShowUI,"ClubStatisticalPanel")
    --local tab = {}
    --tab.changeFun = function(num)
    --    inputLoginAccount.text = num
    --end
    --tab.number = "12"
    --Event.Brocast(GameEvent.ShowUI,"NumberPanel",tab)
    --Event.Brocast(GameEvent.PlaySFX,17005)

    -- Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{maxBetNum = 100,minBetNum=30})

    --local index = 1
    --local timer = nil
    --local fun = function()
    --    --if IsPanelActive("XiaPaiBetPanel") then
    --    --    Event.Brocast(GameEvent.CloseUI, "XiaPaiBetPanel")
    --    --end
    --    --if math.fmod(index,2) == 1 then
    --    --    Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{betScore = index})
    --    --else
    --    --    Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{maxBetNum = index,minBetNum = 0,yingCall = false})
    --    --end
    --    UnityEditorLog("index:"..index)
    --
    --    if math.fmod(index,2) == 1 then
    --        if IsPanelActive("RequestingPanel") then
    --            UnityEditorLog("GameEvent.CloseUI RequestingPanel")
    --            Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
    --        end
    --    else
    --        Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    --    end
    --
    --    index = index + 1
    --    if index>550 then
    --        if nil ~= timer then
    --            timer:Stop()
    --            timer = nil
    --        end
    --    end
    --end
    --timer = Timer.New(fun, 1, -1, false)
    --timer:Start()

    --Event.Brocast(GameEvent.ShowUI, "RequestingPanel")

    --Event.Brocast(GameEvent.ShowUI,"CommonPanel")
    ----Event.Brocast(GameEvent.ShowUI,"LoginPanel")
    --Event.Brocast(GameEvent.ShowUI,"LoadingPanel")
    --Event.Brocast(GameEvent.ShowUI,"MainPanel")
    --Event.Brocast(GameEvent.ShowUI,"SettingPanel")
    --Event.Brocast(GameEvent.ShowUI,"TipPanel")
    --Event.Brocast(GameEvent.ShowUI,"PlayerMsgsPanel")
    --Event.Brocast(GameEvent.ShowUI,"DownloadPanel")
    --Event.Brocast(GameEvent.ShowUI,"DialogPanel")
    --Event.Brocast(GameEvent.ShowUI,"ServicePanel")
    --Event.Brocast(GameEvent.ShowUI,"RechargePanel")
    --Event.Brocast(GameEvent.ShowUI,"RechargeRecordPanel")
    --Event.Brocast(GameEvent.ShowUI,"SharePanel")
    --Event.Brocast(GameEvent.ShowUI,"MailPanel")
    --Event.Brocast(GameEvent.ShowUI,"AdvertisePanel")
    --Event.Brocast(GameEvent.ShowUI,"RequestingPanel")
    --Event.Brocast(GameEvent.ShowUI,"MarqueePanel")
    --Event.Brocast(GameEvent.ShowUI,"CameraClearPanel")
    --Event.Brocast(GameEvent.ShowUI,"CommonDisposePanel")
    --Event.Brocast(GameEvent.ShowUI,"ActivityPanel")
    --Event.Brocast(GameEvent.ShowUI,"WaitingPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubApplyPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubCreatePanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubInfoPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubJoinPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubMemberListPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubRoomPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubViewPanel")
    --Event.Brocast(GameEvent.ShowUI,"CommonMaskPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubResultPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubResultDetailsPanel")
    --Event.Brocast(GameEvent.ShowUI,"RulePanel")
    --Event.Brocast(GameEvent.ShowUI,"RecordPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubSettingPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubShangFenRecordPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubDaiLiRecordPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubDaiLiRecordDetailsPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubChangeTextPanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubWhichGamePanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubStatisticalPanel")
    --Event.Brocast(GameEvent.ShowUI,"NumberPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiCreatePanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiJoinPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiGamePanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiChatPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiRubCardPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiBetPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiResultPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiPlayerInfoPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiRulePanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiSetPanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiReplayPanel")
    --Event.Brocast(GameEvent.SetScreenOrientation,1)
    --Event.Brocast(GameEvent.ShowUI,"InvitePanel")
    --Event.Brocast(GameEvent.ShowUI,"XiaPaiInvitePanel")
    --Event.Brocast(GameEvent.ShowUI,"ClubMergerPanel")
    --Event.Brocast(GameEvent.ShowUI,"ApplyForMergerPanel")
    --Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRoundEndPanel")

    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenCreatePanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenJoinPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenGamePanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenResultPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenSetPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenBetPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenRubCardPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenChatPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenInvitePanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenPlayerInfoPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenReplayPanel")
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenRulePanel")

     --Event.Brocast(GameEvent.ShowUI, "ChuanZhenBetPanel",{maxBetNum = 100,minBetNum=30,cardTypeRate = 1.1})

    --local tab = {
    --    code = 0,
    --    playerInfo = {
    --        [1] = {
    --            head = 'animal1',
    --            nickName = '21',
    --            userId = 450,
    --            score = 0,
    --            initScore  = 40,
    --        },
    --        [2] = {
    --            head = 'animal1',
    --            nickName = '22',
    --            userId = 451,
    --            score = 0,
    --            initScore  = 40,
    --        }
    --    },
    --    returnScoreInfo = {
    --        [1] = {
    --            avgScore = 10,
    --            residueScore = 20,
    --            userId = 450,
    --        },
    --        [2] = {
    --            avgScore = 10,
    --            residueScore = 20,
    --            userId = 451,
    --        }
    --    },
    --    bonusPool = 99,
    --}
    --local tab = {
    --    playerInfo = {
    --        [1] = {
    --            head = 'animal1',
    --            nickName = '21',
    --            userId = 201714,
    --            score = 0,
    --            initScore = 800,
    --        },
    --        [2] = {
    --            head = 'animal1',
    --            nickName = '22',
    --            userId = 805750,
    --            score = 0,
    --            initScore = 40,
    --        },
    --        [3] = {
    --            head = 'animal1',
    --            nickName = '塔科斯',
    --            userId = 958086,
    --            score = 0,
    --            initScore = 40,
    --        }
    --    },
    --    returnScoreInfo = {
    --        [1] = {
    --            avgScore = 800,
    --            residueScore = 0,
    --            userId = 201714,
    --        },
    --        [2] = {
    --            avgScore = 800,
    --            residueScore = 0,
    --            userId = 805750,
    --        },
    --        bonusPool = 1600
    --    }
    --}
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenResultPanel",tab)

    --local tab = {}
    --tab.callFunc = function ()
    --    UnityEditorLog("OK~")
    --end
    --tab.pokerIds = {[1] = 110}
    --Event.Brocast(GameEvent.ShowUI,"ChuanZhenRubCardPanel",tab)

    -- local tab =  {
    --     roomId = '540322',
    --     playerData =
    --     {
    --         [1] =
    --         {
    --             mapaiNum = 0,
    --             jianfanggang = 0,
    --             card = {
    --                 minggangCard = {
    --                     [1] = 35,
    --                     [2] = 22,
    --                 },
    --                 pengCard = {
    --                     [1] = 18,
    --                 },
    --                 chiCard = {
    --                     [1] = {
    --                         [1] = 28,
    --                         [2] = 27,
    --                         [3] = 29,
    --                     },
    --                 },
    --                 angangCard = {
    --                 },
    --                 handCard = {
    --                     [1] = 12,
    --                     [2] = 12,
    --                     [3] = 47,
    --                     [4] = 47,
    --                     [5] = 0,
    --                     [6] = 12,
    --                 },
    --                 bugangCard = {
    --                 },
    --             },
    --             nickName = '观奇',
    --             isZiMo = false,
    --             fanggang = 0,
    --             headIcon = 'http://thirdwx.qlogo.cn/mmopen/vi_32/ZEzuNFAWfkDIM28cdBYiaEIoIAXppX70HJroTsrvols6NYdu5eGVZ8qp9PAmDBN9secapgGmsmmKOUoZMW7MBWw/132',
    --             isZimo = false,
    --             userId = 878278,
    --             score = 30,
    --             isZhuang = true,
    --             jian = '',
    --             shougang = 2,
    --             isHu = true,
    --             scoreDetail = {
    --                 huaTai = 2,
    --                 paixinghua = {
    --                     duiduihu = '3',
    --                 },
    --                 yingzhuangTai = 0,
    --                 bianzhangTai = 0,
    --                 lianzhuangTai = 1,
    --                 angangTai = 0,
    --                 zhuangTai = 1,
    --                 zhongmaTai = 1,
    --                 zipaiTai = 0,
    --                 zhongdongTai = 0,
    --                 chahua = 0,
    --                 winScore = 30,
    --             },
    --             bugang = 0,
    --             jianshougang = 0,
    --             angang = 0,
    --             mapaiScore = 0,
    --         },
    --         [3] = {
    --             mapaiNum = 0,
    --             jianfanggang = 0,
    --             card = {
    --                 minggangCard = {
    --                 },
    --                 pengCard = {
    --                     [1] = 25,
    --                 },
    --                 chiCard = {
    --                     [1] = {
    --                         [1] = 37,
    --                         [2] = 36,
    --                         [3] = 38,
    --                     },
    --                     [2] = {
    --                         [1] = 15,
    --                         [2] = 16,
    --                         [3] = 17,
    --                     },
    --                 },
    --                 angangCard = {
    --                 },
    --                 handCard = {
    --                     [1] = 33,
    --                     [2] = 33,
    --                     [3] = 37,
    --                     [4] = 38,
    --                     [5] = 39,
    --                     [6] = 23,
    --                     [7] = 24,
    --                 },
    --                 bugangCard = {
    --                 },
    --             },
    --             nickName = 'yeee',
    --             isZiMo = false,
    --             fanggang = 2,
    --             headIcon = 'http://thirdwx.qlogo.cn/mmopen/vi_32/Q0j4TwGTfTI9Otibvy8ibu9EqIFoBJqvoFeQcrJtibwjFC3xwYXoNe9M460MQvteSmxMn5n3ChE8ibPMcDhb95LuUg/132',
    --             userId = 540590,
    --             isZhuang = false,
    --             jian = '',
    --             shougang = 0,
    --             isHu = false,
    --             bugang = 0,
    --             jianshougang = 0,
    --             score = -30,
    --             angang = 0,
    --             mapaiScore = 0,
    --         },
    --     },
    --     zhongma = {
    --         [1] = 311,
    --     },
    --     isEnding = false,
    --     mapai = {
    --         [1] = 414,
    --         [2] = 311,
    --         [3] = 416,
    --         [4] = 426,
    --     },
    --     baopaiUserId = 0,
    --     huDetail = {
    --         [1] = {
    --             zhongma = {
    --             },
    --             userId = 540590,
    --             totalScore = -30,
    --         },
    --         [2] = {
    --             zhongma = {
    --                 [1] = 311,
    --             },
    --             scoreDetail = {
    --                 huaTai = 2,
    --                 paixinghua =
    --                 {
    --                     duiduihu = '3',
    --                 },
    --                 yingzhuangTai = 0,
    --                 bianzhangTai = 0,
    --                 lianzhuangTai = 1,
    --                 angangTai = 0,
    --                 zhuangTai = 1,
    --                 zhongmaTai = 1,
    --                 zipaiTai = 0,
    --                 zhongdongTai = 0,
    --                 chahua = 0,
    --                 winScore = 30,
    --             },
    --             userId = 878278,
    --             totalScore = 30,
    --         },
    --     },
    --     isZimo = false,
    --     loserUserIds = {
    --         [1] = 540590,
    --     },
    --     huangzhuang = false,
    --     playType = 'sansan',
    -- }
    --Event.Brocast(GameEvent.ShowUI,"JunLiMahjongRoundEndPanel",tab)

    --local tab = {
    --    rule = {
    --        difen = 20,
    --        zhangfen = 20,
    --        id = 1,
    --        initialScore = 0,
    --        chahua = 2,
    --        baNum = 4,
    --        tanpai = true,
    --        mapai = 8,
    --        playerNum = 2,
    --        playType = 'sansan',
    --        trusteeshipTimeout = 15,
    --        yiduidaodi = false,
    --        trusteeship = true,
    --        roomFeeStr = '1,4',
    --        canNegativeScore = false,
    --        settlementMaxLimit = 0,
    --        quanNum = 0,
    --        sxe = true,
    --        roomFee = 0,
    --        dianpao = false,
    --        mustHu = true,
    --        huTypes = 0,
    --        payType = 0,
    --        huaza2 = false,
    --        laizi = false,
    --        cardNum = 0,
    --    },
    --    totalCalculate = {
    --        [1] = {
    --            data = {
    --                [1] = {
    --                    userId = 452,
    --                    winScore = 200,
    --                },
    --                [2] = {
    --                    userId = 523730,
    --                    winScore = -200,
    --                },
    --            },
    --            currentBaNo = 1,
    --        },
    --        [2] = {
    --            data = {
    --                [1] = {
    --                    userId = 452,
    --                    winScore = 120,
    --                },
    --                [2] = {
    --                    userId = 523730,
    --                    winScore = -120,
    --                },
    --            },
    --            currentBaNo = 2,
    --        },
    --        [3] = {
    --            data = {
    --                [1] = {
    --                    userId = 452,
    --                    winScore = 200,
    --                },
    --            },
    --            currentBaNo = 3,
    --        },
    --        [4] = {
    --            data = {
    --                [1] = {
    --                    userId = 452,
    --                    winScore = 200,
    --                },
    --            },
    --            currentBaNo = 4,
    --        },
    --    },
    --    playerInfo = {
    --        [1] = {
    --            nickName = '23',
    --            icon = 'animal1',
    --            userId = 452,
    --        },
    --        [2] = {
    --            nickName = '观奇',
    --            icon = 'http://thirdwx.qlogo.cn/mmopen/vi_32/ZEzuNFAWfkDIM28cdBYiaEIoIAXppX70HJroTsrvols6NYdu5eGVZ8qp9PAmDBN9secapgGmsmmKOUoZMW7MBWw/132',
    --            userId = 523730,
    --        },
    --    },
    --    ownerId = 452,
    --    currentTime = 1594381671193,
    --    roomId = '933371',
    --}
    --Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGameEndPanel",tab)
    --local tab = {
    --    rule = {
    --        difen = 30,
    --        zhangfen = 20,
    --        id = 1,
    --        initialScore = 0,
    --        chahua = 2,
    --        baNum = 4,
    --        tanpai = true,
    --        limitEnter = 500,
    --        mapai = 8,
    --        huaza2 = false,
    --        yiduidaodi = false,
    --        playType = 'sansan',
    --        trusteeshipTimeout = 25,
    --        trusteeship = true,
    --        settlementMaxLimit = 0,
    --        tingpaiTime = 2,
    --        roomFeeStr = '0,2',
    --        rate = 0.01,
    --        canNegativeScore = false,
    --        trustAutoExeTime = 2,
    --        quanNum = 0,
    --        sxe = true,
    --        roomFee = 2,
    --        playerNum = 2,
    --        mustHu = true,
    --        dianpao = false,
    --        payType = 0,
    --        laizi = false,
    --        huTypes = 0,
    --        cardNum = 144,
    --    },
    --    totalCalculate = {
    --        [1] = {
    --            data = {
    --                [1] = {
    --                    userId = 464871,
    --                    winScore = 90,
    --                },
    --                [2] = {
    --                    userId = 201714,
    --                    winScore = -90,
    --                },
    --            },
    --            currentBaNo = 1,
    --        },
    --        [2] = {
    --            data = {
    --                [1] = {
    --                    userId = 464871,
    --                    winScore = 170,
    --                },
    --                [2] = {
    --                    userId = 201714,
    --                    winScore = -170,
    --                },
    --            },
    --            currentBaNo = 2,
    --        },
    --        [3] = {
    --            data = {
    --                [1] = {
    --                    userId = 464871,
    --                    winScore = 90,
    --                },
    --                [2] = {
    --                    userId = 201714,
    --                    winScore = -90,
    --                },
    --            },
    --            currentBaNo = 3,
    --        },
    --        [4] = {
    --            data = {
    --                [1] = {
    --                    userId = 464871,
    --                    winScore = -130,
    --                },
    --                [2] = {
    --                    userId = 201714,
    --                    winScore = 130,
    --                },
    --            },
    --            currentBaNo = 4,
    --        },
    --    },
    --    playerInfo = {
    --        [1] = {
    --            nickName = '行到水深处',
    --            icon = 'https://thirdwx.qlogo.cn/mmopen/vi_32/y5Gc5lwCBkYM1K95O0Kic39dV1iahPcZiagZliblibJYeibWy7sTJoteMzJkhgyj0Ys7ObkibRtzicf5NeWCQQBtCag99g/132',
    --            userId = 464871,
    --        },
    --        [2] = {
    --            nickName = 'sam song',
    --            icon = 'http://thirdwx.qlogo.cn/mmopen/vi_32/nPNaa0fSYRKXBiaDSIoxOTm4QEU2nX7ylkkyVtjuibXd3UjjP9rARRQIEkRxpnG9vNKbWdh4RiajDuIiaXEeEreGTQ/132',
    --            userId = 201714,
    --        },
    --    },
    --    ownerId = 523730,
    --    currentTime = 1595318421646,
    --    roomId = '649096',
    --}
    --Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGameEndPanel",tab)
    --
    --Event.Brocast(GameEvent.CloseUI,"JunLiMahjongGameEndPanel")
    --
    --local fun = function()
    --    Event.Brocast(GameEvent.ShowUI,"JunLiMahjongGameEndPanel",tab)
    --end
    --timer = Timer.New(fun, 1, -1, false)
    --timer:Start()

    --local tool = require "Logic.JunLiMahjong.JunLiMahjongTools"
    --print(tool.CheckHu({11,11}))
    --print(tool.CheckHu({11,11,11,11,12,12,12,12,13,13,13,13,14,14,14,15,15}))
    --print(tool.CheckHu({11,11,11,12,13,14,15,16,14,15,16,17,18,19,19,19,19}))
    --print(tool.CheckHu({11,11,11,12,13,12,13,14,13,14,15,17,18,19,19,19,19}))
    --print(tool.CheckHu({11,11,11,14,15,16,12,13,14,14,15,16,19,19,16,16,16}))

    --print(getTableString(tool.GetTing({11})))
    --print(getTableString(tool.GetTing({114,214,314,123,223,323,129,229,139,239,339,141,241})))
    --print(getTableString(tool.GetTing({121,221,125,126,226,134,135,235,335,136,137,138,139})))
    --print(getTableString(tool.GetTing({131,132,133,134,135,136,137,151,251,351,153,253,353})))
    --print(getTableString(tool.GetTing({11,11,11,14,15,16,12,13,14,14,15,16,16})))

    --local tingTab = {}
    --local handCard = {131,132,133,134,135,136,137,151,251,351,153,253,353,119}
    --local cards = {}
    --local chuCards = {}
    --for k, v in ipairs(handCard) do
    --    cards = {}
    --    for k1, v1 in ipairs(handCard) do
    --        if k ~= k1 then
    --            table.insert(cards,v1)
    --        end
    --    end
    --
    --    local cardList = tool.GetTing(cards)
    --    if (nil ~= cardList) and (nil ~= next(cardList)) then
    --        table.insert(chuCards,v)
    --        tingTab[v] = cardList
    --    end
    --end
    --
    --UnityEditorLog("chuCards:"..getTableString(chuCards))
    --UnityEditorLog("tingTab:"..getTableString(tingTab))
    --
    --print(tool.CheckTing({11}))
    --print(tool.CheckTing({11,11,11,11,12,12,12,12,13,13,13,13,14,14,14,15}))
    --print(tool.CheckTing({11,11,11,12,13,14,15,16,14,15,16,17,18,19,19,19}))
    --print(tool.CheckTing({11,11,11,12,13,12,13,14,13,14,15,17,18,19,19,19}))
    --print(tool.CheckTing({11,11,11,14,15,16,12,13,14,14,15,16,19,19,16,16}))

    --local tab = {}
    --Event.Brocast(GameEvent.ShowUI, "XiaPaiBetPanel",{betScore = tab.betScore})

    --local timer1 = nil
    --local index = 18000
    --local fun = function()
    --    Event.Brocast(GameEvent.PlaySFX, index)
    --    index = index + 1
    --    if index >18014 then
    --        timer1:Stop()
    --        timer1 = nil
    --    end
    --end
    --timer1 = Timer.New(fun, 1, -1, false)
    --timer1:Start()
    --for i = 10, 5 + 1, -1 do
    --    UnityEditorLog("i:" .. tostring(i))
    --end

    this.SetCanvasScalerMatch()
    -- Event.Brocast(GameEvent.CloseUI,"ShengSiDuGamePanel")
    --ScreenCapture.CaptureScreenshot("shotShare.png")
    -- Event.Brocast(GameEvent.ShowUI,"ShiSanShuiCreatePanel")
    --Event.Brocast(GameEvent.PlaySFX,19001)
end

function LoginPanel.SetCanvasScalerMatch()
    local canvasScaler = LuaHelper.GetComponent(transform.parent.parent,"CanvasScaler")
    if nil ~= canvasScaler then
        local normalResolution = 1920/1080
        local nowResolution = Screen.width/Screen.height
        if nowResolution > normalResolution then
            canvasScaler.matchWidthOrHeight = 1
        else
            canvasScaler.matchWidthOrHeight = 0
        end
    end
end

-- ==================== 运营强提示(维护/强更新) ====================
-- 登录前拉取 /api/notice：维护→文案+「刷新重试」按钮；强更→纯文案(联系客服)。均不可跳过。
-- 拉取失败时静默放行(fail-safe)，照常走免登，避免网络抖动把正常用户挡在门外。

function LoginPanel.CheckNotice()
    if noticeRunning then
        return
    end
    noticeRunning = true
    coroutine.start(this.NoticeCoroutine)
end

function LoginPanel.NoticeCoroutine()
    UnityEditorLog("[Notice] 请求 " .. tostring(luaAppConfig.NoticeUrl))
    local www = WWW(luaAppConfig.NoticeUrl)
    coroutine.www(www)
    noticeRunning = false
    UnityEditorLog("[Notice] 返回 error=" .. tostring(www.error) .. " text=" .. tostring(www.text))

    if www.error ~= nil and www.error ~= "" then
        this.ProceedToLogin()
        return
    end
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if not ok or resp == nil then
        this.ProceedToLogin()
        return
    end
    local m = resp.maintenance or {}
    local f = resp.forceUpdate or {}
    if f.enabled == true then
        this.ShowNoticeMask(f.notice or "发现新版本，请联系客服重新下载安装", false)
        return
    end
    if m.enabled == true then
        this.ShowNoticeMask(m.notice or "服务器维护中，请稍后再试", true)
        return
    end
    this.ProceedToLogin()
end

function LoginPanel.ProceedToLogin()
    UnityEditorLog("[LoginUI] ProceedToLogin begin")
    this.TryRefreshLogin()
    UnityEditorLog("[LoginUI] ProceedToLogin end")
end

-- 全屏遮罩(纯代码动态创建,热更即可生效,无需重建bundle)
function LoginPanel.ShowNoticeMask(content, withRefresh)
    if noticeMask ~= nil then
        return
    end

    local mask = GameObject("NoticeMask")
    mask.transform:SetParent(transform, false)
    -- 先 AddComponent(Image) —— 会经 RequireComponent 自动把普通 Transform 升级成 RectTransform(直接 AddComponent(RectTransform) 会报冲突)
    local mimg = mask:AddComponent(typeof(UnityEngine.UI.Image))
    mimg.color = Color.New(0, 0, 0, 0.85)
    local mrt = mask.transform
    mrt.anchorMin = Vector2(0, 0)
    mrt.anchorMax = Vector2(1, 1)
    mrt.offsetMin = Vector2(0, 0)
    mrt.offsetMax = Vector2(0, 0)

    -- 字体源：复用版本号 Text(InitPanel 已创建)；兜底再找登录页其它 Text
    local fontSrc = textVersion
    if fontSrc == nil then
        fontSrc = LuaHelper.FindComponent(transform, "Login/Toggle_Agree/Label", "Text")
    end

    -- 提示文案(居中,白字)
    local txt = LuaHelper.CreateChildTextLike(mask.transform, fontSrc, content or "")
    txt.fontSize = 44
    txt.color = Color.New(1, 1, 1, 1)
    local trt = txt.transform
    trt.anchorMin = Vector2(0.08, 0.35)
    trt.anchorMax = Vector2(0.92, 0.75)
    trt.offsetMin = Vector2(0, 0)
    trt.offsetMax = Vector2(0, 0)

    if withRefresh then
        -- 「刷新重试」按钮(白底黑字),点击后重新拉取提示
        local bgo = GameObject("Btn_Refresh")
        bgo.transform:SetParent(mask.transform, false)
        local bimg = bgo:AddComponent(typeof(UnityEngine.UI.Image))
        bimg.color = Color.New(1, 1, 1, 1)
        local brt = bgo.transform
        brt.anchorMin = Vector2(0.5, 0.2)
        brt.anchorMax = Vector2(0.5, 0.2)
        brt.pivot = Vector2(0.5, 0.5)
        brt.sizeDelta = Vector2(360, 96)
        local listener = UIEventListener.Get(bgo)
        listener.onClick = function(g)
            this.CloseNoticeMask()
            this.CheckNotice()
        end
        local bt = LuaHelper.CreateChildTextLike(bgo.transform, fontSrc, "刷新重试")
        bt.fontSize = 30
        bt.color = Color.New(0, 0, 0, 1)
    end

    mask.transform:SetAsLastSibling()
    noticeMask = mask
end

function LoginPanel.CloseNoticeMask()
    if noticeMask ~= nil then
        GameObject.Destroy(noticeMask)
        noticeMask = nil
    end
end

function LoginPanel.TryRefreshLogin()
    UnityEditorLog("[LoginUI] GetRefreshToken begin")
    local refreshToken, expireAt = localDataUtils.GetRefreshToken()
    UnityEditorLog("[LoginUI] GetRefreshToken end token=" .. tostring(refreshToken ~= nil and refreshToken ~= ""))
    if refreshToken == nil or refreshToken == "" then
        return false
    end
    if expireAt ~= nil and expireAt ~= "" and tonumber(expireAt) ~= nil and os.time() >= tonumber(expireAt) then
        localDataUtils.ClearRefreshToken()
        return false
    end
    coroutine.start(this.RefreshLoginCoroutine, refreshToken)
    return true
end

function LoginPanel.RefreshLoginCoroutine(refreshToken)
    local form = WWWForm()
    form:AddField("refresh_token", refreshToken)
    local www = WWW(luaAppConfig.RefreshTokenUrl, form)
    coroutine.www(www)

    if www.error ~= nil and www.error ~= "" then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        return
    end
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if not ok or resp == nil or tonumber(resp.code or -1) ~= 0 then
        localDataUtils.ClearRefreshToken()
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        return
    end
    this.ApplyTokenLogin(resp)
end

function LoginPanel.ApplyTokenLogin(resp)
    local token = resp.api_token or resp.token or resp.loginToken
    if token == nil or token == "" then
        localDataUtils.ClearRefreshToken()
        return false
    end
    local refreshToken = resp.refresh_token
    if refreshToken ~= nil and refreshToken ~= "" then
        local expireAt = resp.refreshExpiresAt or (os.time() + tonumber(resp.refreshTokenExpiresIn or 0))
        localDataUtils.SaveRefreshToken(refreshToken, tostring(expireAt))
    end

    AppConst.TcpPort = luaAppConfig.HallPort
    pcall(function() AppConst.WsPort = luaAppConfig.HallPort end)
    AppConst.Host = luaAppConfig.HallHost
    AppConst.Zone = luaAppConfig.HallZone

    userData.Account = tostring(resp.userId or "")
    userData.Passwd = ""
    userData.LoginType = 1
    userData.loginToken = token
    if resp.nickName ~= nil or resp.nickname ~= nil then userData.NickName = resp.nickName or resp.nickname end
    if resp.head ~= nil or resp.avatar ~= nil then userData.Head = resp.head or resp.avatar end
    if resp.sex ~= nil then userData.Sex = tonumber(resp.sex) or 0 end
    networkMgr.AuthToken = token
    cmd_connection.request()
    return true
end

function LoginPanel.OnClickLogin(go)
    if IsAgree ~= true then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "您还没有同意用户协议哦……"})
        return
    end
    if inputLoginAccount.text == "" or inputLoginPassword.text == "" then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "请输入账号密码"})
        return
    end
    userData.Account = inputLoginAccount.text
    userData.Passwd = inputLoginPassword.text
    userData.LoginType = 0
    coroutine.start(this.AccountLogin)
    Event.Brocast(GameEvent.PlaySFX,10)
end

function LoginPanel.AccountLogin()
    local form = WWWForm()
    form:AddField("playerName", inputLoginAccount.text)
    form:AddField("password", inputLoginPassword.text)
    local www = WWW(luaAppConfig.LoginUrl, form)
    Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    coroutine.www(www)
    if www.error ~= nil and www.error ~= "" then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "无法连接本地服务器", time = 2})
        return
    end
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if not ok or resp == nil or tonumber(resp.code or -1) ~= 0 then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        local message = ok and resp and (resp.error or resp.msg) or "登录失败"
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = message, time = 2})
        return
    end
    this.ApplyTokenLogin(resp)
end

function LoginPanel.WechatPlatform()
    return luaAppConfig.Platform or "android"
end

-- 读取服务端公开的微信登录配置（不含 secret），决定微信按钮走真实授权还是本地模拟。
function LoginPanel.LoadWechatConfig()
    local www = WWW(luaAppConfig.WechatConfigUrl)
    coroutine.www(www)
    if www == nil or www.text == nil or www.text == "" then
        return
    end
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if not ok or resp == nil then
        return
    end
    local apps = resp.apps or {}
    local app = apps[this.WechatPlatform()]
    wechatServerAppId = (app ~= nil and app.appId) or ""
    wechatServerUniversalLink = (app ~= nil and app.universalLink) or ""
    wechatServerEnabled = resp.enabled == true and app ~= nil and app.configured == true
end

function LoginPanel.LocalWechatLogin()
    local form = WWWForm()
    form:AddField("code", "local-demo")
    form:AddField("nickName", "本地玩家")
    form:AddField("head", "animal1")
    form:AddField("sex", "0")
    form:AddField("os", this.WechatPlatform())
    form:AddField("platform", this.WechatPlatform())
    local www = WWW(luaAppConfig.WechatLoginUrl, form)
    Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    coroutine.www(www)
    if www.error ~= nil and www.error ~= "" then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "无法连接本地服务器", time = 2})
        return
    end
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if not ok or resp == nil or tonumber(resp.code or -1) ~= 0 then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "本地微信登录失败", time = 2})
        return
    end
    this.ApplyTokenLogin(resp)
end

function LoginPanel.StopWechatLoginTimer()
    if wechatLoginTimer ~= nil then
        wechatLoginTimer:Stop()
        wechatLoginTimer = nil
    end
end

function LoginPanel.StartWechatLoginTimer()
    this.StopWechatLoginTimer()
    wechatLoginTimer = Timer.New(function()
        wechatLoginTimer = nil
        if wechatLoginning == true then
            wechatLoginning = false
            Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信未拉起，请确认已安装微信，或检查应用签名配置", time = 3})
        end
    end, 20, 1, true)
    wechatLoginTimer:Start()
end

function LoginPanel.OnClickWechatLogin(go)
    Event.Brocast(GameEvent.PlaySFX,10)
    if IsAgree ~= true then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "您还没有同意用户协议哦……"})
        return
    end
    -- 安卓 / iOS 均已接入微信 SDK 桥接；服务端未配置当前平台参数时回落到本地模拟登录
    local canUseNativeWechat = wechatServerEnabled == true
    if luaAppConfig.LocalMode == true and canUseNativeWechat ~= true then
        coroutine.start(this.LocalWechatLogin)
        return
    end
    if wechatLoginning == true then
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "正在拉起微信，请稍候", time = 2})
        return
    end
    wechatLoginning = true
    Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    if nativeMgr ~= nil then
        this.StartWechatLoginTimer()
        nativeMgr:CallNative("WeChat", "Login", json.encode({appId = wechatServerAppId or "", universalLink = wechatServerUniversalLink or ""}))
    else
        this.StopWechatLoginTimer()
        wechatLoginning = false
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信登录组件未初始化", time = 2})
    end
end

function LoginPanel.OnWechatAuthResp(msg)
    this.StopWechatLoginTimer()
    if globalData.ReconnectLogin == true then
        return
    end
    if msg == nil then
        wechatLoginning = false
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信授权失败", time = 2})
        return
    end
    local errCode = tonumber(msg.errCode or msg.errcode or -1)
    -- -900 是微信SDK的运行时诊断上报(排查"拉起又弹回"遗留)。正常登录流程下静默忽略，不再弹提示。
    if errCode == -900 then
        wechatLoginning = false
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        return
    end
    if errCode ~= 0 then
        wechatLoginning = false
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        local tip = msg.msg or msg.errStr or "微信授权已取消"
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = tip, time = 2})
        return
    end
    if msg.code == nil or msg.code == "" then
        wechatLoginning = false
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信授权未返回code", time = 2})
        return
    end
    coroutine.start(this.WechatLoginCoroutine, msg.code)
end

function LoginPanel.WechatLoginCoroutine(code)
    -- 【修复 iOS 网络苏醒卡顿】延迟1.5秒，等待网络底层（尤其是由后台唤醒时）完全恢复路由
    coroutine.wait(1.5)

    local maxRetries = 4
    local retryCount = 0
    local www = nil
    local lastErr = ""

    while retryCount <= maxRetries do
        local form = LuaFormData()
        form:AddField("code", code)
        form:AddField("os", this.WechatPlatform())
        form:AddField("platform", this.WechatPlatform())
        www = LuaHttpRequest(luaAppConfig.WechatLoginUrl, form)
        coroutine.www(www)

        -- 服务器只要收到请求就会返回 JSON 响应体（成功或失败都有 body）。
        -- 有响应体 => 请求已到达服务器，无论 HTTP 状态码是多少都不要再重试：
        --   1) 微信授权 code 是一次性的，重试复用已消耗的 code 必然失败（errcode=40163）；
        --   2) 4xx/5xx 是"服务器拒绝了"而非"网络错误"，重试毫无意义。
        -- 只有响应体为空才代表真正的网络错误（连接失败/超时），才值得重试。
        if www.text ~= nil and www.text ~= "" then
            break
        end
        if www.error == nil or www.error == "" then
            break
        end

        lastErr = tostring(www.error)
        retryCount = retryCount + 1
        if retryCount <= maxRetries then
            logError("微信登录连接失败，准备第 " .. retryCount .. " 次重试，错误信息: " .. lastErr)
            -- 递增退避(1s/2s/3s/4s)：偶发链路抖动(如移动数据到香港出口不稳)给路由恢复留时间
            coroutine.wait(retryCount)
        end
    end

    wechatLoginning = false

    -- 真正的网络错误：连响应体都没有（连接失败/超时）
    if www.text == nil or www.text == "" then
        logError("微信登录最终失败，错误信息: " .. lastErr)
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信登录网络错误，请检查网络后重试", time = 3})
        return
    end

    -- 有响应体：无论是成功(200)还是服务器拒绝(4xx/5xx)，都解析出真实 msg 展示，
    -- 而不是笼统地提示"网络错误"（微信授权失败/授权码失效等真实原因被掩盖）。
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if not ok or resp == nil then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信登录返回异常", time = 2})
        return
    end
    if tonumber(resp.code or -1) ~= 0 then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = resp.msg or "微信登录失败", time = 3})
        return
    end

    if not this.ApplyTokenLogin(resp) then
        Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "微信登录缺少token", time = 2})
        return
    end
end

function LoginPanel.OnClickXianLiaoLogin(go)
    if IsAgree == true then

    else
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "您还没有同意用户协议哦……"})
    end
end

function LoginPanel.OnClickPhoneLogin(go)
    if IsAgree == true then
        local token , timeStamp , accountType = localDataUtils.GetPhone()
        if token and token ~= "" then
            if timeStamp and timeStamp ~= "" and os.time() < tonumber(timeStamp) then
                AppConst.TcpPort = luaAppConfig.HallPort
                AppConst.Host = luaAppConfig.HallHost
                AppConst.Zone = luaAppConfig.HallZone

                userData.Account = localDataUtils.GetPhoneNum()
                userData.LoginType = 2
                userData.loginToken = token
                cmd_connection.request()
                return
            end
        end
        LuaHelper.SetActive(loginView, false)
        LuaHelper.SetActive(verificationView, true)
    else
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "您还没有同意用户协议哦……"})
    end
end

function LoginPanel.OnClickVerificationLogin(go)
    AppConst.TcpPort = luaAppConfig.HallPort
    AppConst.Host = luaAppConfig.HallHost
    AppConst.Zone = luaAppConfig.HallZone

    userData.Account = localDataUtils.GetPhoneNum()
    userData.LoginType = 2
    userData.verifyCode = inputVerification.text
    cmd_connection.request()
end

function LoginPanel.OnClickCloseVerification(go)
    LuaHelper.SetActive(loginView, true)
    LuaHelper.SetActive(verificationView, false)
end

function LoginPanel.OnClickLoginRegist(go)
    --注册
    if  inputLoginAccount.text ~= "" and inputLoginPassword.text ~= "" then
        coroutine.start(this.AccountRegist)
        --coroutine.start(this.TestAccountRegist)
    else
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="请输入账号密码"})
    end
    --logWarn("OnClickWechatLogin:"..go.name)
end

function LoginPanel.OnClickAgreement(go)
    -- Event.Brocast(GameEvent.ShowUI,"AgreementPanel")
end

--function LoginPanel.onValueChangedAgree(changed)
    --if changed == true then
    --  IsAgree =true
    --else
    --  IsAgree = false
    --end
function LoginPanel.onValueChangedAgree()
    if toggleAgree.isOn then
        IsAgree = true
    else
        IsAgree = false
    end
end

--@param msg table 回调数据
function LoginPanel.CallbackConnection(msg)
    if globalData.ReconnectLogin == true then
        return
    end

    --local tableHelper = require "Util.TableHelper"
    --print(string.format("LoginPanel.CallbackConnection %s",tableHelper.table_2_str(msg)))

    if msg.state == true then
        --连接登陆服
        cmd_login.request(userData.Account,userData.Language,userData.Passwd,userData.AccountType,AppConst.Zone,userData.LoginType,userData.NickName,userData.Head,userData.Sex,userData.verifyCode,userData.loginToken)
        --print("connect success")
    else
        --print("connection error: "..msg.content)
    end
end

--@param msg table 回调数据
function LoginPanel.CallbackLogin(msg)
    print(string.format("----LoginPanel.CallbackLogin---->%s",getTableString(msg)))
    if globalData.ReconnectLogin == true then
        return
    end

    --local tableHelper = require "Util.TableHelper"
    --print(string.format("LoginPanel.CallbackLogin %s",tableHelper.table_2_str(msg)))

    if msg.code == 0 then
        if loginInfo then
            localDataUtils.SaveLoginInfo(json.encode(loginInfo))
        else
            localDataUtils.SaveLoginInfo("")
        end
        userData.Reset()
        userData.ID = msg.uid
        userData.NickName = msg.nickName
        userData.Head = msg.head
        userData.Sex = msg.sex
        userData.Diamond = msg.diamond
        userData.Gold = msg.gold
        userData.NiuDou = msg.niuDou
        userData.RoomCard = msg.roomCard
        userData.MaQuan = msg.maQuan
        userData.InviteCode = msg.inviteCode
        userData.clientIP = msg.clientIP

        if msg.loginToken and msg.loginToken ~= "" then
            userData.loginToken = msg.loginToken
            local timeStamp = tostring(msg.tokenValidTime*24*60*60 + os.time())
            localDataUtils.SavePhone(msg.loginToken,timeStamp,2)
        end

        local roomId = msg.roomId
        local groupId = msg.groupId
        local ip = msg.ip
        local port = msg.port
        local zone = msg.zone
        local gameId = msg.gameId
        print("XP_RECONN LoginPanel.CallbackLogin roomId="..tostring(roomId).." groupId="..tostring(groupId).." gameId="..tostring(gameId))
        -- 注意排除 "0"："0" 表示没有房间/群组(普通登录)，不能触发"重连游戏服务器"，否则单服务器返回空ip会断线
        if roomId ~= nil and roomId ~= "" and roomId ~= "0" then
            Event.Brocast(GameEvent.ShowUI,"MainPanel", {roomId = roomId, ip = ip, port = port, zone = zone, gameId = gameId})
        elseif groupId ~= nil and groupId ~= "" and groupId ~= "0" then
            Event.Brocast(GameEvent.ShowUI,"MainPanel", {groupId = groupId, ip = ip, port = port, zone = zone, gameId = gameId})
        else
            Event.Brocast(GameEvent.ShowUI,"MainPanel")
        end

        Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="登录成功", time = 1.5})
        Event.Brocast(GameEvent.CloseUI,"LoginPanel")

    end
end

function LoginPanel.OnAuthResultHandler(msg)
    --授权成功
    if globalData.ReconnectLogin == true then
        return
    end
    Event.Brocast(GameEvent.ShowUI,"TipPanel", {content="微信登陆成功", time = 2})
    --localDataUtils.SaveWechatAuthTime(os.time())
    wechatLoginning = false
    if nil ~= wechatLoginTimer then
        wechatLoginTimer:Stop()
    end
    LuaHelper.GetShareSDKManager():GetUserInfo(cn.sharesdk.unity3d.PlatformType.WeChat)
    --cmd_connection.request()
end

function LoginPanel.OnGetUserInfoResultHandler(msg)
    --localDataUtils.SaveWechatAuthTime(os.time())
    UnityEditorLog("LoginPanel.OnGetUserInfoResultHandler(msg) msg:"..getTableString(msg))
    wechatLoginning = false
    if nil ~= wechatLoginTimer then
        wechatLoginTimer:Stop()
    end
    userData.Account = msg.unionid
    userData.Passwd = msg.unionid
    userData.Reset()
    userData.ID = msg.unionid
    userData.NickName = msg.nickname
    userData.Head = msg.headimgurl
    if nil ~= msg.sex then
        if msg.sex == 2 then
            userData.Sex = 1
        else
            userData.Sex = 0
        end
    end
    loginInfo = {
        unionid = msg.unionid,
        nickname = msg.nickname,
        headimgurl = msg.headimgurl,
        sex = msg.sex
    }
    cmd_connection.request()
end

--检测App版本-2019.2.14
function LoginPanel.IsCheckVersion()
    if globalData.CheckVersion == false then
        local appVersion = Application.version
        local www = WWW(luaAppConfig.VersionUrl)
        coroutine.www(www)
        globalData.CheckVersion = true
        if www.error == nil or www.error == "" then
            local strJson = json.decode(www.text)
            if (nil ~= strJson.versionShort) and ("" ~= strJson.versionShort) then
                --if appVersion ~= strJson.versionShort then
                --  this.ShowUpdatePanel(strJson.update_url)
                --else
                --  log("APK是最新版本");
                --end
                local strArr = string.split(strJson.versionShort, '.');
                local strArrSelf = string.split(appVersion, '.');
                if #strArr == #strArrSelf then
                    local isUpdate = true
                    local index = 1
                    while (nil ~= tonumber(strArr[index]))
                            and (nil ~= tonumber(strArrSelf[index]))
                            and (tonumber(strArr[index]) <= tonumber(strArrSelf[index])) do
                        if index == #strArrSelf then
                            isUpdate = false
                            break;
                        end
                        index = index + 1
                    end
                    if isUpdate then
                        this.ShowUpdatePanel(strJson.update_url)
                    else
                        log("APK是最新版本");
                    end
                else
                    log("APK检测更新失败-版本号长度不一致");
                end
            else
                log("APK检测更新失败-版本号出错");
            end
        else
            log("APK检测更新失败-获取失败");
        end
    end
end

function LoginPanel.ShowUpdatePanel(url)
    local mUpdatePrefab = UnityEngine.Resources.Load("UI/UpdatePanel");
    local mUpdateGo = GameObject.Instantiate(mUpdatePrefab);
    mUpdateGo.transform.parent = transform.parent
    mUpdateGo.transform.localPosition = Vector3.zero;
    mUpdateGo.transform.localScale = Vector3.one;
    mUpdateGo.name = "UpdatePanel";
    local text = LuaHelper.FindComponent(mUpdateGo.transform, "Text_Content", "Text");
    text.text = "不是最新版本，请下载最新版本";
    local btnFun = function(go)
        Application.OpenURL(url);
    end
    local button = LuaHelper.FindComponent(mUpdateGo.transform, "Button_DownLoad", "Button");
    local listener = UIEventListener.Get(button.gameObject)
    listener.onClick = btnFun
    LuaHelper.SetActive(button,true);
end

----检测App版本-这个是用于热更服务器的~
--function LoginPanel.CheckVersion()
--  if globalData.CheckVersion == false then
--      local appVersion = Application.version
--      local www = WWW(luaAppConfig.VersionUrl)
--      coroutine.www(www)
--      globalData.CheckVersion = true
--      if www.error == nil or www.error == "" then
--          local mJsonTable = json.decode(www.text)
--          log(getTableString(mJsonTable))
--          log("当前版本号："..appVersion)
--          if Application.platform == RuntimePlatform.Android then
--              if this.IsNeedToUpdate(mJsonTable.androidVersion, appVersion) then
--                  --if appVersion == "1.0.1" then --临时处理，这个版本没有自动安装功能
--                  --  local url = mJsonTable.install_url .. mJsonTable.apkName .. mJsonTable.androidVersion.. ".apk"
--                  --  this.ShowUpdatePanel(url)
--                  --else
--                      Event.Brocast(GameEvent.ShowUI, "DownloadPanel", { url = mJsonTable.install_url, name = mJsonTable.apkName .. mJsonTable.androidVersion ..".apk" })
--                  --end
--
--                  --Event.Brocast(GameEvent.ShowUI, "DownloadPanel", { url = mJsonTable.install_url, name = mJsonTable.apkName .. mJsonTable.androidVersion ..".apk" })
--              end
--              --if appVersion ~= mJsonTable.android then
--              --  Event.Brocast(GameEvent.ShowUI,"DownloadPanel",{url=mJsonTable.androidUrl, name=mJsonTable.androidName})
--              --end
--          elseif Application.platform == RuntimePlatform.IPhonePlayer then
--              if this.IsNeedToUpdate(mJsonTable.iosVersion, appVersion) then
--                  local url = mJsonTable.install_url .. mJsonTable.apkName ..mJsonTable.iosVersion.. ".ipa"
--                  --Application.OpenURL(url)
--                  this.ShowUpdatePanel(url)
--              end
--              --if appVersion ~= mJsonTable.ios then
--              --  Application.OpenURL(mJsonTable.iosUrl)
--              --end
--          end
--      else
--          log(www.error)
--      end
--  end
--end

----检测App版本 2019.9.30
function LoginPanel.CheckVersion()
    if globalData.CheckVersion == false then
        local appVersion = Application.version
        local www = WWW(luaAppConfig.VersionUrl)
        coroutine.www(www)
        globalData.CheckVersion = true
        if www.error == nil or www.error == "" then
            log(www.text)
            local mJsonTable = json.decode(www.text)
            log(getTableString(mJsonTable))
            log("当前版本号：" .. appVersion)

            local getDownloadUrlFun = function(url)
                if nil ~= url then
                    luaAppConfig.DownloadUrl = url
                end
            end
            if Application.platform == RuntimePlatform.Android then
                if (nil ~= mJsonTable.androidVersion) and (nil ~= mJsonTable.androidUrl) and (this.IsNeedToUpdate(mJsonTable.androidVersion, appVersion)) then
                    local tab = {}
                    tab.content = "检测到版本更新，请下载安装！";
                    --tab.isCloseCall = true
                    tab.btnData = {
                        [1] = { fun = function()
                            Event.Brocast(GameEvent.ShowUI, "DownloadPanel", { url = mJsonTable.androidUrl })
                        end, mess = "确定" },
                        [2] = { fun = function()
                            UnityEditorLog("取消");
                            Application.Quit()
                        end, mess = "取消" }
                    };
                    Event.Brocast(GameEvent.ShowUI, "CommonDisposePanel", tab);
                end
                getDownloadUrlFun(mJsonTable.androidDownloadUrl)
            elseif Application.platform == RuntimePlatform.IPhonePlayer then
                if (nil ~= mJsonTable.iosVersion) and (nil ~= mJsonTable.iosUrl) and (this.IsNeedToUpdate(mJsonTable.iosVersion, appVersion)) then
                    this.ShowUpdatePanel(mJsonTable.iosUrl)
                end
                getDownloadUrlFun(mJsonTable.iosDownloadUrl)
            end
        else
            log(www.error)
        end
    end
end

-- --检测App版本-这个是用于fir的~
-- function LoginPanel.CheckVersion()
--  if globalData.CheckVersion == false then
--      local appVersion = Application.version
--      local VersionUrl;
--      if Application.platform == RuntimePlatform.Android then
--          VersionUrl = luaAppConfig.VerFirAndroidUrl
--      elseif Application.platform == RuntimePlatform.IPhonePlayer then
--          VersionUrl = luaAppConfig.VerFirIosUrl
--      end
--      if (nil ~= VersionUrl) and (VersionUrl ~= "") then
--          local www = WWW(VersionUrl)
--          coroutine.www(www)
--          globalData.CheckVersion = true
--          if www.error == nil or www.error == "" then
--              local mJsonTable = json.decode(www.text)
--              log(getTableString(mJsonTable))
--              log("当前版本号："..appVersion)
--              if Application.platform == RuntimePlatform.Android then
--                  if this.IsNeedToUpdate(mJsonTable.versionShort, appVersion) then
--                      if nil ~= mJsonTable.installUrl then
--                          Event.Brocast(GameEvent.ShowUI, "DownloadPanel", { url = mJsonTable.install_url })
--                      end
--                  end
--              elseif Application.platform == RuntimePlatform.IPhonePlayer then
--                  if this.IsNeedToUpdate(mJsonTable.versionShort, appVersion) then
--                      local url = mJsonTable.update_url
--                      if nil ~= url then
--                          this.ShowUpdatePanel(url)
--                      end
--                  end
--              end
--          else
--              log(www.error)
--          end
--      end
--  end
-- end

--是否需要更新版本？latestVersion最新版本号，currentVersion当前版本号
function LoginPanel.IsNeedToUpdate(latestVersion,currentVersion)
    local isUpdate = true --要更新
    if (nil ~= latestVersion) and (nil ~= currentVersion) then
        local strArr = string.split(latestVersion, '.');
        local strArrSelf = string.split(currentVersion, '.');
        if #strArr == #strArrSelf then
            local index = 1
            while (nil ~= tonumber(strArr[index]))
                    and (nil ~= tonumber(strArrSelf[index]))
                    and (tonumber(strArr[index]) <= tonumber(strArrSelf[index])) do
                if index == #strArrSelf then
                    isUpdate = false
                    break;
                end
                index = index + 1
            end
        else
            log("APK检测更新失败-版本号长度不一致 #strArr:"..tostring(#strArr).." #strArrSelf:"..tostring(#strArrSelf));
            isUpdate = false
        end
        if not isUpdate then
            log("APK是最新版本");
        end
    else
        isUpdate = false
        log("APK检测更新失败-版本号为空");
    end
    return isUpdate;
end

function LoginPanel.AccountRegist()
    local form = WWWForm()
    form:AddField("playerName", inputLoginAccount.text)
    form:AddField("password", inputLoginPassword.text)
    form:AddField("nickName", inputLoginAccount.text)
    form:AddField("head", "animal1")
    form:AddField("sex", "0")
    local www = WWW(luaAppConfig.RegistUrl, form)
    Event.Brocast(GameEvent.ShowUI, "RequestingPanel")
    coroutine.www(www)
    Event.Brocast(GameEvent.CloseUI, "RequestingPanel")
    if www.error ~= nil and www.error ~= "" then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="注册失败，请检查账号是否已存在"})
        return
    end
    local ok, resp = pcall(function() return json.decode(www.text) end)
    if ok and resp ~= nil and tonumber(resp.code or -1) == 0 then
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="注册成功"})
        this.ApplyTokenLogin(resp)
    else
        local message = ok and resp and (resp.error or resp.msg) or "注册失败"
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content=message})
    end
end

--批量注册账号
function LoginPanel.TestAccountRegist()
    for i = 1, 50 do
        local pwd = Util.md5(tostring(i))
        local url = string.format("%s?playerName=%s&password=%s&accountType=%d&head=%s&sex=%d",luaAppConfig.RegistUrl,tostring(i),pwd,userData.LoginType,"animal1",0)
        local www = WWW(url)
        coroutine.www(www)
        coroutine.wait(1)
    end
    print("finish")
end

function LoginPanel.OnClickGetVerification(go)
    -- local n = tonumber(inputPhone.text)
    -- if n then
    --     -- n就是得到数字
    -- else
    --     -- 转数字失败,不是数字, 这时n == nil
    -- end
    if this.CheckPhoneNum(inputPhone.text) == true then
        localDataUtils.SavePhoneNum(inputPhone.text)
        LuaHelper.SetActive(imageCountDown, true)
        if nil ~= timer then
            timer:Stop()
        end
        local count = 60
        timer = Timer.New(
            function()
                textCountDown.text = string.format("%ss",tostring(count))
                count = count - 1
                if count < 1 then
                    LuaHelper.SetActive(imageCountDown, false)
                    if nil ~= timer then
                        timer:Stop()
                    end
                end
            end,
            1,
            60,
            false)
        timer:Start()

        coroutine.start(this.Http_coroutine1,inputPhone.text)
    else
        Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="手机号非法"})
    end

end

function LoginPanel.CheckPhoneNum(str)
    return string.match(str,"[1][3,4,5,6,7,8]%d%d%d%d%d%d%d%d%d") == str
end

function LoginPanel.Http_coroutine1(phoneNum)
    local url = string.format("http://%s:7701/hall.verify.VerifyCodeServlet_getVerifyCode.shtml",luaAppConfig.HallHost)
    print(url)
    local from = WWWForm()
    from:AddField("phoneNum", phoneNum)
    -- from:AddField("returnType", tostring(returnType))
    local www = WWW(url,from)
    coroutine.www(www)
    if nil ~= www.error and "" ~= www.error then
        --url有误
        --logWarn("url error :"..url)
    else
        local msg = json.decode(www.text)
        -- UnityEditorLog("WWW msg:"..getTableString(msg))
        print(string.format("----msg---->:%s",getTableString(msg)))
        if msg.code == 0 then

        else
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取验证码失败"})
        end
    end
end

function LoginPanel.StartAnimation(animFace,id,func)
    if animFace == nil or id == nil  then
        return
    end
    LuaHelper.SetActive(animFace, true)
    animFace:PlayAnim(animationData.FaceContent[id].abName,
        animationData.FaceContent[id].fileName,
        animationData.FaceContent[id].count,
        -1,
        animationData.FaceContent[id].frame,
        function()
            if func ~= nil then
                func()
            end
        end
    )
end

function LoginPanel.GetGPS()
    local func = function(status , latitude , longitude , timestamp , altitude , horizontalAccuracy , verticalAccuracy)
        -- status   0-成功，1-未开启定位权限，2-获取位置信息超时，3-无法确定设备位置
        UnityEditorLog("status:   " .. status)
        UnityEditorLog("latitude:   " .. latitude)
        UnityEditorLog("longitude:   " .. longitude)
        -- UnityEditorLog("timestamp:   " .. timestamp)
        -- UnityEditorLog("altitude:   " .. altitude)
        -- UnityEditorLog("horizontalAccuracy:   " .. horizontalAccuracy)
        -- UnityEditorLog("verticalAccuracy:   " .. verticalAccuracy)
        if status == 0 then
            local str = string.format("N:%s,E:%s",latitude,longitude)
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content=str})
        elseif status == 1 then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="未开启定位权限"})
        elseif status == 2 then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="获取位置信息超时"})
        elseif status == 3 then
            Event.Brocast(GameEvent.ShowUI,"TipPanel",{content="无法确定设备位置"})
        end
    end
    LuaHelper.GetGps(func)
end
