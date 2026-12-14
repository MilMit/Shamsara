#!/bin/sh
set -eu
printf 'Shamsara device diagnostics\n'
if command -v sw_vers >/dev/null 2>&1; then sw_vers; fi
printf 'Machine %s\n' "$(uname -m)"
if command -v dpkg-query >/dev/null 2>&1; then
    for package in org.shamsara.calendar org.coolstar.libhooker preferenceloader firmware; do
        dpkg-query --show --showformat='${Package} ${Version} ${Status}\n' "$package" 2>/dev/null || true
    done
fi
for path in /usr/lib/libhooker.dylib /Library/MobileSubstrate/DynamicLibraries/Shamsara.dylib \
    /Library/MobileSubstrate/DynamicLibraries/ShamsaraCalendar.dylib /Library/PreferenceBundles/ShamsaraPrefs.bundle \
    /Library/MobileSubstrate/DynamicLibraries/ShamsaraApplications.dylib \
    /Library/MobileSubstrate/DynamicLibraries/ShamsaraNativeSettings.dylib \
    /var/mobile/Library/Preferences/org.shamsara.calendar.disabled; do
    if [ -e "$path" ]; then printf 'present %s\n' "$path"; else printf 'absent %s\n' "$path"; fi
done
