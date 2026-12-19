#!/usr/bin/env bash
# Applies SulbOS's small patches to stock Plasma files and writes the results to /out
# (D-033). Each patch must apply exactly; if Plasma changes the file, the build fails
# here and nothing ships until the patch is redone.
set -euo pipefail
dnf5 install -y patch
lock=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
mkdir -p "/out$lock"
cp "$lock/LockScreenUi.qml" "/out$lock/"
patch --forward --fuzz=0 -p1 -d "/out$lock" <"${PATCH_DIR:-/patches}/lockscreen-layout.patch"
echo "Patched: $lock/LockScreenUi.qml"
