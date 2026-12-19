#!/bin/bash
# VM boot test (spec section 12, gate 4). Runs in CI as root, with KVM.
# Installs the SulbOS image to a test disk with bootc, boots it in QEMU, logs in over SSH
# and checks that the desktop and our health checks come up.
# Usage: sudo tests/vm/vm-boot-test.sh IMAGE OUTDIR
set -euo pipefail

image=${1:?usage: vm-boot-test.sh IMAGE OUTDIR}
out=${2:?usage: vm-boot-test.sh IMAGE OUTDIR}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
test_image=localhost/sulbos-vmtest:ci
ssh_port=2222
mkdir -p "$out"
work=$(mktemp -d -p "$PWD" vmtest.XXXXXX)

log() { printf '\n== %s ==\n' "$*"; }

log "Test image (adds sshd, never published)"
podman build --build-arg "SULBOS_IMAGE=${image}" -t "$test_image" -f "$here/Containerfile.test" "$here"

log "Install to a disk file with the image's own bootc (like a real install)"
ssh-keygen -q -t ed25519 -N '' -f "$work/id"
"$here/make-disk.sh" "$test_image" "$test_image" "$work/id.pub" "$work/disk.raw"
disk=$work/disk.raw
# The test image is no longer needed; free space for the VM.
podman rmi -f "$test_image" >/dev/null 2>&1 || true

log "Boot in QEMU"
qemu-system-x86_64 \
	-enable-kvm -cpu host -smp 4 -m 6144 \
	-drive "file=$disk,if=virtio,format=raw" \
	-netdev "user,id=n0,hostfwd=tcp:127.0.0.1:${ssh_port}-:22" -device virtio-net-pci,netdev=n0 \
	-vga virtio -display none \
	-serial "file:$out/serial.log" \
	-monitor "unix:$work/monitor.sock,server,nowait" \
	-pidfile "$work/qemu.pid" -daemonize

cleanup() {
	if [[ -f $work/qemu.pid ]]; then kill "$(cat "$work/qemu.pid")" 2>/dev/null || true; fi
	rm -rf "$work"
}
trap cleanup EXIT

ssh_vm() {
	# Hard limits so a VM that restarts mid-command can never hang the test.
	timeout 600 ssh -q -i "$work/id" -p "$ssh_port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
		-o ConnectTimeout=5 -o ServerAliveInterval=10 -o ServerAliveCountMax=3 -o BatchMode=yes root@127.0.0.1 "$@"
}

log "Wait for SSH (up to 10 minutes)"
for _ in $(seq 1 120); do
	if ssh_vm true 2>/dev/null; then break; fi
	sleep 5
done
ssh_vm true || { echo "FAIL VM did not come up"; tail -n 80 "$out/serial.log" || true; exit 1; }
echo "PASS VM is up"

log "Wait for boot to finish"
ssh_vm 'systemctl is-system-running --wait' || true

fail=0
check() { # check "label" command...
	local label=$1; shift
	if ssh_vm "$@"; then echo "PASS $label"; else echo "FAIL $label"; fail=1; fi
}

log "Checks"
check "display manager running" 'systemctl is-active display-manager.service'
check "NetworkManager running" 'systemctl is-active NetworkManager.service'
check "graphical target reached" 'systemctl is-active graphical.target'
# shellcheck disable=SC2016 # expands inside the VM, on purpose
check "OS updater timers masked" '[ "$(systemctl is-enabled rpm-ostreed-automatic.timer)" = masked ]'
check "Brave runs" 'brave-browser --version'
# A real page load as a normal user, with Brave's sandbox on (--version alone does not start
# the page renderer, so it cannot catch a browser that opens but loads nothing).
printf '<title>sulbos</title><p>sulbos-page-ok</p>\n' | ssh_vm 'cat >/tmp/brave-test.html && chmod 644 /tmp/brave-test.html' || true
check "Brave loads a web page" 'cd /tmp && { timeout 120 python3 -m http.server 8765 --bind 127.0.0.1 -d /tmp >/dev/null 2>&1 & } && sleep 2 && timeout 90 runuser -l sulbostest -c "brave-browser --headless=new --disable-gpu --dump-dom http://127.0.0.1:8765/brave-test.html" 2>/tmp/brave-err.txt | grep -q sulbos-page-ok || { echo "-- Brave said:"; tail -n 25 /tmp/brave-err.txt; false; }'
ssh_vm 'echo "-- font settings and qtpaths (Brave warnings on the Dell):"; ls -l /etc/fonts/fonts.conf /usr/share/fontconfig/conf.default 2>&1 | head -n 3; runuser -l sulbostest -c "fc-match sans-serif" 2>&1; command -v qtpaths qtpaths6 2>&1; ls /usr/lib64/qt6/bin/qtpaths* 2>&1' || true
ssh_vm 'echo "-- Brave and an https site (for review):"; timeout 90 runuser -l sulbostest -c "brave-browser --headless=new --disable-gpu --dump-dom https://example.com" 2>&1 | grep -E "Example Domain|ERR_|error" | head -n 5; ls -l /usr/lib/brave.com/brave/chrome-sandbox; sysctl kernel.unprivileged_userns_clone user.max_user_namespaces 2>/dev/null' || true
check "start menu shown at every start (D-039)" 'grep -q "^set timeout=5" /boot/grub2/custom.cfg'
ssh_vm 'echo "-- start menu service"; journalctl -b -u sulbos-boot-menu.service --no-pager | tail -n 15; findmnt -no OPTIONS /boot' || true
check "Wi-Fi power saving off (K-21)" 'NetworkManager --print-config 2>/dev/null | grep -Eq "wifi.powersave ?= ?2"'

