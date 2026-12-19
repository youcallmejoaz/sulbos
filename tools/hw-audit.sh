#!/usr/bin/env bash
# SulbOS Phase 0 hardware audit.
#
# Run this inside a Fedora KDE Plasma Desktop live session (started from USB).
# It checks the laptop's hardware and writes HARDWARE_REPORT.md.
#
# Safety promises (read before changing anything in this file):
#   * Read-only. It never writes to internal disks, never mounts, formats,
#     partitions or repairs anything, and never changes firmware or BIOS settings.
#   * It writes only to places in RAM (the live session's home folder, or
#     $XDG_RUNTIME_DIR on an installed system) or to a USB stick you pick.
#   * sudo is used only for specific read-only commands (dmidecode, libinput,
#     journalctl, smartctl) and, inside a live session only, for "dnf install"
#     of missing test tools, which also lands in RAM.
#   * Reports hold no serial numbers, MAC addresses, Wi-Fi names, IP addresses
#     or disk UUIDs, because the SulbOS repository is public.
#   * Running it again simply writes a fresh report.
#
# Usage:
#   bash hw-audit.sh                    guided audit with plain questions (default)
#   bash hw-audit.sh --quick            automatic checks only, no questions
#   bash hw-audit.sh --watch-flip 30    watch the tablet-mode signal for 30 seconds
#   bash hw-audit.sh --watch-rotation 30  watch the rotation sensor for 30 seconds
# Options:
#   --out DIR         where to save the report (must be RAM or a USB stick)
#   --no-install      never offer to download missing test tools
#   --install-tools   in quick mode, download missing tools without asking (live session only)
#   --help, --version

set -u
set -o pipefail

readonly SCRIPT_VERSION="1.0.0"
readonly REPORT_NAME="HARDWARE_REPORT.md"
readonly RAW_NAME="sulbos-hw-audit"
readonly INPUT_DEVICES="/proc/bus/input/devices"

MODE="full"
WATCH_SECONDS=30
ALLOW_INSTALL=1
AUTO_INSTALL=0
OUT_DIR_ARG=""
INTERACTIVE=0
IS_LIVE=0
SUDO_OK=0
ANSWER=""
OUT_DIR=""
RAW_DIR=""
SCRIPT_DIR=""
BG_PIDS=()
STARTED_AT=""

declare -A ST=()
declare -A DT=()
declare -A NM=()
ORDER=()
NOTES=()

# ---------------------------------------------------------------------------
# Small helpers
# ---------------------------------------------------------------------------

say() { printf '%s\n' "$*"; }
info() { printf '  %s\n' "$*"; }
line() { printf '%s\n' "------------------------------------------------------------"; }
have() { command -v "$1" >/dev/null 2>&1; }

sysval() {
	# Print the first line of a small file (for /sys and /proc values).
	local v=""
	if [[ -r $1 ]]; then
		IFS= read -r v <"$1" 2>/dev/null || true
	fi
	printf '%s' "$v"
}

