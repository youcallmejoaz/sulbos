#!/bin/bash
# Make a test disk with the same layout a real install uses:
# BIOS boot, EFI system partition, a separate /boot (ext4) and a Btrfs root.
# Then install the image onto it with the image's own "bootc install to-filesystem".
# (Without a separate /boot, ostree cannot finalize staged updates on Btrfs:
#  "Remounting /boot read-write: Invalid argument". See KNOWN_ISSUES.md.)
# Usage (root): make-disk.sh IMAGE TARGET_IMGREF SSH_PUBKEY_FILE DISK_FILE
set -euo pipefail

image=${1:?usage}
target_ref=${2:?usage}
pubkey=${3:?usage}
disk=${4:?usage}

truncate -s 30G "$disk"
loop=$(losetup --find --show --partscan "$disk")
mnt=$(mktemp -d)
cleanup() {
	umount -R "$mnt" 2>/dev/null || true
	losetup -d "$loop" 2>/dev/null || true
	rmdir "$mnt" 2>/dev/null || true
}
trap cleanup EXIT

sgdisk --zap-all "$loop" >/dev/null
sgdisk -n1:0:+1M -t1:EF02 -c1:BIOS-BOOT \
	-n2:0:+512M -t2:EF00 -c2:EFI-SYSTEM \
	-n3:0:+1G -t3:8300 -c3:boot \
	-n4:0:0 -t4:8300 -c4:root "$loop" >/dev/null
partprobe "$loop" || true
udevadm settle || true

mkfs.vfat -n EFI "${loop}p2" >/dev/null
mkfs.ext4 -q -L boot "${loop}p3"
mkfs.btrfs -q -f -L root "${loop}p4"

mount "${loop}p4" "$mnt"
mkdir -p "$mnt/boot"
mount "${loop}p3" "$mnt/boot"
mkdir -p "$mnt/boot/efi"
mount "${loop}p2" "$mnt/boot/efi"

podman run --rm --privileged --pid=host --security-opt label=type:unconfined_t \
	-v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "$mnt:/target" \
	-v "$pubkey:/ci-key.pub:ro" \
	"$image" \
	bootc install to-filesystem --generic-image --skip-fetch-check \
	--target-imgref "$target_ref" \
	--karg console=tty0 --karg console=ttyS0,115200 \
	--root-ssh-authorized-keys /ci-key.pub /target
sync
