#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
package=${1:-"$OUTPUT_DIR/Shamsara-iOS12-arm64.deb"}
target=${2:-"$PROJECT_ROOT/apt"}
package=$(cd "$(dirname "$package")" && pwd)/$(basename "$package")
"$PROJECT_ROOT/scripts/validate-package.sh" "$package"
mkdir -p "$target/debs" "$target/assets" "$target/depiction"
if [[ $(cd "$target" && pwd) != "$PROJECT_ROOT/apt" ]]; then
    cp "$PROJECT_ROOT/apt/index.html" "$PROJECT_ROOT/apt/.nojekyll" "$target/"
    cp "$PROJECT_ROOT/apt/assets/icon.png" "$target/assets/"
    cp "$PROJECT_ROOT/apt/depiction/Shamsara.json" "$target/depiction/"
fi
cd "$target"
version=$(dpkg-deb -f "$package" Version)
filename="debs/org.shamsara.calendar_${version}_iphoneos-arm.deb"
if [[ -f $filename ]] && ! cmp -s "$package" "$filename"; then
    printf 'A different package already exists at %s. Use a new destination or version.\n' "$filename" >&2
    exit 1
fi
cp "$package" "$filename"
dpkg-scanpackages --multiversion debs /dev/null > Packages
if [[ -n ${APT_BASE_URL:-} ]]; then
    case "$APT_BASE_URL" in https://*) ;; *) printf 'APT_BASE_URL must use HTTPS.\n' >&2; exit 1;; esac
    python3 - "$APT_BASE_URL" <<'PYAPT'
from pathlib import Path
from sys import argv
from urllib.parse import urlsplit
base = argv[1].rstrip("/")
url = urlsplit(base)
if not url.hostname or url.username or url.password or url.query or url.fragment or any(c.isspace() for c in base):
    raise SystemExit("Invalid APT_BASE_URL")
path = Path("Packages")
stanzas = path.read_text().strip().split("\n\n")
for i, stanza in enumerate(stanzas):
    stanzas[i] = f"{stanza}\nIcon: {base}/assets/icon.png\nSileoDepiction: {base}/depiction/Shamsara.json"
path.write_text("\n\n".join(stanzas) + "\n\n")
PYAPT
fi
gzip -n -9c Packages > Packages.gz
bzip2 -9c Packages > Packages.bz2
python3 - <<'PY' > Release
from datetime import datetime, timezone
from email.utils import format_datetime
from hashlib import md5, sha256
from pathlib import Path
print("Origin: MilMit\nLabel: MilMit Shamsara\nSuite: stable\nCodename: ios12")
print("Version: 1.0\nArchitectures: iphoneos-arm\nComponents: main")
print("Description: Shamsara for rootful iOS 12\nDate:", format_datetime(datetime.now(timezone.utc), usegmt=True))
for label, digest in (("MD5Sum", md5), ("SHA256", sha256)):
    print(label + ":")
    for filename in ("Packages", "Packages.gz", "Packages.bz2"):
        data = Path(filename).read_bytes()
        print(f" {digest(data).hexdigest()} {len(data):8d} {filename}")
PY
if [[ -n ${APT_SIGNING_KEY:-} ]]; then
    gpg --batch --yes --local-user "$APT_SIGNING_KEY" --armor --detach-sign -o Release.gpg Release
    gpg --batch --yes --local-user "$APT_SIGNING_KEY" --clearsign -o InRelease Release
elif [[ -e Release.gpg || -e InRelease ]]; then
    rm -f Release.gpg InRelease
fi
