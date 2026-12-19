#!/bin/bash
# SulbOS image build script. Runs inside the Containerfile.
set -ouex pipefail

# Files that ship in the image (/etc and /usr)
cp -avf "/ctx/system_files"/. /

### Automatic rollback (spec 6.4, DECISIONS.md D-008)
# greenboot only. Not greenboot-default-health-checks: it adds a network check as a
# required check, which would roll back a good update on a laptop without internet.
dnf5 install -y greenboot
# The package ships these units disabled.
systemctl enable greenboot-healthcheck.service greenboot-set-rollback-trigger.service
rpm -ql greenboot | grep -E '\.(service|timer|target)$|/etc/greenboot|/usr/lib/greenboot' || true

### Brave, from Brave's official RPM repository (DECISIONS.md D-010, agreed by Joel 18 Dec 2026)
# On Fedora Atomic /opt points to /var/opt, which is not part of the image.
# Install, then move Brave into /usr/lib and link it back at boot (Universal Blue pattern).
# /opt is a link to /var/opt, which does not exist during the build.
mkdir -p /var/opt
dnf5 config-manager addrepo --from-repofile=https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo
dnf5 install -y brave-browser
mv /var/opt/brave.com /usr/lib/brave.com
echo 'L /var/opt/brave.com - - - - /usr/lib/brave.com' > /usr/lib/tmpfiles.d/sulbos-brave.conf
# The repository is only needed at build time. Updates come with the OS image.
sed -i 's/^enabled=1/enabled=0/' /etc/yum.repos.d/brave-browser.repo

### Intel video decoding for HD 520/620 and UHD 620 graphics (Latitude 3390, docs/RESEARCH_NOTES.md R-10)
rpm -qa | grep -iE 'libva|media-driver|mesa-va' || true
dnf5 install -y intel-media-driver || dnf5 install -y libva-intel-media-driver

### Software Update helper (spec 6.3, D-023): signature checks and JSON output
dnf5 install -y cosign skopeo jq
systemctl enable sulbos-update-check.timer

### Start menu shows, with Windows when present (D-039, K-20)
systemctl enable sulbos-boot-menu.service

### One update path (spec 6.3, DECISIONS.md D-007)
# Software Update (Phase 2) will be the only way the OS and apps update.
# Masking works even if a unit is absent, and keeps a later base change from re-enabling it.
# dnf-makecache is useless on an image-based system and wastes metered data.
# rpm-ostree-countme reports to Fedora once a week; SulbOS has no telemetry (spec section 4).
for unit in \
    rpm-ostreed-automatic.timer \
    bootc-fetch-apply-updates.timer \
    flatpak-system-update.timer \
    uupd.timer \
    ublue-update.timer \
    dnf-makecache.timer \
    rpm-ostree-countme.timer; do
    systemctl mask "${unit}"
done
systemctl --global mask flatpak-user-update.timer
# No KDE splash screen after sign-in (macOS shows none). Plasma 6.8 starts it as a user
# service, which still ran with Engine=none in /etc/xdg/ksplashrc, so mask the service too.
systemctl --global mask plasma-ksplash.service

# Phase 4 look (spec 7.1): interface and code fonts. Inter is the closest open-source
# match to the macOS interface font; Apple's SF fonts are never shipped (spec section 4).
dnf5 install -y rsms-inter-fonts jetbrains-mono-fonts-all
grep -q "Inter" < <(fc-list) || { echo "Inter font missing after install"; exit 1; }

# Phase 4 look defaults: merged into /etc/xdg so Fedora's own defaults stay (spec 7.1).
/ctx/merge-defaults.sh /ctx/defaults

# Live wallpaper (D-037, optional) plays its video with Qt Multimedia.
dnf5 install -y qt6-qtmultimedia
[[ -d /usr/lib64/qt6/qml/QtMultimedia ]] || { echo "Qt Multimedia QML module missing"; exit 1; }

# Phase 4 branding (D-036): the system calls itself SulbOS (About This PC, the first-boot wizard).
# Only the display names change; ID, ID_LIKE and VERSION_ID stay Fedora's so tools keep working.
sed -i -e 's/^NAME=.*/NAME="SulbOS"/' -e 's/^PRETTY_NAME=.*/PRETTY_NAME="SulbOS 45"/' /usr/lib/os-release
grep -q '^NAME="SulbOS"' /usr/lib/os-release || { echo "os-release not branded"; exit 1; }
# KDE's Welcome Center opens on first login and after Plasma updates, branded KDE.
# SulbOS shows its own What's New in Software Update instead (spec 6.3).
rm -f /etc/xdg/autostart/org.kde.plasma-welcome.desktop
# Settings app: its own icon name. KDE's file uses "preferences-system", and a SulbOS icon
# under that generic name also stood in for every Settings page icon starting with it.
sed -i 's/^Icon=preferences-system$/Icon=systemsettings/' /usr/share/applications/systemsettings.desktop
grep -qx 'Icon=systemsettings' /usr/share/applications/systemsettings.desktop || { echo "Settings icon not set"; exit 1; }

# Record what is enabled, for the CI log
systemctl list-unit-files --type=timer --no-pager || true
