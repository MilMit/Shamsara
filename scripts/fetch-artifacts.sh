#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require_remote_config
mkdir -p "$OUTPUT_DIR"
staging=$(mktemp -d "$OUTPUT_DIR/.incoming.XXXXXXXX")
trap 'rm -rf "$staging"' EXIT
for name in Shamsara-iOS12-arm64.deb Shamsara-iOS12-arm64-debug.deb build-report.md test-report.md SHA256SUMS.remote; do
    scp -q -o BatchMode=yes -o ConnectTimeout=10 -P "$BUILD_PORT" "$BUILD_USER@$BUILD_HOST:$BUILD_REMOTE_DIR/dist/$name" "$staging/"
done
(cd "$staging" && sha256sum -c SHA256SUMS.remote)
{
    printf '# Package validation report\n\n```text\n'
    "$PROJECT_ROOT/scripts/validate-package.sh" "$staging/Shamsara-iOS12-arm64.deb" "$staging/Shamsara-iOS12-arm64-debug.deb"
    printf '```\n'
} | tee "$staging/package-validation-report.md"
for file in "$staging/"*; do
    name=${file##*/}
    if [[ -e "$OUTPUT_DIR/$name" ]] && ! cmp -s "$file" "$OUTPUT_DIR/$name"; then
        mkdir -p "$OUTPUT_DIR/previous"
        backup=$(mktemp -d "$OUTPUT_DIR/previous/build.XXXXXXXX")
        mv "$OUTPUT_DIR/$name" "$backup/"
    fi
    mv "$file" "$OUTPUT_DIR/$name"
done
