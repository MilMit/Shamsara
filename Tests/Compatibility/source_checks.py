#!/usr/bin/env python3
"""Check repository packaging inputs and bilingual resource agreement."""
import pathlib
import plistlib
import re

root = pathlib.Path(__file__).resolve().parents[2]


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def strings(language):
    content = (root / "Resources" / f"{language}.lproj" / "Localizable.strings").read_text()
    pairs = re.findall(r'^"((?:[^"\\]|\\.)*)" = "((?:[^"\\]|\\.)*)";$', content, re.M)
    require(len(pairs) == len(set(key for key, _ in pairs)) and len(pairs) > 85,
            f"Missing or duplicate {language} localization keys")
    return dict(pairs)


en = strings("en")
fa = strings("fa")
require(en.keys() == fa.keys(), f"Localization key mismatch: {en.keys() ^ fa.keys()}")
sources = [root / "PreferenceBundle/SHMSettingsController.m", root / "UI/DatePicker/SHMDatePicker.m",
           root / "UI/CalendarView/SHMCalendarView.m"]
for file in sources:
    for key in re.findall(r'(?:localized:|row:|choice:|section:)@"([^"]+)"', file.read_text()):
        require(key in en, f"Untranslated {key!r} in {file.name}")
with (root / "PreferenceBundle/Resources/Info.plist").open("rb") as file:
    info = plistlib.load(file)
require(info["CFBundleIdentifier"] == "org.shamsara.preferences" and info["MinimumOSVersion"] == "12.0",
        "Invalid bundle metadata")
expected = {
    "Shamsara.plist": ["com.apple.springboard"],
    "ShamsaraCalendar.plist": ["com.apple.mobilecal"],
    "ShamsaraNativeSettings.plist": ["com.apple.Preferences"],
    "ShamsaraApplications.plist": ["com.apple.mobilesafari", "com.apple.reminders", "com.apple.MobileSMS",
                                 "com.apple.mobilephone", "com.apple.mobileslideshow", "com.apple.DocumentsApp",
                                 "com.apple.mobilecal"],
}
for path, identifiers in expected.items():
    raw = (root / path).read_text()
    require(re.findall(r'"([^"]+)"', raw) == identifiers, f"{path} has an unexpected filter")
for hook in (root / "Hooks").rglob("*.xm"):
    require(not re.search(r"%hook\s+(NSDate|NSCalendar|NSDateFormatter|NSLocale|UIDatePicker)\b", hook.read_text()),
            f"Global calendar hook in {hook}")
control = (root / "control").read_text()
for expected_field in ("Package: org.shamsara.calendar", "Architecture: iphoneos-arm", f"Version: {info['CFBundleShortVersionString']}",
                       "firmware (>= 12.0)", "firmware (<< 13.0)", "preferenceloader"):
    require(expected_field in control, f"Missing package field {expected_field}")
print(f"{len(en)} bilingual keys, four injection filters and package source metadata validated")
