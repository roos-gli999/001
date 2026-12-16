#if UNITY_IOS
using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.Callbacks;
using UnityEditor.iOS.Xcode;
using UnityEngine;

// iOS 导出 Xcode 工程后，注入微信 SDK 需要的工程配置：
// 1. 系统库/框架 + Other Linker Flags -ObjC
// 2. Info.plist: CFBundleURLTypes(wx<AppID>) + LSApplicationQueriesSchemes(weixin/weixinULAPI)
// 3. 若配置了 universal link，生成 entitlements 并配置 Associated Domains
// AppID / universal link 从环境变量 WECHAT_IOS_APPID / WECHAT_IOS_UNIVERSAL_LINK 读取，
// 未配置时不改动 plist（iOS 降级为本地模拟登录，不影响出包）。
public static class XxfIOSPostProcess
{
    [PostProcessBuild(1000)]
    public static void OnPostProcessBuild(BuildTarget target, string path)
    {
        if (target != BuildTarget.iOS)
        {
            return;
        }

        string appId = Environment.GetEnvironmentVariable("WECHAT_IOS_APPID");
        string universalLink = Environment.GetEnvironmentVariable("WECHAT_IOS_UNIVERSAL_LINK");
        bool hasWechat = !string.IsNullOrEmpty(appId);

        if (!hasWechat)
        {
            Debug.Log("[XXF-iOS] 未设置 WECHAT_IOS_APPID，跳过微信工程注入（iOS 将走本地模拟登录）");
        }

        ConfigureXcodeProject(path, hasWechat, appId, universalLink);
        ConfigureInfoPlist(path, hasWechat, appId);
        if (hasWechat && !string.IsNullOrEmpty(universalLink))
        {
            ConfigureEntitlements(path, universalLink);
        }
    }

    private static void ConfigureXcodeProject(string path, bool hasWechat, string appId, string universalLink)
    {
        string projPath = PBXProject.GetPBXProjectPath(path);
        PBXProject proj = new PBXProject();
        proj.ReadFromFile(projPath);

        string frameworkTarget = proj.GetUnityFrameworkTargetGuid();

        // 注意：libWeChatSDK.a 位于 Assets/Plugins/iOS，Unity 会无条件下把它加进链接，
        // 因此系统框架 / libc++ / -ObjC 必须无条件注入；否则即使没配 AppID，
        // 也会因为缺少符号导致链接失败（undefined symbols）。
        string[] frameworks = {
            "SystemConfiguration.framework",
            "CoreTelephony.framework",
            "WebKit.framework",
            "QuartzCore.framework",
            "Security.framework",
            "CoreGraphics.framework",
            "Foundation.framework",
            "UIKit.framework"
        };
        foreach (string fw in frameworks)
        {
            if (!proj.ContainsFramework(frameworkTarget, fw))
            {
                proj.AddFrameworkToProject(frameworkTarget, fw, false);
            }
        }
        string[] libs = { "libc++.tbd", "libz.tbd", "libsqlite3.tbd" };
        foreach (string lib in libs)
        {
            if (!proj.ContainsFileByProjectPath(lib))
            {
                proj.AddFileToBuild(frameworkTarget, proj.AddFile("usr/lib/" + lib, lib, PBXSourceTree.Sdk));
            }
        }

        // 微信 SDK 的 category 需要 -ObjC 才会被链接进去
        string ldFlags = proj.GetBuildPropertyForAnyConfig(frameworkTarget, "OTHER_LDFLAGS") ?? "";
        if (!ldFlags.Contains("-ObjC"))
        {
            proj.AddBuildProperty(frameworkTarget, "OTHER_LDFLAGS", "-ObjC");
        }

        // 让桥接能找到 WXApi.h（Plugins/iOS 下的头文件会被拷到这里）
        string headers = proj.GetBuildPropertyForAnyConfig(frameworkTarget, "HEADER_SEARCH_PATHS") ?? "";
        if (!headers.Contains("Libraries/Plugins/iOS"))
        {
            proj.AddBuildProperty(frameworkTarget, "HEADER_SEARCH_PATHS", "$(SRCROOT)/Libraries/Plugins/iOS");
        }

        proj.WriteToFile(projPath);
        Debug.Log("[XXF-iOS] 系统库/-ObjC 已注入；appId=" + (hasWechat ? appId : "(未配置)") + " universalLink=" + (universalLink ?? ""));
    }