trim() {
	local s=$1
	s="${s#"${s%%[![:space:]]*}"}"
	s="${s%"${s##*[![:space:]]}"}"
	printf '%s' "$s"
}

add_item() {
	ORDER+=("$1")
	NM[$1]=$2
	ST[$1]="UNKNOWN"
	DT[$1]="Not checked yet."
}

set_item() {
	ST[$1]=$2
	DT[$1]=$3
}

append_item() {
	# Add more detail to an item, keeping what is there.
	if [[ ${DT[$1]:-} == "Not checked yet." || -z ${DT[$1]:-} ]]; then
		DT[$1]=$2
	else
		DT[$1]="${DT[$1]} $2"
	fi
}

note() { NOTES+=("$1"); }

sanitize() {
	# Remove things that could identify the machine or the owner.
	sed -E \
		-e 's/([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}/XX:XX:XX:XX:XX:XX/g' \
		-e 's/[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}/<uuid>/g' \
		-e "s/(SSID|ssid)([ =:]+)'[^']*'/\\1\\2'<hidden>'/g" \
		-e 's/(SSID|ssid)([ =:]+)"[^"]*"/\1\2"<hidden>"/g' \
		-e 's/(Serial Number|Serial number|serial_number|SerialNumber|Serial)([:=][ ]*)[^ ,;]+/\1\2<hidden>/g' \
		-e 's/(Service Tag|Asset Tag|UUID)([:=][ ]*)[^ ,;]+/\1\2<hidden>/g' \
		-e 's/^U: Uniq=.*/U: Uniq=<hidden>/' \
		-e 's/cookie:[0-9]+/cookie:<hidden>/g'
}

sanitize_net() {
	# Stronger filter for journal lines: also hides IPv4 addresses.
	sanitize | sed -E 's/(^|[^0-9.])([0-9]{1,3}\.){3}[0-9]{1,3}([^0-9.]|$)/\1<ip>\3/g'
}

raw_save() {
	# raw_save NAME: read stdin, sanitize, save under the raw folder.
	if [[ -n $RAW_DIR && -d $RAW_DIR ]]; then
		sanitize >"$RAW_DIR/$1.txt"
	else
		cat >/dev/null
	fi
}

raw_path() { printf '%s/%s.txt' "$RAW_DIR" "$1"; }

ask() {
	# ask "question" "allowed letters": sets ANSWER. Non-interactive: "s".
	local question=$1 allowed=${2:-yns} reply="" letters
	if [[ $INTERACTIVE -ne 1 ]]; then
		ANSWER="s"
		return 0
	fi
	flush_input
	while true; do
		printf '\n%s ' "$question"
		if ! IFS= read -r reply; then
			ANSWER="s"
			return 0
		fi
		reply=$(trim "$reply")
		reply=${reply,,}
		reply=${reply:0:1}
		if [[ -n $reply && $allowed == *"$reply"* ]]; then
			ANSWER=$reply
			return 0
		fi
		letters=$(printf '%s' "$allowed" | sed 's/./& /g')
		printf 'Please type one of these letters, then press Enter: %s\n' "$letters"
	done
}

press_enter() {
	local _reply=""
	if [[ $INTERACTIVE -eq 1 ]]; then
		flush_input
		printf '\n%s ' "${1:-Press Enter to continue.}"
		IFS= read -r _reply || true
	fi
}

flush_input() {
	# Throw away keys typed while a test was running, so they do not end up
	# in the next answer.
	if [[ $INTERACTIVE -eq 1 ]] && have python3; then
		python3 -I -c 'import sys, termios; termios.tcflush(sys.stdin.fileno(), termios.TCIFLUSH)' 2>/dev/null || true
	fi
}

countdown() {
	local s=$1
	if [[ ! -t 1 ]]; then
		sleep "$s"
		return 0
	fi
	while ((s > 0)); do
		printf '\r  %3d seconds left   ' "$s"
		sleep 1
		s=$((s - 1))
	done
	printf '\r  Done.                \n'
}

lspci_blocks() {
	# Print lspci -nnk blocks whose first line matches a regex.
	local re=$1 file
	file=$(raw_path lspci)
	[[ -r $file ]] || return 0
	# The regex goes in through the environment, not awk -v: -v turns "\[" into "[" on
	# GNU Awk 5.4, which made every device match (K-17).
	HWA_RE=$re awk '
		BEGIN { re = ENVIRON["HWA_RE"] }
		/^[^ \t]/ { inblk = ($0 ~ re); if (inblk) print; next }
		inblk { print }
	' "$file"
}

# ---------------------------------------------------------------------------
# Safety checks: where are we, where may we write
# ---------------------------------------------------------------------------

detect_live() {
	IS_LIVE=0
	if grep -qw 'rd.live.image' /proc/cmdline 2>/dev/null; then
		IS_LIVE=1
	elif [[ -d /run/initramfs/live ]]; then
		IS_LIVE=1
	elif [[ "$(findmnt -n -o SOURCE / 2>/dev/null)" == "LiveOS_rootfs" ]]; then
		IS_LIVE=1
	fi
}

safe_write_dir() {
	# Succeeds only if DIR is in RAM (not backed by a block device) or on a
	# USB-attached disk. Internal disks (SATA, NVMe, eMMC, loop) are refused.
	# If several file systems are stacked on the same place, all must be safe.
	local dir=$1 rows src fstype
	[[ -d $dir ]] || return 1
	rows=$(findmnt -n -r -o SOURCE,FSTYPE --target "$dir" 2>/dev/null) || return 1
	[[ -n $rows ]] || return 1
	while read -r src fstype; do
		src=$(printf '%b' "$src")
		src=${src%%\[*}
		safe_source "$dir" "$src" "$fstype" || return 1
	done <<<"$rows"
	return 0
}

safe_source() {
	# safe_source DIR SOURCE FSTYPE: is this one mounted file system safe to write?
	local dir=$1 src=$2 fstype=$3 disk_rows row name type tran
	[[ -n $src ]] || return 1
	if [[ $src != /dev/* ]]; then
		case $fstype in
		tmpfs | ramfs) return 0 ;;
		overlay)
			# The live session's root is an overlay whose writable layer is in
			# RAM. Elsewhere (containers, installed systems) an overlay may sit
			# on a disk, so it is accepted only in a live session, and only when
			# its writable layer is on tmpfs.
			[[ $IS_LIVE -eq 1 ]] || return 1
			local opts upper upper_fs
			opts=$(findmnt -n -o OPTIONS --target "$dir" 2>/dev/null | head -n1)
			upper=$(tr ',' '\n' <<<"$opts" | sed -n 's/^upperdir=//p' | head -n1)
			if [[ -n $upper ]]; then
				upper_fs=$(findmnt -n -o FSTYPE --target "$upper" 2>/dev/null | head -n1)
				[[ $upper_fs == "tmpfs" ]] && return 0
				return 1
			fi
			[[ $src == "LiveOS_rootfs" ]] && return 0
			return 1
			;;
		*) return 1 ;;
		esac
	fi
	disk_rows=$(lsblk -nrso NAME,TYPE,TRAN "$src" 2>/dev/null) || return 1
	[[ -n $disk_rows ]] || return 1
	local found_disk=0
	while IFS= read -r row; do
		read -r name type tran <<<"$row"
		case $type in
		loop) return 1 ;;
		disk)
			found_disk=1
			[[ ${tran:-} == "usb" ]] || return 1
			;;
		esac
	done <<<"$disk_rows"
	[[ $found_disk -eq 1 ]]
}

ram_tmp_dir() {
	# Print a folder in RAM for short-lived test files, or nothing if none is safe.
	local d="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
	if [[ -d $d && -w $d ]] && safe_write_dir "$d"; then
		printf '%s' "$d"
	fi
}

choose_output_dir() {
	local fallback
	if [[ -n $OUT_DIR_ARG ]]; then
		if safe_write_dir "$OUT_DIR_ARG"; then
			OUT_DIR=$OUT_DIR_ARG
			return 0
		fi
		say "The folder $OUT_DIR_ARG is on an internal disk or does not exist."
		say "To keep the promise of never writing to internal disks, it will not be used."
	fi
	if [[ $IS_LIVE -eq 1 ]] && safe_write_dir "$HOME"; then
		OUT_DIR=$HOME
		return 0
	fi
	fallback="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
	if [[ -d $fallback ]] && safe_write_dir "$fallback"; then
		OUT_DIR="$fallback/sulbos-output"
		mkdir -p "$OUT_DIR" 2>/dev/null || true
		if [[ -d $OUT_DIR ]]; then
			if [[ $IS_LIVE -ne 1 ]]; then
				say "This does not look like a live session, so nothing will be saved on the internal disk."
			fi
			say "The report goes to memory at: $OUT_DIR"
			say "Copy it to a USB stick at the end, or it will be lost when you log out."
			return 0
		fi
	fi
	say "Could not find a safe place in memory to save the report. Stopping without changes."
	exit 1
}

prepare_raw_dir() {
	RAW_DIR="$OUT_DIR/$RAW_NAME"
	case $RAW_DIR in
	*/"$RAW_NAME") rm -rf -- "$RAW_DIR" ;;
	esac
	mkdir -p -- "$RAW_DIR" || {
		say "Could not create $RAW_DIR. Stopping."
		exit 1
	}
}

setup_sudo() {
	SUDO_OK=0
	if sudo -n true 2>/dev/null; then
		SUDO_OK=1
		return 0
	fi
	if [[ $INTERACTIVE -eq 1 ]]; then
		say "Some checks need administrator rights to read hardware details."
		say "If asked, type your password. (A live session usually does not ask.)"
		if sudo -v; then
			SUDO_OK=1
			return 0
		fi
	fi
	say "Administrator rights are not available. A few checks will be marked UNKNOWN."
}

cleanup_bg() {
	local pid
	for pid in "${BG_PIDS[@]}"; do
		kill "$pid" 2>/dev/null || true
	done
	BG_PIDS=()
}

on_interrupt() {
	printf '\n'
	say "Stopping early. Saving what was collected so far."
	cleanup_bg
	if [[ -n $OUT_DIR && ${#ORDER[@]} -gt 0 ]]; then
		write_report "$OUT_DIR/$REPORT_NAME"
		say "Partial report saved: $OUT_DIR/$REPORT_NAME"
	fi
	exit 130
}

# ---------------------------------------------------------------------------
# Missing tools (downloaded into RAM, live session only)
# ---------------------------------------------------------------------------

libinput_ok() { have libinput && libinput debug-events --help >/dev/null 2>&1; }

missing_packages() {
	local -a pkgs=()
	libinput_ok || pkgs+=(libinput-utils)
	have monitor-sensor || pkgs+=(iio-sensor-proxy)
	have lspci || pkgs+=(pciutils)
	have lsusb || pkgs+=(usbutils)
	have dmidecode || pkgs+=(dmidecode)
	have fprintd-list || pkgs+=(fprintd)
	have smartctl || pkgs+=(smartmontools)
	have pw-play || pkgs+=(pipewire-utils)
	have mokutil || pkgs+=(mokutil)
	if ! have gst-launch-1.0; then
		pkgs+=(gstreamer1 gstreamer1-plugins-good)
	elif have gst-inspect-1.0 && ! gst-inspect-1.0 v4l2src >/dev/null 2>&1; then
		pkgs+=(gstreamer1-plugins-good)
	fi
	printf '%s\n' "${pkgs[@]}"
}

offer_tool_install() {
	local -a pkgs=()
	local p
	while IFS= read -r p; do
		[[ -n $p ]] && pkgs+=("$p")
	done < <(missing_packages)
	[[ ${#pkgs[@]} -gt 0 ]] || return 0
	say ""
	say "Some test tools are missing: ${pkgs[*]}"
	if [[ $ALLOW_INSTALL -ne 1 ]]; then
		say "Not downloading them (--no-install). Related checks may say UNKNOWN."
		return 0
	fi
	if [[ $IS_LIVE -ne 1 ]] || ! safe_write_dir /; then
		say "This is not a live session running in memory, so nothing will be installed."
		say "Related checks may say UNKNOWN."
		return 0
	fi
	if [[ $SUDO_OK -ne 1 ]]; then
		say "Without administrator rights they cannot be downloaded. Related checks may say UNKNOWN."
		return 0
	fi
	if [[ "$(nmcli -t networking connectivity 2>/dev/null)" != "full" ]]; then
		say "There is no internet connection right now, so they cannot be downloaded."
		say "Connect to Wi-Fi and run the script again if you want these checks."
		return 0
	fi
	if [[ $MODE == "full" ]]; then
		say "They can be downloaded into memory now. Nothing is written to the laptop's disk,"
		say "and they disappear when you shut down. Expect about 40 to 100 MB of data,"
		say "mostly Fedora's package lists."
		ask "Download them now? (y = yes, n = no)" yn
		[[ $ANSWER == "y" ]] || return 0
	elif [[ $AUTO_INSTALL -ne 1 ]]; then
		say "Run with --install-tools to download them into memory, or install them yourself."
		return 0
	fi
	say "Downloading into memory. This can take a few minutes on a slow connection..."
	# The log is written by the normal user into the RAM folder on purpose, not by root.
	# shellcheck disable=SC2024
	if sudo -n dnf install -y --setopt=install_weak_deps=False "${pkgs[@]}" >"$RAW_DIR/dnf-install.txt" 2>&1; then
		say "Tools ready."
	else
		say "Some tools could not be installed. The audit continues; related checks may say UNKNOWN."
	fi
}

# ---------------------------------------------------------------------------
# Data collection used by several checks
# ---------------------------------------------------------------------------

collect_basics() {
	{
		uname -a 2>/dev/null | sed -E 's/^([^ ]+) [^ ]+ /\1 <host> /'
	} | raw_save uname
	if have lspci; then
		lspci -nnk 2>/dev/null | raw_save lspci
	fi
	if have lsusb; then
		lsusb 2>/dev/null | raw_save lsusb
	fi
	lsblk -o NAME,TYPE,TRAN,RM,HOTPLUG,SIZE,FSTYPE,MODEL -e 7,11 2>/dev/null | raw_save lsblk
	if [[ -r $INPUT_DEVICES ]]; then
		raw_save input-devices <"$INPUT_DEVICES"
	fi
}

kwin_tablet_prop() {
	# Prints true, false or unknown for a TabletModeManager property.
	local prop=$1 out
	out=$(timeout 3 busctl --user get-property org.kde.KWin /org/kde/KWin org.kde.KWin.TabletModeManager "$prop" 2>/dev/null) || {
		printf 'unknown'
		return 0
	}
	case $out in
	*true*) printf 'true' ;;
	*false*) printf 'false' ;;
	*) printf 'unknown' ;;
	esac
}

kwin_support_info() {
	local raw
	if have qdbus6; then
		timeout 5 qdbus6 org.kde.KWin /KWin org.kde.KWin.supportInformation 2>/dev/null && return 0
	fi
	if have qdbus-qt6; then
		timeout 5 qdbus-qt6 org.kde.KWin /KWin org.kde.KWin.supportInformation 2>/dev/null && return 0
	fi
	raw=$(timeout 5 busctl --user call org.kde.KWin /KWin org.kde.KWin supportInformation 2>/dev/null) || return 1
	raw=${raw#s \"}
	raw=${raw%\"}
	printf '%b\n' "$raw"
}

tablet_switch_devices() {
	# Names of input devices that can report SW_TABLET_MODE (switch bit 1).
	local file=$1
	awk '
		/^N: Name=/ { name = $0; sub(/^N: Name="/, "", name); sub(/"$/, "", name) }
		/^B: SW=/ {
			n = split(substr($0, 7), words, " ")
			last = words[n]
			v = 0
			for (i = 1; i <= length(last); i++) {
				c = tolower(substr(last, i, 1))
				v = v * 16 + index("0123456789abcdef", c) - 1
			}
			if (int(v / 2) % 2 == 1) print name
		}
	' "$file" 2>/dev/null
}

classify_inputs() {
	# One line per input device: TAGS|NAME, using udev properties (no root needed).
	local ev props name tags
	for ev in /dev/input/event*; do
		[[ -e $ev ]] || continue
		props=$(udevadm info --query=property --name="$ev" 2>/dev/null) || continue
		name=$(sysval "/sys/class/input/${ev##*/}/device/name")
		tags=""
		grep -q '^ID_INPUT_TOUCHSCREEN=1' <<<"$props" && tags+="touchscreen "
		grep -q '^ID_INPUT_TABLET=1' <<<"$props" && tags+="pen-or-tablet "
		grep -q '^ID_INPUT_TOUCHPAD=1' <<<"$props" && tags+="touchpad "
		grep -q '^ID_INPUT_KEYBOARD=1' <<<"$props" && tags+="keyboard "
		grep -q '^ID_INPUT_MOUSE=1' <<<"$props" && tags+="mouse "
		grep -q '^ID_INPUT_SWITCH=1' <<<"$props" && tags+="switch "
		grep -q '^ID_INPUT_ACCELEROMETER=1' <<<"$props" && tags+="accelerometer "
		[[ -n $tags ]] || tags="other "
		printf '%s|%s\n' "$(trim "$tags")" "$name"
	done
}

audio_file() {
	local f
	for f in \
		/usr/share/sounds/freedesktop/stereo/audio-test-signal.oga \
		/usr/share/sounds/ocean/stereo/desktop-login.oga \
		/usr/share/sounds/freedesktop/stereo/complete.oga \
		/usr/share/sounds/ocean/stereo/completion-success.oga; do
		if [[ -r $f ]]; then
			printf '%s' "$f"
			return 0
		fi
	done
	f=$(find /usr/share/sounds -type f \( -name '*.oga' -o -name '*.ogg' -o -name '*.wav' \) 2>/dev/null | head -n1)
	[[ -n $f ]] && printf '%s' "$f"
}

play_sound() {
	local f
	f=$(audio_file)
	[[ -n $f ]] || return 1
	if have pw-play; then
		timeout 10 pw-play "$f" 2>/dev/null && return 0
	fi
	if have paplay; then
		timeout 10 paplay "$f" 2>/dev/null && return 0
	fi
	if have gst-play-1.0; then
		timeout 10 gst-play-1.0 -q "$f" >/dev/null 2>&1 && return 0
	fi
	return 1
}

sink_volume() {
	have wpctl || return 0
	timeout 3 wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null
}

connected_outputs() {
	local f n=0
	for f in /sys/class/drm/card*-*/status; do
		[[ -r $f ]] || continue
		[[ "$(sysval "$f")" == "connected" ]] && n=$((n + 1))
	done
	printf '%s' "$n"
}

# ---------------------------------------------------------------------------
# Automatic checks
# ---------------------------------------------------------------------------

check_versions() {
	local os="" kernel plasma="" kwin="" mesa="" session
	if [[ -r /etc/os-release ]]; then
		# shellcheck source=/dev/null
		os=$(. /etc/os-release && printf '%s' "${PRETTY_NAME:-unknown}")
	fi
	kernel=$(uname -r)
	have plasmashell && plasma=$(timeout 5 plasmashell --version 2>/dev/null | awk '{print $NF}')
	have kwin_wayland && kwin=$(timeout 5 kwin_wayland --version 2>/dev/null | awk '{print $NF}')
	have rpm && mesa=$(rpm -q --qf '%{VERSION}' mesa-dri-drivers 2>/dev/null)
	session="${XDG_SESSION_TYPE:-unknown} session, desktop ${XDG_CURRENT_DESKTOP:-unknown}"
	{
		printf 'OS: %s\nKernel: %s\nPlasma: %s\nKWin: %s\nMesa: %s\n%s\nLive session: %s\n' \
			"$os" "$kernel" "${plasma:-?}" "${kwin:-?}" "${mesa:-?}" "$session" "$IS_LIVE"
	} | raw_save versions
	local status="PASS"
	local detail="${os:-unknown OS}; kernel $kernel; Plasma ${plasma:-?}; KWin ${kwin:-?}; Mesa ${mesa:-?}; $session."
	if [[ ${XDG_SESSION_TYPE:-} != "wayland" ]]; then
		status="UNKNOWN"
		detail+=" Not running in a Wayland session, so desktop checks may be wrong."
	fi
	set_item versions "$status" "$detail"
}

chassis_name() {
	case $1 in
	3) printf 'Desktop' ;;
	8) printf 'Portable' ;;
	9) printf 'Laptop' ;;
	10) printf 'Notebook' ;;
	14) printf 'Sub Notebook' ;;
	30) printf 'Tablet' ;;
	31) printf 'Convertible' ;;
	32) printf 'Detachable' ;;
	*) printf 'type %s' "${1:-unknown}" ;;
	esac
}

