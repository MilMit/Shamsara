ARCHS = arm64
IOS_SDK_VERSION ?= 12.4
TARGET = iphone:clang:$(IOS_SDK_VERSION):12.0
THEOS_PACKAGE_DIR ?= packages
THEOS_PLATFORM_DEB_COMPRESSION_TYPE = gzip

include $(THEOS)/makefiles/common.mk

CORE = Core/Calendar/SHMCalendar.m Core/Calendar/SHMDateParser.m Core/Formatting/SHMFormat.m Core/Preferences/SHMPreferences.m
CALENDAR_UI = UI/CalendarView/SHMCalendarView.m UI/CalendarView/SHMCalendarToolsViewController.m UI/DatePicker/SHMDatePicker.m Holidays/SHMHolidays.m
WARNINGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter -Werror=unguarded-availability -Wno-deprecated-module-dot-map -Wno-cast-function-type-mismatch

TWEAK_NAME = Shamsara ShamsaraCalendar ShamsaraApplications ShamsaraNativeSettings
Shamsara_FILES = Hooks/SpringBoard/Presentation.xm Hooks/System/StatusBar.xm Hooks/Compatibility/SHMRuntime.m Holidays/SHMHolidays.m $(CORE)
Shamsara_CFLAGS = $(WARNINGS)
Shamsara_FRAMEWORKS = Foundation UIKit CoreFoundation
ShamsaraCalendar_FILES = Hooks/Calendar/Calendar.xm Hooks/System/StatusBar.xm Hooks/Compatibility/SHMRuntime.m $(CORE) $(CALENDAR_UI)
ShamsaraCalendar_CFLAGS = $(WARNINGS)
ShamsaraCalendar_FRAMEWORKS = Foundation UIKit CoreFoundation EventKit EventKitUI
ShamsaraApplications_FILES = Hooks/Applications/Presentation.xm Hooks/Applications/DateLabels.xm Hooks/Applications/SHMDateConvertActivity.m Hooks/System/StatusBar.xm Hooks/Compatibility/SHMRuntime.m UI/PhotoDay/SHMPhotoDayViewController.m $(CORE)
ShamsaraApplications_CFLAGS = $(WARNINGS)
ShamsaraApplications_FRAMEWORKS = Foundation UIKit CoreFoundation Photos
ShamsaraNativeSettings_FILES = Hooks/System/NativeCalendarSetting.xm
ShamsaraNativeSettings_CFLAGS = $(WARNINGS)
ShamsaraNativeSettings_FRAMEWORKS = Foundation UIKit
ShamsaraNativeSettings_PRIVATE_FRAMEWORKS = Preferences
include $(THEOS_MAKE_PATH)/tweak.mk

BUNDLE_NAME = ShamsaraPrefs
ShamsaraPrefs_FILES = PreferenceBundle/SHMSettingsController.m Hooks/Compatibility/SHMRuntime.m $(CORE) $(CALENDAR_UI)
ShamsaraPrefs_CFLAGS = $(WARNINGS)
ShamsaraPrefs_FRAMEWORKS = Foundation UIKit CoreFoundation EventKit EventKitUI
ShamsaraPrefs_PRIVATE_FRAMEWORKS = Preferences
ShamsaraPrefs_INSTALL_PATH = /Library/PreferenceBundles
ShamsaraPrefs_RESOURCE_DIRS = PreferenceBundle/Resources
include $(THEOS_MAKE_PATH)/bundle.mk

after-stage::
	@cp -R Resources/en.lproj Resources/fa.lproj "$(THEOS_STAGING_DIR)/Library/PreferenceBundles/ShamsaraPrefs.bundle/"
	@cp Holidays/datasets/occasions.json "$(THEOS_STAGING_DIR)/Library/PreferenceBundles/ShamsaraPrefs.bundle/"
	@find "$(THEOS_STAGING_DIR)" -type d -exec chmod u=rwx,go=rx,ug-s,o-t {} +
	@find "$(THEOS_STAGING_DIR)/Library" -type f ! -perm -100 -exec chmod 644 {} +
