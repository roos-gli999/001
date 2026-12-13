package com.xilaifeng.app.wxapi;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;

import com.tencent.mm.opensdk.modelbase.BaseReq;
import com.tencent.mm.opensdk.modelbase.BaseResp;
import com.tencent.mm.opensdk.modelmsg.SendAuth;
import com.tencent.mm.opensdk.openapi.IWXAPI;
import com.tencent.mm.opensdk.openapi.IWXAPIEventHandler;
import com.xilaifeng.app.WeChatHelper;

/**
 * 微信授权回调入口。包名必须是 applicationId + ".wxapi"，类名必须是 WXEntryActivity，微信按此约定拉起。
 */
public class WXEntryActivity extends Activity implements IWXAPIEventHandler {
    private static final String TAG = "WXEntryActivity";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        handle(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handle(intent);
    }

    private void handle(Intent intent) {
        if (intent == null) {
            finish();
            return;
        }
        IWXAPI api = WeChatHelper.getApi(this, null);
        if (api == null) {
            finish();
            return;
        }
        try {
            api.handleIntent(intent, this);
        } catch (Throwable t) {
            Log.e(TAG, "处理微信回调失败", t);
            finish();
        }
    }

    @Override
    public void onReq(BaseReq req) {
        // 微信向本应用发请求，登录流程用不到
    }

    @Override
    public void onResp(BaseResp resp) {
        if (resp instanceof SendAuth.Resp) {
            SendAuth.Resp auth = (SendAuth.Resp) resp;
            if (resp.errCode == BaseResp.ErrCode.ERR_OK) {
                WeChatHelper.dispatchToUnity("{\"errCode\":0,\"code\":\"" + safe(auth.code) + "\"}");
            } else if (resp.errCode == BaseResp.ErrCode.ERR_USER_CANCEL) {
                WeChatHelper.dispatchToUnity("{\"errCode\":-2,\"msg\":\"已取消微信授权\"}");
            } else {
                WeChatHelper.dispatchToUnity("{\"errCode\":" + resp.errCode
                        + ",\"msg\":\"" + safe(resp.errStr) + "\"}");
            }
        }
        finish();
    }

    private static String safe(String value) {
        if (value == null) {
            return "";
        }
        return value.replace("\\", "\\\\").replace("\"", "\\\"");
    }
}