check_model() {
	local d=/sys/class/dmi/id vendor product sku bios_v bios_d chassis fw
	vendor=$(sysval "$d/sys_vendor")
	product=$(sysval "$d/product_name")
	sku=$(sysval "$d/product_sku")
	bios_v=$(sysval "$d/bios_version")
	bios_d=$(sysval "$d/bios_date")
	chassis=$(sysval "$d/chassis_type")
	vendor=${vendor:-unknown vendor}
	product=${product:-unknown model}
	sku=${sku:-unknown}
	bios_v=${bios_v:-unknown}
	bios_d=${bios_d:-unknown date}
	if [[ -d /sys/firmware/efi ]]; then fw="UEFI"; else fw="Legacy BIOS"; fi
	{
		printf 'Vendor: %s\nProduct: %s\nSKU: %s\nBIOS: %s (%s)\nChassis type: %s (%s)\nFirmware mode: %s\n' \
			"$vendor" "$product" "$sku" "$bios_v" "$bios_d" "$chassis" "$(chassis_name "$chassis")" "$fw"
	} | raw_save model
	local cname detail
	cname=$(chassis_name "$chassis")
	detail="$vendor $product (SKU $sku); BIOS $bios_v dated $bios_d; chassis: $cname; firmware mode: $fw."
	if [[ $fw != "UEFI" ]]; then
		set_item model "FAIL" "$detail SulbOS needs UEFI mode. Do not change BIOS settings now; this is planned in Phase 3."
	else
		set_item model "PASS" "$detail"
	fi
	if [[ $product != *3390* ]]; then
		note "This PC is not the reference Dell Latitude 3390 2-in-1. That is fine; results apply to this PC."
	fi
}

check_secureboot() {
	local state="" var
	if have mokutil; then
		state=$(timeout 5 mokutil --sb-state 2>/dev/null | head -n1)
	fi
	if [[ -z $state ]]; then
		var=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c
		if [[ -r $var ]]; then
			case "$(od -An -t u1 -j4 -N1 "$var" 2>/dev/null | tr -d ' ')" in
			1) state="SecureBoot enabled" ;;
			0) state="SecureBoot disabled" ;;
			esac
		fi
	fi
	printf '%s\n' "${state:-unknown}" | raw_save secureboot
	if [[ -z $state ]]; then
		set_item secureboot "UNKNOWN" "Could not read the Secure Boot state."
	else
		set_item secureboot "PASS" "$state. Fedora works with Secure Boot on, so there is nothing to change."
	fi
}

check_cpu() {
	local model cores threads vt kvm
	model=$(lscpu 2>/dev/null | awk -F: '/^Model name/ {print $2; exit}')
	model=$(trim "${model:-$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2)}")
	threads=$(nproc 2>/dev/null)
	cores=$(lscpu -p=core 2>/dev/null | grep -v '^#' | sort -u | wc -l)
	if grep -qw -E 'vmx|svm' /proc/cpuinfo 2>/dev/null; then vt="supported by the processor"; else vt="not reported"; fi
	if [[ -e /dev/kvm ]]; then kvm="enabled (/dev/kvm present)"; else kvm="not available (may be off in BIOS)"; fi
	lscpu 2>/dev/null | raw_save cpu
	set_item cpu "PASS" "$model; $cores cores, $threads threads. Virtualization: $vt, $kvm."
}

