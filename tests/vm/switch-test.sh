#!/bin/bash
# shellcheck disable=SC2016 # commands in single quotes run inside the VM
# Install-path test (Phase 3, D-029). Runs in CI as root, with KVM.
# 1. Install stock Fedora Kinoite 45 on the real install layout (separate /boot, Btrfs root)
#    and boot it, with an account and a file in it, like Joel's PC after the Fedora installer.
# 2. Run the one command Joel will run: bootc switch to the published SulbOS image.
# 3. Restart and check: SulbOS is running, the health check passed, the account and the file
#    survived, the desktop login is up, and "bootc rollback" would return to Kinoite.
# Usage: sudo tests/vm/switch-test.sh SULBOS_REF OUTDIR [KINOITE_IMAGE]
set -euo pipefail

target=${1:?usage: switch-test.sh SULBOS_REF OUTDIR [KINOITE_IMAGE]}
out=${2:?usage: switch-test.sh SULBOS_REF OUTDIR [KINOITE_IMAGE]}
kinoite=${3:-quay.io/fedora/fedora-kinoite:45}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ssh_port=2224
mkdir -p "$out"
work=$(mktemp -d -p "$PWD" switchtest.XXXXXX)
fail=0

cleanup() {
	if [[ -f $work/qemu.pid ]]; then kill "$(cat "$work/qemu.pid")" 2>/dev/null || true; fi
	rm -rf "$work"
}
trap cleanup EXIT

ssh_vm() {
	timeout 1800 ssh -q -i "$work/id" -p "$ssh_port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
		-o ConnectTimeout=5 -o ServerAliveInterval=10 -o ServerAliveCountMax=3 -o BatchMode=yes root@127.0.0.1 "$@"
}
wait_up() {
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
	tail -n 80 "$out/switch-serial.log" || true
	exit 1
}
check() { # label command...
	local label=$1
	shift
	if "$@"; then echo "PASS $label"; else echo "FAIL $label"; fail=1; fi
}

echo "== Stock Fedora Kinoite: build test copy, install, boot"
podman build -q --pull=newer --build-arg "KINOITE_IMAGE=$kinoite" -t localhost/kinoite-ci -f "$here/Containerfile.kinoite" "$here"
podman run --rm localhost/kinoite-ci cat /usr/lib/os-release | grep -E '^(NAME|VERSION)=' || true
ssh-keygen -q -t ed25519 -N '' -f "$work/id"
"$here/make-disk.sh" localhost/kinoite-ci "$kinoite" "$work/id.pub" "$work/disk.raw"

qemu-system-x86_64 \
	-enable-kvm -cpu host -smp 4 -m 6144 \
	-drive "file=$work/disk.raw,if=virtio,format=raw" \
	-netdev "user,id=n0,hostfwd=tcp:127.0.0.1:${ssh_port}-:22" -device virtio-net-pci,netdev=n0 \
	-vga virtio -display none \
	-serial "file:$out/switch-serial.log" \
	-pidfile "$work/qemu.pid" -daemonize

wait_up 600 || { echo "FAIL Kinoite did not boot"; tail -n 80 "$out/switch-serial.log"; exit 1; }
ssh_vm 'systemctl is-system-running --wait' >/dev/null 2>&1 || true
ssh_vm '. /etc/os-release; echo "Booted: $PRETTY_NAME"; bootc status 2>&1 | head -n 20'
# Joel's account and a file of his, made before the switch.
ssh_vm 'useradd -m -c "Test Person" person && echo "made on Kinoite" > /var/home/person/keep-me.txt && chown person: /var/home/person/keep-me.txt'
ssh_vm 'hostnamectl set-hostname joel-dell-test'
ssh_vm 'echo "-- failed services on stock Kinoite"; systemctl --failed --no-pager' || true
# Services that already fail on stock Kinoite in this VM (mcelog fails in QEMU) are not SulbOS's doing.
ssh_vm 'systemctl --failed --no-legend --plain | cut -d" " -f1 | sort' >"$work/failed-before" || true
# The test copy enables SSH in its image defaults, which a switch replaces with SulbOS's.
# A second, local "wants" link is Joel-style local setting, which the switch keeps.
ssh_vm 'systemctl add-wants graphical.target sshd.service && ls -l /etc/systemd/system/graphical.target.wants/'

echo "== The switch Joel will run"
ssh_vm "bootc switch $target" 2>&1 | tail -n 15 || { echo "FAIL bootc switch"; exit 1; }
restart_vm

echo "== After the switch"
ssh_vm 'bootc status 2>&1 | head -n 30' || true
check "SulbOS is the running system" ssh_vm 'grep -q "^NAME=\"\?SulbOS\|sulbos" /usr/lib/os-release || test -x /usr/libexec/sulbos-update-helper'
check "booted image is the SulbOS image" ssh_vm "bootc status --json | grep -q '$target'"
check "health check passed (greenboot)" ssh_vm 'systemctl is-active greenboot-healthcheck.service >/dev/null || journalctl -b -u greenboot-healthcheck.service --no-pager | grep -qi "health check.*\(pass\|succeed\)"'
check "account kept" ssh_vm 'id person >/dev/null'
check "file in the home folder kept" ssh_vm 'grep -q "made on Kinoite" /var/home/person/keep-me.txt'
check "computer name kept" ssh_vm 'test "$(hostname)" = joel-dell-test'
check "login screen running" ssh_vm 'systemctl is-active display-manager.service >/dev/null'
ssh_vm 'systemctl --failed --no-legend --plain | cut -d" " -f1 | sort' >"$work/failed-after" || true
new_failed=$(comm -13 "$work/failed-before" "$work/failed-after")
check "no new failed services (stock Kinoite already had: $(paste -sd ' ' "$work/failed-before"))" test -z "$new_failed"
[[ -z $new_failed ]] || echo "New failed services: $new_failed"
check "Kinoite kept as the previous version (one-step rollback)" ssh_vm 'bootc status --json | grep -q "rollback" && bootc status 2>&1 | grep -qi kinoite'
ssh_vm 'systemctl --failed --no-pager; for u in $(systemctl --failed --no-legend --plain | cut -d" " -f1); do echo "-- $u"; systemctl cat "$u" 2>&1 | head -n 30; journalctl -b -u "$u" --no-pager | tail -n 20; done; ls -l /dev/mcelog 2>&1; journalctl -b -p err --no-pager | tail -n 30' || true
echo "-- same check on stock Kinoite is in the first boot log above"


if ((fail)); then echo "Install-path test: FAIL"; exit 1; fi
echo "Install-path test: PASS"
