#!/bin/sh
# Packs what the TV needs into dist/last-beam-<version>.zip and prints its size
# and its sha256, for the catalog's registry.json entry.
#
# First runs Glasshouse's own check, from ../glasshouse or $GLASSHOUSE, and
# stops if anything is wrong. Without Glasshouse there, it says so and goes on.
set -e
cd "$(dirname "$0")/.."

for tool in python3 zip shasum; do
  command -v "$tool" >/dev/null 2>&1 || { echo "build.sh needs $tool" >&2; exit 1; }
done

check="${GLASSHOUSE:-../glasshouse}/scripts/check-screensavers.py"
if [ -f "$check" ]; then
  python3 "$check" "$PWD"
else
  echo "warning: not checked: no Glasshouse at $check" >&2
fi

version=$(python3 -c "import json; print(json.load(open('saver.json'))['version'])")
zipfile="dist/last-beam-$version.zip"
mkdir -p dist
rm -f "$zipfile"
# -X leaves out extra file attributes the TV has no use for.
zip -qX "$zipfile" saver.json main.qml noise.png preview.jpg LICENSE

echo "$zipfile  $(( ($(wc -c < "$zipfile") + 1023) / 1024 )) KB"
echo "sha256 $(shasum -a 256 "$zipfile" | cut -d' ' -f1)"
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  echo "warning: uncommitted changes: this zip is not what the repository holds" >&2
fi
