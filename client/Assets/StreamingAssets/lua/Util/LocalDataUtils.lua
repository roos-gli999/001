---
--- Created by Administrator.
--- DateTime: 2018/3/30 14:30
--- Des 本地数据存储
---
local M = {}

M.Account = "Account"
M.Password = "Password"
M.Phone = "Phone"
M.PhoneNum = "PhoneNum"
M.AccountType = "AccountType"
M.TimeStamp = "TimeStamp"
M.BGM = "BGM"
M.SFX = "SFX"
M.Language = "Language"
M.JunLiMahjongLanguage = "JunLiMahjongLanguage"
M.SignInTime = "SignInTime"
M.WechatLoginTime = "WechatLoginTime"
M.CardBack = "CardBack"
M.BetType = "BetType"
M.Desktop = "Desktop"
M.LastLoginDate = "LastLoginDate"
M.LoginInfo = "LoginInfo"
M.Invite = "Invite"
M.RefreshToken = "RefreshToken"
M.RefreshTokenExpireAt = "RefreshTokenExpireAt"

function M.SaveBGM(val)
    UnityEngine.PlayerPrefs.SetFloat(M.BGM, val)
end

function M.GetBGM()
    local val = UnityEngine.PlayerPrefs.GetFloat(M.BGM, 1)
    return val
end

function M.SaveSFX(val)
    UnityEngine.PlayerPrefs.SetFloat(M.SFX, val)
end

function M.GetSFX()
    local val = UnityEngine.PlayerPrefs.GetFloat(M.SFX, 1)
    return val
end

function M.SaveLanguage(val)
    UnityEngine.PlayerPrefs.SetInt(M.Language, val)
end

function M.GetLanguage()
    local val = UnityEngine.PlayerPrefs.GetInt(M.Language, 0)
    return val
end

function M.SaveJunLiMahjongLanguage(val)
    UnityEngine.PlayerPrefs.SetInt(M.JunLiMahjongLanguage, val)
end

function M.GetJunLiMahjongLanguage()
    local val = UnityEngine.PlayerPrefs.GetInt(M.JunLiMahjongLanguage, 0)
    return val
end

function M.SavePhone(token,timeStamp,type)
    UnityEngine.PlayerPrefs.SetString(M.Phone,token)
    UnityEngine.PlayerPrefs.SetString(M.TimeStamp,timeStamp)
    UnityEngine.PlayerPrefs.SetInt(M.AccountType, type)    --0手机，1微信,2验证码
end

function M.GetPhone()
    return UnityEngine.PlayerPrefs.GetString(M.Phone,"") , UnityEngine.PlayerPrefs.GetString(M.TimeStamp,"") , UnityEngine.PlayerPrefs.GetInt(M.AccountType,0)
end

function M.SaveRefreshToken(token, expireAt)
    UnityEngine.PlayerPrefs.SetString(M.RefreshToken, token or "")
    UnityEngine.PlayerPrefs.SetString(M.RefreshTokenExpireAt, tostring(expireAt or ""))
end

function M.GetRefreshToken()
    return UnityEngine.PlayerPrefs.GetString(M.RefreshToken, ""), UnityEngine.PlayerPrefs.GetString(M.RefreshTokenExpireAt, "")
end

function M.ClearRefreshToken()
    UnityEngine.PlayerPrefs.DeleteKey(M.RefreshToken)
    UnityEngine.PlayerPrefs.DeleteKey(M.RefreshTokenExpireAt)
end

function M.SavePhoneNum(phoneNum)
    UnityEngine.PlayerPrefs.SetString(M.PhoneNum,phoneNum)
end

function M.GetPhoneNum()
    return UnityEngine.PlayerPrefs.GetString(M.PhoneNum,"")
end

function M.SaveAccount(account, password, type)
    UnityEngine.PlayerPrefs.SetString(M.Account, account)
    UnityEngine.PlayerPrefs.SetString(M.Password, password)
    UnityEngine.PlayerPrefs.SetInt(M.AccountType, type)    --0手机，1微信,2验证码
end

function M.GetAccount()
    return UnityEngine.PlayerPrefs.GetString(M.Account, ""), UnityEngine.PlayerPrefs.GetString(M.Password, ""),UnityEngine.PlayerPrefs.GetInt(M.AccountType, 0)
end

function M.ClearAccount()
    UnityEngine.PlayerPrefs.DeleteKey(M.Account)
    UnityEngine.PlayerPrefs.DeleteKey(M.Password)
    UnityEngine.PlayerPrefs.DeleteKey(M.AccountType)
end

function M.SaveSignInTime(val)
    UnityEngine.PlayerPrefs.SetInt(M.SignInTime, val)
end

function M.GetSignInTime()
    local val = UnityEngine.PlayerPrefs.GetInt(M.SignInTime)
    return val
end

function M.GetWechatLoginTime()
    local val = UnityEngine.PlayerPrefs.GetFloat(M.WechatLoginTime, 0)
    return val
end

function M.SaveWechatAuthTime(val)
    UnityEngine.PlayerPrefs.SetFloat(M.WechatLoginTime, val)
end

function M.SaveCreateRoomSelect(key,value)
    UnityEngine.PlayerPrefs.SetInt(key,value)
end

function M.GetCreateRoomSelect(key,value)
    local val = UnityEngine.PlayerPrefs.GetInt(key, 0)
    return val
end

function M.SaveCardBack(cardBack)
    UnityEngine.PlayerPrefs.SetString(M.CardBack,cardBack)
end

function M.GetCardBack()
    local val = UnityEngine.PlayerPrefs.GetString(M.CardBack,"")
    return val
end

function M.SaveBetType(betType)
    UnityEngine.PlayerPrefs.SetInt(M.BetType,betType)
end

function M.GetBetType()
    local val = UnityEngine.PlayerPrefs.GetInt(M.BetType,0)
    return val
end

function M.SaveDesktop(desktop)
    UnityEngine.PlayerPrefs.SetInt(M.Desktop,desktop)
end

function M.GetDesktop()
    local val = UnityEngine.PlayerPrefs.GetInt(M.Desktop,0)
    return val
end

function M.SaveLastLoginDate(date)
    UnityEngine.PlayerPrefs.SetString(M.LastLoginDate,date)
end

function M.GetLastLoginDate()
    local val = UnityEngine.PlayerPrefs.GetString(M.LastLoginDate,"")
    return val
end

function M.SaveLoginInfo(loginInfo)
    UnityEngine.PlayerPrefs.SetString(M.LoginInfo,loginInfo)
end

function M.GetLoginInfo()
    local val = UnityEngine.PlayerPrefs.GetString(M.LoginInfo,"")
    return val
end

function M.SaveInvite(invite)   --保存是否接受俱乐部邀请
    UnityEngine.PlayerPrefs.SetInt(M.Invite,invite)
end

function M.GetInvite()           --获取是否接受俱乐部邀请
    local val = UnityEngine.PlayerPrefs.GetInt(M.Invite,0)
    return val
end


return M