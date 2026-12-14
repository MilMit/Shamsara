# Publish Shamsara 1.0.4 under MilMit

## Public identity

- Maintainer: MilMit
- Website: https://milmit.net/
- GitHub organization: https://github.com/MilMit
- Telegram: https://t.me/milmit_net
- Instagram: https://instagram.com/milmit_net
- Package: `org.shamsara.calendar`
- Current release candidate: `1.0.4`

The addresses above are linked from the MilMit website. The Shamsara repository was not found under the personal account or the MilMit organization when checked. Create `MilMit/Shamsara` or confirm that the connected GitHub account has permission to create repositories in that organization.

## GitHub source and release

1. Sign in to GitHub as a MilMit organization owner or member with repository creation permission. Install GitHub CLI and authenticate locally:

   ```sh
   gh auth login --hostname github.com
   gh auth status
   gh api user --jq .login
   ```

2. From this project directory, create the public source repository and push the prepared branch after reviewing the staged file list:

   ```sh
   git status --short
   git add .
   git diff --cached --check
   git commit -m "Prepare Shamsara 1.0.4 release candidate"
   git tag -a v1.0.4 -m "Shamsara 1.0.4 release candidate"
   gh repo create MilMit/Shamsara --public --source=. --remote=origin \
     --description "Persian Solar Hijri calendar integration for rootful iOS 12"
   git push -u origin main
   git push origin v1.0.4
   ```

   If GitHub reports that the repository already exists, inspect it first and set its URL as `origin`; do not overwrite its history.

3. Create a GitHub Release from tag `v1.0.4` and attach the package and matching SHA256 file from `~/Downloads/Shamsara/`. Describe it as a release candidate and state clearly that the new features still need physical-device verification.

## Sileo repository

After the source repository and release exist, open repository **Settings → Pages**, choose GitHub Actions as the publishing source, and allow the `github-pages` deployment environment if GitHub asks. Run **Actions → Deploy Shamsara APT to Pages → Run workflow** with `v1.0.4`. The workflow downloads the release DEB, verifies its checksum, generates the APT indices and deploys the site.

The expected source URL is `https://milmit.github.io/Shamsara/`. Verify that its landing page, `Release`, `Packages.gz`, and package download are reachable over HTTPS before adding the source in Sileo or sharing it. Users add it in **Sileo → Sources → +**. This creates a standalone source; it does not automatically add the package to Sileo's default repositories.

The Pages workflow publishes an unsigned APT repository. A dedicated APT signing key can be configured later; never upload a private signing key to GitHub.
