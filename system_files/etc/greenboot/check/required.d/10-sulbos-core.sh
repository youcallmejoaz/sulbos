#!/bin/bash
# SulbOS required boot health check (spec 6.4, DECISIONS.md D-008).
# Local checks only: no network access needed, so a laptop without internet still passes.
# If this fails on repeated boots, greenboot rolls back to the previous image.

set -u

# Services that must be running for a usable desktop.
required_units=(
	dbus.service
	systemd-logind.service
	NetworkManager.service
	display-manager.service
)

# How long to wait for slow starts on 2018 hardware.
timeout_s=${SULBOS_HEALTH_TIMEOUT:-120}

status=0
for unit in "${required_units[@]}"; do
	waited=0
	until [[ $(systemctl is-active "$unit" 2>/dev/null) == active ]]; do
		if [[ $(systemctl is-active "$unit" 2>/dev/null) == failed ]] || ((waited >= timeout_s)); then
			echo "SulbOS health: FAIL $unit is $(systemctl is-active "$unit" 2>/dev/null)"
			status=1
			break
		fi
		sleep 2
		waited=$((waited + 2))
	done
	if [[ $(systemctl is-active "$unit" 2>/dev/null) == active ]]; then
		echo "SulbOS health: PASS $unit"
	fi
done

# The login manager must not be crash looping.
restarts=$(systemctl show -p NRestarts --value display-manager.service 2>/dev/null || echo 0)
if [[ ${restarts:-0} =~ ^[0-9]+$ ]] && ((restarts > 2)); then
	echo "SulbOS health: FAIL display-manager.service restarted $restarts times"
	status=1
fi

exit "$status"
