#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the directories of a named audit (cawk_audit_dirs of support/Makefile.support.vars.mk):
#               created by create_audit, recreated empty by check_audit when missing (with a cawk warning), never for an
#               audit not listed by list_audit, broken symbolic link refused, removed by delete_audit,
#               delete_audit_force removes a broken audit even when partial (no existence check),
#               check_database under the db lock never reads a half-deleted audit (parallel create/delete)
# Usage       : gmake check_validate   (or: sh validate/audit-dirs/run.sh, from the cawk root)
# Note        : a temporary audit is created and deleted ; no assessment is run
#==============================================================================

AUDIT=zz_auditdirs

if [ ! -f Makefile ] || [ ! -d validate/audit-dirs ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi
# leftover of an interrupted previous run (clean never removes the run_<audit> directories): delete it first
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
	[ -d "$W/tests_saved" ] && [ ! -e "tests/run_$AUDIT" ] && mv "$W/tests_saved" "tests/run_$AUDIT"
	[ -L "logs/run_$AUDIT" ] && rm -f "logs/run_$AUDIT"
	gmake delete_audit_force audit=$AUDIT FORCE=yes > /dev/null 2>&1
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

ok() { pass=$((pass+1)); echo "cawk audit-dirs case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk audit-dirs case NOK  : $1"; }

# the list comes from the makefiles themselves: the suite follows any change of cawk_audit_dirs
DIRS=$(gmake --no-print-directory --eval 'zz_print_audit_dirs: ; @echo $(call cawk_audit_dirs,'"$AUDIT"')' zz_print_audit_dirs 2>&1) \
	|| { echo "cawk error: cannot read cawk_audit_dirs: $DIRS ----"; exit 1; }
[ -n "$DIRS" ] && ok "cawk_audit_dirs is not empty" || nok "cawk_audit_dirs is empty"
for d in "confs/run_$AUDIT" "exceptions/run_$AUDIT" "reports/run_$AUDIT" "reports/run_$AUDIT/archives" "logs/run_$AUDIT" "database/data_set/run_$AUDIT"; do
	case " $DIRS " in *" $d "*) ok "cawk_audit_dirs holds $d" ;; *) nok "cawk_audit_dirs misses $d" ;; esac
done
case " $DIRS " in *" tests/run_$AUDIT "*) nok "tests/run_$AUDIT must not be in cawk_audit_dirs (it defines the audit)" ;; *) ok "tests/run_$AUDIT not in cawk_audit_dirs" ;; esac

# 1 create_audit creates every directory of the list
gmake create_audit audit=$AUDIT > "$W/create.log" 2>&1 || { cat "$W/create.log"; echo "cawk error: create_audit audit=$AUDIT failed ----"; exit 1; }
for d in tests/run_$AUDIT $DIRS; do
	[ -d "$d" ] && ok "create_audit creates $d" || nok "create_audit does not create $d"
done
out=$(gmake create_audit audit=$AUDIT 2>&1) && nok "a second create_audit exits 0" || {
	echo "$out" | grep -q "^cawk error: audit=$AUDIT already exists" && ok "a second create_audit is refused" || nok "a second create_audit: no explicit message: $out"; }

# 2 an existing audit with every directory: check_audit is silent
out=$(gmake --no-print-directory check_audit audit=$AUDIT 2>&1) && [ -z "$out" ] && ok "check_audit of a complete audit is silent" || nok "check_audit of a complete audit: $out"

# 3 every directory removed alone is recreated empty, with a cawk warning
for d in $DIRS; do
	rm -rf "$d"
	out=$(gmake --no-print-directory check_audit audit=$AUDIT 2>&1); rc=$?
	if [ $rc -eq 0 ] && [ -d "$d" ] && echo "$out" | grep -qx "cawk warning: audit $AUDIT: missing directory $d created ----"; then
		ok "check_audit recreates $d"
	else
		nok "check_audit does not recreate $d (rc=$rc): $out"
	fi
done
[ -z "$(ls -A "exceptions/run_$AUDIT")" ] && ok "exceptions/run_$AUDIT recreated empty (no copy of exceptions/repo)" || nok "exceptions/run_$AUDIT recreated with a content"

