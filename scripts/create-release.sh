#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
cd "$PROJECT_ROOT"
mkdir -p "$OUTPUT_DIR"
version=$(awk '$1 == "Version:" {print $2}' control)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
tag="v$version"
source_archive="Shamsara-$version-source.tar.gz"
"$PROJECT_ROOT/scripts/validate-package.sh" "$OUTPUT_DIR/Shamsara-iOS12-arm64.deb" "$OUTPUT_DIR/Shamsara-iOS12-arm64-debug.deb"
test -z "$(git status --porcelain)" || { printf 'Commit the release source before creating its archive.\n' >&2; exit 1; }
git rev-parse --verify "$tag^{commit}" >/dev/null
test "$(git rev-parse HEAD)" = "$(git rev-parse "$tag^{commit}")"
archive=$(mktemp "$OUTPUT_DIR/.source.XXXXXXXX")
trap 'rm -f "$archive"' EXIT
git archive --prefix="Shamsara-$version/" "$tag" | gzip -n > "$archive"
for name in "$source_archive" compatibility-report.md device-diagnostics.sh SHA256SUMS; do
    if [[ -e "$OUTPUT_DIR/$name" ]]; then
        mkdir -p "$OUTPUT_DIR/previous"
        backup=$(mktemp -d "$OUTPUT_DIR/previous/release.XXXXXXXX")
        mv "$OUTPUT_DIR/$name" "$backup/"
    fi
done
install -m 644 "$archive" "$OUTPUT_DIR/$source_archive"
cp COMPATIBILITY.md "$OUTPUT_DIR/compatibility-report.md"
install -m 755 scripts/device-diagnostics.sh "$OUTPUT_DIR/device-diagnostics.sh"
cd "$OUTPUT_DIR"
files=(Shamsara-iOS12-arm64.deb Shamsara-iOS12-arm64-debug.deb "$source_archive"
       build-report.md test-report.md compatibility-report.md package-validation-report.md device-diagnostics.sh)
if command -v sha256sum >/dev/null; then
    sha256sum "${files[@]}" > SHA256SUMS
    sha256sum -c SHA256SUMS
else
    shasum -a 256 "${files[@]}" > SHA256SUMS
    shasum -a 256 -c SHA256SUMS
fi
