#!/bin/bash
# Checks inside the built image (no boot needed). Run: tests/image/inspect.sh IMAGE
# Exits non-zero if the single update path or the health checks are missing.
set -euo pipefail

image=${1:?usage: inspect.sh IMAGE}

podman run --rm --entrypoint /bin/bash "$image" -s <<'INNER'
set -u
fail=0
pass() { echo "PASS $*"; }
bad() { echo "FAIL $*"; fail=1; }

echo "== OS =="
. /etc/os-release && echo "$PRETTY_NAME"
rpm -q kernel plasma-workspace kwin bootc greenboot 2>&1 || true

echo "== Single update path (D-007) =="
for unit in rpm-ostreed-automatic.timer bootc-fetch-apply-updates.timer flatpak-system-update.timer uupd.timer ublue-update.timer; do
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
echo "-- greenboot units:"
for u in $(rpm -ql greenboot | grep -E '\.(service|timer)$' | xargs -rn1 basename); do
	echo "   $u: $(systemctl is-enabled "$u" 2>/dev/null || true)"
done

exit $fail
INNER