# 4 every directory removed at once
for d in $DIRS; do rm -rf "$d"; done
gmake --no-print-directory check_audit audit=$AUDIT > "$W/all.log" 2>&1 && ok "check_audit with every directory missing exits 0" || nok "check_audit with every directory missing fails: $(cat "$W/all.log")"
for d in $DIRS; do [ -d "$d" ] || nok "$d not recreated when every directory is missing"; done

# 5 status audit= goes through check_audit: a missing confs directory is repaired, status succeeds
rm -rf "confs/run_$AUDIT"
gmake --no-print-directory status audit=$AUDIT > "$W/status.log" 2>&1 && [ -d "confs/run_$AUDIT" ] && ok "status audit= repairs a missing directory" || nok "status audit= with confs/run_$AUDIT missing: $(cat "$W/status.log")"

# 6 a broken symbolic link is refused, never replaced
rm -rf "logs/run_$AUDIT" && ln -s "$W/no_such_dir" "logs/run_$AUDIT"
out=$(gmake --no-print-directory check_audit audit=$AUDIT 2>&1) && nok "check_audit accepts a broken symbolic link" || {
	echo "$out" | grep -q "^cawk error: audit $AUDIT: logs/run_$AUDIT is a broken symbolic link" && ok "broken symbolic link refused" || nok "broken symbolic link: no explicit message: $out"; }
[ -L "logs/run_$AUDIT" ] && ok "broken symbolic link kept" || nok "broken symbolic link replaced"
rm -f "logs/run_$AUDIT" && mkdir "logs/run_$AUDIT"

# 7 tests/run_<audit> defines the audit: missing, the audit does not exist and nothing is recreated
mv "tests/run_$AUDIT" "$W/tests_saved" && rm -rf "confs/run_$AUDIT"
out=$(gmake --no-print-directory check_audit audit=$AUDIT 2>&1) && nok "check_audit without tests/run_$AUDIT exits 0" || {
	echo "$out" | grep -q "^cawk error: audit $AUDIT does not exist" && ok "without tests/run_$AUDIT the audit does not exist" || nok "without tests/run_$AUDIT: no explicit message: $out"; }
[ ! -e "confs/run_$AUDIT" ] && ok "nothing recreated for an audit not listed by list_audit" || nok "confs/run_$AUDIT recreated for an audit not listed by list_audit"
mv "$W/tests_saved" "tests/run_$AUDIT" && mkdir "confs/run_$AUDIT"

# 8 a name with a path never creates anything outside the cawk tree
out=$(gmake --no-print-directory check_audit "audit=../$AUDIT" 2>&1) && nok "check_audit audit=../$AUDIT exits 0" || ok "check_audit audit=../$AUDIT refused"
[ ! -e "confs/run_.." ] && [ ! -e "reports/run_.." ] && ok "audit=../$AUDIT creates no directory" || nok "audit=../$AUDIT created a directory"

# 9 delete_audit removes tests/run_<audit> and every directory of the list
gmake delete_audit audit=$AUDIT FORCE=yes > "$W/delete.log" 2>&1 || nok "delete_audit failed: $(cat "$W/delete.log")"
for d in tests/run_$AUDIT $DIRS; do
	[ ! -e "$d" ] && ok "delete_audit removes $d" || nok "delete_audit leaves $d"
done

# 10 delete_audit_force guards: FORCE=yes, reserved names, name charset, no supplier=
out=$(gmake --no-print-directory delete_audit_force audit=$AUDIT 2>&1) && nok "delete_audit_force without FORCE=yes exits 0" || {
	echo "$out" | grep -q "^cawk error: FORCE=yes must be set to run delete_audit_force" && ok "delete_audit_force without FORCE=yes refused" || nok "without FORCE=yes: no explicit message: $out"; }
out=$(gmake --no-print-directory delete_audit_force audit=repo FORCE=yes 2>&1) && nok "delete_audit_force audit=repo exits 0" || {
	echo "$out" | grep -q "^cawk error: audit name <repo> is reserved" && ok "delete_audit_force audit=repo refused (reserved name)" || nok "audit=repo: no explicit message: $out"; }