check_memory() {
	local kb gb slots="" populated=0 total=0 rows row loc size type speed part
	kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
	gb=$(awk -v k="$kb" 'BEGIN { printf "%.1f", k / 1048576 }')
	if [[ $SUDO_OK -eq 1 ]] && have dmidecode; then
		rows=$(sudo -n dmidecode -t 17 2>/dev/null | awk -F': ' '
			/^Memory Device/ { n++; size[n] = ""; loc[n] = ""; type[n] = ""; speed[n] = ""; part[n] = "" }
			/^\tSize:/ { size[n] = $2 }
			/^\tLocator:/ { loc[n] = $2 }
			/^\tType:/ { type[n] = $2 }
			/^\tSpeed:/ { speed[n] = $2 }
			/^\tPart Number:/ { part[n] = $2 }
			END { for (i = 1; i <= n; i++) printf "%s|%s|%s|%s|%s\n", loc[i], size[i], type[i], speed[i], part[i] }')
		printf '%s\n' "$rows" | raw_save memory-slots
		while IFS= read -r row; do
			[[ -n $row ]] || continue
			IFS='|' read -r loc size type speed part <<<"$row"
			total=$((total + 1))
			if [[ $size == *"No Module"* || -z $size ]]; then
				slots+="$loc: empty; "
			else
				populated=$((populated + 1))
				slots+="$loc: $size $type $speed $(trim "$part"); "
			fi
		done <<<"$rows"
	fi
	local detail="${gb} GB usable."
	if [[ $total -gt 0 ]]; then
		detail+=" Slots: $populated of $total used ($slots)"
	else
		detail+=" Slot details need administrator rights and dmidecode."
	fi
	if awk -v g="$gb" 'BEGIN { exit !(g < 15) }'; then
		detail+=" Recommended upgrade: 16 GB (2 x 8 GB DDR4 SO-DIMM), the biggest smoothness gain on this PC."
	fi
	set_item memory "PASS" "$(trim "$detail")"
}

check_gpu() {
	local blocks names drivers info renderer version compositing
	blocks=$(lspci_blocks '\[030[02]\]|\[0380\]')
	names=$(awk '/^[^ \t]/ { sub(/^[0-9a-f:.]+ /, ""); print }' <<<"$blocks" | paste -sd ';' -)
	drivers=$(awk -F': ' '/Kernel driver in use/ { print $2 }' <<<"$blocks" | sort -u | paste -sd ',' -)
	info=$(kwin_support_info 2>/dev/null || true)
	printf '%s\n' "$info" | grep -i -E 'renderer|version string|driver|gpu class|compositing|platform' | raw_save kwin-graphics
	renderer=$(grep -i -m1 'OpenGL renderer string' <<<"$info" | cut -d: -f2-)
	version=$(grep -i -m1 'OpenGL version string' <<<"$info" | cut -d: -f2-)
	compositing=$(grep -i -m1 'Compositing Type' <<<"$info" | cut -d: -f2-)
	local detail="${names:-unknown graphics}; kernel driver: ${drivers:-none}."
	[[ -n $renderer ]] && detail+=" Renderer: $(trim "$renderer"); OpenGL $(trim "$version")."
	[[ -n $compositing ]] && detail+=" KWin compositing: $(trim "$compositing")."
	if [[ -z $blocks ]]; then
		set_item gpu "UNKNOWN" "$detail lspci is missing, so the graphics chip could not be listed."
	elif [[ -z $drivers ]]; then
		set_item gpu "FAIL" "$detail No driver is in use, so there is no hardware acceleration."
	else
		set_item gpu "PASS" "$detail"
	fi
}

disk_field() {
	# disk_field FIELD NAME: one lsblk column for one disk (no field shifting).
	trim "$(lsblk -dn -o "$1" "/dev/$2" 2>/dev/null | head -n1)"
}

check_storage() {
	local name type tran size model internal="" usb="" raid=0 ctrl raidblk
	local -a internal_names=()
	while IFS= read -r name; do
		name=$(trim "$name")
		[[ -n $name ]] || continue
		[[ $name == zram* ]] && continue
		type=$(disk_field TYPE "$name")
		[[ $type == "disk" ]] || continue
		tran=$(disk_field TRAN "$name")
		size=$(disk_field SIZE "$name")
		model=$(disk_field MODEL "$name")
		if [[ $tran == "usb" ]]; then
			usb+="$name ($size ${model:-unknown model}); "
		else
			internal+="$name: ${model:-unknown model}, $size, ${tran:-unknown bus}; "
			internal_names+=("$name")
		fi
	done < <(lsblk -dn -o NAME -e 7,11 2>/dev/null)
	ctrl=$(lspci_blocks '\[010[1468]\]' | awk '/^[^ \t]/ { sub(/^[0-9a-f:.]+ /, ""); print }' | paste -sd ';' -)
	raidblk=$(lspci_blocks '\[0104\]')
	[[ -n $raidblk ]] && raid=1
	local detail=""
	[[ -n $ctrl ]] && detail+="Storage controller: $ctrl. "
	if [[ -z $internal ]]; then
		detail+="No internal disk is visible to Linux."
		if [[ $raid -eq 1 ]]; then
			detail+=" The storage controller is in RAID mode (Intel RST)."
		fi
		detail+=" This usually means the BIOS storage setting is RAID On instead of AHCI. Do not change it now: switching it before Windows is prepared stops Windows from starting. It is handled in Phase 3."
		set_item storage "FAIL" "$detail"
		return 0
	fi
	detail+="Internal: $internal"
	[[ -n $usb ]] && detail+="USB: $usb"
	if [[ $raid -eq 1 ]]; then
		detail+="Controller reports RAID mode but the disk is visible. "
	fi
	# Partition overview of internal disks (sizes and types only, no labels or IDs).
	lsblk -o NAME,SIZE,FSTYPE,TYPE -e 7,11 2>/dev/null | raw_save partitions
	if grep -q -i 'bitlocker' "$(raw_path partitions)" 2>/dev/null; then
		detail+="Windows uses BitLocker encryption: save the recovery key before Phase 3. "
		note "Windows on this PC is encrypted with BitLocker. Before Phase 3, save the recovery key (https://aka.ms/myrecoverykey)."
	fi
	# Optional read-only health check.
	if [[ $SUDO_OK -eq 1 ]] && have smartctl; then
		local disk health
		for disk in "${internal_names[@]}"; do
			health=$(sudo -n smartctl -H "/dev/$disk" 2>/dev/null | grep -i -E 'overall-health|SMART Health Status' | head -n1)
			[[ -n $health ]] && detail+="Health of $disk: $(trim "${health#*:}"). "
			sudo -n smartctl -i -H "/dev/$disk" 2>/dev/null | grep -v -i -E 'serial|wwn|eui|nguid' | raw_save "smart-$disk"
		done
	fi
	set_item storage "PASS" "$(trim "$detail")"
}

check_wifi() {
	local blocks names drivers state conn rfk
	blocks=$(lspci_blocks '\[0280\]')
	names=$(awk '/^[^ \t]/ { sub(/^[0-9a-f:.]+ /, ""); print }' <<<"$blocks" | paste -sd ';' -)
	drivers=$(awk -F': ' '/Kernel driver in use/ { print $2 }' <<<"$blocks" | sort -u | paste -sd ',' -)
	state=$(nmcli -t -f TYPE,STATE device 2>/dev/null | awk -F: '$1 == "wifi" { print $2; exit }')
	conn=$(nmcli -t networking connectivity 2>/dev/null)
	rfk=$(rfkill -n -o TYPE,SOFT,HARD 2>/dev/null | awk '$1 == "wlan" { print "soft " $2 ", hard " $3; exit }')
	{
		printf '%s\n' "$blocks"
		nmcli -t -f TYPE,STATE device 2>/dev/null
		rfkill -n -o TYPE,SOFT,HARD 2>/dev/null
	} | raw_save wifi
	local detail="Adapter: ${names:-none found}; driver: ${drivers:-none}; state: ${state:-no Wi-Fi device}; internet: ${conn:-unknown}; radio block: ${rfk:-unknown}."
	if [[ -z $state ]]; then
		set_item wifi "FAIL" "$detail Linux sees no working Wi-Fi device."
	elif [[ $state == "connected" ]]; then
		set_item wifi "PASS" "$detail"
	else
		set_item wifi "UNKNOWN" "$detail Connect to your Wi-Fi from the network icon, then run the audit again."
	fi
}

check_bluetooth() {
	local hci usbbt powered found="" d
	hci=""
	for d in /sys/class/bluetooth/hci*; do
		[[ -e $d ]] && hci+="${d##*/} "
	done
	usbbt=$(grep -i -E 'bluetooth|8087:|0cf3:|0a5c:21|0489:|13d3:' "$(raw_path lsusb)" 2>/dev/null | sed -E 's/^Bus [0-9]+ Device [0-9]+: //' | paste -sd ';' -)
	if have bluetoothctl && [[ -n $hci ]]; then
		powered=$(timeout 5 bluetoothctl show 2>/dev/null | awk -F': ' '/Powered:/ { print $2; exit }')
	fi
	local detail="Adapter: ${hci:-none}; USB device: ${usbbt:-not identified}; powered: ${powered:-unknown}."
	if [[ -z $hci ]]; then
		set_item bluetooth "FAIL" "$detail Linux sees no Bluetooth adapter."
		return 0
	fi
	if [[ $powered == "yes" ]] && have bluetoothctl; then
		found=$(timeout 15 bluetoothctl --timeout 10 scan on 2>/dev/null | grep -c 'NEW.*Device' || true)
		detail+=" A 10 second scan found ${found:-0} devices nearby (names not recorded)."
		if [[ ${found:-0} -gt 0 ]]; then
			set_item bluetooth "PASS" "$detail"
			return 0
		fi
	fi
	set_item bluetooth "UNKNOWN" "$detail The adapter exists. Pairing a real device was not tested."
}

wp_list() {
	# wp_list "Sinks:" or "Sources:": entries from the Audio part of wpctl status only
	# (the Video part also has Sources, which would be cameras).
	awk -v want="$1" '
		/^Audio/ { sec = "audio"; f = 0; next }
		/^(Video|Settings)/ { sec = "other"; f = 0; next }
		sec != "audio" { next }
		index($0, want) { f = 1; next }
		/(Devices|Sinks|Sources|Filters|Streams):/ { f = 0 }
		f && match($0, /[0-9]+\. /) {
			s = substr($0, RSTART + RLENGTH)
			sub(/[ \t]*\[vol:.*$/, "", s)
			sub(/[ \t]+$/, "", s)
			if (s != "") print s
		}
	'
}

check_audio_devices() {
	local status sinks sources
	if ! have wpctl; then
		set_item speakers "UNKNOWN" "wpctl is missing, so sound devices could not be listed."
		set_item microphone "UNKNOWN" "wpctl is missing, so sound devices could not be listed."
		set_item headphones "UNKNOWN" "Not tested yet (needs headphones plugged in)."
		return 0
	fi
	status=$(timeout 5 wpctl status 2>/dev/null)
	printf '%s\n' "$status" | raw_save audio
	sinks=$(wp_list "Sinks:" <<<"$status" | head -n4 | paste -sd ';' -)
	sources=$(wp_list "Sources:" <<<"$status" | head -n4 | paste -sd ';' -)
	DT[audio_devices]="Outputs: ${sinks:-none}. Inputs: ${sources:-none}."
	if [[ -z $sinks || $sinks == *"Dummy"* ]]; then
		set_item speakers "FAIL" "No real sound output found. ${DT[audio_devices]}"
	else
		set_item speakers "UNKNOWN" "Sound output found but not listened to yet. ${DT[audio_devices]}"
	fi
	if [[ -z $sources ]]; then
		set_item microphone "FAIL" "No sound input found. ${DT[audio_devices]}"
	else
		set_item microphone "UNKNOWN" "Sound input found but not recorded yet. ${DT[audio_devices]}"
	fi
	set_item headphones "UNKNOWN" "Not tested yet (needs headphones plugged in)."
}

camera_nodes() {
	local v
	for v in /sys/class/video4linux/video*; do
		[[ -e $v ]] || continue
		printf '%s|%s\n' "${v##*/}" "$(sysval "$v/name")"
	done
}

check_webcam_devices() {
	local nodes names ir=""
	nodes=$(camera_nodes)
	printf '%s\n' "$nodes" | raw_save cameras
	names=$(cut -d'|' -f2 <<<"$nodes" | sed '/^$/d' | sort -u | paste -sd ';' -)
	if grep -q -i -E '(^|[^a-z])ir([^a-z]|$)|infrared' <<<"$names"; then
		ir=" An infrared (Windows Hello) camera is also present."
	fi
	if [[ -z $nodes ]]; then
		set_item webcam "FAIL" "No camera found by Linux."
	else
		set_item webcam "UNKNOWN" "Camera found: $names.$ir Picture not checked yet."
	fi
}

check_input_devices() {
	local list touch pen pad
	list=$(classify_inputs)
	printf '%s\n' "$list" | raw_save input-classes
	touch=$(awk -F'|' '$1 ~ /touchscreen/ { print $2 }' <<<"$list" | sort -u | paste -sd ';' -)
	pen=$(awk -F'|' '$1 ~ /pen-or-tablet/ { print $2 }' <<<"$list" | sort -u | paste -sd ';' -)
	pad=$(awk -F'|' '$1 ~ /touchpad/ { print $2 }' <<<"$list" | sort -u | paste -sd ';' -)
	if [[ -n $touch ]]; then
		set_item touchscreen "UNKNOWN" "Touchscreen found: $touch. Touch not tried yet."
	else
		set_item touchscreen "FAIL" "No touchscreen found by Linux."
	fi
	if [[ -n $pen ]]; then
		set_item pen "UNKNOWN" "Pen input found: $pen. Not tried yet."
	else
		set_item pen "UNKNOWN" "No pen input device found. Not every 2-in-1 supports a pen."
	fi
	if [[ -n $pad ]]; then
		set_item touchpad "UNKNOWN" "Touchpad found: $pad. Gestures not tried yet."
	else
		set_item touchpad "FAIL" "No touchpad found by Linux."
	fi
}

check_backlights() {
	local b list=""
	for b in /sys/class/backlight/*; do
		[[ -e $b ]] || continue
		list+="${b##*/} (max $(sysval "$b/max_brightness")) "
	done
	if [[ -n $list ]]; then
		set_item brightness "UNKNOWN" "Brightness control found: $(trim "$list"). Keys not tried yet."
	else
		set_item brightness "FAIL" "No screen brightness control found."
	fi
	set_item mediakeys "UNKNOWN" "Not tried yet."
	local kl=""
	for b in /sys/class/leds/*kbd_backlight*; do
		[[ -e $b ]] || continue
		kl+="${b##*/} (max $(sysval "$b/max_brightness")) "
	done
	if [[ -n $kl ]]; then
		set_item kbdlight "UNKNOWN" "Keyboard light control found: $(trim "$kl"). Key not tried yet."
	else
		set_item kbdlight "UNKNOWN" "No keyboard light control found. Fine if your keyboard has no light."
	fi
}

check_tablet_signal_static() {
	local sw chassis vbtn="no" ihid="no" dual="" a kwin_avail kwin_mode
	sw=$(tablet_switch_devices "$INPUT_DEVICES" | paste -sd ';' -)
	chassis=$(sysval /sys/class/dmi/id/chassis_type)
	[[ -d /sys/module/intel_vbtn ]] && vbtn="yes"
	[[ -d /sys/module/intel_hid ]] && ihid="yes"
	for a in KIOX010A KIOX020A DUAL250E BOSC0200; do
		compgen -G "/sys/bus/acpi/devices/${a}:*" >/dev/null && dual+="$a "
	done
	kwin_avail=$(kwin_tablet_prop tabletModeAvailable)
	kwin_mode=$(kwin_tablet_prop tabletMode)
	{
		printf 'Switch devices with SW_TABLET_MODE: %s\nChassis type: %s\nintel_vbtn loaded: %s\nintel_hid loaded: %s\nAccelerometer ACPI ids: %s\nKWin tabletModeAvailable: %s\nKWin tabletMode: %s\n' \
			"${sw:-none}" "$chassis" "$vbtn" "$ihid" "${dual:-none}" "$kwin_avail" "$kwin_mode"
	} | raw_save tablet-signal
	local cname detail
	cname=$(chassis_name "$chassis")
	detail="Switch device now: ${sw:-none yet}; chassis: $cname; intel-vbtn driver: $vbtn; intel-hid driver: $ihid; KWin says tablet mode is available: $kwin_avail."
	if [[ $chassis != "31" && $chassis != "32" ]]; then
		detail+=" The firmware does not call this PC a convertible, so the kernel may not report flips."
	fi
	[[ -n $dual ]] && detail+=" Accelerometer ids present: $(trim "$dual")."
	if [[ -z $sw ]]; then
		detail+=" On some Dells the switch device only appears after the first flip; the flip test checks this."
	fi
	set_item tabletswitch "UNKNOWN" "$detail Flip test not done yet."
	set_item kwintablet "UNKNOWN" "KWin tablet mode right now: $kwin_mode (available: $kwin_avail). Flip test not done yet."
}

check_accel_static() {
	local has="unknown" iio="" dev ish="no"
	if have busctl; then
		has=$(timeout 5 busctl get-property net.hadess.SensorProxy /net/hadess/SensorProxy net.hadess.SensorProxy HasAccelerometer 2>/dev/null | awk '{ print $2 }')
	fi
	for dev in /sys/bus/iio/devices/iio:device*; do
		[[ -e $dev ]] || continue
		iio+="$(sysval "$dev/name") "
	done
	[[ -d /sys/bus/pci/drivers/intel_ish_ipc ]] && ish="yes"
	printf 'HasAccelerometer: %s\nIIO devices: %s\nIntel sensor hub driver: %s\n' "${has:-unknown}" "${iio:-none}" "$ish" | raw_save accelerometer
	local detail="iio-sensor-proxy has an accelerometer: ${has:-unknown}; sensors: ${iio:-none}; Intel sensor hub driver: $ish."
	if [[ $has == "true" ]]; then
		set_item accel "UNKNOWN" "$detail Rotation test not done yet."
	elif [[ $has == "false" ]]; then
		set_item accel "FAIL" "$detail No accelerometer is available to the desktop."
	else
		set_item accel "UNKNOWN" "$detail"
	fi
	set_item rotation "UNKNOWN" "Not tried yet."
	set_item inputoff "UNKNOWN" "Not tried yet."
}

check_osk_static() {
	local kbds="" p im="" mode=""
	if have rpm; then
		for p in plasma-keyboard maliit-keyboard qt6-qtvirtualkeyboard; do
			rpm -q "$p" >/dev/null 2>&1 && kbds+="$p "
		done
	fi
	if have kreadconfig6; then
		im=$(kreadconfig6 --file kwinrc --group Wayland --key InputMethod 2>/dev/null)
		mode=$(kreadconfig6 --file kwinrc --group Wayland --key VirtualKeyboardMode 2>/dev/null)
	fi
	set_item osk "UNKNOWN" "Installed keyboards: ${kbds:-none found}; configured: ${im:-not set}; visibility mode: ${mode:-default (shows after touch input)}. Not tried yet."
}

check_battery() {
	local b found="" status cap ef efd cf cfd cycles tech model health="" limit="" types=""
	for b in /sys/class/power_supply/*; do
		[[ "$(sysval "$b/type")" == "Battery" ]] || continue
		[[ "$(sysval "$b/scope")" == "Device" ]] && continue
		found=${b##*/}
		break
	done
	if [[ -z $found ]]; then
		set_item battery "UNKNOWN" "No battery found. Fine on a desktop PC; on a laptop this is a problem."
		return 0
	fi
	b="/sys/class/power_supply/$found"
	status=$(sysval "$b/status")
	cap=$(sysval "$b/capacity")
	ef=$(sysval "$b/energy_full")
	efd=$(sysval "$b/energy_full_design")
	cf=$(sysval "$b/charge_full")
	cfd=$(sysval "$b/charge_full_design")
	cycles=$(sysval "$b/cycle_count")
	tech=$(sysval "$b/technology")
	model=$(sysval "$b/model_name")
	if [[ -n $ef && -n $efd && $efd -gt 0 ]]; then
		health=$((ef * 100 / efd))
	elif [[ -n $cf && -n $cfd && $cfd -gt 0 ]]; then
		health=$((cf * 100 / cfd))
	fi
	[[ -e $b/charge_control_end_threshold ]] && limit="yes (current end limit $(sysval "$b/charge_control_end_threshold") percent)"
	[[ -e $b/charge_types ]] && types="$(sysval "$b/charge_types")"
	{
		printf 'Battery: %s\nStatus: %s\nCharge: %s%%\nHealth: %s%%\nCycles: %s\nTechnology: %s\nModel: %s\nCharge limit: %s\nCharge types: %s\n' \
			"$found" "$status" "$cap" "${health:-?}" "${cycles:-?}" "$tech" "$model" "${limit:-not offered}" "${types:-none}"
	} | raw_save battery
	local detail="$found: $status, $cap percent charged; health ${health:-unknown} percent of design; cycles ${cycles:-unknown}; charge limit control: ${limit:-not offered by firmware}."
	[[ -n $types ]] && detail+=" Charge modes: $types."
	if [[ -n $health && $health -lt 70 ]]; then
		detail+=" The battery has lost a lot of capacity; a replacement would help battery life."
	fi
	set_item battery "PASS" "$detail"
}

