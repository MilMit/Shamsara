# Changelog

## 1.0.4 — date planning tools

- Added Solar Hijri range calculations with inclusive day, weekend, holiday, and working-day counts.
- Added natural-language date search, including relative dates, named month dates, and Nowruz.
- Added multiline batch conversion between Solar Hijri and Gregorian dates.
- Added yearly recurring event forecasts with a next-year Solar Hijri date shift indicator.
- Added a daily timeline combining calendar events and occasions, with a Photos deep link.
- Added event-date previews in the event zone, device zone, and Tehran.
- Release candidate; new paths still need device verification.

## 1.0.3 — day links and calendar tools

- Added persistent day bookmarks and quick navigation to the same Persian date in the previous five years.
- Added a local Photos gallery for a selected day, with links between Photos and the matching Calendar date.
- Added date sharing in both calendars, a date converter in supported iOS share sheets, clipboard conversion and destination time-zone comparison.
- Added a tap target on recognized date text in Messages and made the Today header open the current date in Calendar.
- The new paths are built for iOS 12 and remain pending device verification.

## 1.0.2 — system calendar formats and native presentations

- Added an opt-in Persian choice to iOS Language & Region using Apple’s Calendar Format picker.
- Added scoped date presentation for Messages, Phone, Photos and Files.
- Expanded Status Bar coverage and used clock geometry for supported LittleXS layouts.
- Added a Home Screen Today date header and a single action to enable all supported modules.

## 1.0.1 — device diagnostics build

- Show today’s configured date below Calendar’s navigation bar when that space is free. Use the existing bottom toolbar for the Shamsara shortcut when the top bar already has multiple controls.
- Check the Lock Screen date’s actual clearance from the clock on layouts adjusted by LittleXS. The conservative Status Bar guard still applies.
- Log one startup result for Calendar and SpringBoard hooks with no event contents, dates, or device identifiers.

## 1.0.0 — release candidate

- Added Solar Hijri conversion, bilingual date formatting, date picker, four calendar scales and offline holiday import.
- Added opt-in SpringBoard modules, a Calendar shortcut, Reminders picker calendar and Safari History date headers.
- Added bilingual Settings, emergency disable, source and binary validation, a Sileo APT generator and the macOS build workflow.
- Hardware testing is pending. See the [compatibility matrix](COMPATIBILITY.md).
