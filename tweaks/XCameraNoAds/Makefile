ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = XCamera

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = XCameraNoAds
XCameraNoAds_FILES = Tweak.x
XCameraNoAds_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
XCameraNoAds_FRAMEWORKS = UIKit Foundation CoreGraphics CoreFoundation

include $(THEOS_MAKE_PATH)/tweak.mk
