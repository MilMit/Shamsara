#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
remote bash -s -- "$THEOS_PATH" "$IOS_SDK_VERSION" <<'REMOTE'
set -eu
[[ $(uname -s) == Darwin ]] || { printf 'SSH endpoint is not macOS.\n' >&2; exit 1; }
theos=$1
case "$theos" in /*) ;; *) theos="$HOME/$theos";; esac
sw_vers
uname -srm
xcode-select -p
xcodebuild -version
xcodebuild -showsdks
xcrun --sdk iphoneos --show-sdk-path
xcrun clang --version
git --version
make --version | head -n 1
df -h .
for tool in ldid dpkg-deb brew; do
    command -v "$tool" || printf '%s unavailable on PATH\n' "$tool"
done
test ! -x "$theos/bin/logos.pl" || printf 'Logos available in Theos\n'
test ! -x "$theos/bin/ldid" || printf 'Dedicated ldid available\n'
test ! -d "$theos/sdks/iPhoneOS$2.sdk" || printf 'iPhoneOS %s SDK available in Theos\n' "$2"
REMOTE
