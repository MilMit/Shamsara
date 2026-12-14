#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
cd "$PROJECT_ROOT"
[[ $(uname -s) == Darwin ]] || { printf 'Run scripts/build-remote.sh from Linux.\n' >&2; exit 1; }
: "${THEOS:?$THEOS must point to a usable Theos checkout}"
export PATH="$THEOS/bin:$PATH"
mkdir -p .build
work=$(mktemp -d "$PWD/.build/build.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -p dist
for kind in release debug; do
    if [[ $kind == release ]]; then
        make -j "${BUILD_JOBS:-1}" IOS_SDK_VERSION="$IOS_SDK_VERSION" THEOS_PACKAGE_DIR="$work" FINALPACKAGE=1 package
        name=Shamsara-iOS12-arm64.deb
    else
        make -j "${BUILD_JOBS:-1}" IOS_SDK_VERSION="$IOS_SDK_VERSION" THEOS_PACKAGE_DIR="$work" DEBUG=1 package
        name=Shamsara-iOS12-arm64-debug.deb
    fi
    files=("$work/"*.deb)
    [[ ${#files[@]} == 1 && -f ${files[0]} ]] || { printf 'Expected one Theos package for %s.\n' "$kind" >&2; exit 1; }
    python3 packaging/root_ownership.py "${files[0]}" "dist/$name"
    rm "${files[0]}"
done
{
    printf '# Build report\n\n'
    printf -- '- Build machine OS and architecture\n\n'
    printf '```text\n'
    sw_vers
    uname -sm
    xcodebuild -version
    xcrun clang --version | sed '/InstalledDir:/d'
    printf 'Theos %s\n' "$(git -C "$THEOS" rev-parse HEAD)"
    printf 'Selected iPhoneOS SDK %s, arm64, deployment target 12.0\n' "$IOS_SDK_VERSION"
    printf 'Packaging tools: Theos deb target and ldid ad-hoc signing\n'
    printf '```\n'
} > dist/build-report.md
