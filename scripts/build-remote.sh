#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
"$PROJECT_ROOT/scripts/check-environment.sh"
"$PROJECT_ROOT/scripts/check-remote.sh"
"$PROJECT_ROOT/scripts/setup-theos.sh"
"$PROJECT_ROOT/scripts/sync-to-mac.sh"
remote bash -s -- "$BUILD_REMOTE_DIR" "$THEOS_PATH" "$IOS_SDK_VERSION" <<'REMOTE'
set -euo pipefail
cd "$1"
case "$2" in /*) THEOS=$2;; *) THEOS="$HOME/$2";; esac
export THEOS IOS_SDK_VERSION=$3
scripts/build.sh
scripts/test.sh --host-report dist/test-report.md
cd dist
shasum -a 256 Shamsara-iOS12-arm64.deb Shamsara-iOS12-arm64-debug.deb build-report.md test-report.md > SHA256SUMS.remote
REMOTE
"$PROJECT_ROOT/scripts/fetch-artifacts.sh"
