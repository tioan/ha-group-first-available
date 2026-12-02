#!/usr/bin/env bash
# Build custom_components/group for a given Home Assistant release.
#
# Takes the built-in group integration from the official homeassistant wheel
# on PyPI, applies patches/first-available.patch and merges the translations
# in overlay/ into translations/<lang>.json.
#
# Usage: scripts/build.sh <ha-version> [<build-number>]
#   e.g. scripts/build.sh 2026.11.3 1
set -euo pipefail

version="${1:?usage: scripts/build.sh <ha-version> [<build-number>]}"
build="${2:-1}"
repo="$(cd "$(dirname "$0")/.." && pwd)"
target="$repo/custom_components/group"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo "Downloading homeassistant==$version wheel from PyPI"
read -r url sha256 < <(
  curl -fsSL "https://pypi.org/pypi/homeassistant/$version/json" | python3 -c '
import json, sys
files = [f for f in json.load(sys.stdin)["urls"] if f["packagetype"] == "bdist_wheel"]
if len(files) != 1:
    sys.exit("expected exactly one wheel, found %d" % len(files))
print(files[0]["url"], files[0]["digests"]["sha256"])
'
)
mkdir -p "$work/wheel"
wheel="$work/wheel/homeassistant.whl"
curl -fsSL -o "$wheel" "$url"
echo "$sha256  $wheel" | shasum -a 256 -c --quiet -

echo "Extracting the group integration"
python3 - "$wheel" "$work/src" <<'PY'
import sys, zipfile
wheel, dest = sys.argv[1:]
prefix = "homeassistant/components/group/"
with zipfile.ZipFile(wheel) as z:
    members = [n for n in z.namelist() if n.startswith(prefix)]
    if not members:
        sys.exit("group integration not found in wheel")
    z.extractall(dest, members)
PY
src="$work/src/homeassistant/components/group"
find "$src" -name '__pycache__' -prune -exec rm -rf {} +

echo "Applying patches/first-available.patch"
if ! patch --quiet --forward --no-backup-if-mismatch -p1 -d "$src" \
  < "$repo/patches/first-available.patch"; then
  echo "The patch does not apply to $version. Rebase the change onto the" >&2
  echo "tag in a home-assistant/core checkout and regenerate the patch" >&2
  echo "(see README.md, section Rebuilding)." >&2
  exit 1
fi

echo "Merging translations and manifest"
python3 - "$src" "$repo/overlay" "$version-first-available.$build" <<'PY'
import json, pathlib, sys

src, overlay = map(pathlib.Path, sys.argv[1:3])
version = sys.argv[3]

def merge(base, extra):
    for key, value in extra.items():
        if isinstance(value, dict):
            merge(base.setdefault(key, {}), value)
        else:
            base[key] = value

def update(path, extra, **dump):
    data = json.loads(path.read_text())
    merge(data, extra)
    path.write_text(json.dumps(data, ensure_ascii=False, **dump) + "\n")

for file in sorted(overlay.glob("*.json")):
    extra = json.loads(file.read_text())
    update(src / "translations" / file.name, extra, indent=2, sort_keys=True)

manifest = src / "manifest.json"
data = json.loads(manifest.read_text())
data.update(
    codeowners=["@tioan"],
    documentation="https://github.com/tioan/ha-group-first-available",
    issue_tracker="https://github.com/tioan/ha-group-first-available/issues",
    version=version,
)
manifest.write_text(json.dumps(data, indent=2) + "\n")
PY

rm -rf "$target"
mkdir -p "$(dirname "$target")"
cp -R "$src" "$target"

python3 - "$repo/hacs.json" "$version" <<'PY'
import json, sys
path, version = sys.argv[1:]
data = json.load(open(path))
data["homeassistant"] = version
open(path, "w").write(json.dumps(data, indent=2) + "\n")
PY

echo "Built $target ($version-first-available.$build)"