# Software Update only accepts SulbOS-signed images (D-023): check with the real
# published image and with an unsigned one, using the settings shipped in the image.
signed_ref=${SIGNED_REF:-ghcr.io/youcallmejoaz/sulbos:testing}
unsigned_ref=${UNSIGNED_REF:-ghcr.io/youcallmejoaz/image-template:latest}
verify_in_vm() { # ref -> 0 if signature accepted
	ssh_vm ". /etc/sulbos/update.conf; d=\$(skopeo inspect --no-tags --format '{{.Digest}}' docker://$1) || exit 3; r=${1%:*}@\$d; cosign verify --certificate-identity \"\$IDENTITY\" --certificate-oidc-issuer \"\$ISSUER\" \$r >/dev/null 2>&1 || cosign verify --new-bundle-format=false --certificate-identity \"\$IDENTITY\" --certificate-oidc-issuer \"\$ISSUER\" \$r >/dev/null 2>&1"
}
if verify_in_vm "$signed_ref"; then echo "PASS signed SulbOS image accepted"; else echo "FAIL signed SulbOS image not accepted"; fail=1; fi
rc=0
verify_in_vm "$unsigned_ref" || rc=$?
case $rc in
0) echo "FAIL unsigned image accepted"; fail=1 ;;
3) echo "FAIL unsigned test image not reachable, check UNSIGNED_REF"; fail=1 ;;
*) echo "PASS unsigned image refused" ;;
esac

# Our greenboot health check must have run and passed.
ssh_vm 'journalctl -b --no-pager -o cat 2>/dev/null | grep "SulbOS health" || true' | tee "$out/health.log"
if grep -q 'FAIL' "$out/health.log"; then
	echo "FAIL SulbOS health check reported a failure"; fail=1
elif grep -q 'PASS display-manager' "$out/health.log"; then
	echo "PASS SulbOS health check ran and passed"
else
	echo "FAIL SulbOS health check did not run (or its output is not readable)"; fail=1
fi

log "Records for review"
ssh_vm 'systemctl --failed --no-pager --no-legend' | tee "$out/failed-units.txt" || true
ssh_vm 'systemctl list-units "greenboot*" --all --no-pager' | tee "$out/greenboot-units.txt" || true
ssh_vm 'bootc status 2>&1 || rpm-ostree status 2>&1' >"$out/bootc-status.txt" || true
ssh_vm 'journalctl -b -p err --no-pager' >"$out/journal-errors.txt" 2>&1 || true
ssh_vm 'journalctl -b --no-pager' >"$out/journal.txt" 2>&1 || true
echo "-- login manager files (for the test autologin setup):"
# shellcheck disable=SC2016 # expands inside the VM, on purpose
ssh_vm 'systemctl cat display-manager.service 2>/dev/null | grep -E "^(# /|ExecStart)"; rpm -qf "$(readlink -f /etc/systemd/system/display-manager.service)" 2>/dev/null; for p in $(rpm -qa | grep -iE "plasma-?login|kde-settings-plasmalogin"); do echo "[$p]"; rpm -ql "$p" | grep -E "/etc/|\.conf|/usr/lib/plasmalogin|/usr/share/plasmalogin" | head -n 30; done; for f in /etc/plasmalogin.conf /usr/lib/plasmalogin.conf.d/* /etc/plasmalogin.conf.d/*; do [ -f "$f" ] && { echo "== $f"; head -n 40 "$f"; }; done' 2>&1 | head -n 120 || true
echo "-- journal errors this boot: $(grep -vc '^--' "$out/journal-errors.txt" || true) lines, grouped by program:"
grep -v '^--' "$out/journal-errors.txt" | awk '{print $5}' | sed 's/\[.*//; s/:$//' | sort | uniq -c | sort -rn | head -n 25 || true

log "Screenshot of the login screen"
sleep 20
python3 - "$work/monitor.sock" "$out/login-screen.ppm" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX)
s.connect(sys.argv[1])
time.sleep(0.5)
s.sendall(("screendump %s\n" % sys.argv[2]).encode())
time.sleep(3)
s.close()
PY
if command -v convert >/dev/null && [[ -f $out/login-screen.ppm ]]; then
	convert "$out/login-screen.ppm" "$out/login-screen.png" && rm -f "$out/login-screen.ppm"
fi

if ((fail)); then
	echo "VM boot test: FAIL"
	exit 1
fi
echo "VM boot test: PASS"
