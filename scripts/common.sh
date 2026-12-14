#!/usr/bin/env bash
set -euo pipefail
PROJECT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
if [[ -f "$PROJECT_ROOT/.env" ]]; then
    # shellcheck source=/dev/null
    source "$PROJECT_ROOT/.env"
fi
BUILD_HOST=${BUILD_HOST:-127.0.0.1}
BUILD_PORT=${BUILD_PORT:-2222}
BUILD_USER=${BUILD_USER:-}
BUILD_REMOTE_DIR=${BUILD_REMOTE_DIR:-Shamsara-build/source}
THEOS_PATH=${THEOS_PATH:-Shamsara-build/tools/theos}
IOS_SDK_VERSION=${IOS_SDK_VERSION:-12.4}
OUTPUT_DIR=${OUTPUT_DIR:-"$HOME/Downloads/Shamsara"}
SSH_OPTIONS=(-o BatchMode=yes -o ConnectTimeout=10 -p "$BUILD_PORT")
require_remote_config() {
    [[ $BUILD_HOST =~ ^[a-zA-Z0-9._-]+$ && $BUILD_HOST != -* &&
       $BUILD_PORT =~ ^[0-9]+$ && $BUILD_USER =~ ^[a-zA-Z0-9._-]+$ && $BUILD_USER != -* &&
       $BUILD_REMOTE_DIR =~ ^[a-zA-Z0-9_./-]+$ && $BUILD_REMOTE_DIR != -* &&
       $THEOS_PATH =~ ^[a-zA-Z0-9_./-]+$ && $THEOS_PATH != -* &&
       $IOS_SDK_VERSION =~ ^[0-9]+[.][0-9]+$ ]] || {
        printf 'Set valid BUILD_USER, BUILD_HOST, BUILD_PORT and shell-safe paths in .env.\n' >&2
        exit 1
    }
}
remote() {
    require_remote_config
    ssh "${SSH_OPTIONS[@]}" "$BUILD_USER@$BUILD_HOST" "$@"
}
