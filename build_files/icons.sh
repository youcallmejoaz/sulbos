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

# App icons: all removed. A by-eye audit of the 1,382 MacTahoe app icons (18 Dec 2026,
# contact sheets) found dozens that copy Apple's own app icons (Finder, System Settings,
# App Store, Photos, Preview, Mail, Music, Podcasts, Maps, Reminders, Notes, Clock,
# Weather, Wallet, Pages, Numbers, Keynote, Xcode, Font Book, Time Machine, an Apple
# logo on a Mac, and more). Keeping the theme's app icons would need a judgement call
# on every one after every update, so SulbOS draws its own for the core apps
# (design/gen/icons.py) and other apps keep their own icons (D-031, spec section 4).
rm -rf "${dest:?}/apps"
# Full-colour device pictures include Apple hardware (iMac, MacBook, iPhone, iPad, iPod,
# Magic Mouse); Breeze's device icons are used instead.
rm -rf "${dest:?}/devices/scalable"
# Settings-page tiles that copy Apple marks: Safari's compass, the App Store "A",
# and the Apple Music note tile.
for f in preferences/32/preferences-desktop-navigation.svg preferences/32/system-software-update.svg \
	preferences/32/applications-multimedia.svg categories/32/applications-multimedia.svg; do
	rm -f "${dest:?}/$f"
done
# Anything named after Apple products, and the Apple logo used as the start/distributor icon.
find "$dest" \( -iname '*apple[-.]*' -o -iname 'apple[-._]*' -o -iname '*safari*' -o -iname 'finder*' -o -iname '*macos*' \
	-o -iname '*appstore*' -o -iname '*app-store*' -o -iname '*facetime*' -o -iname '*imessage*' \
	-o -iname '*itunes*' -o -iname '*xcode*' -o -iname '*launchpad*' -o -iname 'start-here*' \) -print -delete
# Links whose target is gone would hide the fallback icon, so remove them too.
find "$dest" -xtype l -delete
echo "MacTahoe base icons installed: $(find "$dest" -type f | wc -l) files, $(find "$dest" -type l | wc -l) links"
