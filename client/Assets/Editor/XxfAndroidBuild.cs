using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

public static class XxfAndroidBuild
{
    private const string AppIconPath = "Assets/AppIcon/app_icon_1024.png";

    /// <summary>
    /// 构建前把 baobao 同源 1024 图标应用到 Android(iOS) 的所有图标槽位，
    /// 避免打出 Unity 默认图标。失败只警告不中断构建。
    /// </summary>
    private static void ApplyAppIcon()
    {
        try
        {
            TextureImporter importer = AssetImporter.GetAtPath(AppIconPath) as TextureImporter;
            if (importer != null && (!importer.isReadable || importer.textureType != TextureImporterType.Default))
            {
                importer.isReadable = true;
                importer.textureType = TextureImporterType.Default;
                importer.mipmapEnabled = false;
                importer.SaveAndReimport();
            }
            Texture2D icon = AssetDatabase.LoadAssetAtPath<Texture2D>(AppIconPath);
            if (icon == null)
            {
                Debug.LogWarning("[XXF] AppIcon 未找到: " + AppIconPath);
                return;
            }
            // SetIconsForTargetGroup 只覆盖指定的 IconKind，不碰 Round/Adaptive：
            // baobao 源图是完整方形图标，adaptive 会裁掉外圈 1/3 导致显示不全；
            // 仅 legacy(Application) 各尺寸可保证所有设备显示完整图标。
            ApplyIconForGroup(BuildTargetGroup.Android, icon);
            ApplyIconForGroup(BuildTargetGroup.iOS, icon);
            // Unity 2022.3 的 iOS 导出还会读 IconKind.Any 这一组；只填 Application 时
            // 导出的仍是工程里原有的图标（实测颜色与源图不符），这里两组都填。
            ApplyIconForGroup(BuildTargetGroup.iOS, icon, IconKind.Any);
            AssetDatabase.SaveAssets();
            Debug.Log("[XXF] AppIcon 已应用: " + AppIconPath);
        }
        catch (Exception ex)
        {
            Debug.LogWarning("[XXF] AppIcon 应用失败: " + ex.Message);
        }
    }

    /// <summary>
    /// SetIconsForTargetGroup 要求图标数组长度与 GetIconSizesForTargetGroup 返回的尺寸数量一致，
    /// 只传一张只会替换第一个尺寸槽位，其余尺寸仍是 Unity 默认图（如 iPad 图标）。
    /// 这里按实际尺寸数量用同一张源图填满所有槽位，由 Unity 自动缩放。
    /// </summary>
    private static void ApplyIconForGroup(BuildTargetGroup group, Texture2D icon, IconKind kind = IconKind.Application)
    {
        int[] sizes = PlayerSettings.GetIconSizesForTargetGroup(group, kind);
        if (sizes == null || sizes.Length == 0)
        {
            Debug.LogWarning("[XXF] " + group + "/" + kind + " 没有可用的图标尺寸");
            return;
        }
        Texture2D[] icons = new Texture2D[sizes.Length];
        for (int i = 0; i < icons.Length; i++)
        {
            icons[i] = icon;
        }
        PlayerSettings.SetIconsForTargetGroup(group, icons, kind);
        Debug.Log("[XXF] " + group + "/" + kind + " 图标已填入 " + sizes.Length + " 个槽位: " + string.Join(",", sizes));
    }

    /// <summary>
    /// iOS 原生静态库必须只参与链接、不嵌入 App/Frameworks。
    /// libtolua.a 由 CI 在构建前生成，没有受控的 .meta，Unity 默认可能设成
    /// AddToEmbeddedBinaries=true，把静态库塞进 Frameworks 破坏自签完整性。
    /// </summary>
    private static void ConfigureIosNativePlugins()
    {
        string[] libs =
        {
            "Assets/Plugins/iOS/libtolua.a",
            "Assets/Plugins/iOS/libWeChatSDK.a"
        };
        foreach (string path in libs)
        {
            PluginImporter importer = AssetImporter.GetAtPath(path) as PluginImporter;
            if (importer == null)
            {
                Debug.LogWarning("[XXF] iOS 插件未找到: " + path);
                continue;
            }
            importer.SetCompatibleWithPlatform(BuildTarget.iOS, true);
            importer.SetPlatformData(BuildTarget.iOS, "AddToEmbeddedBinaries", "0");
            importer.SaveAndReimport();
            Debug.Log("[XXF] iOS 插件已配置为链接(不嵌入): " + path);
        }
    }

