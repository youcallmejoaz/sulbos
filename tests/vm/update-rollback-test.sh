#!/bin/bash
# Update and rollback test (spec section 12, gate 6). Runs in CI as root, with KVM.
# 1. Install version 1 from a local registry and boot it.
# 2. Update to version 2, restart, check.
# 3. Roll back with "bootc rollback" (what Restore Previous Version will run), restart, check version 1.
# 4. Update to a deliberately broken version 3, restart, and check that greenboot
#    rolls back by itself to a working version.
# Usage: sudo tests/vm/update-rollback-test.sh IMAGE OUTDIR
set -euo pipefail

image=${1:?usage: update-rollback-test.sh IMAGE OUTDIR}
out=${2:?usage: update-rollback-test.sh IMAGE OUTDIR}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
reg_host=localhost:5000
vm_ref=10.0.2.2:5000/sulbos:ci
ssh_port=2223
mkdir -p "$out"
work=$(mktemp -d -p "$PWD" updtest.XXXXXX)

log() { printf '\n== %s ==\n' "$*"; }

cleanup() {
	if [[ -f $work/qemu.pid ]]; then kill "$(cat "$work/qemu.pid")" 2>/dev/null || true; fi
	podman rm -f sulbos-ci-registry >/dev/null 2>&1 || true
	rm -rf "$work"
}
trap cleanup EXIT

build_push() { # version broken
	podman build -q --build-arg "FROM_IMAGE=${image}" --build-arg "VERSION=$1" --build-arg "BROKEN=$2" \
		-t "localhost/sulbos-update:v$1" -f "$here/Containerfile.update" "$here"
	podman push -q --tls-verify=false "localhost/sulbos-update:v$1" "docker://${reg_host}/sulbos:ci"
}

ssh_vm() {
	# Hard limits so a VM that restarts mid-command can never hang the test.
	timeout 600 ssh -q -i "$work/id" -p "$ssh_port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
		-o ConnectTimeout=5 -o ServerAliveInterval=10 -o ServerAliveCountMax=3 -o BatchMode=yes root@127.0.0.1 "$@"
}

wait_up() { # seconds
	local i
	for ((i = 0; i < $1; i += 5)); do
		if ssh_vm true 2>/dev/null; then return 0; fi
		sleep 5
	done
	return 1
}

boot_id() { ssh_vm 'cat /proc/sys/kernel/random/boot_id' 2>/dev/null || echo none; }

restart_vm() {
	local before
	before=$(boot_id)
	ssh_vm 'systemctl reboot' 2>/dev/null || true
	for _ in $(seq 1 120); do
		sleep 5
		if ssh_vm true 2>/dev/null && [[ $(boot_id) != "$before" ]]; then
			ssh_vm 'systemctl is-system-running --wait' >/dev/null 2>&1 || true
			return 0
		fi
	done
	echo "FAIL VM did not come back after restart"
	tail -n 60 "$out/update-serial.log" || true
	exit 1
}

diag() { # label
	echo "-- diagnostics: $1"
	ssh_vm 'bootc status 2>&1 | head -n 40; echo; ls /boot/loader/entries/ 2>&1; echo; grub2-editenv list 2>&1 | grep -viE "kernelopts" ; echo; journalctl --list-boots --no-pager; echo; systemctl status ostree-boot-complete.service --no-pager 2>&1 | head -n 12; echo; journalctl -b -1 -u ostree-finalize-staged.service --no-pager 2>&1 | tail -n 30; echo "-- last lines of previous boot"; journalctl -b -1 --no-pager -o short-monotonic 2>/dev/null | tail -n 40' 2>&1 || true
	echo "-- serial console around the restart"
	grep -aiE "finaliz|ostree|Reached target|reboot|shutdown|Stopping|watchdog|error|fail" "$out/update-serial.log" | tail -n 80 || true
}

screenshot() { # name: saves $out/<name>.png and prints it base64 between markers for review
	python3 - "$work/monitor.sock" "$out/$1.ppm" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX)
