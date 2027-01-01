#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the atomic creation of an audit (create_audit) and of the readers of the
#               catalogs: create_audit runs under the db lock with the run marker run_<audit>, copies through
#               ".new." staging siblings renamed at the end (tests/run_<audit> last), so
#               - two create_audit of the same name in parallel: exactly one succeeds, no repo/ nested in the copy
#               - exceptions_build / catalog_build_audit running in a loop beside create_audit never write a
#                 partial line in db_exception.txt / db_info.txt, check_database stays OK
#               - no ".new." staging directory is left, a living run marker of the audit refuses the creation
#               - create_audit audit= supplier= puts a removed supplier back through the same staging
#               - an unreadable exception file makes exceptions_build fail (cawk error:) and leaves
#                 db_exception.txt byte-identical (never a partial database)
# Usage       : gmake check_validate   (or: sh validate/create-audit-race/run.sh, from the cawk root)
# Note        : runs in turn (global targets exceptions_build, catalog_build_audit, check_database; one
#               temporary audit, deleted on exit). A second pass with SHELL="busybox sh" when busybox exists
#==============================================================================

if [ ! -f Makefile ] || [ ! -d support ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
command -v gmake > /dev/null 2>&1 || { echo "cawk error: gmake not found ----"; exit 1; }

XSHELL=${XSHELL:-}
# gm ARGS... : gmake, with the recipe shell XSHELL when set (busybox sh)
gm() { if [ -n "$XSHELL" ]; then gmake SHELL="$XSHELL" "$@"; else gmake "$@"; fi; }
A=zzcreate$$
. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 1
cleanup() {
	gm delete_audit_force audit="$A" FORCE=yes > /dev/null 2>&1
	rm -f exceptions/run_"$A"/*.chmodtest 2>/dev/null
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

pass=0
fail=0
ok() { pass=$((pass+1)); echo "cawk create-audit-race case pass : $1"; }
ko() { fail=$((fail+1)); echo "cawk create-audit-race case error : $1"; }
# chk DESC CMD... : the command succeeds
chk() { d="$1"; shift; if "$@" > /dev/null 2>&1; then ok "$d"; else ko "$d"; fi; }

# db_clean : every line of the two generated databases has its columns (db_info 9, db_exception 6)
db_clean() {
	awk -F';' 'NF != 9 { bad = 1 } END { exit bad }' database/db_info.txt && awk -F';' 'NF != 6 { bad = 1 } END { exit bad }' database/db_exception.txt
}
no_staging() { [ -z "$(find tests exceptions confs -name '.new.*' 2>/dev/null)" ]; }

# 1 a living run marker of the audit refuses the creation, nothing is created
mkdir -p .cawk-lock
echo "$$ run_x 1" > ".cawk-lock/run.run_$A"
if ! gm create_audit audit="$A" > "$W/log1" 2>&1 && grep -q "already being assessed" "$W/log1" && [ ! -e "tests/run_$A" ]; then ok "a living run marker refuses create_audit, nothing created"; else ko "a living run marker refuses create_audit, nothing created"; fi
rm -f ".cawk-lock/run.run_$A"

# 2 two create_audit of the same name in parallel: exactly one succeeds
gm create_audit audit="$A" > "$W/c1" 2>&1 & p1=$!
gm create_audit audit="$A" > "$W/c2" 2>&1 & p2=$!
wait $p1; r1=$?; wait $p2; r2=$?
if [ $((r1 == 0)) -ne $((r2 == 0)) ]; then ok "two parallel create_audit: exactly one succeeds (rc $r1 / $r2)"; else ko "two parallel create_audit: exactly one succeeds (rc $r1 / $r2)"; fi
[ ! -e "tests/run_$A/repo" ] && [ ! -e "exceptions/run_$A/repo" ] && [ ! -e "confs/run_$A/repo" ] && ok "no repo/ nested in the copy" || ko "no repo/ nested in the copy"
chk "no .new. staging directory left" no_staging
chk "check_database OK after the creation" gm check_database
n_repo=$(grep -c '^repo;' database/db_exception.txt); n_a=$(grep -c "^$A;" database/db_exception.txt)
[ "$n_repo" = "$n_a" ] && ok "db_exception.txt holds the same exceptions for the audit as for repo ($n_a)" || ko "db_exception.txt holds the same exceptions for the audit as for repo ($n_repo / $n_a)"
gm delete_audit audit="$A" FORCE=yes > /dev/null 2>&1

# 3 create_audit against loops of exceptions_build and catalog_build_audit: no partial line
(
	while [ ! -e "$W/stop" ]; do gm exceptions_build > /dev/null 2>&1; done
) &
l1=$!
(
	while [ ! -e "$W/stop" ]; do gm catalog_build_audit audit="$A" > /dev/null 2>&1; done
) &
l2=$!
i=0; bad=0
while [ $i -lt 3 ]; do
	gm create_audit audit="$A" > "$W/loop.log" 2>&1 || bad=1
	db_clean || bad=1
	gm delete_audit audit="$A" FORCE=yes > /dev/null 2>&1 || bad=1
	db_clean || bad=1
	i=$((i+1))
done
touch "$W/stop"; wait $l1 $l2
[ "$bad" -eq 0 ] && ok "3 create/delete cycles beside exceptions_build and catalog_build_audit loops: no partial line" || ko "3 create/delete cycles beside the builders: a partial line or a failure"
chk "check_database OK after the cycles" gm check_database
chk "no .new. staging directory left after the cycles" no_staging

# 4 create_audit audit= supplier= puts back a removed supplier through the staging
gm create_audit audit="$A" > /dev/null 2>&1
gm delete_audit audit="$A" supplier=cisco-ios FORCE=yes > /dev/null 2>&1
if [ ! -d "tests/run_$A/tests.cisco-ios" ] && gm create_audit audit="$A" supplier=cisco-ios > /dev/null 2>&1 && [ -d "tests/run_$A/tests.cisco-ios" ] && [ -d "confs/run_$A/confs.cisco-ios" ] && no_staging; then ok "create_audit supplier= restores tests.<supplier> and confs.<supplier>"; else ko "create_audit supplier= restores tests.<supplier> and confs.<supplier>"; fi

# 5 an unreadable exception file: the rebuild fails loudly and the database is untouched
f=$(ls "exceptions/run_$A"/*.m4 2>/dev/null | head -1)
if [ -n "$f" ]; then
	cp "$f" "$W/exc.bak"; chmod 000 "$f"
	if [ -r "$f" ]; then echo "cawk create-audit-race unreadable-file case skipped (the user reads a mode 000 file, root?) ----"
	else
		cp database/db_exception.txt "$W/db_exception.before"
		if ! gm exceptions_build > "$W/eb.log" 2>&1 && grep -q "cawk error:" "$W/eb.log" && cmp -s database/db_exception.txt "$W/db_exception.before"; then ok "unreadable exception file: exceptions_build fails, db_exception.txt unchanged"; else ko "unreadable exception file: exceptions_build fails, db_exception.txt unchanged"; fi
	fi
	chmod 644 "$f"
else ko "no exception file in exceptions/run_$A"; fi
chk "exceptions_build works again once the file is readable" gm exceptions_build

# 6 a compile running in tests/repo: cp failing on a vanished temporary file only = audit created, any other error = failure
gm delete_audit audit="$A" FORCE=yes > /dev/null 2>&1
mkdir -p "$W/shim"
cat > "$W/shim/cp" <<EOF
#!/bin/sh
"$(command -v cp)" "\$@" || exit
case "\$1 \$2" in "-r "*tests/repo) : > "$W/shim.used"; : > "\$3/x.gawk.new.1"; echo "cp: cannot stat '\$2/\$(cat "$W/shim.name")': No such file or directory" >&2; exit 1;; esac
EOF
chmod 755 "$W/shim/cp"
echo x.gawk.new.1 > "$W/shim.name"
PATH="$W/shim:$PATH" gm create_audit audit="$A" > "$W/log6" 2>&1; r=$?
if [ ! -e "$W/shim.used" ]; then echo "cawk create-audit-race vanished-file cases skipped (this shell does not run cp from PATH) ----"
else
	if [ $r -eq 0 ] && [ -d "tests/run_$A" ] && [ ! -e "tests/run_$A/x.gawk.new.1" ]; then ok "a vanished compile temporary file does not fail create_audit"; else ko "a vanished compile temporary file does not fail create_audit"; fi
	gm delete_audit audit="$A" FORCE=yes > /dev/null 2>&1
	echo x.gawk.template > "$W/shim.name"
	if ! PATH="$W/shim:$PATH" gm create_audit audit="$A" > "$W/log7" 2>&1 && grep -q "cannot create" "$W/log7" && [ ! -e "tests/run_$A" ] && no_staging; then ok "any other cp error still fails create_audit, nothing created"; else ko "any other cp error still fails create_audit, nothing created"; fi
fi

echo "cawk create-audit-race: $pass pass, $fail error ----"
[ "$fail" -eq 0 ] || exit 1

if [ -z "$XSHELL" ]; then
	if command -v busybox > /dev/null 2>&1; then XSHELL="busybox sh" sh "$0" || exit 1
	else echo "cawk create-audit-race busybox skipped (busybox not found) ----"; fi
fi
