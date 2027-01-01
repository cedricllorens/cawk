#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the supplier detection of the sync
#               (common/sync_cawk_conf.gawk.template, function check_config_type):
#               every configuration listed in validate/sync-detect/expected.txt
#               (supplier/conf of confs/repo) must land in confs.<supplier>/
# Usage       : gmake check_validate   (or: sh validate/sync-detect/run.sh, from the cawk root)
# Note        : works in a temporary directory, the cawk tree is not modified
#               (except the compiled common/sync_cawk_conf.gawk, a build product)
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/sync-detect ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi
if [ ! -f validate/sync-detect/expected.txt ]; then
	echo "cawk error: validate/sync-detect/expected.txt not found ----"
	exit 2
fi

gmake common/sync_cawk_conf.gawk > /dev/null 2>&1 || { echo "cawk error: sync_cawk_conf.gawk build failed ----"; exit 2; }
[ -x common/sync_cawk_conf.gawk ] || { echo "cawk error: common/sync_cawk_conf.gawk is not executable ----"; exit 2; }

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
trap 'exit 2' INT TERM

root=$(pwd)
pass=0
fail=0

# one sync run per supplier directory, on every conf of the directory
for d in confs/repo/confs.*; do
	[ -d "$d" ] || continue
	supplier=${d#confs/repo/confs.}
	mkdir -p "$W/out.$supplier" && ln -s "$root/common" "$W/out.$supplier/common" || exit 2  # the gawk @include "common/..." is read from the current directory
	( cd "$W/out.$supplier" && "$root/common/sync_cawk_conf.gawk" "$root/$d/" ".*" "$root/none" ".*" none none ) > "$W/log.$supplier" 2>&1 || {
		echo "cawk sync-detect case error : $supplier: sync script failed"; fail=$((fail+1)); }
done

grep -v '^[[:space:]]*\(#\|$\)' validate/sync-detect/expected.txt | while read -r entry; do
	supplier=${entry%%/*}
	name=${entry#*/}
	if [ ! -e "confs/repo/confs.$supplier/$name" ]; then
		echo "cawk sync-detect case error : $entry listed but confs/repo/confs.$supplier/$name does not exist"
	elif [ -L "$W/out.$supplier/confs.$supplier/$name" ]; then
		echo "cawk sync-detect case pass : $entry"
	else
		got=$(find "$W/out.$supplier" -name "$name" \( -type l -o -type f \) 2>/dev/null | sed 's|.*/confs\.||; s|/.*||' | head -n 1)
		[ -n "$got" ] || got="unknown (not synced)"
		echo "cawk sync-detect case error : $entry detected as $got"
	fi
done > "$W/result.txt"

# fixtures: a conf alone in a directory, the expected supplier (or unknown = not synced) is in fixtures.txt
grep -v '^[[:space:]]*\(#\|$\)' validate/sync-detect/fixtures.txt | while read -r want fx; do
	if [ ! -f "validate/sync-detect/fixtures/$fx" ]; then
		echo "cawk sync-detect case error : fixture $fx listed but validate/sync-detect/fixtures/$fx does not exist"
		continue
	fi
	mkdir -p "$W/fx.$fx/src" "$W/fx.$fx/out" && ln -s "$root/common" "$W/fx.$fx/out/common" || exit 2
	cp "validate/sync-detect/fixtures/$fx" "$W/fx.$fx/src/$fx"
	( cd "$W/fx.$fx/out" && "$root/common/sync_cawk_conf.gawk" "$W/fx.$fx/src/" ".*" "$root/none" ".*" none none ) > "$W/fx.$fx/log" 2>&1
	got=$(find "$W/fx.$fx/out" -name "$fx" \( -type l -o -type f \) 2>/dev/null | sed 's|.*/confs\.||; s|/.*||' | head -n 1)
	[ -n "$got" ] || got="unknown"
	if [ "$got" = "$want" ]; then
		echo "cawk sync-detect case pass : fixture $fx -> $got"
	else
		echo "cawk sync-detect case error : fixture $fx detected as $got, expected $want"
	fi
done >> "$W/result.txt"

cat "$W/result.txt"
pass=$(grep -c 'case pass' "$W/result.txt")
fail=$((fail + $(grep -c 'case error' "$W/result.txt")))
echo "cawk validate sync-detect: $pass pass, $fail error ----"
[ "$fail" -eq 0 ]