s.connect(sys.argv[1])
time.sleep(0.5)
# Wake the screen first: Plasma turns the display off when idle.
s.sendall(b"sendkey shift\n")
time.sleep(3)
s.sendall(("screendump %s\n" % sys.argv[2]).encode())
time.sleep(3)
s.close()
PY
	if [[ -f $out/$1.ppm ]] && command -v convert >/dev/null; then
		convert "$out/$1.ppm" -resize 1280x "$out/$1.png" && rm -f "$out/$1.ppm"
		echo "SCREENSHOT-BEGIN $1"
		base64 -w0 "$out/$1.png"
		echo
		echo "SCREENSHOT-END $1"
	fi
}

version() { ssh_vm 'cat /usr/share/sulbos-ci/version' 2>/dev/null || echo unknown; }

fail=0
ui_fail=0 # screenshot checks (gate 5) are reported separately so gate 6 still runs to the end

ui_diag() { # why the test user's desktop is missing
	echo "-- diagnostics: desktop session"
	# shellcheck disable=SC2016 # runs inside the VM
	ssh_vm 'id sulbostest; echo; systemctl status display-manager.service plasmalogin.service ci-testuser.service --no-pager 2>&1 | head -n 60; echo; loginctl list-sessions --no-pager; for s in $(loginctl list-sessions --no-legend | cut -c1-8); do loginctl show-session "$s" -p Name -p Type -p Class -p State -p Seat 2>/dev/null; echo; done; ls -l /dev/dri 2>&1; echo; grep -rs . /etc/plasmalogin.conf /etc/plasmalogin.conf.d/ /usr/lib/plasmalogin.conf.d/ 2>/dev/null | head -n 40; echo; ls /usr/share/wayland-sessions/; echo; ps -eo user,pid,args | grep -iE "kwin|plasma|login|greeter" | grep -v grep; echo "-- login manager journal"; journalctl -b -u plasmalogin.service -u display-manager.service --no-pager 2>&1 | tail -n 60; echo "-- desktop errors"; journalctl -b --no-pager 2>&1 | grep -iE "kwin|plasma|autologin|pam_|drm|virtio_gpu|coredump" | tail -n 60' 2>&1 || true
}

expect_version() { # want label
	local got
	got=$(version)
	if [[ $got == "$1" ]]; then echo "PASS $2 (version $got)"; else echo "FAIL $2 (version $got, wanted $1)"; fail=1; fi
}

log "Local registry"
podman run -d --rm --name sulbos-ci-registry -p 5000:5000 docker.io/library/registry:2 >/dev/null
sleep 3

log "Version 1: build, push, install"
build_push 1 0
ssh-keygen -q -t ed25519 -N '' -f "$work/id"
"$here/make-disk.sh" localhost/sulbos-update:v1 "$vm_ref" "$work/id.pub" "$work/disk.raw"

qemu-system-x86_64 \
	-enable-kvm -cpu host -smp 4 -m 6144 \
	-drive "file=$work/disk.raw,if=virtio,format=raw" \
	-netdev "user,id=n0,hostfwd=tcp:127.0.0.1:${ssh_port}-:22" -device virtio-net-pci,netdev=n0 \
	-vga virtio -display none \
	-serial "file:$out/update-serial.log" \
	-monitor "unix:$work/monitor.sock,server,nowait" \
	-pidfile "$work/qemu.pid" -daemonize

wait_up 600 || { echo "FAIL version 1 did not boot"; tail -n 60 "$out/update-serial.log"; exit 1; }
ssh_vm 'systemctl is-system-running --wait' >/dev/null 2>&1 || true
expect_version 1 "installed version boots"

helper() { # verb: run it the way Software Update does, print its JSON result
	ssh_vm "systemctl start sulbos-update@$1.service; cat /run/sulbos-update/state.json" || true
}

log "Update to version 2 through the Software Update helper"
build_push 2 0
helper check | tee "$work/check.json"
if grep -q 'Version: 45.20990101.2' "$work/check.json"; then echo "PASS update offered with its own version number"; else echo "FAIL update version number not shown"; fail=1; fi
if grep -q 'Test notes for version 2' "$work/check.json"; then echo "PASS What's New notes read before download"; else echo "FAIL What's New notes missing"; fail=1; fi

