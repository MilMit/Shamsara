# Troubleshooting and emergency recovery

If Settings does not show Shamsara, check that the jailbreak is active and PreferenceLoader is installed. Restart SpringBoard from Sileo if it is waiting for one. The tweak starts disabled. Confirm the master and the specific module are on, and choose a calendar mode other than Original.

If SpringBoard is unstable after enabling a module, use a previously configured local terminal or SSH session to create the emergency marker, then use the jailbreak’s normal SpringBoard restart mechanism.

```sh
touch /var/mobile/Library/Preferences/org.shamsara.calendar.disabled
```

If terminal access is unavailable, use Chimera’s existing option to reactivate the jailbreak with tweak loading disabled where available, then remove Shamsara in Sileo. The emergency marker prevents hook registration on subsequent process launches. To re-enable, remove it in Settings or from the terminal and reopen the affected processes after restoring conservative settings.

Shamsara-owned files are `org.shamsara.calendar.plist`, `org.shamsara.calendar.disabled` and `org.shamsara.calendar.holidays.json` in `/var/mobile/Library/Preferences/`. Normal uninstall removes the package’s libraries and Settings bundle. It preserves those user files so your settings and imported occasions survive reinstall.

For a reproducible report, export diagnostics from Settings or run `device-diagnostics.sh` on the device. Share only information you intend to disclose.
