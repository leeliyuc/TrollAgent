// NoSplashAd — 中国移动云盘 (cn.10086.mobileClouds) 去开屏广告
// 路线：直接打断自研开屏流程 GMPSplashView，而不是只 hook 第三方广告 SDK
//   L1 拉取层 getSplashData* / requestSplash* / loadSplash* / fetchSplash* -> 返回 nil（不请求广告数据）
//   L2 展示层 showSplash* / presentSplash* / showAd* / displayAd*        -> 空实现（吞掉展示调用）
//   L3 兜底层 UIViewController viewDidAppear 命中类名含 Splash 的控制器时调用 skip/close/dismiss
//   L4 时机   开屏类可能延迟加载 -> 在 %ctor + UIWindow makeKeyAndVisible 时重复打补丁

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <string.h>

#pragma mark - 通用桩（arm64 下多余实参被忽略，返回 nil 即 x0=0）

static id   NSA_ret0(id self, SEL _cmd, ...) { return nil; }
static void NSA_void(id self, SEL _cmd, ...) { }

#pragma mark - 关键词表

static const char *const kNSAFetchKeys[] = {
    "getSplashData", "requestSplash", "loadSplash", "fetchSplash", "splashData", "adSplash", NULL
};
static const char *const kNSAShowKeys[] = {
    "showSplash", "presentSplash", "showAd", "displayAd", "showOpenScreen", NULL
};

static BOOL NSA_nameHas(const char *name, const char *const *keys) {
    for (int i = 0; keys[i]; i++) {
        if (strcasestr(name, keys[i])) return YES;
    }
    return NO;
}

static BOOL NSA_classRelevant(const char *cn) {
    if (!cn) return NO;
    return strcasestr(cn, "Splash") || strcasestr(cn, "OpenScreen") || strcasestr(cn, "LaunchAd");
}

#pragma mark - 打补丁

static void NSA_patchList(Class cls, BOOL classMethods) {
    Class target = classMethods ? object_getClass((id)cls) : cls;
    unsigned int count = 0;
    Method *list = class_copyMethodList(target, &count);
    if (!list) return;
    for (unsigned int i = 0; i < count; i++) {
        const char *name = sel_getName(method_getName(list[i]));
        if (NSA_nameHas(name, kNSAFetchKeys)) {
            method_setImplementation(list[i], (IMP)NSA_ret0);
            NSLog(@"[NoSplashAd] fetch-stub %c[%s %s]", classMethods ? '+' : '-', class_getName(cls), name);
        } else if (NSA_nameHas(name, kNSAShowKeys)) {
            method_setImplementation(list[i], (IMP)NSA_void);
            NSLog(@"[NoSplashAd] show-stub  %c[%s %s]", classMethods ? '+' : '-', class_getName(cls), name);
        }
    }
    free(list);
}

static void NSA_scanClasses(void) {
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;
    Class *classes = (Class *)malloc(sizeof(Class) * num);
    if (!classes) return;
    num = objc_getClassList(classes, num);
    for (int i = 0; i < num; i++) {
        const char *cn = class_getName(classes[i]);
        if (!NSA_classRelevant(cn)) continue;
        NSA_patchList(classes[i], NO);
        NSA_patchList(classes[i], YES);
    }
    free(classes);
    NSLog(@"[NoSplashAd] scan done, %d classes inspected", num);
}

#pragma mark - 兜底：命中开屏控制器后主动跳过

static void NSA_trySkip(id obj) {
    Class cls = object_getClass(obj);
    const char *cn = class_getName(cls);
    if (!NSA_classRelevant(cn)) return;
    NSArray<NSString *> *cands = @[
        @"skipSplash:", @"skipSplash", @"skipAd:", @"skipAd", @"skipAction:",
        @"clickSkip:", @"closeAd:", @"closeSplash:", @"dismissSplash:"
    ];
    for (NSString *cand in cands) {
        SEL sel = NSSelectorFromString(cand);
        if (class_getInstanceMethod(cls, sel)) {
            NSLog(@"[NoSplashAd] auto-skip %s - %@", cn, cand);
            ((void (*)(id, SEL, id))objc_msgSend)(obj, sel, obj);
            return;
        }
    }
    NSLog(@"[NoSplashAd] %s viewDidAppear: 未找到 skip 选择器（仅记录，L1/L2 应已拦截）", cn);
}

%hook UIWindow
- (void)makeKeyAndVisible {
    NSA_scanClasses();
    %orig;
}
%end

%hook UIViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    NSA_trySkip(self);
}
%end

%ctor {
    NSA_scanClasses();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ NSA_scanClasses(); });
}