log "Software Update page with an update waiting (gate 5 screenshot)"
for _ in $(seq 1 60); do
	ssh_vm 'pgrep -u sulbostest -x plasmashell >/dev/null' && break
	sleep 5
done
if ssh_vm 'pgrep -u sulbostest -x plasmashell >/dev/null'; then echo "PASS test user reached the Plasma desktop"; else echo "FAIL Plasma desktop did not start for the test user"; ui_fail=1; ui_diag; fi
# The test user starts with KDE's Breeze look, like the Dell's account (ci-testuser-existing.conf),
# so the SulbOS look must arrive through settings migration 0001 at this first login.
for _ in $(seq 1 36); do
	ssh_vm 'grep -qx 0001 /var/home/sulbostest/.local/state/sulbos/migrations.applied 2>/dev/null' && break
	sleep 5
done
if ssh_vm 'grep -qx 0001 /var/home/sulbostest/.local/state/sulbos/migrations.applied && grep -q "plugin=org.sulbos.dock" /var/home/sulbostest/.config/plasma-org.kde.plasma.desktop-appletsrc && [ -d /var/home/sulbostest/.local/state/sulbos/backups/0001 ]'; then
	echo "PASS SulbOS look reached an existing Breeze user, old settings backed up"
else
	echo "FAIL SulbOS look did not reach an existing user"; ui_fail=1
