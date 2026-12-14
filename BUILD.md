# Build Shamsara

The verified compile path uses macOS, Apple Clang from Xcode 26.6, Theos with Logos, the patched iPhoneOS 12.4 SDK and Procursus ldid. Linux drives the SSH build and independently checks the returned DEBs. Apple SDKs stay on the Mac. The Mach-O load command reports device iOS with a minimum of 12.0. With the verified linker/SDK pair the load command reports SDK 12.0 even though the include and link stubs came from the iPhoneOS 12.4 SDK directory.

## Linux build driver

1. Install Git, Python 3, OpenSSH, rsync, dpkg and dpkg-dev.
2. Copy `.env.example` to `.env` and set your already-authorized macOS SSH endpoint. Use a dedicated remote source directory and a separate Theos directory. The SSH client uses normal host-key verification. The local configuration is ignored by Git.
3. Run `scripts/bootstrap.sh` if you want to inspect and provision the dedicated toolchain first. Run `scripts/build-remote.sh` to build both packages, run host tests, fetch the files and verify their hashes and contents. The default destination is `~/Downloads/Shamsara/`. Earlier local artifact versions are saved under `previous/` when replaced.

Provisioning uses recorded upstream Theos, SDK and ldid revisions. An existing Theos directory is reused. The supported default SSH jobs setting is serial so stock GNU Make 3.81 can run the nested Theos build reliably.

## On a build Mac

Set `THEOS` to an existing checkout and place the patched 12.4 SDK under `$THEOS/sdks/`. Run `scripts/build.sh`, then `scripts/test.sh`. With Linux dpkg tools available, run `scripts/validate-package.sh dist/*.deb`. `scripts/create-release.sh` assembles an archive from the checked-out `v1.0.1` tag, copies the compatibility report and generates final checksums after both DEBs have been validated.

GitHub hosted CI runs source and macOS Foundation tests. Native iOS packaging is a separate manual workflow for a configured, authorized self-hosted Mac. No public workflow contains the build host SSH endpoint.
