# Shamsara publication status

## Public identity

- Maintainer: MilMit
- Website: https://milmit.net/
- GitHub: https://github.com/MilMit/Shamsara
- Telegram: https://t.me/milmit_net
- Instagram: https://instagram.com/milmit_net
- Sileo source: https://milmit.github.io/Shamsara/

## Current 1.0.4 release candidate

The public source repository is `MilMit/Shamsara`. The `main` branch contains the Shamsara 1.0.4 release candidate and the ARM64 iOS 12 DEB at `apt/debs/org.shamsara.calendar_1.0.4_iphoneos-arm.deb`. The package checksum is stored in `apt/SHA256SUMS`.

The `.github/workflows/release.yml` workflow creates the `v1.0.4` prerelease with the DEB, matching checksum, source archive and compatibility report. It runs when that workflow file is pushed to `main`.

## Enable Sileo hosting

GitHub Pages must be enabled once by a repository administrator:

1. Open **MilMit/Shamsara → Settings → Pages**.
2. Under **Build and deployment**, set **Source** to **GitHub Actions**.
3. If prompted, allow the `github-pages` deployment environment.
4. Open **Actions → Deploy Shamsara APT to Pages** and rerun its latest failed run.

The workflow builds the APT indices from the verified DEB and deploys the site. Check that the root page, `Release`, `Packages.gz` and package download all respond over HTTPS. Then add `https://milmit.github.io/Shamsara/` in Sileo using **Sources → +**. This publishes a standalone source; it does not add Shamsara to Sileo's default repositories.

The workflow publishes an unsigned APT repository. Never upload an APT private signing key to GitHub. A separate signing setup can be added later with a protected secret.

## Verification status

The DEB compiles for ARM64 with an iOS 12 deployment target and passes package structure, dependency, binary architecture, ownership and installation-layout validation. It has not been installed or verified on a physical iPhone. The GitHub Pages deployment remains pending the one-time Pages setting above. Keep the GitHub release labeled as a prerelease until device verification is complete.