fi
sleep 20
screenshot desktop
# Look review (K-16): after the migration the weather widget showed without its glass card.
# A second picture after the desktop shell restarts shows whether a fresh start draws it.
ssh_vm 'systemctl --user -M sulbostest@.host restart plasma-plasmashell.service' >/dev/null 2>&1 || true
sleep 20
screenshot desktop-after-shell-restart
ssh_vm 'echo "-- desktop widget settings"; grep -E "^\[Containments\]\[1\]\[Applets\]|^plugin=org.sulbos|UserBackgroundHints|immutability" /var/home/sulbostest/.config/plasma-org.kde.plasma.desktop-appletsrc | head -n 30' || true
if ssh_vm 'pgrep -u sulbostest -x plasma-welcome >/dev/null'; then echo "FAIL KDE Welcome Center opened by itself"; ui_fail=1; else echo "PASS no KDE Welcome Center window"; fi
echo "-- desktop shell messages (look review)"
# shellcheck disable=SC2016 # expands inside the test machine, on purpose
ssh_vm 'ls /usr/share/plasma/plasmoids/ | grep -i sulbos; journalctl -b --no-pager _UID="$(id -u sulbostest)" 2>/dev/null | grep -iE "sulbos|logomenu|qml|plasmoid|applet|welcome" | tail -n 40' || true
ssh_vm 'echo "-- menu bar and clock settings"; grep -A3 -E "^\[PlasmaViews\]\[Panel" /home/sulbostest/.config/plasmashellrc 2>/dev/null | head -n 20; grep -E "thickness|autoFontAndSize|fontSize|extraItems|showAllItems" /home/sulbostest/.config/plasma-org.kde.plasma.desktop-appletsrc /home/sulbostest/.config/plasmashellrc 2>/dev/null | head -n 20; echo "-- widgets placed"; grep -E "^\[Containments\]\[[0-9]+\](\[Applets\]\[[0-9]+\])?$|^plugin=" /home/sulbostest/.config/plasma-org.kde.plasma.desktop-appletsrc | paste - - | head -n 40' || true
ssh_vm 'if journalctl -b --no-pager 2>/dev/null | grep -q "ksplashqml\["; then echo "NOTE KDE splash screen ran"; else echo "NOTE no KDE splash screen ran"; fi' || true
ssh_vm 'echo "-- settings migrations for the test user"; cat /home/sulbostest/.local/state/sulbos/migrations.applied 2>&1; journalctl -M sulbostest@.host --user -b --no-pager 2>/dev/null | grep -i "sulbos-migrate" | tail -n 5' || true
ssh_vm 'systemd-run --machine=sulbostest@.host --user --unit=ci-kcm --collect kcmshell6 kcm_sulbos_update' || true
sleep 20
screenshot software-update
if ssh_vm 'pgrep -u sulbostest -f "kcmshell6 kcm_sulbos_update" >/dev/null'; then echo "PASS Software Update page opens"; else echo "FAIL Software Update page did not stay open"; ui_fail=1; fi
ssh_vm 'journalctl --user -M sulbostest@.host -u ci-kcm --no-pager 2>/dev/null | tail -n 30' || true
ssh_vm 'systemctl --user -M sulbostest@.host stop ci-kcm' >/dev/null 2>&1 || true
# Phase 4 look review: a Files window with the SulbOS frame, colours and fonts.
ssh_vm 'systemd-run --machine=sulbostest@.host --user --unit=ci-files --collect dolphin /usr/share' >/dev/null 2>&1 || true
sleep 15
screenshot files
ssh_vm 'systemctl --user -M sulbostest@.host stop ci-files' >/dev/null 2>&1 || true
# Settings window and the menu bar's SulbOS menu, for the look review.
ssh_vm 'systemd-run --machine=sulbostest@.host --user --unit=ci-settings --collect systemsettings' >/dev/null 2>&1 || true
sleep 15
screenshot settings
ssh_vm 'systemctl --user -M sulbostest@.host stop ci-settings' >/dev/null 2>&1 || true
ssh_vm 'systemctl --user -M sulbostest@.host stop ci-files' >/dev/null 2>&1 || true
# Lock screen (spec 7.8), then unlock by ending the lock for the next steps.
ssh_vm 'loginctl lock-sessions' >/dev/null 2>&1 || true
sleep 8
screenshot lockscreen
ssh_vm 'echo "-- lock screen messages"; journalctl -b --no-pager | grep -iE "kscreenlocker|greet|LockScreen" | tail -n 25; echo "-- lock screen settings"; cat /etc/xdg/kscreenlockerrc /home/sulbostest/.config/kscreenlockerrc 2>&1 | head -n 30' || true
if ssh_vm 'journalctl -b --no-pager | grep -q "Failed to load lockscreen QML"'; then echo "FAIL SulbOS lock screen did not load (plain fallback locker shown)"; ui_fail=1; else echo "PASS SulbOS lock screen loaded"; fi
ssh_vm 'loginctl unlock-sessions' >/dev/null 2>&1 || true
sleep 3
# Live wallpaper (D-037, optional): switch to it, check that it moves, switch back.
set_wallpaper() { # plugin
	ssh_vm "systemd-run --machine=sulbostest@.host --user --collect --wait --quiet gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript 'for (const d of desktops()) { d.wallpaperPlugin = \"$1\"; }'" || true
}
set_wallpaper org.sulbos.live
sleep 15
screenshot live-wallpaper
cp "$out/live-wallpaper.png" "$work/live-a.png" 2>/dev/null || true
sleep 5
screenshot live-wallpaper-later
if [[ -f $work/live-a.png && -f $out/live-wallpaper-later.png ]] && ! cmp -s "$work/live-a.png" "$out/live-wallpaper-later.png"; then
	echo "PASS live wallpaper moves"
else
	echo "NOTE live wallpaper did not change between two screenshots (look review)"