    public static void Build()
    {
        const string scene = "Assets/Scenes/SampleScene.unity";
        string output = Environment.GetEnvironmentVariable("XXF_APK_OUTPUT");
        if (string.IsNullOrEmpty(output))
        {
            output = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "build", "xixiangfeng-local.apk"));
        }
        Directory.CreateDirectory(Path.GetDirectoryName(output));

        string jdk = Environment.GetEnvironmentVariable("JAVA_HOME");
        if (!string.IsNullOrEmpty(jdk))
        {
            SetAndroidToolPath("jdkRootPath", jdk);
        }
        string sdk = Environment.GetEnvironmentVariable("ANDROID_SDK_ROOT");
        if (!string.IsNullOrEmpty(sdk))
        {
            SetAndroidToolPath("sdkRootPath", sdk);
        }
        string ndk = Environment.GetEnvironmentVariable("ANDROID_NDK_ROOT");
        if (!string.IsNullOrEmpty(ndk))
        {
            SetAndroidToolPath("ndkRootPath", ndk);
        }

        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.Mono2x);
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARMv7;
        ApplyAppIcon();
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel22;
        PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevel34;
        EditorUserBuildSettings.buildAppBundle = false;

        BuildPlayerOptions options = new BuildPlayerOptions
        {
            scenes = new[] { scene },
            locationPathName = output,
            target = BuildTarget.Android,
            options = BuildOptions.None
        };
        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            throw new Exception("Android build failed: " + report.summary.result + ", errors=" + report.summary.totalErrors);
        }
        Debug.Log("XXF_BUILD_SUCCESS=" + output);
    }

    // arm64 出包：MuMu 等只支持 arm64-v8a 的模拟器/设备用（需先放好 arm64 版 libtolua.so）
    public static void BuildArm64()
    {
        const string scene = "Assets/Scenes/SampleScene.unity";
        string output = Environment.GetEnvironmentVariable("XXF_APK_OUTPUT");
        if (string.IsNullOrEmpty(output))
        {
            output = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "build", "xixiangfeng-arm64.apk"));
        }
        Directory.CreateDirectory(Path.GetDirectoryName(output));

        ApplyAndroidToolPaths();

        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.baobao.scmj");
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
        ApplyAppIcon();
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel22;
        PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevel34;
        EditorUserBuildSettings.buildAppBundle = false;

        BuildPlayerOptions options = new BuildPlayerOptions
        {
            scenes = new[] { scene },
            locationPathName = output,
            target = BuildTarget.Android,
            options = BuildOptions.None
        };
        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            throw new Exception("Android arm64 build failed: " + report.summary.result + ", errors=" + report.summary.totalErrors);
        }
        Debug.Log("XXF_BUILD_SUCCESS=" + output);
    }

    private static void ApplyAndroidToolPaths()
    {
        // 不设置 jdkRootPath：Unity 2022.3 只接受 JDK 11，遇到 CI 的 JDK 17 会直接报
        // "Incompatible Java version '17'"，且回退写 EditorPrefs 会把 JDK 17 记进配置。
        // 保持 Unity 自带的 JDK 11，同时用 /jdkRootPath/ 之外的 sdkRootPath 指定 SDK。
        string sdk = Environment.GetEnvironmentVariable("ANDROID_SDK_ROOT");
        if (string.IsNullOrEmpty(sdk))
        {
            sdk = Environment.GetEnvironmentVariable("ANDROID_HOME");
        }
        if (!string.IsNullOrEmpty(sdk))
        {
            SetAndroidToolPath("sdkRootPath", sdk);
        }
        string ndk = Environment.GetEnvironmentVariable("ANDROID_NDK_ROOT");
        if (string.IsNullOrEmpty(ndk))
        {
            ndk = Environment.GetEnvironmentVariable("ANDROID_NDK_HOME");
        }
        if (string.IsNullOrEmpty(ndk))
        {
            ndk = Environment.GetEnvironmentVariable("ANDROID_NDK");
        }
        if (string.IsNullOrEmpty(ndk))
        {
            // CI 上 runner 只暴露 NDK 安装目录，退化为按 SDK/ndk/<version> 找最新一个
            string sdkGuess = Environment.GetEnvironmentVariable("ANDROID_SDK_ROOT");
            if (string.IsNullOrEmpty(sdkGuess))
            {
                sdkGuess = Environment.GetEnvironmentVariable("ANDROID_HOME");
            }
            if (!string.IsNullOrEmpty(sdkGuess))
            {
                string ndkDir = Path.Combine(sdkGuess, "ndk");
                if (Directory.Exists(ndkDir))
                {
                    // Unity 2022.3 只认 NDK r23b，优先挑它，其次取任意一个
                    string exact = Path.Combine(ndkDir, "23.1.7779620");
                    if (Directory.Exists(exact))
                    {
                        ndk = exact;
                    }
                    else
                    {
                        string[] candidates = Directory.GetDirectories(ndkDir);
                        Array.Sort(candidates, StringComparer.Ordinal);
                        if (candidates.Length > 0)
                        {
                            ndk = candidates[candidates.Length - 1];
                        }
                    }
                }
            }
        }
        if (!string.IsNullOrEmpty(ndk) && Directory.Exists(ndk))
        {
            Debug.Log("[XXF] 使用 Android NDK: " + ndk);
            SetAndroidToolPath("ndkRootPath", ndk);
        }
        else
        {
            Debug.LogWarning("[XXF] 未找到可用的 Android NDK，ndk=" + (ndk ?? "(null)"));
        }
    }

    private static void SetAndroidToolPath(string property, string value)
    {
        try
        {
            // 反射设置（不同 Unity 版本属性名大小写可能不同，忽略大小写匹配）
            Type settingsType = Type.GetType("UnityEditor.Android.AndroidExternalToolsSettings, UnityEditor.Android.Extensions");
            if (settingsType != null)
            {
                System.Reflection.PropertyInfo info = settingsType.GetProperty(
                    property,
                    System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.Static | System.Reflection.BindingFlags.IgnoreCase);
                if (info != null && info.CanWrite)
                {
                    info.SetValue(null, value);
                }
            }
        }
        catch (Exception ex)
        {
            Exception inner = ex is System.Reflection.TargetInvocationException && ex.InnerException != null ? ex.InnerException : ex;
            Debug.LogWarning("[XXF] 反射设置 Android 工具路径失败(" + property + ")：" + inner.Message);
        }

        // 同时写 EditorPrefs，确保即使反射属性名对不上也能生效，并关闭“使用 Unity 自带”开关
        try
        {
            switch (property.ToLowerInvariant())
            {
                case "jdkrootpath":
                    EditorPrefs.SetString("JdkPath", value);
                    EditorPrefs.SetInt("JdkUseEmbedded", 0);
                    break;
                case "sdkrootpath":
                    EditorPrefs.SetString("AndroidSdkRoot", value);
                    EditorPrefs.SetInt("AndroidSdkUseEmbedded", 0);
                    break;
                case "ndkrootpath":
                    EditorPrefs.SetString("AndroidNdkRoot", value);
                    EditorPrefs.SetInt("AndroidNdkUseEmbedded", 0);
                    break;
            }
        }
        catch (Exception ex)
        {
            Debug.LogWarning("[XXF] EditorPrefs 设置 Android 工具路径失败(" + property + ")：" + ex.Message);
        }
    }

    // iOS 真机蓝屏根因：StreamingAssets 里的 AB 全是 Unity 2019.2.5f1 为 Android 编译的原始文件
    //（解析文件头 unityRevision 证实），iOS 的 Metal 渲染管线无法使用其中的 OpenGL ES shader 与
    // Android 纹理压缩数据，游戏内容渲染不出，只剩空壳场景相机蓝底。这里用当前引擎 + BuildTarget.iOS，
    // 按 _BundleData 各资源 .meta 里保留的 assetBundleName（与现有 AB 名一致，如 ui/activity.unity3d）
    // 重打全部 AB 并覆盖回 StreamingAssets。主 manifest 的输出目录必须命名为 android：
    // ResourceManager.Initialize 固定读取 "android" 这个 AssetBundleManifest，Lua 加载路径也不变，
    // 因此无需改动任何运行时代码。任何一步失败都抛异常让 CI 直接失败，避免出一个"看似成功但 AB 没换"的包。
    public static void BuildIOSAssetBundles()
    {
        string outRoot = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "build", "ios-ab"));
        string outDir = Path.Combine(outRoot, "android");
        if (Directory.Exists(outRoot))
        {
            Directory.Delete(outRoot, true);
        }
        Directory.CreateDirectory(outDir);

        if (EditorUserBuildSettings.activeBuildTarget != BuildTarget.iOS)
        {
            EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.iOS, BuildTarget.iOS);
        }

        // scene/game.unity3d 在原工程不是按 assetBundleName 打的（game.unity 的 .meta 里 assetBundleName 为空），
        // 按 assetBundleName 重打会漏掉这个游戏主场景 AB（上一次 copied=286 缺的就是它）。这里补上标记，
        // 确保场景也用 iOS 重打，做到 287/287 全部为 iOS 平台，不留 Android 场景这个蓝屏隐患。
        AssetImporter sceneImporter = AssetImporter.GetAtPath("Assets/_BundleData/Scene/Game/game.unity");
        if (sceneImporter != null && string.IsNullOrEmpty(sceneImporter.assetBundleName))
        {
            sceneImporter.assetBundleName = "scene/game.unity3d";
            sceneImporter.SaveAndReimport();
        }

        AssetBundleManifest built = BuildPipeline.BuildAssetBundles(outDir, BuildAssetBundleOptions.None, BuildTarget.iOS);
        if (built == null)
        {
            throw new Exception("BuildIOSAssetBundles 失败: AssetBundleManifest 为 null");
        }

        string sa = Path.Combine(Application.dataPath, "StreamingAssets");
        int copied = 0;
        foreach (string file in Directory.GetFiles(outDir, "*.unity3d", SearchOption.AllDirectories))
        {
            string rel = file.Substring(outDir.Length + 1).Replace('\\', '/');
            string dest = Path.Combine(sa, rel);
            Directory.CreateDirectory(Path.GetDirectoryName(dest));
            File.Copy(file, dest, true);
            copied++;
        }
        // 主 manifest：输出目录名为 android，主 AB 与 .manifest 同名
        File.Copy(Path.Combine(outDir, "android"), Path.Combine(sa, "android"), true);
        File.Copy(Path.Combine(outDir, "android.manifest"), Path.Combine(sa, "android.manifest"), true);
        File.Copy(Path.Combine(outDir, "android"), Path.Combine(sa, "ios"), true);
        File.Copy(Path.Combine(outDir, "android.manifest"), Path.Combine(sa, "ios.manifest"), true);

        if (copied < 200)
        {
            throw new Exception("BuildIOSAssetBundles 异常: 仅打出 " + copied + " 个 AB，预期 ~287，源资源 assetBundleName 可能丢失");
        }
        // 场景 AB 必须真的被重打出来（outDir 里没有说明 scene/game 没参与打包）
        if (!File.Exists(Path.Combine(outDir, "scene", "game.unity3d")))
        {
            throw new Exception("BuildIOSAssetBundles 异常: scene/game.unity3d 未被重打，游戏场景仍是旧 Android 版");
        }
        Debug.Log("XXF_IOS_AB_SUCCESS copied=" + copied + " bundles -> StreamingAssets");
    }

    public static void BuildIOS()
    {
        const string scene = "Assets/Scenes/SampleScene.unity";
        string output = Environment.GetEnvironmentVariable("XXF_IOS_OUTPUT");
        if (string.IsNullOrEmpty(output))
        {
            output = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "build", "ios"));
        }
        Directory.CreateDirectory(output);

        PlayerSettings.SetScriptingBackend(BuildTargetGroup.iOS, ScriptingImplementation.IL2CPP);
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.iOS, "com.baobao.scmj");
        PlayerSettings.iOS.targetOSVersionString = "12.0";
        ApplyAppIcon();
        ConfigureIosNativePlugins();
        PlayerSettings.iOS.sdkVersion = iOSSdkVersion.DeviceSDK;
        PlayerSettings.iOS.locationUsageDescription = "用于匹配附近玩家与本地网络对局";

        BuildPlayerOptions options = new BuildPlayerOptions
        {
            scenes = new[] { scene },
            locationPathName = output,
            target = BuildTarget.iOS,
            options = BuildOptions.None
        };
        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            throw new Exception("iOS build failed: " + report.summary.result + ", errors=" + report.summary.totalErrors);
        }
        Debug.Log("XXF_IOS_BUILD_SUCCESS=" + output);
    }

    // 真机蓝屏(Unity 已清屏但没有任何 UI)在设备上拿不到日志。这里用同一套
    // IL2CPP + tolua 代码出模拟器包，在 CI 的 Apple Silicon 模拟器里直接把
    // 启动期异常打到控制台。仅供诊断，不产出交付物。
    public static void BuildIOSSimulator()
    {
        const string scene = "Assets/Scenes/SampleScene.unity";
        string output = Environment.GetEnvironmentVariable("XXF_IOS_SIM_OUTPUT");
        if (string.IsNullOrEmpty(output))
        {
            output = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "build", "iossim"));
        }
        Directory.CreateDirectory(output);

        PlayerSettings.SetScriptingBackend(BuildTargetGroup.iOS, ScriptingImplementation.IL2CPP);
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.iOS, "com.baobao.scmj");
        PlayerSettings.iOS.targetOSVersionString = "12.0";
        PlayerSettings.iOS.sdkVersion = iOSSdkVersion.SimulatorSDK;
        PlayerSettings.iOS.locationUsageDescription = "用于匹配附近玩家与本地网络对局";
        ApplyAppIcon();
        ConfigureIosNativePlugins();

        BuildPlayerOptions options = new BuildPlayerOptions
        {
            scenes = new[] { scene },
            locationPathName = output,
            target = BuildTarget.iOS,
            options = BuildOptions.None
        };
        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            throw new Exception("iOS simulator build failed: " + report.summary.result + ", errors=" + report.summary.totalErrors);
        }
        Debug.Log("XXF_IOS_SIM_BUILD_SUCCESS=" + output);
    }

    private static bool editorFlowActive;
    private static bool editorFlowFinished;
    private static bool editorFlowSucceeded;
    private static double editorFlowStarted;
    private static double editorFlowNext;
    private static double editorFlowExitAt;
    private static double editorFlowSettlementAt;
    private static int editorFlowStage;
    private static int editorFlowRounds;
    private static bool editorFlowStartCaptured;
    private static bool editorFlowMidCaptured;
    private static bool editorFlowTrustRequested;
    private static bool editorFlowSettlementCaptured;
    private static bool editorFlowSettlementClicked;
    private static string editorFlowDirectory;
    private static string editorFlowRunId;
    private static readonly HashSet<string> editorFlowActionCaptures = new HashSet<string>();
    private const string EditorFlowSessionKey = "XXF_MJ_EDITOR_FLOW_ACTIVE";
    private const string EditorFlowRunKey = "XXF_MJ_EDITOR_FLOW_RUN";
    private const string EditorFlowDirectoryKey = "XXF_MJ_EDITOR_FLOW_DIRECTORY";
    private const string EditorFlowStageKey = "XXF_MJ_EDITOR_FLOW_STAGE";

    [InitializeOnLoadMethod]
    private static void ResumeEditorSmokeAfterDomainReload()
    {
        if (!SessionState.GetBool(EditorFlowSessionKey, false))
        {
            return;
        }
        Application.SetStackTraceLogType(LogType.Log, StackTraceLogType.None);
        editorFlowDirectory = SessionState.GetString(EditorFlowDirectoryKey, "");
        editorFlowRunId = SessionState.GetString(EditorFlowRunKey, DateTime.Now.ToString("yyyyMMdd-HHmmss"));
        editorFlowActionCaptures.Clear();
        editorFlowActive = true;
        editorFlowFinished = false;
        editorFlowSucceeded = false;
        editorFlowStage = SessionState.GetInt(EditorFlowStageKey, 0);
        editorFlowRounds = 0;
        editorFlowStartCaptured = false;
        editorFlowMidCaptured = false;
        editorFlowTrustRequested = false;
        editorFlowSettlementCaptured = false;
        editorFlowSettlementClicked = false;
        editorFlowStarted = EditorApplication.timeSinceStartup;
        editorFlowNext = editorFlowStarted + 5;
        EditorApplication.update -= EditorSmokeUpdate;
        EditorApplication.update += EditorSmokeUpdate;
        Debug.Log("XXF_MJ_FLOW_RESUME=" + editorFlowRunId);
    }

    public static void RunEditorSmoke()
    {
        if (editorFlowActive)
        {
            return;
        }

        Application.SetStackTraceLogType(LogType.Log, StackTraceLogType.None);
        editorFlowDirectory = Environment.GetEnvironmentVariable("XXF_EDITOR_VERIFY_DIR");
        if (string.IsNullOrEmpty(editorFlowDirectory))
        {
            editorFlowDirectory = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "verification"));
        }
        Directory.CreateDirectory(editorFlowDirectory);
        editorFlowRunId = DateTime.Now.ToString("yyyyMMdd-HHmmss");
        SessionState.SetBool(EditorFlowSessionKey, true);
        SessionState.SetString(EditorFlowRunKey, editorFlowRunId);
        SessionState.SetString(EditorFlowDirectoryKey, editorFlowDirectory);
        editorFlowActionCaptures.Clear();
        editorFlowActive = true;
        editorFlowFinished = false;
        editorFlowSucceeded = false;
        editorFlowStage = 0;
        SessionState.SetInt(EditorFlowStageKey, 0);
        editorFlowRounds = 0;
        editorFlowStartCaptured = false;
        editorFlowMidCaptured = false;
        editorFlowTrustRequested = false;
        editorFlowSettlementCaptured = false;
        editorFlowSettlementClicked = false;
        editorFlowStarted = EditorApplication.timeSinceStartup;
        editorFlowNext = editorFlowStarted + 5;
        EditorApplication.update += EditorSmokeUpdate;
        Debug.Log("XXF_MJ_FLOW_BEGIN=" + editorFlowRunId);
        EditorApplication.isPlaying = true;
    }

    // ===== 已有牌桌回归(用户实际走的那条链路) =====
    // RunEditorSmoke 每轮都新建俱乐部，"进已有俱乐部的牌桌列表"从来没被测过，所以"看不到已有牌桌"
    // 这类问题它永远发现不了。这里补的是: 用已存在的账号登录 -> 进已存在的俱乐部 -> 断言牌桌列表非空。
    // 玩法: 第一次跑会注册账号并记到 verification/smoke-account.txt；之后每次都用这个账号登录。
    public static void RunEditorSmokeExistingClub()
    {
        if (editorFlowActive)
        {
            return;
        }
        Application.SetStackTraceLogType(LogType.Log, StackTraceLogType.None);
        editorFlowDirectory = Environment.GetEnvironmentVariable("XXF_EDITOR_VERIFY_DIR");
        if (string.IsNullOrEmpty(editorFlowDirectory))
        {
            editorFlowDirectory = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "verification"));
        }
        Directory.CreateDirectory(editorFlowDirectory);
        editorFlowRunId = DateTime.Now.ToString("yyyyMMdd-HHmmss");
        SessionState.SetBool(EditorFlowSessionKey, true);
        SessionState.SetString(EditorFlowRunKey, editorFlowRunId);
        SessionState.SetString(EditorFlowDirectoryKey, editorFlowDirectory);
        editorFlowActionCaptures.Clear();
        editorFlowActive = true;
        editorFlowFinished = false;
        editorFlowSucceeded = false;
        editorFlowStage = 100;
        SessionState.SetInt(EditorFlowStageKey, 100);
        editorFlowRounds = 0;
        editorFlowStartCaptured = false;
        editorFlowMidCaptured = false;
        editorFlowTrustRequested = false;
        editorFlowSettlementCaptured = false;
        editorFlowSettlementClicked = false;
        editorFlowStarted = EditorApplication.timeSinceStartup;
        editorFlowNext = editorFlowStarted + 5;
        EditorApplication.update += EditorSmokeUpdate;
        Debug.Log("XXF_MJ_EXISTING_BEGIN=" + editorFlowRunId);
        EditorApplication.isPlaying = true;
    }

    private static double editorFlowClubEnteredAt;
    private static string editorFlowAccountFile;
    private static bool editorFlowRegisteredNew;

    private static string[] LoadSmokeAccount()
    {
        editorFlowAccountFile = Path.Combine(editorFlowDirectory, "smoke-account.txt");
        if (!File.Exists(editorFlowAccountFile))
        {
            return null;
        }
        string[] parts = File.ReadAllText(editorFlowAccountFile).Trim().Split('|');
        return parts.Length >= 2 && parts[0].Length > 0 ? parts : null;
    }

    private static void SaveSmokeAccount(string account, string password)
    {
        File.WriteAllText(editorFlowAccountFile, account + "|" + password);
    }

    /// <summary>
    /// 统计俱乐部牌桌列表真正显示出来的格子数(排除模板 Item)。
    /// </summary>
    private static int CountActiveRoomItems()
    {
        GameObject panel = GameObject.Find("ClubRoomPanel");
        if (panel == null)
        {
            return 0;
        }
        Transform content = panel.transform.Find("Canvas/ClubRoomScrollView/Viewport/Content");
        if (content == null)
        {
            return 0;
        }
        int count = 0;
        foreach (Transform child in content)
        {
            if (child.name == "Item" || !child.gameObject.activeSelf)
            {
                continue;
            }
            count++;
        }
        return count;
    }

    /// <summary>
    /// 俱乐部列表里第一个可进入的俱乐部(有 Info_Btn 的正式条目,而不是"加入俱乐部"占位条)。
    /// </summary>
    private static Transform FindFirstClubItem()
    {
        GameObject panel = GameObject.Find("ClubViewPanel");
        if (panel == null)
        {
            return null;
        }
        Transform content = panel.transform.Find("ClubViewScrollView/Viewport/Content");
        if (content == null)
        {
            return null;
        }
        foreach (Transform child in content)
        {
            if (child.name == "Item" || !child.gameObject.activeSelf)
            {
                continue;
            }
            Transform info = child.Find("Info_Btn");
            if (info != null && info.gameObject.activeSelf)
            {
                return child;
            }
        }
        return null;
    }

    private static string ReadChildText(Transform root, string path)
    {
        Transform node = root.Find(path);
        Text text = node != null ? node.GetComponent<Text>() : null;
        return text != null ? text.text : "";
    }

    /// <summary>
    /// 登录已有账号；没有记录过账号时才注册一个新账号并记下来。
    /// </summary>
    private static void ExistingClubLogin(double now)
    {
        string[] saved = LoadSmokeAccount();
        if (saved != null)
        {
            SetEditorInput("LoginPanel/Login/InputField_Account", saved[0]);
            SetEditorInput("LoginPanel/Login/InputField_Password", saved[1]);
            SetEditorToggle("LoginPanel/Login/Toggle_Agree", true);
            Debug.Log("XXF_MJ_EXISTING_AUTH=login|" + saved[0]);
            if (!ClickEditorControl("LoginPanel/Login/Button_Login"))
            {
                throw new Exception("Login button not clickable");
            }
        }
        else
        {
            string account = "zp" + DateTimeOffset.UtcNow.ToUnixTimeSeconds();
            string password = "Zp123456";
            SetEditorInput("LoginPanel/Login/InputField_Account", account);
            SetEditorInput("LoginPanel/Login/InputField_Password", password);
            SetEditorToggle("LoginPanel/Login/Toggle_Agree", true);
            SaveSmokeAccount(account, password);
            editorFlowRegisteredNew = true;
            Debug.Log("XXF_MJ_EXISTING_AUTH=register|" + account);
            if (!ClickEditorControl("LoginPanel/Login/Button_Regist"))
            {
                throw new Exception("Regist button not clickable");
            }
        }
        SetEditorFlowStage(101, now, 4);
    }

    private static void EditorSmokeUpdate()
    {
        if (!editorFlowActive)
        {
            return;
        }

        double now = EditorApplication.timeSinceStartup;
        if (editorFlowFinished)
        {
            if (now >= editorFlowExitAt)
            {
                editorFlowActive = false;
                EditorApplication.update -= EditorSmokeUpdate;
                EditorApplication.Exit(editorFlowSucceeded ? 0 : 2);
            }
            return;
        }

        if (!EditorApplication.isPlaying)
        {
            if (now - editorFlowStarted > 120)
            {
                FinishEditorFlow(false, "Unity did not enter play mode");
            }
            return;
        }
        if (now < editorFlowNext)
        {
            return;
        }
        editorFlowNext = now + 0.25;

        try
        {
            UpdateEditorFlow(now);
            if (!editorFlowFinished && now - editorFlowStarted > 1200)
            {
                FinishEditorFlow(false, "Timed out at stage " + editorFlowStage + ", completed rounds=" + editorFlowRounds);
            }
        }
        catch (Exception ex)
        {
            FinishEditorFlow(false, ex.ToString());
        }
    }

    private static void UpdateEditorFlow(double now)
    {
        switch (editorFlowStage)
        {
            case 0:
                if (FindEditorControl("MainPanel/MainHall/Button_Club") != null)
                {
                    Debug.Log("XXF_MJ_AUTH=existing-ui-session");
                    SetEditorFlowStage(1, now, 1);
                    return;
                }
                if (FindEditorControl("LoginPanel/Login/Button_Regist") != null)
                {
                    string account = "zp" + DateTimeOffset.UtcNow.ToUnixTimeSeconds();
                    SetEditorInput("LoginPanel/Login/InputField_Account", account);
                    SetEditorInput("LoginPanel/Login/InputField_Password", "Zp123456");
                    SetEditorToggle("LoginPanel/Login/Toggle_Agree", true);
                    Debug.Log("XXF_MJ_AUTH=register|" + account);
                    editorFlowStage = 10;
                    editorFlowNext = now + 2;
                }
                return;
            case 10:
                CaptureEditorFlow("01-login");
                if (ClickEditorControl("LoginPanel/Login/Button_Regist"))
                {
                    SetEditorFlowStage(1, now, 4);
                }
                return;
            case 1:
                if (FindEditorControl("MainPanel/MainHall/Button_Club") != null)
                {
                    CaptureEditorFlow("02-main");
                    SetEditorFlowStage(11, now, 2);
                }
                return;
            case 11:
                if (ClickEditorControl("MainPanel/MainHall/Button_Club"))
                {
                    SetEditorFlowStage(2, now, 4);
                }
                return;
            case 2:
                if (FindEditorControl("ClubViewPanel/Create_Btn") != null)
                {
                    CaptureEditorFlow("03-club-view");
                    ClickEditorControl("ClubViewPanel/Create_Btn");
                    SetEditorFlowStage(3, now, 2);
                }
                return;
            case 3:
                if (FindEditorControl("ClubCreatePanel/Create_Btn") != null)
                {
                    SetEditorInput("ClubCreatePanel/Name_Input", "漳浦验收" + editorFlowRunId);
                    CaptureEditorFlow("04-club-create");
                    ClickEditorControl("ClubCreatePanel/Create_Btn");
                    SetEditorFlowStage(4, now, 5);
                }
                return;
            case 4:
                {
                    Transform room = FindActiveMahjongRoom();
                    if (room != null)
                    {
                        CaptureEditorFlow("05-club-room");
                        ClickEditorControl(room.Find("Setting_Btn").gameObject);
                        SetEditorFlowStage(5, now, 2);
                    }
                    else if (ClickClubGameTab("麻将"))
                    {
                        SetEditorFlowStage(14, now, 3);
                    }
                    return;
                }
            case 14:
                {
                    Transform room = FindActiveMahjongRoom();
                    if (room != null)
                    {
                        CaptureEditorFlow("05-club-room-mahjong");
                        ClickEditorControl(room.Find("Setting_Btn").gameObject);
                        SetEditorFlowStage(5, now, 2);
                    }
                    else
                    {
                        SetEditorFlowStage(4, now, 1);
                    }
                    return;
                }
            case 5:
                if (FindEditorControl("ClubWhichGamePanel/Confirm_Btn") != null)
                {
                    SetEditorToggle("ClubWhichGamePanel/ToggleGroup_Games/Toggle2", true);
                    CaptureEditorFlow("06-game-select");
                    ClickEditorControl("ClubWhichGamePanel/Confirm_Btn");
                    SetEditorFlowStage(6, now, 3);
                }
                return;
            case 6:
                if (FindEditorControl("JunLiMahjongCreatPanel/Button_Create") != null)
                {
                    SetEditorToggle("JunLiMahjongCreatPanel/ToggleGroup_Round/Toggle_four", true);
                    SetEditorToggle("JunLiMahjongCreatPanel/ToggleGroup_Fen/Toggle1", true);
                    SetEditorInput("JunLiMahjongCreatPanel/LimitEnter_InputF", "0");
                    SetEditorInput("JunLiMahjongCreatPanel/LimitEnterFaPai_InputF", "0");
                    SetEditorInput("JunLiMahjongCreatPanel/AutoReady_InputF", "0");
                    SetEditorSlider("JunLiMahjongCreatPanel/RateNum_Slider", 10f / 15f);
                    LogEditorControlText("JunLiMahjongCreatPanel/RateNum_Slider/Text_Value", "rate-percent");
                    CaptureEditorFlow("07-mahjong-settings");
                    SetEditorFlowStage(16, now, 2);
                }
                return;
            case 16:
                if (ClickEditorControl("JunLiMahjongCreatPanel/Button_Create"))
                {
                    SetEditorFlowStage(7, now, 5);
                }
                return;
            case 7:
                if (FindEditorControl("JunLiMahjongCreatPanel/Button_Create") == null)
                {
                    Transform room = FindActiveMahjongRoom();
                    if (room != null)
                    {
                        CaptureEditorFlow("08-mahjong-configured");
                        ClickEditorControl(room.Find("Waiting_Btn").gameObject);
                        SetEditorFlowStage(8, now, 8);
                    }
                }
                return;
            case 8:
                if (GameObject.Find("JunLiMahjongGamePanel") != null)
                {
                    ClickEditorControl("JunLiMahjongGamePanel/Button_Ready");
                    SetEditorFlowStage(9, now, 8);
                }
                return;
            case 9:
                UpdateMahjongGame(now);
                return;
            // ===== 已有牌桌回归: 登录已有账号 -> 进已有俱乐部 -> 断言牌桌列表非空 =====
            case 100:
                if (FindEditorControl("MainPanel/MainHall/Button_Club") != null)
                {
                    Debug.Log("XXF_MJ_EXISTING_AUTH=reused-session");
                    SetEditorFlowStage(101, now, 1);
                }
                else if (FindEditorControl("LoginPanel/Login/Button_Login") != null)
                {
                    ExistingClubLogin(now);
                }
                return;
            case 101:
                if (FindEditorControl("MainPanel/MainHall/Button_Club") != null)
                {
                    CaptureEditorFlow("e01-main");
                    if (ClickEditorControl("MainPanel/MainHall/Button_Club"))
                    {
                        SetEditorFlowStage(102, now, 3);
                    }
                }
                return;
            case 102:
                {
                    Transform item = FindFirstClubItem();
                    if (item == null)
                    {
                        if (now - editorFlowStarted > 15)
                        {
                            if (editorFlowRegisteredNew)
                            {
                                // 新注册账号本来就没有俱乐部: 先建一个, 第二轮跑才有"已有俱乐部"可进
                                SetEditorFlowStage(105, now, 1);
                            }
                            else
                            {
                                CaptureEditorFlow("e02-club-list-empty");
                                FinishEditorFlow(false, "俱乐部列表为空: 这个账号没有任何已有俱乐部");
                            }
                        }
                        return;
                    }
                    string clubId = ReadChildText(item, "ID_Img/ID_Txt");
                    string clubName = ReadChildText(item, "Name_Img/Name_Txt");
                    Debug.Log("XXF_MJ_EXISTING_CLUB=" + clubName + "|" + clubId);
                    CaptureEditorFlow("e02-club-list");
                    Transform info = item.Find("Info_Btn");
                    if (info != null && ClickEditorControl(info.gameObject))
                    {
                        SetEditorFlowStage(103, now, 3);
                    }
                    return;
                }
            case 103:
                if (GameObject.Find("ClubRoomPanel") != null)
                {
                    editorFlowClubEnteredAt = now;
                    SetEditorFlowStage(104, now, 2);
                }
                return;
            case 105:
                if (FindEditorControl("ClubViewPanel/Create_Btn") != null && ClickEditorControl("ClubViewPanel/Create_Btn"))
                {
                    SetEditorFlowStage(106, now, 2);
                }
                return;
            case 106:
                if (FindEditorControl("ClubCreatePanel/Create_Btn") != null)
                {
                    SetEditorInput("ClubCreatePanel/Name_Input", "已有牌桌验收" + editorFlowRunId);
                    CaptureEditorFlow("e02b-club-create");
                    ClickEditorControl("ClubCreatePanel/Create_Btn");
                    SetEditorFlowStage(103, now, 5);
                }
                return;
            case 104:
                {
                    int rooms = CountActiveRoomItems();
                    if (rooms > 0)
                    {
                        Debug.Log("XXF_MJ_EXISTING_ROOMS=" + rooms);
                        DumpEditorPanelText("ClubRoomPanel", "existing-club");
                        CaptureEditorFlow("e03-club-room");
                        FinishEditorFlow(true, "已有俱乐部的牌桌列表正常, 可见牌桌=" + rooms);
                        return;
                    }
                    if (now - editorFlowClubEnteredAt > 25)
                    {
                        Debug.Log("XXF_MJ_EXISTING_ROOMS=0");
                        DumpEditorPanelText("ClubRoomPanel", "existing-club-empty");
                        CaptureEditorFlow("e03-club-room-empty");
                        FinishEditorFlow(false, "已有俱乐部进得去, 但牌桌列表为空(可见牌桌=0)");
                    }
                    return;
                }
            case 12:
                if (GameObject.Find("JunLiMahjongGameEndPanel") != null)
                {
                    DumpEditorPanelText("JunLiMahjongGameEndPanel", "game-end");
                    CaptureEditorFlow("90-game-end");
                    FinishEditorFlow(true, "Four real UI rounds completed");
                }
                else if (GameObject.Find("ClubRoomPanel") != null && editorFlowRounds >= 4)
                {
                    CaptureEditorFlow("90-club-after-game");
                    FinishEditorFlow(true, "Four real UI rounds completed and returned to club");
                }
                return;
        }
    }

    private static void UpdateMahjongGame(double now)
    {
        GameObject settlement = GameObject.Find("JunLiMahjongRoundEndPanel");
        if (settlement != null)
        {
            if (!editorFlowSettlementCaptured)
            {
                editorFlowSettlementCaptured = true;
                editorFlowSettlementClicked = false;
                editorFlowSettlementAt = now;
                editorFlowRounds++;
                CaptureEditorFlow(string.Format("80-round-{0}-settlement", editorFlowRounds));
                DumpEditorPanelText("JunLiMahjongRoundEndPanel", "round-" + editorFlowRounds);
                LogProductionRake(editorFlowRounds);
                editorFlowNext = now + 2;
                return;
            }
            if (!editorFlowSettlementClicked && now - editorFlowSettlementAt >= 2)
            {
                editorFlowSettlementClicked = ClickEditorControl("JunLiMahjongRoundEndPanel/Button_Next");
                if (editorFlowSettlementClicked && editorFlowRounds >= 4)
                {
                    SetEditorFlowStage(12, now, 5);
                }
            }
            return;
        }

        if (editorFlowSettlementCaptured)
        {
            editorFlowSettlementCaptured = false;
            editorFlowSettlementClicked = false;
            editorFlowStartCaptured = false;
            editorFlowMidCaptured = false;
            editorFlowTrustRequested = false;
            editorFlowNext = now + 7;
            return;
        }

        if (GameObject.Find("JunLiMahjongGamePanel") == null)
        {
            return;
        }
        if (!editorFlowStartCaptured)
        {
            editorFlowStartCaptured = true;
            CaptureEditorFlow(string.Format("70-round-{0}-start", editorFlowRounds + 1));
            DumpEditorPanelText("JunLiMahjongGamePanel", "round-" + (editorFlowRounds + 1) + "-start");
            editorFlowNext = now + 1;
            return;
        }

        if (ClickFirstEditorOption("JunLiMahjongGamePanel/Image_Chi/ScrollView_Chi", "Chi"))
        {
            editorFlowNext = now + 1;
            return;
        }
        if (ClickFirstEditorOption("JunLiMahjongGamePanel/Image_Gang/ScrollView_Gang", "Gang"))
        {
            editorFlowNext = now + 1;
            return;
        }

        string[] actions = { "Hu", "Gang", "Peng", "Chi" };
        foreach (string action in actions)
        {
            string path = "JunLiMahjongGamePanel/btns/Button_" + action;
            if (FindEditorControl(path) != null)
            {
                string captureKey = editorFlowRounds + ":" + action;
                if (editorFlowActionCaptures.Add(captureKey))
                {
                    CaptureEditorFlow(string.Format("75-round-{0}-action-{1}", editorFlowRounds + 1, action));
                }
                Debug.Log("XXF_MJ_UI_ACTION=" + action + "|round=" + (editorFlowRounds + 1));
                ClickEditorControl(path);
                editorFlowNext = now + 1;
                return;
            }
        }

        if (!editorFlowTrustRequested && ClickEditorControl("JunLiMahjongGamePanel/Button_Trusteeship"))
        {
            editorFlowTrustRequested = true;
            Debug.Log("XXF_MJ_UI_TRUSTEESHIP=on|round=" + (editorFlowRounds + 1));
            editorFlowNext = now + 1;
            return;
        }
        if (!editorFlowMidCaptured && now - editorFlowStarted > 20)
        {
            editorFlowMidCaptured = true;
            CaptureEditorFlow(string.Format("76-round-{0}-playing", editorFlowRounds + 1));
        }
    }

    private static bool ClickFirstEditorOption(string path, string action)
    {
        GameObject root = FindEditorControl(path);
        if (root == null)
        {
            return false;
        }
        Button[] buttons = root.GetComponentsInChildren<Button>(true);
        foreach (Button button in buttons)
        {
            if (button.name == "Button" && button.gameObject.activeInHierarchy && ClickEditorControl(button.gameObject))
            {
                CaptureEditorFlow(string.Format("77-round-{0}-option-{1}", editorFlowRounds + 1, action));
                Debug.Log("XXF_MJ_UI_OPTION=" + action + "|round=" + (editorFlowRounds + 1));
                return true;
            }
        }
        return false;
    }

    private static void LogProductionRake(int round)
    {
        string dataFile = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "server", "data", "server.json"));
        if (!File.Exists(dataFile))
        {
            Debug.LogWarning("XXF_MJ_RAKE_MISSING=" + dataFile);
            return;
        }
        string contents = File.ReadAllText(dataFile);
        string clubMarker = "\"clubName\": \"漳浦验收" + editorFlowRunId + "\"";
        int clubIndex = contents.IndexOf(clubMarker, StringComparison.Ordinal);
        int rakeIndex = clubIndex >= 0 ? contents.IndexOf("\"rakeTotal\":", clubIndex, StringComparison.Ordinal) : -1;
        if (rakeIndex < 0)
        {
            Debug.LogWarning("XXF_MJ_RAKE_MISSING=club|" + editorFlowRunId);
            return;
        }
        int valueStart = rakeIndex + "\"rakeTotal\":".Length;
        int valueEnd = valueStart;
        while (valueEnd < contents.Length && (char.IsDigit(contents[valueEnd]) || contents[valueEnd] == ' '))
        {
            valueEnd++;
        }
        string value = contents.Substring(valueStart, valueEnd - valueStart).Trim();
        Debug.Log("XXF_MJ_RAKE=round-" + round + "|rakeTotal=" + value + "|club=漳浦验收" + editorFlowRunId);
    }

    private static bool ClickClubGameTab(string label)
    {
        GameObject club = GameObject.Find("ClubRoomPanel");
        if (club == null)
        {
            return false;
        }
        Text[] texts = club.GetComponentsInChildren<Text>(true);
        foreach (Text text in texts)
        {
            if (text.gameObject.activeInHierarchy && text.text == label && text.transform.parent != null)
            {
                return ClickEditorControl(text.transform.parent.gameObject);
            }
        }
        return false;
    }

    private static Transform FindActiveMahjongRoom()
    {
        GameObject club = GameObject.Find("ClubRoomPanel");
        if (club == null)
        {
            return null;
        }
        Transform[] transforms = club.GetComponentsInChildren<Transform>(true);
        foreach (Transform item in transforms)
        {
            if (item.name != "Mahjong" || !item.gameObject.activeInHierarchy || item.parent == null)
            {
                continue;
            }
            Transform setting = item.parent.Find("Setting_Btn");
            Transform waiting = item.parent.Find("Waiting_Btn");
            if (setting != null && waiting != null && setting.gameObject.activeInHierarchy && waiting.gameObject.activeInHierarchy)
            {
                return item.parent;
            }
        }
        return null;
    }

    private static GameObject FindEditorControl(string path)
    {
        GameObject control = GameObject.Find(path);
        return control != null && control.activeInHierarchy ? control : null;
    }

    private static bool ClickEditorControl(string path)
    {
        GameObject control = FindEditorControl(path);
        return control != null && ClickEditorControl(control);
    }

    private static bool ClickEditorControl(GameObject control)
    {
        if (control == null || !control.activeInHierarchy)
        {
            return false;
        }
        UIEventListener listener = control.GetComponent<UIEventListener>();
        if (listener != null && listener.onClick != null)
        {
            Debug.Log("XXF_MJ_CLICK=" + GetEditorPath(control.transform));
            listener.OnPointerClick(new PointerEventData(EventSystem.current));
            return true;
        }
        if (EventSystem.current != null)
        {
            Debug.Log("XXF_MJ_CLICK=" + GetEditorPath(control.transform));
            ExecuteEvents.Execute(control, new PointerEventData(EventSystem.current), ExecuteEvents.pointerClickHandler);
            return true;
        }
        return false;
    }

    private static void SetEditorInput(string path, string value)
    {
        GameObject control = FindEditorControl(path);
        if (control == null)
        {
            throw new Exception("Input not found: " + path);
        }
        InputField input = control.GetComponent<InputField>();
        if (input == null)
        {
            throw new Exception("Input component not found: " + path);
        }
        input.text = value;
    }

    private static void SetEditorToggle(string path, bool value)
    {
        GameObject control = FindEditorControl(path);
        if (control == null)
        {
            throw new Exception("Toggle not found: " + path);
        }
        Toggle toggle = control.GetComponent<Toggle>();
        if (toggle == null)
        {
            throw new Exception("Toggle component not found: " + path);
        }
        toggle.isOn = value;
    }

    private static void SetEditorSlider(string path, float value)
    {
        GameObject control = FindEditorControl(path);
        if (control == null)
        {
            throw new Exception("Slider not found: " + path);
        }
        Slider slider = control.GetComponent<Slider>();
        if (slider == null)
        {
            throw new Exception("Slider component not found: " + path);
        }
        slider.value = value;
    }

    private static void LogEditorControlText(string path, string label)
    {
        GameObject control = FindEditorControl(path);
        Text text = control != null ? control.GetComponent<Text>() : null;
        Debug.Log("XXF_MJ_UI_TEXT=" + label + "|" + (text != null ? text.text : "missing"));
    }

    private static void DumpEditorPanelText(string path, string label)
    {
        GameObject panel = GameObject.Find(path);
        if (panel == null)
        {
            return;
        }
        Text[] texts = panel.GetComponentsInChildren<Text>(true);
        foreach (Text text in texts)
        {
            if (text.gameObject.activeInHierarchy && !string.IsNullOrWhiteSpace(text.text))
            {
                string value = text.text.Replace("\r", " ").Replace("\n", " ");
                Debug.Log("XXF_MJ_PANEL_TEXT=" + label + "|" + GetEditorPath(text.transform) + "|" + value);
            }
        }
    }

    private static string GetEditorPath(Transform transform)
    {
        string path = transform.name;
        while (transform.parent != null)
        {
            transform = transform.parent;
            path = transform.name + "/" + path;
        }
        return path;
    }

    private static void CaptureEditorFlow(string name)
    {
        string file = Path.Combine(editorFlowDirectory, "zp-" + editorFlowRunId + "-" + name + ".png");
        if (EventSystem.current != null)
        {
            EventSystem.current.StartCoroutine(CaptureEditorFlowAtEndOfFrame(name, file));
        }
        else
        {
            ScreenCapture.CaptureScreenshot(file);
        }
        Debug.Log("XXF_MJ_CAPTURE=" + name + "|" + file);
    }

    private static IEnumerator CaptureEditorFlowAtEndOfFrame(string name, string file)
    {
        yield return new WaitForEndOfFrame();
        Texture2D texture = ScreenCapture.CaptureScreenshotAsTexture();
        try
        {
            File.WriteAllBytes(file, texture.EncodeToPNG());
            Debug.Log("XXF_MJ_CAPTURE_READY=" + name + "|" + file);
        }
        finally
        {
            UnityEngine.Object.DestroyImmediate(texture);
        }
    }

    private static void SetEditorFlowStage(int stage, double now, double delay)
    {
        editorFlowStage = stage;
        SessionState.SetInt(EditorFlowStageKey, stage);
        editorFlowNext = now + delay;
        Debug.Log("XXF_MJ_STAGE=" + stage + "|rounds=" + editorFlowRounds);
    }

    private static void FinishEditorFlow(bool success, string reason)
    {
        if (editorFlowFinished)
        {
            return;
        }
        editorFlowFinished = true;
        editorFlowSucceeded = success;
        SessionState.SetBool(EditorFlowSessionKey, false);
        editorFlowExitAt = EditorApplication.timeSinceStartup + 4;
        Debug.Log((success ? "XXF_MJ_FLOW_SUCCESS=" : "XXF_MJ_FLOW_FAILED=") + reason + "|rounds=" + editorFlowRounds);
    }
}
