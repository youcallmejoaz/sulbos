#!/usr/bin/env bash
# Builds the MacTahoe base icon theme into /out/usr/share/icons/MacTahoe (spec 7.7, D-011).
# Read from the project's install.sh at the pinned commit and redone here as plain copies,
# so no third-party script runs (spec section 4). Then every icon that copies an Apple
# app icon or the Apple logo is deleted; SulbOS's own icons (design/gen/icons.py) take
# their place through the SulbOS theme, which inherits MacTahoe.
set -euo pipefail

repo=https://github.com/vinceliuice/MacTahoe-icon-theme.git
commit=839848b9a8a38a92a6936e30c4abe35cc6f2546d # 10 Sep 2026, GPL-3.0

src=/tmp/mactahoe
git init -q "$src"
git -C "$src" fetch -q --depth 1 "$repo" "$commit"
git -C "$src" checkout -q FETCH_HEAD
[[ $(git -C "$src" rev-parse HEAD) == "$commit" ]] || { echo "MacTahoe icons: wrong commit"; exit 1; }

dest=/out/usr/share/icons/MacTahoe
mkdir -p "$dest/status"
cp "$src/COPYING" "$src/AUTHORS" "$src/src/index.theme" "$dest/"
cp -R "$src"/src/{actions,animations,apps,categories,devices,emotes,emblems,mimes,places,preferences} "$dest/"
cp -R "$src"/src/status/{16,22,24,32,symbolic} "$dest/status/"
rm -f "$dest"/places/scalable/user-trash{,-full}-dark.svg
cp -R "$src"/links/{actions,apps,categories,devices,emotes,emblems,mimes,places,status,preferences} "$dest/"

# Apple look-alikes (D-011, spec section 4). Checked by eye on contact sheets of the
# common apps; the full audit of every app icon is tracked in KNOWN_ISSUES.md.
deny=(
	apps/scalable/file-manager.svg          # Finder face
	apps/scalable/preferences-system.svg    # System Settings gear
	apps/scalable/softwarecenter.svg        # App Store "A"
	apps/scalable/system-software-update.svg
	apps/scalable/shotwell.svg              # Photos flower
	apps/scalable/okular.svg                # Preview glasses
	apps/scalable/internet-mail.svg         # Mail envelope
	apps/scalable/calc.svg                  # Calculator
	apps/scalable/calendar.svg              # Calendar
	apps/scalable/safari.svg                # Safari compass
	apps/scalable/tapple.svg
	devices/scalable/phone-apple-iphone.svg
)
for f in "${deny[@]}"; do rm -f "${dest:?}/$f"; done
# Anything named after Apple products, and the Apple logo used as the start/distributor icon.
find "$dest" \( -iname '*apple[-.]*' -o -iname 'apple[-._]*' -o -iname '*safari*' -o -iname 'finder*' -o -iname '*macos*' \
	-o -iname '*appstore*' -o -iname '*app-store*' -o -iname '*facetime*' -o -iname '*imessage*' \
	-o -iname '*itunes*' -o -iname '*xcode*' -o -iname '*launchpad*' -o -iname 'start-here*' \) -print -delete
# Links whose target is gone would hide the fallback icon, so remove them too.
find "$dest" -xtype l -delete
echo "MacTahoe base icons installed: $(find "$dest" -type f | wc -l) files, $(find "$dest" -type l | wc -l) links"