fi
set_wallpaper org.kde.image
sleep 3
# Tablet mode (K-19): force KWin into tablet mode and check that the built-in keyboard is
# switched off, then back to automatic and check that it is on again.
kwin_user() { ssh_vm "systemd-run --machine=sulbostest@.host --user --collect --wait --quiet --pipe $1" 2>/dev/null; }
at_keyboard_enabled() {
	local dev
	for dev in $(kwin_user "gdbus call --session --dest org.kde.KWin --object-path /org/kde/KWin/InputDevice --method org.freedesktop.DBus.Properties.Get org.kde.KWin.InputDeviceManager devicesSysNames" | grep -o "event[0-9]*"); do
		if grep -q "AT Translated" <<<"$(kwin_user "gdbus call --session --dest org.kde.KWin --object-path /org/kde/KWin/InputDevice/$dev --method org.freedesktop.DBus.Properties.Get org.kde.KWin.InputDevice name")"; then
			kwin_user "gdbus call --session --dest org.kde.KWin --object-path /org/kde/KWin/InputDevice/$dev --method org.freedesktop.DBus.Properties.Get org.kde.KWin.InputDevice enabled" | grep -o "true\|false"
			return
		fi
	done
	echo unknown
}
set_tablet_mode() { # on or auto
	# --notify: KWin watches this setting and switches at once.
	kwin_user "kwriteconfig6 --notify --file kwinrc --group Input --key TabletMode $1" >/dev/null
	sleep 4
}
set_tablet_mode on
state=$(at_keyboard_enabled)
if [[ $state == false ]]; then echo "PASS built-in keyboard off in tablet mode"; else echo "FAIL built-in keyboard in tablet mode: $state"; ui_fail=1; fi
set_tablet_mode auto
state=$(at_keyboard_enabled)
if [[ $state == true ]]; then echo "PASS built-in keyboard back on after tablet mode"; else echo "FAIL built-in keyboard after tablet mode: $state"; ui_fail=1; fi
ssh_vm 'journalctl -M sulbostest@.host --user -b --no-pager 2>/dev/null | grep -i "sulbos-tablet-input" | tail -n 5' || true
# Look previews on a work branch (SULBOS_PREVIEW=1): stop after the screenshots. Anything that
# can reach a PC still runs the full update and rollback test (main and the publish workflow).
if [[ ${SULBOS_PREVIEW:-} == 1 ]]; then
	echo "PREVIEW: screenshots taken; update and rollback steps skipped on this branch"
	if ((fail || ui_fail)); then echo "Preview: FAIL"; exit 1; fi
	echo "Preview: PASS"
	exit 0
fi

helper download | tee "$work/dl.json"
if grep -q '"ok": true' "$work/dl.json"; then echo "PASS helper downloaded the update"; else echo "FAIL helper download"; fail=1; fi
helper apply-at-restart
ssh_vm 'bootc status 2>&1 | head -n 30' || true
restart_vm
expect_version 2 "update applied after restart"
if ((fail)); then diag "after update restart"; echo "Update and rollback test: FAIL"; exit 1; fi
if ssh_vm 'systemctl is-active display-manager.service' >/dev/null; then
	echo "PASS desktop up after update"
else
	echo "FAIL desktop not up after update"
	fail=1
fi

log "Restore previous version (helper rollback)"
helper rollback
restart_vm
expect_version 1 "rollback restored the previous version"

log "Update to a deliberately broken version 3"
build_push 3 1
helper download >/dev/null
helper apply-at-restart >/dev/null
before_boots=$(ssh_vm 'journalctl --list-boots --no-pager | wc -l' || echo 0)
ssh_vm 'systemctl reboot' 2>/dev/null || true
# greenboot tries the broken version up to GREENBOOT_MAX_BOOT_ATTEMPTS times, then falls back.
recovered=0
seen_broken=0
for _ in $(seq 1 240); do
	sleep 5
	v=$(version)
	[[ $v == 3 ]] && seen_broken=1
	if [[ $v == 1 && $seen_broken == 1 ]]; then
		ssh_vm 'systemctl is-system-running --wait' >/dev/null 2>&1 || true
		recovered=1
		break
	fi
done
after_boots=$(ssh_vm 'journalctl --list-boots --no-pager | wc -l' || echo 0)
echo "boots before: $before_boots, after: $after_boots, broken version seen: $seen_broken"
if ((recovered)); then
	echo "PASS greenboot rolled the broken update back by itself"
else
	echo "FAIL no automatic rollback from the broken version (now: $(version))"
	fail=1
fi

log "Records for review"
ssh_vm 'bootc status' >"$out/update-bootc-status.txt" 2>&1 || true
ssh_vm 'journalctl --no-pager -o short-iso -u greenboot-healthcheck.service -u greenboot-set-rollback-trigger.service' >"$out/update-greenboot.txt" 2>&1 || true
ssh_vm 'journalctl --list-boots --no-pager' >"$out/update-boots.txt" 2>&1 || true

if ((ui_fail)); then echo "Screenshot checks (gate 5): FAIL"; fi
if ((fail || ui_fail)); then echo "Update and rollback test: FAIL"; exit 1; fi
echo "Update and rollback test: PASS"
