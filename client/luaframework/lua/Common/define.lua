Util = LuaFramework.Util
AppConst = LuaFramework.AppConst
LuaHelper = LuaFramework.LuaHelper
--ByteBuffer = LuaFramework.ByteBuffer

resMgr = LuaHelper.GetResManager()
panelMgr = LuaHelper.GetPanelManager()
soundMgr = LuaHelper.GetSoundManager()
networkMgr = LuaHelper.GetNetManager()
nativeMgr = LuaHelper.GetNativeManager()

-- nativeMgr 是 C# 侧 NativeManager 的句柄, 麻将牌面 UV 偏移(SetMahjongTileOffset)、3D 牌桌光照都靠它。
-- 若 Lua 启动早于 C# 注册该 manager, 这里拿到的是 nil 且之后再也不会刷新(表现为所有牌都是一筒、桌面灰暗),
-- 所以统一走这个惰性取值入口, 拿不到就每次重试, 拿到后缓存到全局 nativeMgr。
function GetNativeMgr()
    if nativeMgr == nil then
        nativeMgr = LuaHelper.GetNativeManager()
    end
    return nativeMgr
end

Screen = UnityEngine.Screen
ScreenOrientation = UnityEngine.ScreenOrientation
-- WWW和WWWForm在Unity 2022.3已移除，使用LuaHttpRequest和LuaFormData替代
WWWForm = LuaFormData.New
WWW = LuaHttpRequest.New
-- Application在Unity 2022.3的tolua wrap里被移除了(见CustomSettings.cs: "Application和Screen移除",MemoryUsageChangedCallback兼容问题),
-- 所以 `Application = UnityEngine.Application` 结果是 nil,导致麻将 GamePanel:597 等所有 Application.platform 报 "attempt to index nil"。
-- 这里补Lua侧shim表,提供Lua代码实际用到的成员。RuntimePlatform枚举仍在wrap里,取枚举值即得正确的整数。
Application = {
    platform = UnityEngine.RuntimePlatform.Android,                 -- 真机恒为移动端(Android);iOS同理走Android分支亦可(语音/GPS判断只区分"桌面"vs"移动")
    persistentDataPath = Util.DataPath,                             -- 近似值(实际=persistentDataPath/luaframework/),供截图/下载拼路径用
    dataPath = Util.DataPath,                                       -- 近似值(移动端=persistentDataPath,桌面=Assets目录);Lua实际只在 pbc/test.lua 用到,无碍
    version = "1.8.6",                                              -- 硬编码当前APK bundleVersion(ProjectSettings.asset)。登录页版本检测用它和 server version.json 对比。
                                                                    --   ⚠️发新APK时须同步改这里,否则版本检测永远当成 1.8.6 判不出更新。
    CaptureScreenshot = function(name) LuaHelper.ScreenShotFull(name) end,  -- 映射到已有的LuaHelper截图桥
    OpenURL = function(url)                                         -- 打开H5(充值/下载/更新)。走 nativeMgr 桥;老APK的 CallNative 无此分支时是安全空操作(不崩)
        local ok = pcall(function() nativeMgr:CallNative("App", "OpenURL", tostring(url or "")) end)
        if not ok then Util.LogError("[Application.OpenURL] 桥接失败: " .. tostring(url)) end
    end,
    Quit = function()                                               -- 退出应用(更新弹窗"取消"等)。同上走 nativeMgr 桥
        local ok = pcall(function() nativeMgr:CallNative("App", "Quit", "") end)
        if not ok then Util.LogError("[Application.Quit] 桥接失败") end
    end,
}
GameObject = UnityEngine.GameObject
RuntimePlatform = UnityEngine.RuntimePlatform
RenderTexture = UnityEngine.RenderTexture
Camera = UnityEngine.Camera
CameraClearFlags = UnityEngine.CameraClearFlags
FilterMode = UnityEngine.FilterMode
RenderTextureFormat = UnityEngine.RenderTextureFormat
-- File = System.IO.File -- System.IO未绑定ToLua，且Lua中未使用
RuntimePlatform = UnityEngine.RuntimePlatform
Input = UnityEngine.Input

