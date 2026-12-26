// XCameraNoAds — 去广告 tweak
// 目标: com.xhey.XCamera (今日水印相机)
// SDK: KSAdSDK(快手) / SmartdigimktSDK(微盟) / GDTMobSDK(广点通)
// 链路: splash / interstitial / banner / native-feed / rewarded-video

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

#define XCLog(fmt, ...) NSLog((@"[XCameraNoAds] " fmt), ##__VA_ARGS__)

static NSInteger gNoopClasses = 0;
static NSInteger gNoopMethods = 0;
static NSInteger gBlockedShow = 0;
static NSInteger gBlockedView = 0;
static NSInteger gBlockedReq = 0;

static void xc_noop(id self, SEL _cmd) { }

static NSArray *xc_class_prefixes(void) {
    static NSArray *a; static dispatch_once_t o;
    dispatch_once(&o, ^{ a = @[@"KSAd", @"GDT", @"Sdm", @"SDM", @"Smartdigimkt", @"SmartDigimkt"]; });
    return a;
}
static NSArray *xc_class_keywords(void) {
    static NSArray *a; static dispatch_once_t o;
    dispatch_once(&o, ^{ a = @[@"SplashAd", @"SplashView", @"Interstitial", @"RewardVideo",
                               @"RewardedVideo", @"NativeAd", @"FeedAd", @"BannerAd",
                               @"AdManager", @"AdLoader", @"AdViewController"]; });
    return a;
}
static NSArray *xc_noop_prefixes(void) {
    static NSArray *a; static dispatch_once_t o;
    dispatch_once(&o, ^{ a = @[@"show", @"present", @"display", @"load", @"request", @"fetch",
                               @"play", @"render", @"start", @"preload", @"advertise", @"jump",
                               @"openapp", @"launch", @"resume", @"expose", @"report", @"track"]; });
    return a;
}
static NSArray *xc_ad_domains(void) {
    static NSArray *a; static dispatch_once_t o;
    dispatch_once(&o, ^{ a = @[@"kuaishou.com", @"gdt.qq.com", @"smartdigimkt.com", @"sdmtk"]; });
    return a;
}

static BOOL xc_is_ad_name(NSString *name) {
    if (name.length < 4) return NO;
    for (NSString *p in xc_class_prefixes()) if ([name hasPrefix:p]) return YES;
    for (NSString *k in xc_class_keywords())  if ([name rangeOfString:k].location != NSNotFound) return YES;
    return NO;
}
static BOOL xc_is_ad_obj(id obj) {
    if (!obj) return NO;
    return xc_is_ad_name(NSStringFromClass([obj class]));
}

static NSURLRequest *xc_filter_request(NSURLRequest *req) {
    if (!req) return nil;
    NSURL *url = req.URL;
    NSString *s = url.absoluteString.lowercaseString;
    if (!s.length) return req;
    for (NSString *d in xc_ad_domains()) {
        if ([s rangeOfString:d].location != NSNotFound) {
            gBlockedReq++;
            XCLog(@"blocked ad request: %@", url.absoluteString);
            NSMutableURLRequest *m = [req mutableCopy];
            m.URL = [NSURL URLWithString:@"about:blank"];
            return m;
        }
    }
    return req;
}

%hook UIViewController
- (void)presentViewController:(UIViewController *)vc animated:(BOOL)flag completion:(void (^)(void))completion {
    if (xc_is_ad_obj(vc) || xc_is_ad_obj(self)) {
        gBlockedShow++;
        XCLog(@"blocked present: %@ from %@", NSStringFromClass([vc class]), NSStringFromClass([self class]));
        if (completion) completion();
        return;
    }
    %orig;
}
- (void)presentModalViewController:(UIViewController *)vc animated:(BOOL)flag {
    if (xc_is_ad_obj(vc) || xc_is_ad_obj(self)) {
        gBlockedShow++;
        XCLog(@"blocked presentModal: %@", NSStringFromClass([vc class]));
        return;
    }
    %orig;
}
%end

%hook UIView
- (void)addSubview:(UIView *)v {
    if (xc_is_ad_obj(v)) {
        gBlockedView++;
        XCLog(@"blocked addSubview: %@", NSStringFromClass([v class]));
        return;
    }
    %orig;
}
%end

%hook NSURLSession
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)req completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))h {
    return %orig(xc_filter_request(req) ?: req, h);
}
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)req {
    return %orig(xc_filter_request(req) ?: req);
}
%end

%ctor {
    @autoreleasepool {
        int total = objc_getClassList(NULL, 0);
        if (total > 0) {
            Class *classes = (Class *)malloc(sizeof(Class) * (size_t)total);
            total = objc_getClassList(classes, total);
            for (int i = 0; i < total; i++) {
                NSString *nm = [NSString stringWithUTF8String:class_getName(classes[i])];
                if (!xc_is_ad_name(nm)) continue;
                gNoopClasses++;
                unsigned int mcount = 0;
                Method *methods = class_copyMethodList(classes[i], &mcount);
                for (unsigned int j = 0; j < mcount; j++) {
                    const char *enc = method_getTypeEncoding(methods[j]);
                    if (!enc || enc[0] != 'v') continue;
                    NSString *sn = [NSStringFromSelector(method_getName(methods[j])) lowercaseString];
                    for (NSString *p in xc_noop_prefixes()) {
                        if ([sn hasPrefix:p]) { method_setImplementation(methods[j], (IMP)xc_noop); gNoopMethods++; break; }
                    }
                }
                if (methods) free(methods);
            }
            free(classes);
        }
        XCLog(@"init done: adClasses=%ld nooped=%ld", (long)gNoopClasses, (long)gNoopMethods);
    }
}