check_fingerprint_static() {
	local usbfp="" fpd=""
	usbfp=$(grep -i -E ' (138a|06cb|27c6|1c7a|147e|08ff|2808|10a5|298d):| 0a5c:5[0-9a-f]{3} | 04f3:0c[0-9a-f]{2} ' "$(raw_path lsusb)" 2>/dev/null | sed -E 's/^Bus [0-9]+ Device [0-9]+: //' | paste -sd ';' -)
	if have fprintd-list; then
		fpd=$(timeout 10 fprintd-list "$USER" 2>&1 | head -n3 | paste -sd ' ' -)
	fi
	printf 'USB candidates: %s\nfprintd: %s\n' "${usbfp:-none}" "${fpd:-not available}" | raw_save fingerprint
	if [[ $fpd =~ found\ [1-9] ]]; then
		set_item fingerprint "PASS" "Reader works with Linux (fprintd sees it). USB device: ${usbfp:-not identified}."
	elif [[ -n $usbfp ]]; then
		set_item fingerprint "UNKNOWN" "A possible fingerprint device is connected ($usbfp) but fprintd does not use it: ${fpd:-fprintd missing}."
	else
		set_item fingerprint "UNKNOWN" "No fingerprint reader found. Not every model has one."
	fi
}

check_extdisplay_static() {
	set_item extdisplay "UNKNOWN" "Connected screens now: $(connected_outputs). External screen not tried yet."
}

check_suspend_static() {
	local ms
	ms=$(sysval /sys/power/mem_sleep)
	set_item suspend "UNKNOWN" "Sleep modes offered: ${ms:-unknown} (the one in brackets is used). Sleep not tried yet."
}

check_journal() {
	local errs kwarn fw count kcount
	if ! have journalctl; then
		set_item journal "UNKNOWN" "journalctl is missing, so the system log could not be read."
		return 0
	fi
	if [[ $SUDO_OK -eq 1 ]]; then
		errs=$(sudo -n journalctl -b -p 3 --no-pager -o short-monotonic 2>/dev/null)
		kwarn=$(sudo -n journalctl -b -k -p 4 --no-pager -o short-monotonic 2>/dev/null)
	else
		errs=$(journalctl -b -p 3 --no-pager -o short-monotonic 2>/dev/null)
		kwarn=$(journalctl -b -k -p 4 --no-pager -o short-monotonic 2>/dev/null)
	fi
	printf '%s\n' "$errs" | sanitize_net | raw_save journal-errors
	printf '%s\n' "$kwarn" | sanitize_net | raw_save kernel-warnings
	count=$(grep -c -v -E '^(-- |$)' <<<"$errs" || true)
	kcount=$(grep -c -v -E '^(-- |$)' <<<"$kwarn" || true)
	fw=$(grep -i -E 'firmware.*(failed|error)|direct firmware load' <<<"$kwarn" | sed -E 's/^\[[^]]*\] //' | sort -u | head -n5 | paste -sd ';' -)
	local detail="$count error lines this boot; $kcount kernel warning lines."
	[[ -n $fw ]] && detail+=" Firmware problems: $(sanitize_net <<<"$fw")."
	if [[ -z $errs && -z $kwarn ]]; then
		set_item journal "UNKNOWN" "The system log could not be read (it came back empty)."
	elif [[ $count -eq 0 && -z $fw ]]; then
		set_item journal "PASS" "$detail"
	else
		set_item journal "UNKNOWN" "$detail Claude reviews them; many are harmless."
	fi
}

# ---------------------------------------------------------------------------
# Guided tests (questions)
# ---------------------------------------------------------------------------

guided_sound() {
	line
	say "SOUND"
	say "Turn the volume up to about half using the volume keys or the speaker icon."
	press_enter "Press Enter, then listen for a short sound from the laptop speakers."
	if play_sound; then
		ask "Did you hear a sound from the speakers? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item speakers "PASS" "You heard the test sound. ${DT[audio_devices]:-}" ;;
		n) set_item speakers "FAIL" "No sound from the speakers. ${DT[audio_devices]:-}" ;;
		esac
	else
		say "No sound player is available. Open System Settings, Sound, and use the Test button there."
		ask "Did the speakers work in System Settings? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item speakers "PASS" "Speakers worked (System Settings test)." ;;
		n) set_item speakers "FAIL" "Speakers did not work (System Settings test)." ;;
		esac
	fi

	ask "Do you have wired headphones to test now? (y = yes, s = skip)" ys
	if [[ $ANSWER == "y" ]]; then
		press_enter "Plug the headphones in, put them on, then press Enter."
		if play_sound; then
			ask "Did you hear the sound in the headphones (and not from the speakers)? (y = yes, n = no, s = skip)"
			case $ANSWER in
			y) set_item headphones "PASS" "Sound switched to the headphones." ;;
			n) set_item headphones "FAIL" "Headphones did not play the sound, or the speakers kept playing." ;;
			esac
		fi
		press_enter "Unplug the headphones, then press Enter."
	fi

	local ramdir
	ramdir=$(ram_tmp_dir)
	if have pw-record && have pw-play && [[ -n $ramdir ]]; then
		local rec="$ramdir/sulbos-mic-test.wav"
		say ""
		say "MICROPHONE: after you press Enter, say 'testing one two three' for 4 seconds."
		press_enter "Press Enter and start speaking."
		timeout -s INT 4 pw-record --channels 1 "$rec" 2>/dev/null
		say "Playing it back now..."
		timeout 8 pw-play "$rec" 2>/dev/null
		rm -f -- "$rec"
		ask "Did you hear your own voice played back? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item microphone "PASS" "Recording and playback worked. ${DT[audio_devices]:-}" ;;
		n) set_item microphone "FAIL" "Your voice was not heard on playback. ${DT[audio_devices]:-}" ;;
		esac
	else
		say "Recording tools are missing, so the microphone test is skipped."
	fi
}

