# shellcheck shell=bash disable=SC2034
# 0001: the SulbOS look and layout (Phase 4, D-030, D-036) for a user made before SulbOS had it,
# for example the account created on stock Fedora Kinoite before switching to SulbOS (D-029),
# or by Fedora's first-boot wizard, which applies Breeze. Keeps the user's light or dark choice.
FILES=(kdeglobals kwinrc plasmarc kscreenlockerrc darklyrc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc)
MESSAGE="The SulbOS look is on. Your previous desktop settings are saved and come back if you go back to an older version."

migration_needed() {
	local cfg=${XDG_CONFIG_HOME:-$HOME/.config} lnf layout
	layout=$cfg/plasma-org.kde.plasma.desktop-appletsrc
	lnf=$(sed -n 's/^LookAndFeelPackage=//p' "$cfg/kdeglobals" 2>/dev/null | tail -n 1)
	# Another look was applied (stock Kinoite, or the first-boot wizard's Breeze).
	[[ -n $lnf && $lnf != org.sulbos.desktop ]] && return 0
	# A desktop layout from before SulbOS (no SulbOS Dock in it).
	[[ -f $layout ]] && ! grep -q 'plugin=org.sulbos.dock' "$layout" && return 0
	# Otherwise this is a SulbOS user already, or a new one the layout script is setting up.
	return 1
}

migration_apply() {
	local scheme dark=0
	scheme=$(sed -n 's/^ColorScheme=//p' "${XDG_CONFIG_HOME:-$HOME/.config}/kdeglobals" 2>/dev/null | tail -n 1)
	[[ $scheme == *Dark* ]] && dark=1
	plasma-apply-lookandfeel --apply org.sulbos.desktop --resetLayout || return 1
	if ((dark)); then
		plasma-apply-colorscheme SulbOSDark >/dev/null || kwriteconfig6 --file kdeglobals --group General --key ColorScheme SulbOSDark
		kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__sulbos-dark
	fi
	return 0
}
