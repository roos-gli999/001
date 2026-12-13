package com.xilaifeng.app;

import android.app.Activity;
import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.util.Log;
import android.widget.Toast;

import com.tencent.mm.opensdk.modelmsg.SendAuth;
import com.tencent.mm.opensdk.openapi.IWXAPI;
import com.tencent.mm.opensdk.openapi.WXAPIFactory;
import com.unity3d.player.UnityPlayer;

/**
 * 微信登录原生桥接（Unity 版）。
 * Lua -> NativeManager.CallNative("WeChat","Login", appId) -> 本类。
 * AppID 由服务端「管理后台 → 微信登录设置」下发，登录时动态 registerApp，换 AppID 不需要重新打包。
 * 授权结果由 wxapi.WXEntryActivity 回传，最终 UnitySendMessage 给 GameManager.OnWechatAuthResp。
 */
public final class WeChatHelper {
    private static final String TAG = "WeChatHelper";
    /** 常驻挂 NativeManager 的 GameObject，见 Facade.AppGameManager。 */
    public static final String UNITY_OBJECT = "GameManager";
    public static final String UNITY_METHOD = "OnWechatAuthResp";

    private static IWXAPI api;
    private static String registeredAppId = "";

    private WeChatHelper() {
    }

    public static synchronized IWXAPI getApi(Context context, String appId) {
        String id = normalize(appId);
        if (id.length() == 0) {
            // 回调页面拿不到 Lua 传来的 AppID 时，沿用登录时已注册的实例
            if (api != null) {
                return api;
            }
            id = manifestAppId(context);
        }
        if (id.length() == 0) {
            return null;
        }
        if (api == null || !id.equals(registeredAppId)) {
            api = WXAPIFactory.createWXAPI(context.getApplicationContext(), id, true);
            api.registerApp(id);
            registeredAppId = id;
        }
        return api;
    }

    public static void login(Activity activity, String appId) {
        if (activity == null) {
            sendError(-101, "当前界面不可用");
            return;
        }
        IWXAPI wx = getApi(activity, appId);
        if (wx == null) {
            toast(activity, "微信 AppID 未配置");
            sendError(-101, "微信 AppID 未配置");
            return;
        }
        if (!wx.isWXAppInstalled()) {
            toast(activity, "请先安装微信");
            sendError(-102, "请先安装微信");
            return;
        }
        SendAuth.Req req = new SendAuth.Req();
        req.scope = "snsapi_userinfo";
        req.state = "xxf_" + System.currentTimeMillis();
        if (!wx.sendReq(req)) {
            toast(activity, "无法调起微信，请检查开放平台配置");
            sendError(-103, "无法调起微信");
        }
    }

    /** 由 WXEntryActivity 调用：把微信回调结果发给 Unity。 */
    public static void dispatchToUnity(String json) {
        try {
            UnityPlayer.UnitySendMessage(UNITY_OBJECT, UNITY_METHOD, json);
        } catch (Throwable t) {
            Log.e(TAG, "回传 Unity 失败", t);
        }
    }

    private static String manifestAppId(Context context) {
        try {
            ApplicationInfo info = context.getPackageManager()
                    .getApplicationInfo(context.getPackageName(), PackageManager.GET_META_DATA);
            if (info != null && info.metaData != null) {
                return normalize(info.metaData.getString("WX_APPID"));
            }
        } catch (Exception e) {
            Log.w(TAG, "读取 WX_APPID 失败", e);
        }
        return "";
    }

    private static String normalize(String value) {
        return value == null ? "" : value.trim();
    }

    private static void toast(final Activity activity, final String msg) {
        activity.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                Toast.makeText(activity, msg, Toast.LENGTH_SHORT).show();
            }
        });
    }

    private static void sendError(int code, String msg) {
        dispatchToUnity("{\"errCode\":" + code + ",\"msg\":\"" + msg + "\"}");
    }
}
