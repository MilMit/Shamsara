# Install or remove Shamsara

The 1.0.2 release candidate targets a rootful ARM64 iPhone or iPad on iOS 12. The primary target is iPhone 5s on iOS 12.5.8 with active Chimera, libhooker and Sileo. See [the physical test matrix](COMPATIBILITY.md).

1. Verify the SHA256 of `Shamsara-iOS12-arm64.deb` against `SHA256SUMS`. Use the release file for a first install.
2. Transfer the DEB to the phone and open it in Sileo, or use Sileo’s local file import where available. Confirm that libhooker and PreferenceLoader resolve before proceeding with the queue.
3. Restart SpringBoard if Sileo requests it. Open Settings → Shamsara, preview the date and enable the master switch. Other modules are individually managed under System Interface and Applications. Reopen an application after a change if its existing screen has not refreshed.

To enable all supported display modules at once, use **Settings → Shamsara → Enable all supported screens**. To choose the iOS calendar format, use **Settings → General → Language & Region → Calendar → Persian (هجری شمسی)**. Return to the same menu to select your previous calendar format before uninstalling.

To remove, select Shamsara in Sileo’s installed list and queue removal. Restart SpringBoard if requested. Export settings first if you want a portable backup. Shamsara-owned settings and imported holiday data remain available across uninstall and reinstall. Remove them manually only if you wish to discard your configuration. [Recovery and file paths](TROUBLESHOOTING.md)
