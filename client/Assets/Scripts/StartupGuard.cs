using System.Collections.Generic;
using UnityEngine;

// 启动守护：真机蓝屏时现场没有任何日志可看，这里把"卡在哪一步、抛了什么异常"
// 直接画在屏幕上，用截图就能定位，不用连 Xcode、也不用抓文件。
// 启动正常时完全不显示，不影响游戏画面。
public class StartupGuard : MonoBehaviour
{
    private static readonly List<string> lines = new List<string>();
    private static bool hasProblem;
    private static bool started;
    private static bool finished;
    private static string stage = "启动";
    private static float stageAt;
    private const float StallSeconds = 45f;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
    private static void Boot()
    {
        if (started)
        {
            return;
        }
        started = true;
        stageAt = Time.realtimeSinceStartup;
        GameObject go = new GameObject("XXF_StartupGuard");
        Object.DontDestroyOnLoad(go);
        go.AddComponent<StartupGuard>();
        Application.logMessageReceived += OnLog;
    }

    public static void Stage(string name)
    {
        stage = name;
        stageAt = Time.realtimeSinceStartup;
        Debug.Log("[启动] " + name);
    }

    public static void Finish()
    {
        finished = true;
        stage = "已进入游戏";
    }

    private static void OnLog(string condition, string stackTrace, LogType type)
    {
        if (type != LogType.Exception && type != LogType.Error)
        {
            return;
        }
        if (finished)
        {
            return;
        }
        lock (lines)
        {
            hasProblem = true;
            lines.Add(type + ": " + condition);
            if (!string.IsNullOrEmpty(stackTrace))
            {
                lines.Add(stackTrace);
            }
            while (lines.Count > 80)
            {
                lines.RemoveAt(0);
            }
        }
    }

    private static bool ShouldShow()
    {
        if (finished)
        {
            return false;
        }
        if (hasProblem)
        {
            return true;
        }
        // 没有任何异常但一直停在启动阶段：也算卡住，把当前阶段显示出来
        return Time.realtimeSinceStartup - stageAt > StallSeconds;
    }

    private void OnGUI()
    {
        if (!ShouldShow())
        {
            return;
        }
        string[] snapshot;
        lock (lines)
        {
            snapshot = lines.ToArray();
        }
        float scale = Mathf.Max(1f, Screen.height / 1000f);
        int size = Mathf.RoundToInt(11f * scale);
        float pad = 8f * scale;
        GUI.color = new Color(0f, 0f, 0f, 0.9f);
        GUI.DrawTexture(new Rect(0f, 0f, Screen.width, Screen.height), Texture2D.whiteTexture);
        GUI.color = Color.white;
        GUILayout.BeginArea(new Rect(pad, pad, Screen.width - pad * 2f, Screen.height - pad * 2f));
        GUIStyle title = new GUIStyle(GUI.skin.label);
        title.fontSize = Mathf.RoundToInt(15f * scale);
        title.normal.textColor = new Color(1f, 0.35f, 0.3f, 1f);
        title.wordWrap = true;
        GUILayout.Label("启动失败 / 卡住，当前阶段: " + stage, title);
        GUI.color = new Color(1f, 0.85f, 0.4f, 1f);
        GUILayout.Label("耗时: " + Mathf.RoundToInt(Time.realtimeSinceStartup) + "s  平台: " + Application.platform
                        + "  版本: " + Application.version, title);
        GUIStyle body = new GUIStyle(GUI.skin.label);
        body.fontSize = size;
        body.normal.textColor = Color.white;
        body.wordWrap = true;
        for (int i = 0; i < snapshot.Length; i++)
        {
            GUILayout.Label(snapshot[i], body);
        }
        GUILayout.EndArea();
        GUI.color = Color.white;
    }
}
