![Shamsara — Persian Calendar, Everywhere on iOS](Resources/Branding/banner.png)

# Shamsara · شمسارا

[راهنمای فارسی](README.fa.md)

Shamsara adds the Persian Solar Hijri calendar to selected iOS 12 screens. It is an offline, open-source rootful tweak. Version 1.0.4 is a **release candidate for ARM64 iOS 12**, built for the iPhone 5s and Chimera/libhooker. The new date navigation and planning features still need device testing.

| Feature | Behavior |
| --- | --- |
| Lock Screen | Persian or dual date in the native subtitle area, with optional size, color, alignment and compact formatting |
| Status Bar | Compact date beside or below the clock in SpringBoard and supported Apple apps when the rendered layout has room, including supported LittleXS layouts |
| Notification Center | Dates on supported notification cards, with localized relative labels |
| Today View and Control Center | Optional date header in Home Screen Today View and an available Control Center slot |
| Apple Calendar | Optional shortcut within Calendar to Shamsara’s day, week, month and year views. EventKit can create events and reschedule eligible events. Save dates, revisit the same Persian date in previous years, share both calendar dates, compare a destination time zone and open matching photos |
| Reminders and Safari | Optional Persian calendar for the native Reminders date picker and Persian dates on Safari’s History headers |
| Messages, Phone, Photos and Files | Conversation-list dates, call history, photo titles and group dates, and creation and modification dates in Files Info. Recognized dates in Messages can open in Calendar. A date converter appears in supported share sheets and can also convert copied text. Photos can show a day’s local-library images and link back to Calendar |
| Settings | Offline Persian calendar, bilingual settings, date formatting, module controls, holiday import, diagnostics and emergency disable |
| iOS calendar format | Optional Persian choice in Apple’s Language & Region settings |

The master switch is off on first install. In Settings → Shamsara, turn it on to try the Lock Screen. Enable the other modules individually. You can open the Persian calendar from Settings before enabling any hooks. Shamsara’s Calendar shortcut opens its own grid while Apple Calendar keeps its standard day, week, month and year navigation.

To enable the supported Shamsara surfaces together, choose **Settings → Shamsara → Enable all supported screens**. Then choose **Settings → General → Language & Region → Calendar → Persian (هجری شمسی)** to change the iOS calendar format itself. Apps that follow the system calendar can use that format. Apps that use their own calendar require a specific adapter.

See [installation and removal](INSTALL.md), [building on macOS from Linux](BUILD.md), [compatibility and limits](COMPATIBILITY.md), [recovery](TROUBLESHOOTING.md), [privacy](PRIVACY.md) and [contributing](CONTRIBUTING.md). The MIT license permits reuse and commercial distribution. [License](LICENSE)

Maintained by [MilMit](https://milmit.net/) · [Telegram](https://t.me/milmit_net) · [Instagram](https://instagram.com/milmit_net) · [GitHub](https://github.com/MilMit).
