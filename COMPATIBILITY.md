# Shamsara 1.0.4 compatibility report

| Area | Status | Coverage |
| --- | --- | --- |
| Persian engine, formatting and settings validation | Verified by automated tests | Native Objective-C Foundation on the build Mac, including official date fixtures, DST and round-trips |
| Rootful ARM64 payload | Verified by automated tests | Debian metadata, paths, Mach-O device platform, deployment target, signatures and linked libraries |
| Settings, offline calendar and Persian picker | Implemented, awaiting device testing | UIKit on iOS 12, bilingual layouts, four navigation scales and JSON occasions |
| Lock Screen | Experimental | Native subtitle, style and dual date. The time view remains native |
| Status Bar | Experimental | Apple legacy and modern clocks in SpringBoard and supported app processes. LittleXS uses the modern path and the date appears only if a verified slot has room |
| Notification Center | Experimental | Non-banner notification-card timestamps. Group headers remain native |
| Today View | Experimental | Scrollable date header on the verified Home Screen Today controller. Tapping the header opens the current day in Calendar. No standalone widget |
| Control Center | Experimental | Non-interactive date where the overlay reports an available region |
| Calendar | Verified on physical device for presentation through 1.0.2 | The device owner confirmed that Shamsara appeared in Apple Calendar after installing 1.0.1 and confirmed the 1.0.2 update. New bookmarks, photo navigation, date conversion and time-zone selection in 1.0.4 still need hardware verification |
| Reminders | Experimental | Native editor date picker calendar only. Existing due-date row text is unmodified |
| Safari | Experimental | Native History section dates only. History grouping and website behavior stay native |
| Calendar icon, Wallet, Health, App Store | Disabled for safety | No hook for these processes or dynamic icon path |
| Messages, Phone, Photos and Files | Experimental | Conversation list, Recents, photo dates and Files Info dates. 1.0.4 adds message date actions and a local Photos day gallery. The Share Sheet converter is injected into Calendar, Safari, Reminders, Messages, Phone, Photos and Files. These additions need device verification |
| Native iOS calendar format | Experimental | Adds Persian to the Apple Calendar Format picker. The stock Settings handler applies the selection. Effects depend on each app’s calendar handling |
| Contacts, Mail, Notes, Clock, Voice Memos, Music, Books, FaceTime, Maps | Unsupported | No direct date adapters in these apps |
| Third-party apps and website adapters | Unsupported | Settings can enumerate installed apps where Launch Services permits it. Only shipped native adapters can be enabled |
| iPhone 5s, iOS 12.5.8, Chimera/libhooker and Sileo | Prior version confirmed; 1.0.4 awaiting device testing | Primary target. 1.0.2 presentation was confirmed by the device owner; no 1.0.4 code has been installed |
| Other iOS 12 ARM64 devices, checkra1n, unc0ver, Cydia and Zebra | Unsupported | Compatibility is unverified |
| Rootless, arm64e-only, iOS 13+ and 32-bit | Unsupported | Package and runtime target rootful iOS 12 and ARM64 |

Runtime evidence comes from archived iOS 12 simulator headers, a device-derived lock-screen controller description and earlier lock-screen headers corroborating named members. Every private entry point checks its runtime type signature, and unrecognized layouts fall back to the original UI. Calendar presentation is the only hook with user-confirmed device verification. [iOS 12 header archive](https://github.com/Jesperflodin1/iOS-12-Headers) · [iOS 12 lock-screen controller evidence](https://gist.github.com/DGh0st/e263bc54ef07b92f1238532680afdc9b) · [Lock-screen header](https://github.com/nst/iOS-Runtime-Headers/blob/11.4/PrivateFrameworks/SpringBoardFoundation.framework/SBFLockScreenDateView.h)

Loaded-image guards disable relevant experimental presentation modules for known names associated with Jellyfish, Axon and PowerSelector. This is a conservative fallback pending test results. In a 1.0.0 device diagnostic, Eclipse stalled Apple Calendar during its initializer on the target iPhone 5s until iOS terminated Calendar. Calendar stayed open after Eclipse was disabled for that app. The owner subsequently confirmed Calendar presentation on 1.0.1. Device logs also confirmed that SpringBoard loaded 1.0.1 and detected a Status Bar conflict with LittleXS. The revised 1.0.2 Status Bar layout and other presentation changes still require hardware verification. The Reminders picker and third-party theming require device testing.

The archive’s public holiday table covers Solar Hijri 1405. Future official holiday data must be sourced and imported separately. The date conversion uses the device’s Foundation and time-zone data. Tehran display in a legacy summer time zone requires checking on the target firmware.