guided_webcam() {
	local first
	first=$(camera_nodes | head -n1 | cut -d'|' -f1)
	[[ -n $first ]] || return 0
	line
	say "CAMERA"
	if have gst-launch-1.0; then
		press_enter "Press Enter. A camera window opens for about 6 seconds."
		timeout 10 gst-launch-1.0 -q v4l2src device="/dev/$first" num-buffers=180 ! videoconvert ! autovideosink >/dev/null 2>&1
		ask "Did you see a live picture from the camera? (y = yes, n = no, s = skip)"
	else
		say "No camera viewer is available. Skipping the picture test."
		ANSWER="s"
	fi
	case $ANSWER in
	y) set_item webcam "PASS" "Live picture shown. ${DT[webcam]#Camera found: }" ;;
	n) set_item webcam "FAIL" "Camera found but no picture. ${DT[webcam]}" ;;
	esac
}

guided_touch_pen_touchpad() {
	line
	say "TOUCH, PEN AND TOUCHPAD"
	if [[ ${ST[touchscreen]} != "FAIL" ]]; then
		say "Use your finger on the screen: tap the menu button at the bottom left, then tap it again to close."
		ask "Did the screen respond to your finger in the right place? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item touchscreen "PASS" "Touch works. ${DT[touchscreen]#Touchscreen found: }" ;;
		n) set_item touchscreen "FAIL" "Touchscreen found but did not respond correctly. ${DT[touchscreen]}" ;;
		esac
	fi
	ask "Do you have a pen (stylus) for this laptop? (y = yes, n = no)" yn
	if [[ $ANSWER == "y" ]]; then
		say "Write or tap on the screen with the pen."
		ask "Did the pen work? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item pen "PASS" "Pen works. ${DT[pen]}" ;;
		n) set_item pen "FAIL" "Pen did not work. ${DT[pen]}" ;;
		esac
	else
		set_item pen "PASS" "No pen is used with this laptop, so there is nothing to support. ${DT[pen]}"
	fi
	if [[ ${ST[touchpad]} != "FAIL" ]]; then
		say "On the touchpad: move the pointer, tap to click, then swipe up with FOUR fingers."
		say "A four finger swipe up should open the Overview (all windows). Swipe down with four fingers to close it."
		ask "Did the pointer, tap to click and the four finger swipe all work? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item touchpad "PASS" "Pointer, tap and gestures work. ${DT[touchpad]#Touchpad found: }" ;;
		n) set_item touchpad "FAIL" "Something on the touchpad did not work. ${DT[touchpad]}" ;;
		esac
	fi
}

