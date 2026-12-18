#!/bin/bash
# VM boot test (spec section 12, gate 4). Runs in CI as root, with KVM.
# Builds a test-only disk from the SulbOS image, boots it in QEMU, logs in over SSH
# and checks that the desktop and our health checks come up.
# Usage: sudo tests/vm/vm-boot-test.sh IMAGE OUTDIR
set -euo pipefail

image=${1:?usage: vm-boot-test.sh IMAGE OUTDIR}
out=${2:?usage: vm-boot-test.sh IMAGE OUTDIR}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
bib_image=${BIB_IMAGE:-quay.io/centos-bootc/bootc-image-builder:latest}
test_image=localhost/sulbos-vmtest:ci
ssh_port=2222
mkdir -p "$out"
work=$(mktemp -d -p "$PWD" vmtest.XXXXXX)

log() { printf '\n== %s ==\n' "$*"; }

log "Test image (adds sshd, never published)"
podman build --build-arg "SULBOS_IMAGE=${image}" -t "$test_image" -f "$here/Containerfile.test" "$here"

log "Disk config with a throwaway test user"
ssh-keygen -q -t ed25519 -N '' -f "$work/id"
cat >"$work/config.toml" <<TOML
[[customizations.user]]
name = "sulbostest"
key = "$(cat "$work/id.pub")"
groups = ["wheel"]

[[customizations.filesystem]]
mountpoint = "/"
minsize = "20 GiB"
TOML

log "Build qcow2 with bootc-image-builder"
mkdir -p "$work/output"
podman run --rm --privileged --pull=newer --net=host \
	--security-opt label=type:unconfined_t \
	-v "$work/config.toml:/config.toml:ro" \
	-v "$work/output:/output" \
	-v /var/lib/containers/storage:/var/lib/containers/storage \
	"$bib_image" --type qcow2 --rootfs btrfs --use-librepo=True "$test_image"
disk=$(find "$work/output" -name '*.qcow2' | head -n1)
[[ -n $disk ]] || { echo "FAIL no qcow2 produced"; exit 1; }
# The test image is no longer needed; free space for the VM.
podman rmi -f "$test_image" >/dev/null 2>&1 || true

log "Boot in QEMU"
qemu-system-x86_64 \
	-enable-kvm -cpu host -smp 4 -m 6144 \
	-drive "file=$disk,if=virtio,format=qcow2" \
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
	ssh -q -i "$work/id" -p "$ssh_port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
		-o ConnectTimeout=5 -o BatchMode=yes sulbostest@127.0.0.1 "$@"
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
ssh_vm 'sudo -n true' 2>/dev/null || echo "NOTE no passwordless sudo for the test user, using unprivileged checks"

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
