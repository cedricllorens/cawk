#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the pre-audit and post-audit scripts (preaudit_run, postaudit_run, *_run_audit,
#               database_preaudit_*, database_postaudit_*): audit= mandatory and known, missing script, script OK
#               (argument, stderr in the log), script failing, every audit of the database, entries added by
#               create_audit and removed by delete_audit, no clean prerequisite (compiled tests of the audits kept)
# Usage       : gmake check_validate   (or: sh validate/audit-scripts/run.sh, from the cawk root)
# Note        : a temporary audit is created and deleted ; the scripts run are test scripts of a temporary
#               DATABASE_PATH (the user scripts database/scripts/database_*audit.script.sh are never run nor changed)
#==============================================================================

AUDIT=zz_auditscripts

if [ ! -f Makefile ] || [ ! -d validate/audit-scripts ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi
if [ -e "tests/run_$AUDIT" ] || [ -e "reports/run_$AUDIT" ]; then
	echo "cawk error: audit $AUDIT already exists, delete it first ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0

cleanup() {
	gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

ok() { pass=$((pass+1)); echo "cawk audit-scripts case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk audit-scripts case NOK  : $1"; }

# expect <description> <expected exit 0|1> <expected text in the output> <command...>
expect() {
	desc="$1"; want="$2"; txt="$3"; shift 3
	out=$("$@" 2>&1); rc=$?
	[ $rc -ne 0 ] && rc=1
	if [ "$rc" = "$want" ] && printf '%s' "$out" | grep -qF -- "$txt"; then ok "$desc"; else nok "$desc (exit $rc, wanted $want, text <$txt>): $(printf '%s' "$out" | tail -3)"; fi
}

# the shipped templates are valid POSIX scripts
for k in preaudit postaudit; do
	sh -n "database/scripts/database_$k.script.sh" && ok "database_$k.script.sh is valid sh" || nok "database_$k.script.sh has a syntax error"
done

gmake create_audit audit=$AUDIT > "$W/create.log" 2>&1 || { cat "$W/create.log"; echo "cawk error: create_audit audit=$AUDIT failed ----"; exit 1; }
# a compiled test of the audit: a clean prerequisite would remove it
: > "tests/run_$AUDIT/zz_marker.gawk"

TDB="$W/db"
mkdir -p "$TDB/scripts" || exit 2

for k in preaudit postaudit; do
	# entries of the central database: create_audit, add twice, update, del
	grep -qx "$AUDIT" "database/db_$k.txt" && ok "create_audit adds $AUDIT to db_$k.txt" || nok "create_audit does not add $AUDIT to db_$k.txt"
	expect "database_${k}_add of an audit already present is refused" 1 "already in db_$k.txt" gmake database_${k}_add audit=$AUDIT
	expect "database_${k}_update of an unknown audit fails" 1 "audit zz_no_such_audit does not exist" gmake database_${k}_update audit=zz_no_such_audit
	expect "database_${k}_del without audit= fails" 1 "audit= must be set" gmake database_${k}_del
	expect "database_${k}_update keeps one entry" 0 "database_${k}_update done" gmake database_${k}_update audit=$AUDIT
	[ "$(grep -cx "$AUDIT" "database/db_$k.txt")" -eq 1 ] && ok "db_$k.txt holds $AUDIT once" || nok "db_$k.txt does not hold $AUDIT once"

	# audit= checks, before the script
	expect "${k}_run without audit= fails" 1 "audit= must be set (usage: gmake ${k}_run audit=<name>" gmake ${k}_run DATABASE_PATH="$TDB"
	expect "${k}_run audit= empty fails" 1 "audit= must be set" gmake ${k}_run audit= DATABASE_PATH="$TDB"
	expect "${k}_run of an unknown audit fails" 1 "audit zz_no_such_audit does not exist" gmake ${k}_run audit=zz_no_such_audit DATABASE_PATH="$TDB"

	# the database decides: missing database = error; audit not listed = cawk warning, script not run, no failure
	rm -f "$TDB/db_$k.txt" "$TDB/scripts/database_$k.script.sh" "$TDB/scripts/database_$k.script" "$W/$k.arg"
	expect "${k}_run without db_$k.txt fails" 1 "db_$k.txt is missing" gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB"
	printf 'zz_other\n%s_longer\n' "$AUDIT" > "$TDB/db_$k.txt"
	expect "${k}_run of an audit not in db_$k.txt is skipped, even without script" 0 "cawk warning: ${k}_run $AUDIT skipped, $AUDIT is not in $TDB/db_$k.txt (add it with: gmake database_${k}_add audit=$AUDIT) ----" gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB"
	printf '#!/bin/sh\nprintf "%%s" "$1" > "%s/%s.arg"\necho "zz stdout %s"\necho "zz stderr %s" >&2\nexit 0\n' "$W" "$k" "$k" "$k" > "$TDB/scripts/database_$k.script.sh"
	expect "${k}_run of an audit not in db_$k.txt is skipped, with a script" 0 "${k}_run $AUDIT skipped" gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB"
	[ ! -e "$W/$k.arg" ] && ok "${k}_run does not run the script of an audit not in db_$k.txt" || nok "${k}_run ran the script of an audit not in db_$k.txt"
	# a skipped audit: the script did not run (no stderr of the script), the only line of the log is the warning
	[ "$(grep -c . "logs/run_$AUDIT/$k.$AUDIT.err" 2>/dev/null)" = 1 ] && grep -q "^cawk warning: ${k}_run $AUDIT skipped" "logs/run_$AUDIT/$k.$AUDIT.err" && ok "${k}_run writes only the warning in the log of a skipped audit" || nok "${k}_run: the log of a skipped audit is not the warning alone"

	# missing script of a listed audit (a trailing space in the database is accepted)
	printf 'zz_other\n%s \n' "$AUDIT" > "$TDB/db_$k.txt"
	rm -f "$TDB/scripts/database_$k.script.sh" "$TDB/scripts/database_$k.script"
	expect "${k}_run with a missing script fails" 1 "database_$k.script does not exist" gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB"

	# script OK: argument passed, stdout shown, stderr in the log, compiled tests kept
	printf '#!/bin/sh\nprintf "%%s" "$1" > "%s/%s.arg"\necho "zz stdout %s"\necho "zz stderr %s" >&2\nexit 0\n' "$W" "$k" "$k" "$k" > "$TDB/scripts/database_$k.script.sh"
	expect "${k}_run runs the script of an audit of db_$k.txt" 0 "zz stdout $k" gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB"
	[ "$(cat "$W/$k.arg" 2>/dev/null)" = "$AUDIT" ] && ok "${k}_run passes the audit name" || nok "${k}_run does not pass the audit name"
	grep -qx "zz stderr $k" "logs/run_$AUDIT/$k.$AUDIT.err" 2>/dev/null && ok "${k}_run writes stderr in logs/run_$AUDIT/$k.$AUDIT.err" || nok "${k}_run: stderr not in the log"
	[ -f "tests/run_$AUDIT/zz_marker.gawk" ] && ok "${k}_run keeps the compiled tests (no clean)" || nok "${k}_run removed the compiled tests of the audit (clean)"

	# every audit of the database
	printf '%s\n' "$AUDIT" > "$TDB/db_$k.txt"
	expect "${k}_run_audit runs every audit of db_$k.txt" 0 "${k}_run_audit done: 1 audit(s)" gmake ${k}_run_audit DATABASE_PATH="$TDB"
	rm -f "$TDB/db_$k.txt"
	expect "${k}_run_audit without db_$k.txt fails" 1 "db_$k.txt is missing" gmake ${k}_run_audit DATABASE_PATH="$TDB"

	# script failing: explicit error, the run_audit stops
	printf '#!/bin/sh\necho "zz failure %s" >&2\nexit 3\n' "$k" > "$TDB/scripts/database_$k.script.sh"
	printf '%s\n' "$AUDIT" > "$TDB/db_$k.txt"
	expect "${k}_run with a failing script fails" 1 "database_$k.script failed for $AUDIT (see logs/run_$AUDIT/$k.$AUDIT.err)" gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB"
	expect "${k}_run_audit stops on a failing script" 1 "database_$k.script failed" gmake ${k}_run_audit DATABASE_PATH="$TDB"
done

# delete_audit removes the entries
gmake delete_audit audit=$AUDIT FORCE=yes > "$W/delete.log" 2>&1 || nok "delete_audit failed: $(cat "$W/delete.log")"
for k in preaudit postaudit; do
	grep -qx "$AUDIT" "database/db_$k.txt" && nok "delete_audit leaves $AUDIT in db_$k.txt" || ok "delete_audit removes $AUDIT from db_$k.txt"
done

echo "cawk audit-scripts: $pass pass, $fail NOK ----"
[ $fail -eq 0 ] || { echo "cawk error: validate/audit-scripts failed ----"; exit 1; }
echo "cawk validate audit-scripts done ----"
