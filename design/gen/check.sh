#!/usr/bin/env bash
# Fails if the committed theme files differ from what the generators make from
# design/tokens.json, so the tokens stay the single source (spec 7.1, D-026).
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 design/gen/colors.py design/tokens.json "$tmp/color-schemes"
python3 design/gen/aurorae.py design/tokens.json "$tmp/aurorae"
diff -r "$tmp/color-schemes" system_files/usr/share/color-schemes
diff -r "$tmp/aurorae" system_files/usr/share/aurorae/themes
python3 design/gen/plasmatheme.py design/tokens.json "$tmp/plasmatheme"
diff -r "$tmp/plasmatheme" system_files/usr/share/plasma/desktoptheme/sulbos
python3 design/gen/icons.py "$tmp/icons"
diff -r --no-dereference "$tmp/icons" system_files/usr/share/icons/SulbOS
echo "Generated theme files match design/tokens.json"
