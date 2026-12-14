#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
remote bash -s -- "$BUILD_REMOTE_DIR" <<'REMOTE'
set -eu
directory=$1
case "$directory" in /*) ;; *) directory="$HOME/$directory";; esac
origin="$directory/.shamsara-source"
if [[ ! -e "$origin" ]]; then
    mkdir -p "$directory"
    if [[ -n $(ls -A "$directory") ]]; then
        printf 'Remote source directory is nonempty and has no Shamsara marker.\n' >&2
        exit 1
    fi
    touch "$origin"
fi
REMOTE
rsync -a --exclude=.git/ --exclude=.env --exclude=.theos/ --exclude=.build/ --exclude=packages/ --exclude=dist/ \
    --exclude='apt/debs/' --exclude='apt/Packages*' --exclude='apt/Release*' --exclude=apt/InRelease \
    -e "ssh -o BatchMode=yes -o ConnectTimeout=10 -p $BUILD_PORT" "$PROJECT_ROOT/" "$BUILD_USER@$BUILD_HOST:$BUILD_REMOTE_DIR/"
