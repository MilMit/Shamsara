#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
./check-environment.sh
./check-remote.sh
./setup-theos.sh