read_backlight() {
	local b
	for b in /sys/class/backlight/*; do
		[[ -e $b ]] || continue
		sysval "$b/brightness"
		return 0
	done
}

read_kbdlight() {
	local b
	for b in /sys/class/leds/*kbd_backlight*; do
		[[ -e $b ]] || continue
		sysval "$b/brightness"
		return 0
	done
}

guided_keys() {
	local before after
	line
	say "KEYS"
	before=$(read_backlight)
	say "Press the screen brightness keys (the keys with sun icons) a few times, down and then up."
	press_enter "Press Enter when done."
	after=$(read_backlight)
	ask "Did the screen get darker and brighter? (y = yes, n = no, s = skip)"
	case $ANSWER in
	y) set_item brightness "PASS" "Brightness keys work. ${DT[brightness]#Brightness control found: }" ;;
	n) set_item brightness "FAIL" "Brightness keys did not change the screen. ${DT[brightness]}" ;;
	esac
	[[ -n $before && $before != "$after" ]] && append_item brightness "(Brightness value changed from $before to $after.)"

	before=$(sink_volume)
	say "Press the volume down, volume up and mute keys."
	press_enter "Press Enter when done (unmute if needed)."
	after=$(sink_volume)
	ask "Did the volume change and show a volume indicator on screen? (y = yes, n = no, s = skip)"
	case $ANSWER in
	y) set_item mediakeys "PASS" "Volume and mute keys work." ;;
	n) set_item mediakeys "FAIL" "Volume keys did not work." ;;
	esac
	[[ -n $before && $before != "$after" ]] && append_item mediakeys "(Volume reading changed from '$before' to '$after'.)"

	ask "Does your keyboard have a light (backlight)? (y = yes, n = no, s = not sure)"
	if [[ $ANSWER == "y" ]]; then
		before=$(read_kbdlight)
		say "Press the keyboard light key (it has a keyboard or light icon) a few times."
		press_enter "Press Enter when done."
		after=$(read_kbdlight)
		ask "Did the keyboard light change? (y = yes, n = no, s = skip)"
		case $ANSWER in
		y) set_item kbdlight "PASS" "Keyboard light works. ${DT[kbdlight]}" ;;
		n) set_item kbdlight "FAIL" "Keyboard light did not change. ${DT[kbdlight]}" ;;
		esac
		[[ -n $before && $before != "$after" ]] && append_item kbdlight "(Light level changed from $before to $after.)"
	elif [[ $ANSWER == "n" ]]; then
		set_item kbdlight "PASS" "This keyboard has no light, so there is nothing to support."
	fi
}

start_switch_capture() {
	# start_switch_capture SECONDS FILE: libinput events for switches, in the background.
	local secs=$1 file=$2
	: >"$file"
	if [[ $SUDO_OK -eq 1 ]] && libinput_ok; then
		(sudo -n timeout -s INT "$secs" stdbuf -oL libinput debug-events 2>&1 |
			grep --line-buffered -i -E 'switch' >"$file") &
		BG_PIDS+=("$!")
		return 0
	fi
	return 1
}

watch_kwin() {
	# watch_kwin SECONDS LOGFILE: poll KWin tablet mode once a second with a countdown.
	local secs=$1 log=$2 i=0 state prev="" tty=0
	[[ -t 1 ]] && tty=1
	while ((i < secs)); do
		state=$(kwin_tablet_prop tabletMode)
		if [[ $state != "$prev" ]]; then
			printf 't+%ss tabletMode=%s\n' "$i" "$state" >>"$log"
			prev=$state
		fi
		[[ $tty -eq 1 ]] && printf '\r  %3d seconds left   ' "$((secs - i))"
		sleep 1
		i=$((i + 1))
	done
	[[ $tty -eq 1 ]] && printf '\r  Done.                \n'
	return 0
}

start_sensor_capture() {
	local secs=$1 file=$2
	: >"$file"
	have monitor-sensor || return 1
	(timeout -s INT "$secs" stdbuf -oL monitor-sensor >"$file" 2>&1) &
	BG_PIDS+=("$!")
}

orientations_in() {
	grep -i 'orientation' "$1" 2>/dev/null | grep -o -E '(normal|bottom-up|left-up|right-up)' | awk '!seen[$0]++' | paste -sd ',' -
}

wait_bg() {
	local pid
	for pid in "${BG_PIDS[@]}"; do
		wait "$pid" 2>/dev/null || true
	done
	BG_PIDS=()
}

guided_flip() {
	local cap1="$RAW_DIR/flip-to-tablet.txt" cap2="$RAW_DIR/flip-to-laptop.txt"
	local kw1="$RAW_DIR/kwin-to-tablet.txt" kw2="$RAW_DIR/kwin-to-laptop.txt"
	local sens="$RAW_DIR/rotation.txt" have_cap=1 sw_before sw_after
	line
	say "TABLET MODE AND ROTATION"
	say "This part checks whether Linux notices when you fold the screen back,"
	say "and whether the screen turns when you hold it sideways."
	ask "Ready? (y = yes, s = skip this part)" ys
	if [[ $ANSWER != "y" ]]; then
		return 0
	fi
	sw_before=$(tablet_switch_devices "$INPUT_DEVICES" | paste -sd ';' -)
	: >"$kw1"
	: >"$kw2"
	start_switch_capture 21 "$cap1" || have_cap=0
	say ""
	say ">>> Flip the screen all the way back now, into tablet mode. Keep it there."
	watch_kwin 20 "$kw1"
	wait_bg
	local kwin_in_tablet
	kwin_in_tablet=$(kwin_tablet_prop tabletMode)

	say ""
	say "Keep the laptop in tablet mode."
	if have monitor-sensor; then
		start_sensor_capture 23 "$sens"
		say ">>> Now hold it upright and slowly turn it: sideways to the left, upside down,"
		say ">>> sideways to the right, then back to normal. Pause a second at each position."
		countdown 22
		wait_bg
	else
		say "The rotation sensor tool is missing, so only your answer is recorded."
		say ">>> Hold it upright and slowly turn it sideways, then back."
		countdown 12
	fi
	ask "Did the screen turn so the text stayed upright? (y = yes, n = no, w = it turned the wrong way, s = skip)" ynws
	local rot_answer=$ANSWER

	say ""
	say "Still in tablet mode: tap the menu button at the bottom left with your finger,"
	say "then tap the search box in that menu."
	ask "Did an on-screen keyboard appear? (y = yes, n = no, s = skip)"
	local osk_answer=$ANSWER
	say "Close the menu by tapping outside it."

	say ""
	say "Still in tablet mode: press a few letter keys on the keyboard and slide a finger"
	say "on the touchpad. Just watch whether anything happens on screen."
	countdown 10

	start_switch_capture 21 "$cap2" || true
	say ""
	say ">>> Now fold the screen back to normal laptop mode."
	watch_kwin 20 "$kw2"
	wait_bg
	local kwin_in_laptop
	kwin_in_laptop=$(kwin_tablet_prop tabletMode)
	sw_after=$(tablet_switch_devices "$INPUT_DEVICES" | paste -sd ';' -)

	ask "In tablet mode, did the keyboard or touchpad still react (a letter typed or the pointer moved)? (y = yes, n = no, s = not sure)"
	local input_answer=$ANSWER

	# Hardware signal
	local on off
	on=$(grep -c 'tablet-mode state 1' "$cap1" "$cap2" 2>/dev/null | awk -F: '{ s += $NF } END { print s + 0 }')
	off=$(grep -c 'tablet-mode state 0' "$cap1" "$cap2" 2>/dev/null | awk -F: '{ s += $NF } END { print s + 0 }')
	local swdetail="Switch device before: ${sw_before:-none}; after: ${sw_after:-none}; tablet-mode events seen: on $on, off $off."
	if [[ $have_cap -eq 0 ]]; then
		swdetail+=" (libinput events could not be recorded.)"
	fi
	if [[ $on -gt 0 && $off -gt 0 ]]; then
		set_item tabletswitch "PASS" "$swdetail The kernel reports the flip both ways."
	elif [[ $on -gt 0 || $off -gt 0 || (-z $sw_before && -n $sw_after) ]]; then
		set_item tabletswitch "WORKAROUND" "$swdetail The signal appeared only partly (the switch device may register on the first flip). Run the flip test once more to confirm."
	elif [[ $have_cap -eq 1 ]]; then
		set_item tabletswitch "FAIL" "$swdetail No flip signal from the hardware. Plan: manual iPad Mode toggle, or detection from the sensors, as a device fix."
	else
		set_item tabletswitch "UNKNOWN" "$swdetail"
	fi

	# Plasma's own tablet mode
	local kwlog
	kwlog=$(cat "$kw1" "$kw2" 2>/dev/null | paste -sd ' ' -)
	if [[ $kwin_in_tablet == "true" && $kwin_in_laptop == "false" ]]; then
		set_item kwintablet "PASS" "Plasma switched to tablet mode and back. Log: $kwlog"
	elif [[ $kwin_in_tablet == "unknown" ]]; then
		set_item kwintablet "UNKNOWN" "Could not read Plasma's tablet mode over D-Bus. Log: $kwlog"
	else
		set_item kwintablet "FAIL" "Plasma did not follow the flip (in tablet posture: $kwin_in_tablet, back in laptop posture: $kwin_in_laptop). Log: $kwlog"
	fi

	# Sensor and rotation
	local seen=""
	[[ -s $sens ]] && seen=$(orientations_in "$sens")
	if [[ -n $seen ]]; then
		local nseen
		nseen=$(tr ',' '\n' <<<"$seen" | wc -l)
		if [[ $nseen -ge 2 ]]; then
			set_item accel "PASS" "Sensor reported these positions: $seen."
		else
			set_item accel "FAIL" "Sensor reported only: $seen. It did not follow the turns."
		fi
	fi
	case $rot_answer in
	y) set_item rotation "PASS" "The screen turned the right way in tablet mode." ;;
	w) set_item rotation "WORKAROUND" "The screen turned the wrong way. Fix: a sensor direction correction (hwdb rule) as a device fix." ;;
	n)
		if [[ $kwin_in_tablet != "true" ]]; then
			set_item rotation "WORKAROUND" "The screen did not turn, but Plasma was not in tablet mode, and it only rotates in tablet mode by default. Plan: SulbOS's mode daemon rotates using the sensor."
		else
			set_item rotation "FAIL" "Plasma was in tablet mode but the screen did not turn."
		fi
		;;
	esac
	case $osk_answer in
	y) set_item osk "PASS" "On-screen keyboard appeared after a finger tap. $(trim "${DT[osk]%Not tried yet.}")" ;;
	n) set_item osk "FAIL" "No on-screen keyboard appeared. $(trim "${DT[osk]%Not tried yet.}")" ;;
	esac
	case $input_answer in
	n) set_item inputoff "PASS" "Keyboard and touchpad were ignored in tablet mode." ;;
	y) set_item inputoff "FAIL" "Keyboard or touchpad still worked in tablet mode, so keys can be pressed by accident. Plan: fix through the tablet switch or a device rule." ;;
	esac
}

guided_display() {
	local before after
	line
	say "EXTERNAL SCREEN"
	ask "Do you have a monitor or TV and an HDMI or USB-C cable to test now? (y = yes, s = skip)" ys
	[[ $ANSWER == "y" ]] || return 0
	before=$(connected_outputs)
	press_enter "Plug the cable into the laptop and the screen, wait 10 seconds, then press Enter."
	after=$(connected_outputs)
	ask "Did the picture appear on the external screen? (y = yes, n = no, s = skip)"
	case $ANSWER in
	y) set_item extdisplay "PASS" "External screen works (connected screens: $before before, $after after)." ;;
	n) set_item extdisplay "FAIL" "External screen did not show a picture (connected screens: $before before, $after after)." ;;
	esac
	press_enter "You can unplug it now. Press Enter."
}

guided_bluetooth() {
	[[ ${ST[bluetooth]} == "UNKNOWN" ]] || return 0
	line
	say "BLUETOOTH"
	ask "Do you want to pair a Bluetooth device now, for example earbuds? (y = yes, s = skip)" ys
	[[ $ANSWER == "y" ]] || return 0
	say "Put the device in pairing mode. Click the Bluetooth icon at the bottom right,"
	say "find your device in the list and connect it."
	ask "Did it connect (and play sound, if it is audio)? (y = yes, n = no, s = skip)"
	case $ANSWER in
	y) set_item bluetooth "PASS" "Paired and connected a device. ${DT[bluetooth]}" ;;
	n) set_item bluetooth "FAIL" "Could not pair or use a device. ${DT[bluetooth]}" ;;
	esac
}

guided_fingerprint() {
	[[ ${ST[fingerprint]} == "PASS" ]] && return 0
	line
	say "FINGERPRINT READER"
	ask "Does your laptop have a fingerprint reader? (y = yes, n = no, s = not sure)"
	case $ANSWER in
	y) set_item fingerprint "FAIL" "The laptop has a reader but Linux cannot use it. ${DT[fingerprint]}" ;;
	n) set_item fingerprint "PASS" "No fingerprint reader on this laptop, so there is nothing to support." ;;
	esac
}

guided_suspend() {
	line
	say "SLEEP AND WAKE (optional, do this last)"
	say "The laptop will go to sleep. Some PCs do not wake up properly from Linux."
	say "If the screen stays black after waking, hold the power button for 10 seconds."
	say "The report is saved before the test, so nothing is lost."
	ask "Test sleep now? (y = yes, s = skip)" ys
	[[ $ANSWER == "y" ]] || return 0
	write_report "$OUT_DIR/$REPORT_NAME"
	say "Saved. Going to sleep in 5 seconds. When the light changes, wait 10 seconds,"
	say "then press the power button briefly to wake it."
	countdown 5
	local t0
	t0=$(date +%s)
	systemctl suspend 2>/dev/null || say "Could not start sleep."
	sleep 5
	local waited=0
	while ((waited < 25)); do
		[[ "$(nmcli -t -f TYPE,STATE device 2>/dev/null | awk -F: '$1 == "wifi" { print $2; exit }')" == "connected" ]] && break
		sleep 1
		waited=$((waited + 1))
	done
	local slept=$(($(date +%s) - t0))
	local wifi_after
	wifi_after=$(nmcli -t -f TYPE,STATE device 2>/dev/null | awk -F: '$1 == "wifi" { print $2; exit }')
	ask "Welcome back. Did the screen, touch and keyboard all come back normally? (y = yes, n = no, s = skip)"
	local detail="Away for about $slept seconds; Wi-Fi after waking: ${wifi_after:-unknown}. ${DT[suspend]%Sleep not tried yet.}"
	case $ANSWER in
	y)
		if [[ $wifi_after == "connected" ]]; then
			set_item suspend "PASS" "$detail"
		else
			set_item suspend "WORKAROUND" "$detail Woke up, but Wi-Fi did not reconnect by itself."
		fi
		;;
	n) set_item suspend "FAIL" "$detail Something did not come back after sleep." ;;
	esac
}

# ---------------------------------------------------------------------------
# Watch modes (for Claude Code, which cannot answer questions)
# ---------------------------------------------------------------------------

watch_flip_mode() {
	local tmp log ramdir
	ramdir=$(ram_tmp_dir)
	if [[ -z $ramdir ]]; then
		say "No folder in memory is available for temporary files. Stopping without changes."
		return 1
	fi
	tmp=$(mktemp "$ramdir/sulbos-flip.XXXXXX")
	log=$(mktemp "$ramdir/sulbos-kwin.XXXXXX")
	say "Watching the tablet-mode signal for $WATCH_SECONDS seconds."
	say "Switch devices now: $(tablet_switch_devices "$INPUT_DEVICES" | paste -sd ';' -)"
	say "KWin tablet mode now: $(kwin_tablet_prop tabletMode) (available: $(kwin_tablet_prop tabletModeAvailable))"
	if ! start_switch_capture "$((WATCH_SECONDS + 2))" "$tmp"; then
		say "libinput events cannot be recorded (needs passwordless sudo and libinput-utils). Watching KWin only."
	fi
	watch_kwin "$WATCH_SECONDS" "$log"
	wait_bg
	say "libinput switch lines:"
	sed 's/^/  /' "$tmp"
	say "KWin tablet mode changes:"
	sed 's/^/  /' "$log"
	say "Switch devices now: $(tablet_switch_devices "$INPUT_DEVICES" | paste -sd ';' -)"
	rm -f -- "$tmp" "$log"
}

watch_rotation_mode() {
	local tmp ramdir
	if ! have monitor-sensor; then
		say "monitor-sensor is missing (package iio-sensor-proxy)."
		return 1
	fi
	ramdir=$(ram_tmp_dir)
	if [[ -z $ramdir ]]; then
		say "No folder in memory is available for temporary files. Stopping without changes."
		return 1
	fi
	tmp=$(mktemp "$ramdir/sulbos-rot.XXXXXX")
	say "Watching the rotation sensor for $WATCH_SECONDS seconds."
	start_sensor_capture "$WATCH_SECONDS" "$tmp"
	countdown "$WATCH_SECONDS"
	wait_bg
	say "Raw sensor output:"
	sed 's/^/  /' "$tmp"
	say "Positions seen: $(orientations_in "$tmp")"
	rm -f -- "$tmp"
}

# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------

md_cell() {
	local s=$1
	s=${s//|/\\|}
	s=${s//$'\n'/ }
	printf '%s' "$s"
}

raw_block() {
	# raw_block TITLE NAME [MAXLINES]
	local title=$1 name=$2 max=${3:-60} file
	file=$(raw_path "$name")
	[[ -s $file ]] || return 0
	printf '<details><summary>%s</summary>\n\n```text\n' "$title"
	head -n "$max" "$file"
	printf '```\n\n</details>\n\n'
}

write_report() {
	local file=$1 id n=0 pass=0 fail=0 work=0 unk=0
	local product bios vendor model
	vendor=$(sysval /sys/class/dmi/id/sys_vendor)
	model=$(sysval /sys/class/dmi/id/product_name)
	product="${vendor:-unknown vendor} ${model:-unknown model}"
	bios=$(sysval /sys/class/dmi/id/bios_version)
	for id in "${ORDER[@]}"; do
		case ${ST[$id]} in
		PASS) pass=$((pass + 1)) ;;
		FAIL) fail=$((fail + 1)) ;;
		WORKAROUND) work=$((work + 1)) ;;
		*) unk=$((unk + 1)) ;;
		esac
	done
	{
		printf '# Hardware report\n\n'
		# Backticks are Markdown code marks here, not shell.
		# shellcheck disable=SC2016
		printf 'Created by `tools/hw-audit.sh` version %s (%s mode) on %s UTC.\n\n' "$SCRIPT_VERSION" "$MODE" "$STARTED_AT"
		printf 'Machine: %s, BIOS %s.\n\n' "$(trim "$product")" "${bios:-unknown}"
		if [[ $IS_LIVE -eq 1 ]]; then
			printf 'Tested from a live USB session. Nothing on the internal disk was changed.\n\n'
		else
			printf 'Tested on an installed system. Nothing on the internal disk was changed.\n\n'
		fi
		printf 'This report holds no serial numbers, MAC addresses, Wi-Fi names, IP addresses or personal files.\n\n'
		printf '## Summary\n\nPASS: %s. FAIL: %s. WORKAROUND: %s. UNKNOWN: %s.\n\n' "$pass" "$fail" "$work" "$unk"
		printf 'Status meanings: PASS works. FAIL does not work. WORKAROUND works only with a fix or a different method. UNKNOWN not tested or not sure.\n\n'
		printf '| # | Item | Status | Details |\n|---|---|---|---|\n'
		for id in "${ORDER[@]}"; do
			n=$((n + 1))
			printf '| %s | %s | %s | %s |\n' "$n" "$(md_cell "${NM[$id]}")" "${ST[$id]}" "$(md_cell "${DT[$id]}")"
		done
		printf '\n'
		if [[ ${#NOTES[@]} -gt 0 ]]; then
			printf '## Notes\n\n'
			local nt
			for nt in "${NOTES[@]}"; do
				printf -- '* %s\n' "$nt"
			done
			printf '\n'
		fi
		printf '## Raw details\n\n'
		# shellcheck disable=SC2016
		printf 'All raw files are in the `%s` folder next to this report.\n\n' "$RAW_NAME"
		raw_block "Versions" versions
		raw_block "Model and firmware" model
		raw_block "PCI devices (lspci -nnk)" lspci 120
		raw_block "USB devices (lsusb)" lsusb 40
		raw_block "Disks (lsblk)" lsblk 40
		raw_block "Input devices by type" input-classes 40
		raw_block "Tablet-mode signal" tablet-signal
		raw_block "Flip test: to tablet (libinput)" flip-to-tablet
		raw_block "Flip test: to laptop (libinput)" flip-to-laptop
		raw_block "Plasma tablet mode during the flip" kwin-to-tablet
		raw_block "Plasma tablet mode during the unflip" kwin-to-laptop
		raw_block "Accelerometer" accelerometer
		raw_block "Rotation sensor output" rotation 40
		raw_block "Graphics as seen by KWin" kwin-graphics
		raw_block "Sound devices (wpctl status)" audio 60
		raw_block "Cameras" cameras
		raw_block "Battery" battery
		raw_block "Memory slots" memory-slots
		raw_block "Fingerprint" fingerprint
		raw_block "Kernel warnings (last 40 lines)" kernel-warnings 40
		raw_block "System errors (first 60 lines)" journal-errors 60
	} >"$file"
}

offer_usb_copy() {
	local -a targets=()
	local t src disk tran repo=""
	say ""
	line
	say "SAVE A COPY ON A USB STICK"
	if [[ $INTERACTIVE -eq 1 ]]; then
		say "If you want a copy on your second USB stick, plug it in now and open it once in Files"
		say "(or click it in the pop-up), so Linux opens it."
		press_enter "Press Enter when it is open, or just press Enter to skip."
	fi
	while read -r t src; do
		t=$(printf '%b' "$t")
		[[ $t == /run/media/* || $t == /media/* ]] || continue
		[[ $src == /dev/* ]] || continue
		disk=$(lsblk -no PKNAME "$src" 2>/dev/null | head -n1)
		[[ -n $disk ]] || disk=${src#/dev/}
		tran=$(lsblk -dno TRAN "/dev/$disk" 2>/dev/null)
		[[ $tran == "usb" ]] || continue
		[[ -w $t ]] || continue
		safe_write_dir "$t" || continue
		targets+=("$t")
	done < <(findmnt -rn -o TARGET,SOURCE 2>/dev/null)
	if [[ ${#targets[@]} -eq 0 ]]; then
		say "No open USB stick found. The report stays at: $OUT_DIR/$REPORT_NAME"
		return 0
	fi
	if [[ -n $SCRIPT_DIR && -f "$SCRIPT_DIR/../CLAUDE.md" ]]; then
		repo=$(cd "$SCRIPT_DIR/.." && pwd)
		if ! safe_write_dir "$repo"; then
			repo=""
		fi
	fi
	for t in "${targets[@]}"; do
		if [[ $INTERACTIVE -eq 1 ]]; then
			ask "Copy the report to the USB stick at $t ? (y = yes, n = no)" yn
			[[ $ANSWER == "y" ]] || continue
		elif [[ $MODE != "full" ]]; then
			say "USB stick found at $t. Copy the report yourself if you want it there."
			continue
		fi
		mkdir -p -- "$t/sulbos-hw-audit-results" &&
			cp -- "$OUT_DIR/$REPORT_NAME" "$t/sulbos-hw-audit-results/" &&
			cp -R -- "$RAW_DIR" "$t/sulbos-hw-audit-results/" &&
			say "Copied to $t/sulbos-hw-audit-results"
		if [[ -n $repo && $repo == "$t"* ]]; then
			cp -- "$OUT_DIR/$REPORT_NAME" "$repo/$REPORT_NAME" && say "Also saved as $repo/$REPORT_NAME"
		fi
		sync
	done
	say "Before unplugging the stick, use the Eject button next to it in Files."
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

usage() {
	# Print the comment block at the top of this file.
	if [[ -r ${BASH_SOURCE[0]:-} ]]; then
		awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "${BASH_SOURCE[0]}"
	else
		say "Usage: bash hw-audit.sh [--quick] [--watch-flip SECONDS] [--watch-rotation SECONDS] [--out DIR] [--no-install] [--install-tools]"
	fi
}

parse_args() {
	while [[ $# -gt 0 ]]; do
		case $1 in
		--quick) MODE="quick" ;;
		--watch-flip)
			MODE="watch-flip"
			if [[ ${2:-} =~ ^[0-9]+$ ]]; then
				WATCH_SECONDS=$2
				shift
			fi
			;;
		--watch-rotation)
			MODE="watch-rotation"
			if [[ ${2:-} =~ ^[0-9]+$ ]]; then
				WATCH_SECONDS=$2
				shift
			fi
			;;
		--out)
			OUT_DIR_ARG=${2:-}
			shift
			;;
		--no-install) ALLOW_INSTALL=0 ;;
		--install-tools) AUTO_INSTALL=1 ;;
		--version)
			say "hw-audit.sh $SCRIPT_VERSION"
			exit 0
			;;
		-h | --help)
			usage
			exit 0
			;;
		*)
			say "Unknown option: $1"
			usage
			exit 2
			;;
		esac
		shift
	done
	if ((WATCH_SECONDS < 5 || WATCH_SECONDS > 600)); then
		WATCH_SECONDS=30
	fi
}

register_items() {
	add_item versions "Software versions (Fedora, kernel, Plasma, KWin, Mesa)"
	add_item model "Model, BIOS version and firmware mode"
	add_item secureboot "Secure Boot"
	add_item cpu "Processor"
	add_item memory "Memory (RAM) and slots"
	add_item gpu "Graphics chip and driver"
	add_item storage "Internal SSD visible (storage mode)"
	add_item wifi "Wi-Fi"
	add_item bluetooth "Bluetooth"
	add_item speakers "Speakers"
	add_item headphones "Headphones"
	add_item microphone "Microphone"
	add_item webcam "Webcam"
	add_item touchscreen "Touchscreen"
	add_item pen "Pen"
	add_item touchpad "Touchpad and gestures"
	add_item brightness "Screen brightness keys"
	add_item mediakeys "Volume and media keys"
	add_item kbdlight "Keyboard backlight"
	add_item tabletswitch "Tablet-mode switch (hardware signal when flipped)"
	add_item kwintablet "Plasma tablet mode follows the flip"
	add_item accel "Accelerometer (rotation sensor)"
	add_item rotation "Screen rotation in tablet mode"
	add_item inputoff "Keyboard and touchpad ignored in tablet mode"
	add_item osk "On-screen keyboard"
	add_item battery "Battery (health and charge limit support)"
	add_item fingerprint "Fingerprint reader"
	add_item extdisplay "External display"
	add_item suspend "Sleep and wake"
	add_item journal "Kernel and system errors"
}

main() {
	parse_args "$@"
	SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)
	STARTED_AT=$(date -u '+%Y-%m-%d %H:%M')

	if [[ $EUID -eq 0 ]]; then
		say "Please run this as the normal user, without sudo. It asks for rights only when needed."
		exit 1
	fi

	if [[ $MODE == "full" ]]; then
		if [[ ! -t 0 ]] && (exec </dev/tty) 2>/dev/null; then
			exec </dev/tty
		fi
		if [[ -t 0 || ${HW_AUDIT_ASSUME_TTY:-0} == "1" ]]; then
			INTERACTIVE=1
		else
			say "No keyboard input is available, so running the automatic checks only (--quick)."
			MODE="quick"
		fi
	fi

	detect_live
	case $MODE in
	watch-flip)
		if sudo -n true 2>/dev/null; then SUDO_OK=1; fi
		watch_flip_mode
		exit $?
		;;
	watch-rotation)
		watch_rotation_mode
		exit $?
		;;
	esac

	trap on_interrupt INT TERM
	line
	say "SulbOS hardware audit, version $SCRIPT_VERSION"
	say "This only reads information. It does not change your laptop, its disk or its BIOS."
	if [[ $IS_LIVE -ne 1 ]]; then
		say "Note: this does not look like a live USB session."
	fi
	if [[ ${XDG_CURRENT_DESKTOP:-} != *KDE* ]]; then
		say "Note: this is not a KDE Plasma session, so some desktop checks will say UNKNOWN."
	fi
	line

	choose_output_dir
	prepare_raw_dir
	setup_sudo
	offer_tool_install
	register_items

	say "Collecting information (about one minute)..."
	collect_basics
	check_versions
	check_model
	check_secureboot
	check_cpu
	check_memory
	check_gpu
	check_storage
	check_wifi
	check_bluetooth
	check_audio_devices
	check_webcam_devices
	check_input_devices
	check_backlights
	check_tablet_signal_static
	check_accel_static
	check_osk_static
	check_battery
	check_fingerprint_static
	check_extdisplay_static
	check_suspend_static
	write_report "$OUT_DIR/$REPORT_NAME"
	say "First results saved."

	if [[ $MODE == "full" && $INTERACTIVE -eq 1 ]]; then
		say ""
		say "Now a few short tests that need you. Answer with a letter, then press Enter."
		say "You can type s to skip any test."
		guided_sound
		guided_webcam
		guided_touch_pen_touchpad
		guided_keys
		guided_flip
		guided_display
		guided_bluetooth
		guided_fingerprint
		guided_suspend
	fi

	check_journal
	write_report "$OUT_DIR/$REPORT_NAME"
	offer_usb_copy

	say ""
	line
	say "Finished. Report: $OUT_DIR/$REPORT_NAME"
	local id
	for id in "${ORDER[@]}"; do
		printf '  %-11s %s\n' "${ST[$id]}" "${NM[$id]}"
	done
	line
	say "Next: share HARDWARE_REPORT.md with Claude (see docs/PHASE0_GUIDE.md)."
	say "Everything in this live session, except what you copied to a USB stick,"
	say "is forgotten when you shut down."
}

# Run unless this file is being sourced (the unit tests source it).
if ! (return 0 2>/dev/null); then
	main "$@"
fi
