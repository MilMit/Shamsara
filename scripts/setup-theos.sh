#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
remote bash -s -- "$THEOS_PATH" "$IOS_SDK_VERSION" <<'REMOTE'
set -euo pipefail
[[ $(uname -s) == Darwin ]]
theos=$1
case "$theos" in /*) ;; *) theos="$HOME/$theos";; esac
if [[ ! -e "$theos" ]]; then
    mkdir -p "$(dirname "$theos")"
    git init "$theos"
    git -C "$theos" remote add origin https://github.com/theos/theos.git
    git -C "$theos" fetch --depth 1 origin cdc3404953920f96877a4701ed083f64616d7d4c
    git -C "$theos" checkout --detach FETCH_HEAD
    git -C "$theos" submodule update --init --recursive
fi
test -x "$theos/bin/logos.pl"
if [[ ! -d "$theos/sdks/iPhoneOS$2.sdk" ]]; then
    [[ $2 == 12.4 ]] || { printf 'Install the chosen SDK in THEOS_PATH/sdks.\n' >&2; exit 1; }
    temp=$(mktemp -d)
    trap 'rm -rf "$temp"' EXIT
    curl -fsSL "https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS12.4.sdk.tar.xz" -o "$temp/sdk.tar.xz"
    mkdir -p "$theos/sdks"
    tar -xJf "$temp/sdk.tar.xz" -C "$theos/sdks"
fi
if ! command -v ldid >/dev/null && [[ ! -x "$theos/bin/ldid" ]]; then
    temp_ldid=$(mktemp)
    trap 'rm -f "$temp_ldid"' EXIT
    curl -fsSL "https://github.com/ProcursusTeam/ldid/releases/download/v2.1.5-procursus8/ldid_macosx_$(uname -m)" -o "$temp_ldid"
    install -m 755 "$temp_ldid" "$theos/bin/ldid"
fi
printf 'Theos %s with iPhoneOS SDK %s\n' "$(git -C "$theos" rev-parse --short HEAD)" "$2"
REMOTE
