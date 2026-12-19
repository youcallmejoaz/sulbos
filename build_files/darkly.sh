#!/usr/bin/env bash
# Builds the Darkly Qt widget style (GPL-2.0-or-later, D-034) against the exact Qt and KDE
# Frameworks of the base image. Read from the project's CMake files at a pinned commit; its
# install.sh is not run. Only the widget style is kept: no window frame, colours or theme.
set -euo pipefail

repo=https://github.com/Bali10050/Darkly.git
commit=4f9dbbfe49ae39d589327f5dd87b8451ba75470e # v0.5.49 plus fixes, 13 Dec 2026

dnf5 install -y cmake gcc-c++ extra-cmake-modules git-core qt6-qtbase-devel qt6-qtdeclarative-devel \
	kf6-kcoreaddons-devel kf6-kcolorscheme-devel kf6-kconfig-devel kf6-kguiaddons-devel kf6-ki18n-devel \
	kf6-kiconthemes-devel kf6-kwindowsystem-devel kf6-kcmutils-devel kf6-kirigami-devel \
	kf6-frameworkintegration-devel

src=/tmp/darkly
git init -q "$src"
git -C "$src" fetch -q --depth 1 "$repo" "$commit"
git -C "$src" checkout -q FETCH_HEAD
cmake -S "$src" -B /build/darkly -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release \
	-DBUILD_QT5=OFF -DBUILD_QT6=ON -DWITH_DECORATIONS=OFF -DBUILD_TESTING=OFF
cmake --build /build/darkly -j"$(nproc)"
DESTDIR=/out cmake --install /build/darkly
# Keep the widget style only; SulbOS has its own colours, desktop style and window frame.
rm -rf /out/usr/share/color-schemes /out/usr/share/plasma /out/usr/share/icons /out/usr/bin \
	/out/usr/include /out/usr/lib64/cmake
install -Dm644 "$src/COPYING" /out/usr/share/licenses/darkly/COPYING
find /out -type f | sed 's#^/out##'
