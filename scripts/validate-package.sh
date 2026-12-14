#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
exec python3 "$PROJECT_ROOT/packaging/validate_deb.py" "$@"
