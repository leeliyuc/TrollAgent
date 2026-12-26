TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e

# iOS 16 现代越狱(Dopamine/TrollStore+LibHooker)走 rootless；老越狱请注释掉这行
THEOS_PACKAGE_SCHEME = rootless

INSTALL_TARGET_PROCESSES = mCloud_iPhone

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = NoSplashAd
NoSplashAd_FILES = Tweak.xm
NoSplashAd_CFLAGS = -fobjc-arc
NoSplashAd_FRAMEWORKS = UIKit Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
