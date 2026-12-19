#!/usr/bin/env bash
# Unit tests for the user settings migrations (spec 6.5, D-036), with Plasma's commands faked.
# shellcheck disable=SC2015,SC2016 # test lines read "check && ok || bad" on purpose
set -euo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd)
tool=$here/system_files/usr/libexec/sulbos-migrate
real_migrations=$here/system_files/usr/share/sulbos/migrations
fails=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails + 1)); }

setup() {
	t=$(mktemp -d)
	export HOME=$t/home XDG_CONFIG_HOME=$t/home/.config XDG_STATE_HOME=$t/home/.local/state
	mkdir -p "$XDG_CONFIG_HOME" "$t/bin"
	# Fakes: record calls, write what the real commands would.
	cat >"$t/bin/plasma-apply-lookandfeel" <<'F'
#!/usr/bin/env bash
echo "lnf $*" >>"$HOME/calls"
printf '[KDE]\nLookAndFeelPackage=org.sulbos.desktop\n[General]\nColorScheme=SulbOSLight\n' >"$XDG_CONFIG_HOME/kdeglobals"
printf '[Containments][2][Applets][3]\nplugin=org.sulbos.dock\n' >"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
F
	cat >"$t/bin/plasma-apply-colorscheme" <<'F'
#!/usr/bin/env bash
echo "colors $*" >>"$HOME/calls"
F
	cat >"$t/bin/kwriteconfig6" <<'F'
#!/usr/bin/env bash
echo "kwrite $*" >>"$HOME/calls"
F
	printf '#!/bin/sh\nexit 0\n' >"$t/bin/notify-send"
	chmod +x "$t/bin"/*
	export PATH=$t/bin:$PATH
	export SULBOS_MIGRATIONS_DIR=$t/migrations
	mkdir -p "$SULBOS_MIGRATIONS_DIR"
	cp "$real_migrations"/*.sh "$SULBOS_MIGRATIONS_DIR/"
}

# 1. New user (no layout yet): nothing changes, marked done.
setup
"$tool" >/dev/null
[[ ! -e $HOME/calls ]] && grep -qx 0001 "$XDG_STATE_HOME/sulbos/migrations.applied" && ok "new user: no change, marked done" || bad "new user"
rm -rf "$t"

# 2. User from stock Kinoite (Breeze, stock panel): look applied, old files backed up.
setup
printf '[KDE]\nLookAndFeelPackage=org.kde.breeze.desktop\n[General]\nColorScheme=BreezeLight\n' >"$XDG_CONFIG_HOME/kdeglobals"
printf '[Containments][2][Applets][3]\nplugin=org.kde.plasma.icontasks\n' >"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
"$tool" >/dev/null
grep -q "lnf --apply org.sulbos.desktop --resetLayout" "$HOME/calls" && ok "old user: SulbOS look applied" || bad "old user: look not applied"
grep -q icontasks "$XDG_STATE_HOME/sulbos/backups/0001/plasma-org.kde.plasma.desktop-appletsrc" && ok "old user: old layout backed up" || bad "old user: no backup"
grep -qx 1 <(grep -c . "$XDG_STATE_HOME/sulbos/migrations.applied") && ok "old user: recorded once" || bad "old user: record"
# Second login: nothing runs again.
: >"$HOME/calls"
"$tool" >/dev/null
[[ ! -s $HOME/calls ]] && ok "second login: idempotent" || bad "second login ran again"

# 3. Rollback: OS without migration 0001 restores the old files.
rm -f "$SULBOS_MIGRATIONS_DIR"/0001-*.sh
"$tool" >/dev/null
grep -q icontasks "$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc" && grep -q breeze "$XDG_CONFIG_HOME/kdeglobals" && ok "rollback: old settings restored" || bad "rollback: not restored"
! grep -qx 0001 "$XDG_STATE_HOME/sulbos/migrations.applied" && ok "rollback: record removed" || bad "rollback: record kept"
[[ ! -e $XDG_CONFIG_HOME/plasmarc ]] && ok "rollback: files that did not exist stay absent" || bad "rollback: absent file came back"
rm -rf "$t"

# 4. Dark user keeps dark.
setup
printf '[KDE]\nLookAndFeelPackage=org.kde.breezedark.desktop\n[General]\nColorScheme=BreezeDark\n' >"$XDG_CONFIG_HOME/kdeglobals"
printf 'plugin=org.kde.plasma.icontasks\n' >"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
"$tool" >/dev/null
grep -q "colors SulbOSDark" "$HOME/calls" && grep -q "sulbos-dark" "$HOME/calls" && ok "dark user: stays dark" || bad "dark user"
rm -rf "$t"

# 5. A failing migration restores what it touched and is not recorded.
setup
printf '[KDE]\nLookAndFeelPackage=org.kde.breeze.desktop\n' >"$XDG_CONFIG_HOME/kdeglobals"
printf 'plugin=org.kde.plasma.icontasks\n' >"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
printf '#!/usr/bin/env bash\nprintf broken >"$XDG_CONFIG_HOME/kdeglobals"\nexit 1\n' >"$t/bin/plasma-apply-lookandfeel"
"$tool" >/dev/null
grep -q breeze "$XDG_CONFIG_HOME/kdeglobals" && ! grep -qx 0001 "$XDG_STATE_HOME/sulbos/migrations.applied" && ok "failure: settings restored, not recorded" || bad "failure handling"
rm -rf "$t"

# 6. Account made by the first-boot wizard (it applies Breeze) before any layout exists.
setup
printf '[KDE]\nLookAndFeelPackage=org.kde.breeze.desktop\n' >"$XDG_CONFIG_HOME/kdeglobals"
"$tool" >/dev/null
grep -q "lnf --apply org.sulbos.desktop" "$HOME/calls" && ok "wizard account: SulbOS look applied" || bad "wizard account"
rm -rf "$t"

# 7. SulbOS user with the SulbOS layout: nothing to do.
setup
printf '[KDE]\nLookAndFeelPackage=org.sulbos.desktop\n' >"$XDG_CONFIG_HOME/kdeglobals"
printf 'plugin=org.sulbos.dock\n' >"$XDG_CONFIG_HOME/plasma-org.kde.plasma.desktop-appletsrc"
"$tool" >/dev/null
[[ ! -e $HOME/calls ]] && ok "SulbOS user: untouched" || bad "SulbOS user changed"
rm -rf "$t"

((fails == 0)) && echo "sulbos-migrate: all tests passed" || { echo "sulbos-migrate: $fails failed"; exit 1; }