out=$(gmake --no-print-directory delete_audit_force "audit=../$AUDIT" FORCE=yes 2>&1) && nok "delete_audit_force audit=../$AUDIT exits 0" || ok "delete_audit_force audit=../$AUDIT refused (charset)"
[ ! -e "confs/run_.." ] && [ ! -e "reports/run_.." ] && ok "audit=../$AUDIT removes nothing" || nok "audit=../$AUDIT touched a path"
out=$(gmake --no-print-directory delete_audit_force audit=$AUDIT supplier=cisco-ios FORCE=yes 2>&1) && nok "delete_audit_force with supplier= exits 0" || {
	echo "$out" | grep -q "^cawk error: delete_audit_force removes the whole audit, no supplier=" && ok "delete_audit_force with supplier= refused" || nok "supplier=: no explicit message: $out"; }

# 11 delete_audit_force on a nonexistent audit: warning, exit 0
out=$(gmake --no-print-directory delete_audit_force audit=$AUDIT FORCE=yes 2>&1) && {
	echo "$out" | grep -q "^cawk warning: audit $AUDIT does not exist, nothing to remove" && ok "delete_audit_force on a nonexistent audit warns and exits 0" || nok "nonexistent audit: no explicit warning: $out"
	echo "$out" | grep -q "^cawk delete_audit_force audit=$AUDIT done" && ok "delete_audit_force done message" || nok "no done message: $out"; } || nok "delete_audit_force on a nonexistent audit failed: $out"

# 12 a broken audit (partial leftover): delete_audit refuses it, delete_audit_force removes everything
gmake create_audit audit=$AUDIT > /dev/null 2>&1 || { echo "cawk error: create_audit failed ----"; exit 1; }
rm -rf "tests/run_$AUDIT" "reports/run_$AUDIT"
out=$(gmake delete_audit audit=$AUDIT FORCE=yes 2>&1) && nok "delete_audit on a partial audit exits 0" || {
	echo "$out" | grep -q "^cawk error: audit $AUDIT does not exist" && ok "delete_audit refuses a partial audit" || nok "partial audit: no explicit message: $out"; }
out=$(gmake --no-print-directory delete_audit_force audit=$AUDIT FORCE=yes 2>&1) || nok "delete_audit_force on a partial audit failed: $out"
echo "$out" | grep -q "^cawk warning: audit $AUDIT is incomplete (broken audit)" && ok "delete_audit_force warns on a broken audit" || nok "no incomplete warning: $out"
echo "$out" | grep -q "^cawk delete_audit_force audit=$AUDIT done" && ok "delete_audit_force done message" || nok "no done message: $out"
left=0
for d in "exceptions/run_$AUDIT" "confs/run_$AUDIT" "logs/run_$AUDIT" "database/data_set/run_$AUDIT" "database/sync_scopes/${AUDIT}_inventory_sync_scope.txt"; do
	[ -e "$d" ] && { left=1; nok "delete_audit_force leaves $d"; }
done
[ $left -eq 0 ] && ok "delete_audit_force removes every leftover of a broken audit"
grep -q "^$AUDIT " database/db_sync.txt && nok "db_sync.txt still holds $AUDIT" || ok "delete_audit_force removes the db_sync.txt line"
grep -q "^$AUDIT$$" database/db_preaudit.txt && nok "db_preaudit.txt still holds $AUDIT" || ok "delete_audit_force removes the db_preaudit.txt line"

# 13 check_database takes the db lock in read: it never reads a half-deleted audit. The audit is created and
#    deleted in the background (one single db lock section per delete) while check_database runs in a loop
gmake create_audit audit=$AUDIT > /dev/null 2>&1 || { echo "cawk error: create_audit failed ----"; exit 1; }
cdfail=0
( i=0; while [ $i -lt 4 ]; do
	gmake delete_audit_force audit=$AUDIT FORCE=yes > /dev/null 2>&1
	gmake create_audit audit=$AUDIT > /dev/null 2>&1
	i=$((i+1))
  done ) &
bg=$!
i=0
while [ $i -lt 10 ]; do
	gmake --no-print-directory check_database > /dev/null 2>&1 || cdfail=$((cdfail+1))
	i=$((i+1))
done
wait $bg
gmake delete_audit_force audit=$AUDIT FORCE=yes > /dev/null 2>&1
[ $cdfail -eq 0 ] && ok "check_database under the db lock: 0 failure over 10 runs during 4 create/delete cycles" || nok "check_database failed $cdfail/10 during parallel create/delete"

echo "cawk audit-dirs: $pass pass, $fail NOK ----"
[ $fail -eq 0 ] || { echo "cawk error: validate/audit-dirs failed ----"; exit 1; }
echo "cawk validate audit-dirs done ----"
