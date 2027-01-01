#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the default sync scope created with an audit
#               (database/sync_scopes/<audit>_inventory_sync_scope.txt, db_sync.txt field 4)
# Usage       : gmake check_validate   (or: sh validate/sync-scope/run.sh, from the cawk root)
# Note        : a temporary audit is created and deleted ; its line is removed from db_sync.txt at the end
#               Runs in turn, not in VALIDATE_PARALLEL: the missing scope file case leaves db_sync.txt invalid for a moment
#==============================================================================

AUDIT=scopetest
SCOPE="database/sync_scopes/${AUDIT}_inventory_sync_scope.txt"

if [ ! -f Makefile ] || [ ! -d validate/sync-scope ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi
# leftover of an interrupted previous run (clean never removes the run_<audit> directories): delete it first,
# so create_audit below never fails on "already exists"
gmake delete_audit_force audit=$AUDIT FORCE=yes > /dev/null 2>&1 || true
for d in "tests/run_$AUDIT" "exceptions/run_$AUDIT" "confs/run_$AUDIT" "reports/run_$AUDIT"; do
	if [ -e "$d" ] || [ -L "$d" ]; then
		echo "cawk error: audit $AUDIT leftover ($d is present) and could not be deleted, remove $d then rerun ----"
		exit 2
	fi
done

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0

cleanup() {
	gmake delete_audit_force audit=$AUDIT FORCE=yes > /dev/null 2>&1
	rm -f "$SCOPE"
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk sync-scope case pass : $desc"
	else fail=$((fail+1)); echo "cawk sync-scope case error : $desc"; fi
}
tn() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then fail=$((fail+1)); echo "cawk sync-scope case error : $desc"
	else pass=$((pass+1)); echo "cawk sync-scope case pass : $desc"; fi
}

# two fake confs of the same supplier
mkdir "$W/confs" && cp confs/repo/confs.cisco-ios/conf_0 "$W/confs/r1" && cp "$W/confs/r1" "$W/confs/r2" || exit 2

nlinks() { find "confs/run_$AUDIT" -type l 2>/dev/null | wc -l | tr -d ' '; }
setdir() {
	gmake database_sync_update audit=$AUDIT dir="$W/confs/" regexinventory='.*' scope="$1" regexos='.*' regexpathexclude=none regexinventoryexclude=none > /dev/null 2>&1
}

gmake create_audit audit=$AUDIT > /dev/null 2>&1 || { echo "cawk error: create_audit failed ----"; exit 2; }

t "create_audit: db_sync.txt scope is the default file" grep -q "^$AUDIT .* $SCOPE .*" database/db_sync.txt
t "create_audit: default scope file created" test -f "$SCOPE"
t "create_audit: default scope file is empty" test ! -s "$SCOPE"
t "check_database accepts a named audit (db_info.txt, db_exception.txt) and the default scope entry" gmake check_database

setdir "$SCOPE"
gmake sync_run audit=$AUDIT > "$W/s1.log" 2>&1
t "empty default scope: no filter, both confs synced" test "$(nlinks)" = 2

echo "# comment" > "$SCOPE"; echo "" >> "$SCOPE"; echo "r1" >> "$SCOPE"
gmake sync_run audit=$AUDIT > "$W/s2.log" 2>&1
t "scope with one device: only that conf synced" test "$(nlinks)" = 1

echo "/some/path/r2" > "$SCOPE"
gmake sync_run audit=$AUDIT > "$W/s3.log" 2>&1
t "scope with a path: the device name is the base name" test "$(nlinks)" = 1

rm -f "$SCOPE"
gmake sync_run audit=$AUDIT > "$W/s4.log" 2>&1
tn "missing scope file: sync_run fails" test $? -eq 0
t "missing scope file: explicit message" grep -q "scope file .* not found" "logs/run_$AUDIT/sync_cawk_conf.$AUDIT.err"

setdir none
gmake sync_run audit=$AUDIT > "$W/s5.log" 2>&1
t "scope=none: no filter" test "$(nlinks)" = 2

# same conf name in two source paths (db_sync.txt paths "a/,b/" read in that order): the last one wins, no exit 1
mkdir "$W/a" "$W/b" && cp "$W/confs/r1" "$W/a/r1" && cp "$W/confs/r1" "$W/b/r1" || exit 2
gmake database_sync_update audit=$AUDIT dir="$W/a/,$W/b/" regexinventory='.*' scope=none regexos='.*' regexpathexclude=none regexinventoryexclude=none > /dev/null 2>&1
gmake sync_run audit=$AUDIT > "$W/s6.log" 2>&1
t "same name in two paths: sync_run succeeds" test $? -eq 0
t "same name in two paths: one link" test "$(nlinks)" = 1
t "same name in two paths: the link points to the last path" test "$(readlink "confs/run_$AUDIT/confs.cisco-ios/r1")" = "$W/b/r1"
t "same name in two paths: replacement reported" grep -q "cawk soft link replaced" "$W/s6.log"
t "same name in two paths: no error logged" test ! -s "logs/run_$AUDIT/sync_cawk_conf.$AUDIT.err"

: > "$SCOPE"
gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1
tn "delete_audit removes the default scope file" test -e "$SCOPE"
tn "delete_audit removes the audit line of db_sync.txt" grep -q "^$AUDIT " database/db_sync.txt

echo "cawk sync-scope : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
