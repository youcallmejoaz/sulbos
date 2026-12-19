#!/usr/bin/env bash
# Builds the KDE Rounded Corners KWin effect (GPL-3.0, D-011) against the exact KWin of the
# base image (spec 6.1). Read from the project's CMake files at the pinned tag; no
# third-party script runs. If the -devel packages would change KWin, the build stops.
set -euo pipefail

repo=https://github.com/matinlotfali/KDE-Rounded-Corners.git
commit=66d7ce91a4f26062bba91bc7274ba85b6211391f # v0.11.0, 18 Oct 2026

kwin_before=$(rpm -q kwin)
dnf5 install -y cmake gcc-c++ extra-cmake-modules git-core kwin-devel kf6-kconfigwidgets-devel \
	kf6-kcmutils-devel kf6-ki18n-devel libepoxy-devel qt6-qtbase-private-devel wayland-devel libdrm-devel
kwin_after=$(rpm -q kwin)
if [[ $kwin_before != "$kwin_after" ]]; then
	echo "kwin-devel changed KWin ($kwin_before -> $kwin_after); the effect would not match the image"
	exit 1
fi
[[ $(rpm -q kwin-devel) == *"${kwin_before#kwin-}"* ]] || { echo "kwin-devel does not match $kwin_before"; exit 1; }

src=/tmp/rounded-corners
git init -q "$src"
git -C "$src" fetch -q --depth 1 "$repo" "$commit"
git -C "$src" checkout -q FETCH_HEAD
cmake -S "$src" -B /build/rounded-corners -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release
cmake --build /build/rounded-corners -j"$(nproc)"
DESTDIR=/out cmake --install /build/rounded-corners
install -Dm644 "$src/LICENSE" /out/usr/share/licenses/kde-rounded-corners/LICENSE
find /out -type f | sed 's#^/out##'
