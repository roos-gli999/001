---
--- Created by Administrator.
--- DateTime: 2018/5/30 10:23
--- Des: 分享工具
---
require "Common.define"

local M = {}

---@param s string
function M.ShareWeChatMoments(content)
    UnityEditorLog("---------------------------微信朋友圈--------------------------------")
    -- 微信朋友圈
    LuaHelper.GetShareSDKManager():ShareContent(cn.sharesdk.unity3d.PlatformType.WeChatMoments, content)
end

function M.ShareWeChat(content)
    UnityEditorLog("---------------------------微信好友--------------------------------")
    -- 微信好友
    LuaHelper.GetShareSDKManager():ShareContent(cn.sharesdk.unity3d.PlatformType.WeChat, content)
end

function M.ShareWeChatWebpageByIos(title, text, url, imageUrl, thumbImage)
    LuaHelper.GetShareSDKManager():ShareWeChatWebpageByIos(title, text, url, imageUrl, thumbImage)
end

function M.ShareWeChatMomentsWebpageByIos(title, text, url, imageUrl, thumbImage)
    LuaHelper.GetShareSDKManager():ShareWeChatMomentsWebpageByIos(title, text, url, imageUrl, thumbImage)
end

return M
