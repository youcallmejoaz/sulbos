#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
# Unit tests for tools/hw-audit.sh helpers. No hardware needed.
# Run: bash tests/tools/test_hw_audit.sh

set -u
set -o pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../../tools/hw-audit.sh
. "$here/../../tools/hw-audit.sh"

fails=0
checks=0

expect_eq() {
	local label=$1 got=$2 want=$3
	checks=$((checks + 1))
	if [[ $got == "$want" ]]; then
		printf 'ok   %s\n' "$label"
	else
		printf 'FAIL %s\n  got:  %q\n  want: %q\n' "$label" "$got" "$want"
		fails=$((fails + 1))
	fi
}

expect_true() {
	local label=$1
	shift
	checks=$((checks + 1))
	if "$@"; then
		printf 'ok   %s\n' "$label"
	else
		printf 'FAIL %s (command returned false)\n' "$label"
		fails=$((fails + 1))
	fi
}

expect_false() {
	local label=$1
	shift
	checks=$((checks + 1))
	if "$@"; then
		printf 'FAIL %s (command returned true)\n' "$label"
		fails=$((fails + 1))
	else
		printf 'ok   %s\n' "$label"
	fi
}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# --- sanitize -------------------------------------------------------------
expect_eq "MAC address hidden" \
	"$(printf 'wlp1s0: authenticate with 3c:a0:67:12:ab:cd\n' | sanitize)" \
	"wlp1s0: authenticate with XX:XX:XX:XX:XX:XX"
expect_eq "UUID hidden" \
	"$(printf 'mounted 1b4e28ba-2fa1-11d2-883f-0016d3cca427 ok\n' | sanitize)" \
	"mounted <uuid> ok"
expect_eq "SSID in single quotes hidden" \
	"$(printf "connecting to SSID 'My Home Wifi' now\n" | sanitize)" \
	"connecting to SSID '<hidden>' now"
expect_eq "Serial Number hidden" \
	"$(printf '\tSerial Number: 1234ABCD\n' | sanitize)" \
	"$(printf '\tSerial Number: <hidden>')"
expect_eq "Serial bus controller kept" \
	"$(printf '00:15.0 Serial bus controller [0c80]: Intel\n' | sanitize)" \
	"00:15.0 Serial bus controller [0c80]: Intel"
expect_eq "Uniq line hidden" \
	"$(printf 'U: Uniq=00:11:22:33:44:55\n' | sanitize)" \
	"U: Uniq=<hidden>"
expect_eq "PipeWire cookie hidden" \
	"$(printf "PipeWire 'pipewire-0' [1.4.9, liveuser@localhost-live, cookie:1234567]\n" | sanitize)" \
	"PipeWire 'pipewire-0' [1.4.9, liveuser@localhost-live, cookie:<hidden>]"
expect_eq "IPv4 hidden in journal lines" \
	"$(printf 'dhcp4 address 192.168.1.23 lease\n' | sanitize_net)" \
	"dhcp4 address <ip> lease"

# --- tablet-mode switch detection from /proc/bus/input/devices -------------
cat >"$tmp/devices" <<'EOF'
I: Bus=0019 Vendor=0000 Product=0005 Version=0000
N: Name="Lid Switch"
P: Phys=PNP0C0D/button/input0
B: PROP=0
B: EV=21
B: SW=1

I: Bus=0019 Vendor=0000 Product=0000 Version=0000
N: Name="Intel Virtual Switches"
P: Phys=
B: PROP=0
B: EV=21
B: SW=22

I: Bus=0019 Vendor=0000 Product=0000 Version=0000
N: Name="Intel HID switches"
B: EV=21
B: SW=2

I: Bus=0019 Vendor=0000 Product=0000 Version=0000
N: Name="Odd multi word"
B: EV=21
B: SW=2 0

I: Bus=0011 Vendor=0001 Product=0001 Version=ab83
N: Name="AT Translated Set 2 keyboard"
B: EV=120013
EOF
expect_eq "switch devices with SW_TABLET_MODE" \
	"$(tablet_switch_devices "$tmp/devices" | paste -sd ';' -)" \
	"Intel Virtual Switches;Intel HID switches"

# --- wpctl status parsing: Audio part only -------------------------------
cat >"$tmp/wpctl" <<'EOF'
PipeWire 'pipewire-0' [1.4.9, liveuser@localhost-live, cookie:1]
 └─ Clients:
        33. pipewire                            [1.4.9, liveuser@localhost-live, pid:1]

