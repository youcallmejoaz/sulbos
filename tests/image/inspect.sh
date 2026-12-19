#!/bin/bash
# Checks inside the built image (no boot needed). Run: tests/image/inspect.sh IMAGE
# Exits non-zero if the single update path or the health checks are missing.
set -euo pipefail

image=${1:?usage: inspect.sh IMAGE}

podman run --rm -i --entrypoint /bin/bash "$image" -s <<'INNER'
set -u
fail=0
pass() { echo "PASS $*"; }
bad() { echo "FAIL $*"; fail=1; }

echo "== OS =="
. /etc/os-release && echo "$PRETTY_NAME"
rpm -q kernel plasma-workspace kwin bootc greenboot 2>&1 || true

echo "== Single update path (D-007) =="
for unit in rpm-ostreed-automatic.timer bootc-fetch-apply-updates.timer flatpak-system-update.timer uupd.timer ublue-update.timer dnf-makecache.timer rpm-ostree-countme.timer; do
	state=$(systemctl is-enabled "$unit" 2>/dev/null || true)
	[[ $state == masked ]] && pass "$unit masked" || bad "$unit is '$state'"
done
if [[ -L /etc/systemd/user/flatpak-user-update.timer && $(readlink /etc/systemd/user/flatpak-user-update.timer) == /dev/null ]]; then
	pass "flatpak-user-update.timer masked for all users"
else
	bad "flatpak-user-update.timer not masked for users"
fi
echo "-- timers still enabled (for review):"
systemctl list-unit-files --type=timer --state=enabled --no-legend 2>/dev/null || true

echo "== Brave (D-010) =="
rpm -q brave-browser && pass "brave-browser installed" || bad "brave-browser missing"
[[ -x /usr/lib/brave.com/brave/brave ]] && pass "Brave files in /usr/lib/brave.com" || bad "Brave files not in /usr/lib/brave.com"
grep -q '/usr/lib/brave.com' /usr/lib/tmpfiles.d/sulbos-brave.conf && pass "Brave /opt link rule present" || bad "Brave /opt link rule missing"
sandbox=/usr/lib/brave.com/brave/chrome-sandbox
[[ -u $sandbox ]] && pass "chrome-sandbox is setuid" || echo "NOTE chrome-sandbox not setuid (Brave may use the user namespace sandbox instead)"