    private static void ConfigureInfoPlist(string path, bool hasWechat, string appId)
    {
        string plistPath = Path.Combine(path, "Info.plist");
        if (!File.Exists(plistPath) || !hasWechat)
        {
            return;
        }
        PlistDocument plist = new PlistDocument();
        plist.ReadFromFile(plistPath);
        PlistElementDict root = plist.root;

        // CFBundleURLTypes: 追加 weixin 类型，scheme 就是微信 AppID 本身（AppID 已自带 wx 前缀）
        PlistElementArray urlTypes;
        if (root.values.ContainsKey("CFBundleURLTypes") && root["CFBundleURLTypes"] is PlistElementArray)
        {
            urlTypes = (PlistElementArray)root["CFBundleURLTypes"];
        }
        else
        {
            urlTypes = root.CreateArray("CFBundleURLTypes");
        }
        // 支持逗号/分号/空格分隔的多个 AppID。iOS 的 URL scheme 是安装时由系统读取的，
        // 运行时无法注册，所以把候选 AppID 全部声明进去，管理后台就能在这些微信应用之间
        // 来回切换而不用重新出包（运行时实际用哪个仍以服务端 /api/wechat/config 下发为准）。
        string[] appIds = appId.Split(new[] { ',', ';', ' ' }, StringSplitOptions.RemoveEmptyEntries);

        PlistElementDict wxType = null;
        foreach (PlistElement el in urlTypes.values)
        {
            if (el is PlistElementDict d && d.values.ContainsKey("CFBundleURLName")
                && d["CFBundleURLName"] is PlistElementString n && n.value == "weixin")
            {
                wxType = d;
                break;
            }
        }
        if (wxType == null)
        {
            wxType = urlTypes.AddDict();
            wxType.SetString("CFBundleURLName", "weixin");
            wxType.CreateArray("CFBundleURLSchemes");
        }
        PlistElementArray schemes = (PlistElementArray)wxType["CFBundleURLSchemes"];
        foreach (string id in appIds)
        {
            AddUniqueString(schemes, id.Trim());
        }

        // LSApplicationQueriesSchemes: 追加 weixin / weixinULAPI
        PlistElementArray queries;
        if (root.values.ContainsKey("LSApplicationQueriesSchemes") && root["LSApplicationQueriesSchemes"] is PlistElementArray)
        {
            queries = (PlistElementArray)root["LSApplicationQueriesSchemes"];
        }
        else
        {
            queries = root.CreateArray("LSApplicationQueriesSchemes");
        }
        AddUniqueString(queries, "weixin");
        AddUniqueString(queries, "weixinULAPI");

        plist.WriteToFile(plistPath);
        Debug.Log("[XXF-iOS] Info.plist 已注入微信 scheme=" + appId);
    }

    private static void ConfigureEntitlements(string path, string universalLink)
    {
        // 从 universal link 解析域名，例如 https://game.example.com/xxf/ -> game.example.com
        string host = "";
        try
        {
            host = new Uri(universalLink).Host;
        }
        catch
        {
            host = universalLink.Replace("https://", "").Replace("http://", "").TrimEnd('/').Split('/')[0];
        }
        if (string.IsNullOrEmpty(host))
        {
            Debug.LogWarning("[XXF-iOS] 无法解析 universal link 域名: " + universalLink);
            return;
        }

        string entPath = Path.Combine(path, "XXF.entitlements");
        PlistDocument ent = new PlistDocument();
        PlistElementArray domains = ent.root.CreateArray("com.apple.developer.associated-domains");
        domains.AddString("applinks:" + host);
        ent.WriteToFile(entPath);

        string projPath = PBXProject.GetPBXProjectPath(path);
        PBXProject proj = new PBXProject();
        proj.ReadFromFile(projPath);
        string mainTarget = proj.GetUnityMainTargetGuid();
        proj.AddFile(entPath, "XXF.entitlements");
        proj.SetBuildProperty(mainTarget, "CODE_SIGN_ENTITLEMENTS", "XXF.entitlements");
        proj.WriteToFile(projPath);
        Debug.Log("[XXF-iOS] 已配置 Associated Domains: applinks:" + host);
    }

    private static void AddUniqueString(PlistElementArray arr, string value)
    {
        foreach (PlistElement el in arr.values)
        {
            if (el is PlistElementString s && s.value == value)
            {
                return;
            }
        }
        arr.AddString(value);
    }
}
#endif
