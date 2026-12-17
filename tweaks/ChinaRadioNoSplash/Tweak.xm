#import <UIKit/UIKit.h>
#import <substrate.h>

@interface APayLoadView : UIView
- (void)didEndSplash;
- (void)setVideoSplashShowing:(BOOL)showing;
- (void)setDidEndSplash:(BOOL)ended;
@end

%hook APayLoadView

// 强制关闭视频开屏
- (void)setVideoSplashShowing:(BOOL)showing {
    %orig(NO);
}

// 强制标记开屏已结束
- (void)setDidEndSplash:(BOOL)ended {
    %orig(YES);
}

// 开屏视图一出现就立即结束它
- (void)didMoveToWindow {
    %orig;
    if (self.window && [self respondsToSelector:@selector(didEndSplash)]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [self didEndSplash];
        });
    }
}

%end
