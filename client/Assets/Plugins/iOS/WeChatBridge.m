// iOS 微信登录桥接（对应安卓 WeChatHelper.java）
// 1. 用 method_setImplementation 挂接 UnityAppController 的 openURL / continueUserActivity，把微信回跳交给 SDK
//    （不用 category：UnityAppController 在编译期不可见，对前向声明类定义 category 会直接编译报错）
// 2. 暴露 C 函数 xxf_wechat_login 给 Unity C# (DllImport "__Internal") 调用
// 3. 授权结果通过 UnitySendMessage("GameManager", "OnWechatAuthResp", json) 回 Lua
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "WXApi.h"
#import "WXApiObject.h"

// Unity 提供的 C 函数，前向声明避免依赖 Unity 头文件
void UnitySendMessage(const char *obj, const char *method, const char *msg);

typedef BOOL (*XXFOpenURLFn)(id, SEL, UIApplication *, NSURL *, NSDictionary<UIApplicationOpenURLOptionsKey, id> *);
typedef BOOL (*XXFContinueActivityFn)(id, SEL, UIApplication *, NSUserActivity *, void (^)(NSArray *));

@interface WeChatBridge : NSObject <WXApiDelegate>
@end

static WeChatBridge *g_xxf_bridge = nil;
static XXFOpenURLFn g_xxf_origOpenURL = NULL;
static XXFContinueActivityFn g_xxf_origContinueActivity = NULL;
static BOOL g_xxf_hookInstalled = NO;

static BOOL xxf_openURL(id self, SEL _cmd, UIApplication *application, NSURL *url,
                        NSDictionary<UIApplicationOpenURLOptionsKey, id> *options) {
    BOOL handled = NO;
    if (g_xxf_origOpenURL) {
        handled = g_xxf_origOpenURL(self, _cmd, application, url, options);
    }
    if (g_xxf_bridge && url) {
        [WXApi handleOpenURL:url delegate:g_xxf_bridge];
    }
    return handled;
}

static BOOL xxf_continueUserActivity(id self, SEL _cmd, UIApplication *application, NSUserActivity *userActivity,
                                     void (^restorationHandler)(NSArray *)) {
    BOOL handled = NO;
    if (g_xxf_origContinueActivity) {
        handled = g_xxf_origContinueActivity(self, _cmd, application, userActivity, restorationHandler);
    }
    if (g_xxf_bridge && [userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
        [WXApi handleOpenUniversalLink:userActivity delegate:g_xxf_bridge];
    }
    return handled;
}

// 幂等挂接：+load 时 UnityAppController 可能还没注册，登录时再补一次
static void xxf_install_hook(void) {
    if (g_xxf_hookInstalled) {
        return;
    }
    Class cls = NSClassFromString(@"UnityAppController");
    if (!cls) {
        return;
    }
    Method openURL = class_getInstanceMethod(cls, @selector(application:openURL:options:));
    if (openURL) {
        g_xxf_origOpenURL = (XXFOpenURLFn)method_getImplementation(openURL);
        method_setImplementation(openURL, (IMP)xxf_openURL);
    }
    Method continueActivity = class_getInstanceMethod(cls, @selector(application:continueUserActivity:restorationHandler:));
    if (continueActivity) {
        g_xxf_origContinueActivity = (XXFContinueActivityFn)method_getImplementation(continueActivity);
        method_setImplementation(continueActivity, (IMP)xxf_continueUserActivity);
    }
    g_xxf_hookInstalled = (openURL != NULL || continueActivity != NULL);
}

@implementation WeChatBridge

+ (void)load {
    @autoreleasepool {
        g_xxf_bridge = [[WeChatBridge alloc] init];
        xxf_install_hook();
    }
}

- (void)onReq:(BaseReq *)req {
    // 微信向本应用发请求，登录流程用不到
}

- (void)onResp:(BaseResp *)resp {
    if (![resp isKindOfClass:[SendAuthResp class]]) {
        return;
    }
    SendAuthResp *auth = (SendAuthResp *)resp;
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    dict[@"errCode"] = @(resp.errCode);
    if (resp.errCode == WXSuccess && auth.code.length > 0) {
        dict[@"code"] = auth.code;
    }
    if (resp.errStr.length > 0) {
        dict[@"errStr"] = resp.errStr;
    }
    if (auth.state.length > 0) {
        dict[@"state"] = auth.state;
    }
    NSError *err = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:0 error:&err];
    NSString *json = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{\"errCode\":-1}";
    UnitySendMessage("GameManager", "OnWechatAuthResp", [json UTF8String]);
}

@end

// 供 Unity C# 调用：注册微信（可在启动时用编译期 AppID 先注册一次）
void xxf_wechat_register(const char *appId, const char *universalLink) {
    if (!appId || strlen(appId) == 0) {
        return;
    }
    xxf_install_hook();
    NSString *aid = [NSString stringWithUTF8String:appId];
    NSString *ul = (universalLink && strlen(universalLink) > 0) ? [NSString stringWithUTF8String:universalLink] : @"";
    dispatch_async(dispatch_get_main_queue(), ^{
        [WXApi registerApp:aid universalLink:ul];
    });
}

// 供 Unity C# 调用：注册并拉起微信授权
void xxf_wechat_login(const char *appId, const char *universalLink) {
    if (!appId || strlen(appId) == 0) {
        UnitySendMessage("GameManager", "OnWechatAuthResp", "{\"errCode\":-1,\"msg\":\"appid empty\"}");
        return;
    }
    xxf_install_hook();
    NSString *aid = [NSString stringWithUTF8String:appId];
    NSString *ul = (universalLink && strlen(universalLink) > 0) ? [NSString stringWithUTF8String:universalLink] : @"";
    dispatch_async(dispatch_get_main_queue(), ^{
        [WXApi registerApp:aid universalLink:ul];
        if (![WXApi isWXAppInstalled]) {
            UnitySendMessage("GameManager", "OnWechatAuthResp", "{\"errCode\":-2,\"msg\":\"未安装微信\"}");
            return;
        }
        SendAuthReq *req = [[SendAuthReq alloc] init];
        req.scope = @"snsapi_userinfo";
        req.state = [NSString stringWithFormat:@"xxf_%lld", (long long)([[NSDate date] timeIntervalSince1970] * 1000)];
        [WXApi sendReq:req completion:^(BOOL success) {
            if (!success) {
                UnitySendMessage("GameManager", "OnWechatAuthResp", "{\"errCode\":-3,\"msg\":\"拉起微信失败\"}");
            }
        }];
    });
}
