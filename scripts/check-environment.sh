#!/usr/bin/env bash
set -euo pipefail
for tool in bash git python3 ssh scp rsync dpkg-deb dpkg-scanpackages; do
    command -v "$tool" >/dev/null || { printf 'Missing local dependency %s\n' "$tool" >&2; exit 1; }
done
printf 'Local build driver dependencies available on %s (%s).\n' "$(uname -s)" "$(uname -m)"
