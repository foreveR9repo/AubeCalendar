TARGET = iphone:clang:16.5:12.0
ARCHS = arm64
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = AubeCalendrier
AubeCalendrier_FILES = main.m Core/AUBStore.m UI/AUBViews.m UI/AUBRoot.m
AubeCalendrier_FRAMEWORKS = UIKit EventKit EventKitUI CoreGraphics
AubeCalendrier_CFLAGS = -fobjc-arc -I.
AubeCalendrier_CODESIGN_FLAGS = -Sentitlements.plist
include $(THEOS_MAKE_PATH)/application.mk
