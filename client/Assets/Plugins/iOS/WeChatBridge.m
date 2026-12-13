// iOS 微信登录桥接（对应安卓 WeChatHelper.java）
// 1. +load 时 swizzle UnityAppController 的 openURL / continueUserActivity，把微信回跳交给 SDK
// 2. 暴露 C 函数 xxf_wechat_login 给 Unity C# (DllImport "__Internal") 调用
// 3. 授权结果通过 UnitySendMessage("GameManager", "OnWechatAuthResp", json) 回 Lua
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "WXApi.h"
#import "WXApiObject.h"

// Unity 提供的 C 函数，前向声明避免依赖 UnityAppController.h
void UnitySendMessage(const char *obj, const char *method, const char *msg);

@class UnityAppController;

@interface WeChatBridge : NSObject <WXApiDelegate>
@end

@interface UnityAppController (XXFWechat)
- (BOOL)xxf_application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options;
- (BOOL)xxf_application:(UIApplication *)application continueUserActivity:(NSUserActivity *)userActivity restorationHandler:(void (^)(NSArray * _Nullable))restorationHandler;
@end

static WeChatBridge *g_xxf_bridge = nil;

@implementation WeChatBridge

+ (void)load {
    @autoreleasepool {
        g_xxf_bridge = [[WeChatBridge alloc] init];
        Class cls = NSClassFromString(@"UnityAppController");
        if (cls) {
            [WeChatBridge xxf_swizzle:cls original:@selector(application:openURL:options:) replacement:@selector(xxf_application:openURL:options:)];
            [WeChatBridge xxf_swizzle:cls original:@selector(application:continueUserActivity:restorationHandler:) replacement:@selector(xxf_application:continueUserActivity:restorationHandler:)];
        }
    }
}

+ (void)xxf_swizzle:(Class)cls original:(SEL)orig replacement:(SEL)rep {
    Method m1 = class_getInstanceMethod(cls, orig);
    Method m2 = class_getInstanceMethod(cls, rep);
    if (m1 && m2) {
        method_exchangeImplementations(m1, m2);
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

@implementation UnityAppController (XXFWechat)

// 方法已交换：这里调用 xxf_ 前缀方法实际执行的是 Unity 原实现
- (BOOL)xxf_application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
    BOOL handled = [self xxf_application:application openURL:url options:options];
    if (g_xxf_bridge) {
        [WXApi handleOpenURL:url delegate:g_xxf_bridge];
    }
    return handled;
}

- (BOOL)xxf_application:(UIApplication *)application continueUserActivity:(NSUserActivity *)userActivity restorationHandler:(void (^)(NSArray * _Nullable))restorationHandler {
    BOOL handled = [self xxf_application:application continueUserActivity:userActivity restorationHandler:restorationHandler];
    if (g_xxf_bridge && [userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
        [WXApi handleOpenUniversalLink:userActivity delegate:g_xxf_bridge];
    }
    return handled;
}

@end

// 供 Unity C# 调用：注册微信（可在启动时用编译期 AppID 先注册一次）
void xxf_wechat_register(const char *appId, const char *universalLink) {
    if (!appId || strlen(appId) == 0) {
        return;
    }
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
