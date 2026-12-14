# iPhone 5s hardware acceptance checklist

Record firmware, model, jailbreak, injector and package versions. Use disposable test events and screenshots with personal details removed.

- [ ] Activate Chimera with tweaks loaded and confirm libhooker is installed.
- [ ] Import the local DEB in Sileo, resolve package dependencies and install. Confirm Settings opens Shamsara after restarting SpringBoard.
- [ ] Confirm the first install starts disabled and native screens appear as usual.
- [ ] Leave LittleXS enabled and test both status layouts it offers. The date should appear only where the current clock layout has room, with connection and battery indicators visible.
- [ ] Enable the native Calendar Format option in Shamsara. Select Persian in Settings → General → Language & Region → Calendar. Confirm that Apple shows the Persian row as selected, verify an app that uses the system calendar, then test returning to the previous native format.
- [ ] Exercise the Messages list, Phone Recents, Photos browser and section titles, and Files Info. Compare the displayed dates against a known timestamp after reopening each app.
- [ ] Enable Lock Screen only. Test Today, limits, dual formatting, Dynamic Type, lock authentication, charging, notification stacking and any supported rotation.
- [ ] Enable Status Bar. Compare connection, battery, VPN and clock indicators on 320-point layouts and narrow configurations. Confirm the date disappears when space is insufficient.
- [ ] Check notification cards around midnight, Today and Yesterday labels, lock-screen banners and safe fallback on other layouts.
- [ ] Test Today View and Control Center without losing widgets, control labels, controls or gestures.
- [ ] Open Calendar’s Shamsara shortcut. Compare Persian month boundaries and EventKit event dates. Test day/week/month/year navigation, create a test event, cancel a second draft, edit it natively and verify alarm and recurrence preservation. Verify synced copies independently.
- [ ] Check Reminders date picker, cancel and confirm behavior around a DST change, and whether the reminder fires at the intended original instant.
- [ ] Check Safari History headers, search results and native history clearing in a disposable profile.
- [ ] Confirm Messages, Phone, Photos and Files still open and behave normally. Shamsara does not inject into those apps.
- [ ] Test Tehran midnight and summer offset, significant time changes and changing Settings while supported apps are open.
- [ ] Measure SpringBoard idle memory, initial launch latency and Calendar scroll performance with Instruments or device diagnostics. Compare master disabled and enabled with the same configuration.
- [ ] Exercise the emergency marker without Settings. Reopen affected processes, then remove the package in Sileo and confirm its files and UI are removed.
- [ ] Test normal reboot followed by authorized jailbreak reactivation, then confirm saved settings or disable state is respected.
- [ ] Test common installed tweaks individually and document exact versions and any fallback.
