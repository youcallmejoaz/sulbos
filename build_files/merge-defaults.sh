#!/usr/bin/env bash
# Merges SulbOS defaults (build_files/defaults/<file>) into /etc/xdg/<file> key by key with
# kwriteconfig6, so the base image's own system defaults (Fedora's) are kept, not replaced.
set -euo pipefail
dir=$1
for src in "$dir"/*; do
	file=/etc/xdg/$(basename "$src")
	group=
	while IFS= read -r line || [[ -n $line ]]; do
		[[ -z $line || $line == \#* ]] && continue
		if [[ $line =~ ^\[(.*)\]$ ]]; then
			group=${BASH_REMATCH[1]}
			continue
		fi
		key=${line%%=*}
		value=${line#*=}
		kwriteconfig6 --file "$file" --group "$group" --key "$key" -- "$value"
	done <"$src"
	echo "== $file"
	cat "$file"
done