Audio
 ├─ Devices:
 │      44. Built-in Audio                      [alsa]
 │
 ├─ Sinks:
 │  *   50. Built-in Audio Analog Stereo        [vol: 0.40]
 │
 ├─ Sources:
 │  *   51. Built-in Audio Analog Stereo        [vol: 1.00]
 │
 ├─ Filters:
 │
 └─ Streams:

Video
 ├─ Devices:
 │      60. Integrated_Webcam_HD                [v4l2]
 │
 ├─ Sinks:
 │
 ├─ Sources:
 │  *   61. Integrated_Webcam_HD (V4L2)
 │
 └─ Streams:

Settings
 └─ Default Configured Devices:
EOF
expect_eq "wpctl sinks" "$(wp_list "Sinks:" <"$tmp/wpctl" | paste -sd ';' -)" "Built-in Audio Analog Stereo"
expect_eq "wpctl sources exclude the camera" "$(wp_list "Sources:" <"$tmp/wpctl" | paste -sd ';' -)" "Built-in Audio Analog Stereo"

# --- monitor-sensor output parsing ----------------------------------------
cat >"$tmp/sensor" <<'EOF'
    Waiting for iio-sensor-proxy to appear
+++ iio-sensor-proxy appeared
=== Has accelerometer (orientation: normal, tilt: vertical)
=== No ambient light sensor
    Accelerometer orientation changed: left-up
    Accelerometer orientation changed: bottom-up
    Accelerometer orientation changed: right-up
    Accelerometer orientation changed: normal
EOF
expect_eq "orientations seen" "$(orientations_in "$tmp/sensor")" "normal,left-up,bottom-up,right-up"

# --- small helpers ---------------------------------------------------------
expect_eq "chassis 31 is Convertible" "$(chassis_name 31)" "Convertible"
expect_eq "markdown cell escapes pipes" "$(md_cell 'a|b')" 'a\|b'
expect_eq "trim" "$(trim '  hello world  ')" "hello world"

# --- write-location safety -------------------------------------------------
IS_LIVE=0
shm_types=$(findmnt -n -o FSTYPE --target /dev/shm 2>/dev/null | sort -u | paste -sd ',' -)
if [[ $shm_types == "tmpfs" ]]; then
	expect_true "tmpfs folder is a safe place" safe_write_dir /dev/shm
else
	printf 'skip tmpfs check (/dev/shm is %s here)\n' "${shm_types:-unknown}"
fi
expect_true "RAM-backed source is safe" safe_source /dev/shm tmpfs tmpfs
expect_false "overlay outside a live session is refused" safe_source / overlay overlay
expect_false "unknown non-device source is refused" safe_source / server:/export nfs4
expect_false "missing folder is refused" safe_write_dir "$tmp/does-not-exist"
root_fs=$(findmnt -n -o FSTYPE --target / 2>/dev/null)
if [[ $root_fs != "tmpfs" ]]; then
	expect_false "non-RAM root folder is refused outside a live session" safe_write_dir /
fi

# K-17: device matching on real lspci output from the Dell Latitude 3390 2-in-1 (Phase 0).
RAW_DIR=$(mktemp -d)
cp "$here/fixtures/lspci-latitude-3390-2in1.txt" "$RAW_DIR/lspci.txt"
expect_eq "graphics block is only the Intel GPU" "$(lspci_blocks '\[030[02]\]|\[0380\]' | grep -c '^[0-9a-f]')" "1"
expect_true "graphics block is UHD 620" grep -q 'UHD Graphics 620' <(lspci_blocks '\[030[02]\]|\[0380\]')
expect_eq "no RAID controller on the Dell" "$(lspci_blocks '\[0104\]' | grep -c '^[0-9a-f]')" "0"
expect_true "SATA controller found in AHCI mode" grep -q 'AHCI mode' <(lspci_blocks '\[010[1468]\]')
expect_eq "network block is only the Wi-Fi card" "$(lspci_blocks '\[0280\]' | grep -c '^[0-9a-f]')" "1"
rm -rf "$RAW_DIR"

printf '\n%s checks, %s failed\n' "$checks" "$fails"
[[ $fails -eq 0 ]]
