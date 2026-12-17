TARGET := iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = ChinaRadio
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ChinaRadioNoSplash

ChinaRadioNoSplash_FILES = Tweak.xm
ChinaRadioNoSplash_CFLAGS = -fobjc-arc
ChinaRadioNoSplash_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk
