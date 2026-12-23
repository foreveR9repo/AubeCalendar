TARGET = iphone:clang:16.5:12.0
ARCHS = arm64
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = AubeCalendrier
AubeCalendrier_FILES = main.m Core/AUBStore.m UI/AUBViews.m UI/AUBRoot.m UI/AUBScreens.m UI/AUBDraw.m Core/AUBWeather.m
AubeCalendrier_FRAMEWORKS = UIKit EventKit CoreGraphics Contacts ContactsUI CoreLocation
AubeCalendrier_CFLAGS = -fobjc-arc -I.
AubeCalendrier_CODESIGN_FLAGS = -Sentitlements.plist
include $(THEOS_MAKE_PATH)/application.mk

after-stage::
	@mkdir -p $(THEOS_STAGING_DIR)/DEBIAN
	@printf '#!$(THEOS_PACKAGE_INSTALL_PREFIX)/bin/sh\nuicache -p $(THEOS_PACKAGE_INSTALL_PREFIX)/Applications/AubeCalendrier.app\nexit 0\n' > $(THEOS_STAGING_DIR)/DEBIAN/postinst
	@chmod 755 $(THEOS_STAGING_DIR)/DEBIAN/postinst