echo "== Automatic rollback (D-008) =="
rpm -q greenboot >/dev/null && pass "greenboot installed" || bad "greenboot missing"
rpm -q greenboot-default-health-checks >/dev/null 2>&1 && bad "greenboot-default-health-checks present (network check)" || pass "no network-dependent default checks"
for f in /etc/greenboot/check/required.d/*; do
	[[ -x $f ]] && pass "executable $f" || bad "not executable $f"
done
for u in greenboot-healthcheck.service greenboot-set-rollback-trigger.service; do
	state=$(systemctl is-enabled "$u" 2>/dev/null || true)
	[[ $state == enabled ]] && pass "$u enabled" || bad "$u is '$state'"
done
echo "-- greenboot-healthcheck.service (for review):"
systemctl cat greenboot-healthcheck.service 2>/dev/null | grep -E '^(After|Before|Wants|Requires|WantedBy|RequiredBy|ExecStart)=' || true

echo "== Software Update helper (spec 6.3) =="
[[ -x /usr/libexec/sulbos-update-helper ]] && pass "update helper installed" || bad "update helper missing"
for t in cosign skopeo jq; do command -v "$t" >/dev/null && pass "$t present" || bad "$t missing"; done
[[ $(systemctl is-enabled sulbos-update-check.timer 2>/dev/null) == enabled ]] && pass "update check timer enabled" || bad "update check timer not enabled"
[[ -f /usr/share/polkit-1/rules.d/50-sulbos-update.rules ]] && pass "update permissions rule present" || bad "update permissions rule missing"
find /usr/lib64/qt6/plugins -name 'kcm_sulbos_update.so' | grep -q . && pass "Software Update page installed" || bad "Software Update page missing"
grep -q '^REQUIRE_SIGNATURE=yes' /etc/sulbos/update.conf && pass "signature required for updates" || bad "signature not required for updates"

echo "== Look (spec 7.1, 7.6; Phase 4) =="
fc-list | grep -q "Inter" && pass "Inter font installed" || bad "Inter font missing"
fc-list | grep -qi "JetBrains Mono" && pass "JetBrains Mono installed" || bad "JetBrains Mono missing"
for f in /usr/share/color-schemes/SulbOSLight.colors /usr/share/color-schemes/SulbOSDark.colors \
	/usr/share/aurorae/themes/sulbos-light/decoration.svg /usr/share/aurorae/themes/sulbos-dark/decoration.svg; do
	[[ -f $f ]] && pass "theme file $f" || bad "theme file missing: $f"
done
[[ -f /usr/share/icons/SulbOS/apps/scalable/sulbos-files.svg ]] && pass "SulbOS app icons" || bad "SulbOS app icons missing"
[[ -d /usr/share/icons/MacTahoe/places ]] && pass "base icon theme" || bad "base icon theme missing"
leaks=$(find /usr/share/icons/MacTahoe \( -path '*/apps/*' -o -iname '*safari*' -o -iname 'start-here*' -o -iname '*apple[-.]*' \) | wc -l)
[[ $leaks -eq 0 ]] && pass "no Apple look-alike icons in the base theme" || bad "Apple look-alike icons left: $leaks"
grep -q '^Theme=SulbOS' /etc/xdg/kdeglobals && pass "default icon theme" || bad "default icon theme not set"
find /usr/lib64/qt6/plugins/kwin/effects/plugins -name 'kwin4_effect_shapecorners.so' | grep -q . && pass "rounded corners effect built" || bad "rounded corners effect missing"
grep -q '^LookAndFeelPackage=org.sulbos.desktop' /etc/xdg/kdeglobals && pass "default desktop layout (menu bar and Dock)" || bad "SulbOS layout not the default"
[[ -f /usr/share/plasma/desktoptheme/sulbos/translucent/widgets/panel-background.svg ]] && pass "SulbOS glass style" || bad "SulbOS glass style missing"
grep -q '^name=sulbos' /etc/xdg/plasmarc && pass "glass style is the default" || bad "glass style not the default"
grep -q 'SulbOS (D-033)' /usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml && pass "lock screen layout patched" || bad "lock screen layout not patched"
echo "-- lock screen files (the greeter may load any of these):"; find /usr/share/plasma /usr/lib64/qt6/qml -name "LockScreen*.qml" 2>/dev/null
grep -q 'wallpapers/SulbOS' /etc/xdg/kscreenlockerrc && pass "lock screen uses the SulbOS wallpaper" || bad "lock screen wallpaper not set"
grep -q 'wallpapers/SulbOS' /usr/lib/plasmalogin/plasmalogin.conf.d/50-sulbos.conf && pass "login screen uses the SulbOS wallpaper" || bad "login screen wallpaper not set"
ls /usr/lib64/qt6/plugins/styles/ 2>/dev/null | grep -qi darkly && pass "Darkly widget style built" || bad "Darkly widget style missing"
grep -q '^widgetStyle=Darkly' /etc/xdg/kdeglobals && pass "Darkly is the default widget style" || bad "Darkly not the default widget style"
grep -q '^DolphinSidebarOpacity=' /etc/xdg/darklyrc && pass "frosted Files sidebar set" || bad "frosted Files sidebar not set"
[[ -f /usr/share/plasma/plasmoids/org.sulbos.dock/contents/ui/main.qml ]] && pass "SulbOS Dock applet" || bad "SulbOS Dock applet missing"
[[ -f /usr/share/plasma/plasmoids/org.sulbos.logomenu/contents/ui/main.qml ]] && pass "SulbOS menu applet" || bad "SulbOS menu applet missing"
grep -q '^NAME="SulbOS"' /usr/lib/os-release && grep -q '^ID=' /usr/lib/os-release && pass "system name is SulbOS" || bad "system name not SulbOS"
[[ ! -e /etc/xdg/autostart/org.kde.plasma-welcome.desktop ]] && pass "KDE Welcome Center autostart removed" || bad "KDE Welcome Center autostart still there"
grep -qx 'ShowUpdatePage=false' /etc/xdg/plasma-welcomerc 2>/dev/null && grep -qx 'LastSeenVersion=99.0.0' /etc/xdg/plasma-welcomerc && pass "KDE Welcome Center does not open by itself (kded)" || bad "KDE Welcome Center kded module still opens it"
[[ -s /usr/share/plasma/wallpapers/org.sulbos.live/contents/videos/sulbos-light.webm && -s /usr/share/plasma/wallpapers/org.sulbos.live/contents/videos/sulbos-dark.webm ]] && pass "live wallpaper and its videos" || bad "live wallpaper videos missing"
[[ -x /usr/libexec/sulbos-tablet-input && -f /etc/xdg/autostart/sulbos-tablet-input.desktop ]] && pass "tablet mode keyboard service installed (K-19)" || bad "tablet mode keyboard service missing"
[[ -x /usr/libexec/sulbos-migrate && -f /etc/xdg/autostart/sulbos-migrate.desktop && -f /usr/share/sulbos/migrations/0001-sulbos-look.sh ]] && pass "settings migrations installed" || bad "settings migrations missing"
[[ -f /usr/share/plasma/plasmoids/org.sulbos.weather/contents/ui/main.qml ]] && pass "SulbOS weather widget" || bad "SulbOS weather widget missing"
grep -qx "Engine=none" /etc/xdg/ksplashrc 2>/dev/null && [[ "$(readlink -f /etc/systemd/user/plasma-ksplash.service)" == /dev/null ]] && pass "no KDE splash screen after sign-in" || bad "KDE splash screen still on"
[[ -f /usr/share/plasma/plasmoids/org.sulbos.calendar/contents/ui/main.qml ]] && pass "SulbOS calendar widget" || bad "SulbOS calendar widget missing"
[[ -f /usr/share/plasma/look-and-feel/org.sulbos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js ]] && pass "SulbOS layout package" || bad "SulbOS layout package missing"
[[ -f /usr/share/plasma/look-and-feel/org.sulbos.desktop.dark/contents/defaults && -f /usr/share/plasma/look-and-feel/org.sulbos.desktop/contents/previews/preview.png ]] && grep -qx "DefaultDarkLookAndFeel=org.sulbos.desktop.dark" /etc/xdg/kdeglobals && pass "Quick Settings offers SulbOS light and dark" || bad "Quick Settings still offers KDE Breeze themes"
grep -qx "Icon=systemsettings" /usr/share/applications/systemsettings.desktop && [[ ! -e /usr/share/icons/SulbOS/apps/scalable/preferences-system.svg ]] && pass "Settings pages keep their own icons" || bad "Settings pages may all show the Settings icon"
grep -q "^ColorScheme=SulbOSLight" /etc/xdg/kdeglobals && pass "default colour scheme" || bad "default colour scheme not set"
grep -q '^theme=__aurorae__svg__sulbos-light' /etc/xdg/kwinrc && pass "default window frame" || bad "default window frame not set"

echo "== Dell Latitude 3390 2-in-1 needs (docs/RESEARCH_NOTES.md R-10) =="
ls -d /usr/lib/firmware/ath10k/QCA6174* >/dev/null 2>&1 && pass "Qualcomm QCA6174 Wi-Fi firmware" || bad "Qualcomm QCA6174 Wi-Fi firmware missing"
ls /usr/lib/firmware/iwlwifi-8265* >/dev/null 2>&1 && pass "Intel 8265 Wi-Fi firmware (other 3390 option)" || echo "NOTE Intel 8265 Wi-Fi firmware not found"
rpm -qa | grep -qE '^(libva-)?intel-media-driver' && pass "Intel video decoding (intel-media-driver)" || bad "intel-media-driver missing (HD/UHD 620 video decoding)"
rpm -q iio-sensor-proxy >/dev/null 2>&1 && pass "rotation sensor service (iio-sensor-proxy)" || bad "iio-sensor-proxy missing (auto rotation)"
rpm -q libwacom >/dev/null 2>&1 && pass "pen and touch data (libwacom)" || echo "NOTE libwacom not installed"
rpm -qa | grep -qiE '^(plasma-keyboard|maliit-keyboard)' && pass "on-screen keyboard package" || echo "NOTE no on-screen keyboard package found"

echo "== Dual boot and Wi-Fi (D-039) =="
[[ -x /usr/libexec/sulbos-boot-menu ]] && [[ $(systemctl is-enabled sulbos-boot-menu.service 2>/dev/null) == enabled ]] && pass "start menu service enabled" || bad "start menu service missing or not enabled"
grep -q 'wifi.powersave = 2' /usr/lib/NetworkManager/conf.d/zz-sulbos-wifi-powersave.conf && pass "Wi-Fi power saving off (K-21)" || bad "Wi-Fi power saving setting missing"

echo "INSPECT DONE"
exit $fail
INNER
