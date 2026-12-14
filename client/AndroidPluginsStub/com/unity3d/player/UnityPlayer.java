package com.unity3d.player;

import android.app.Activity;

/**
 * 编译桩（compile-only stub）。
 *
 * 仅用于 CI 上编译微信桥接源码（AndroidPluginsSrc）时提供 UnityPlayer 符号，
 * 不打进 xxf-wechat.jar；运行时由 Unity 引擎注入真实的 com.unity3d.player.UnityPlayer。
 * 保持方法签名与 Unity 真实实现一致，确保编出来的字节码能在运行时正确链接。
 */
public class UnityPlayer {
    public static Activity currentActivity;

    public static void UnitySendMessage(String gameObject, String methodName, String message) {
    }
}
