#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the golden rule "errors and warnings in the .err":
#               a line starting with `cawk warning:` is a warning, any other line an error;
#               common/err_summary.sh (summary and --count), the gawk sync_log (CAWK_SYNC_LOG),
#               sync_run (sync_run.<audit>.err and its summary), check_run audit= (check.<audit>.err:
#               staged warnings, check_audit warning, recap counters, scan, fatal error with summary)
# Usage       : gmake check_validate   (or: sh validate/err-warning/run.sh, from the cawk root)
# Note        : a temporary audit is created and deleted ; db_sync.txt is put back ;
#               the sync and the unit cases also run with busybox sh when it is installed
#==============================================================================

AUDIT=zzerrwarn
SUP=cisco-ios

if [ ! -f Makefile ] || [ ! -d validate/err-warning ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi
if [ -d "reports/run_$AUDIT" ]; then
	echo "cawk error: audit $AUDIT already exists, delete it first ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
[ -f database/db_sync.txt ] && cp -p database/db_sync.txt "$W/db_sync.before"
[ -f database/db_collect.txt ] && cp -p database/db_collect.txt "$W/db_collect.before"

cleanup() {
	chmod u+w "tests/run_$AUDIT" "exceptions/run_$AUDIT" 2> /dev/null
	gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1
	rm -f "database/sync_scopes/${AUDIT}_inventory_sync_scope.txt"
	if [ -f "$W/db_sync.before" ]; then cp -p "$W/db_sync.before" database/db_sync.txt; fi
	if [ -f "$W/db_collect.before" ]; then cp -p "$W/db_collect.before" database/db_collect.txt; fi
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk err-warning case pass : $desc"
	else fail=$((fail+1)); echo "cawk err-warning case NOK  : $desc"; fi
}

# ---------------------------------------------------------------------------
# unit cases of common/err_summary.sh (summary and --count), the same with busybox sh
# ---------------------------------------------------------------------------
printf 'raw error\ncawk error: prefixed error ----\n\n' > "$W/e.err"
printf 'cawk warning: w1 ----\ncawk warning: w2 ----\n' > "$W/w.err"
printf 'cawk warning: w3 ----\nraw error 2\n' > "$W/m.err"
: > "$W/empty.err"
printf '\n  \n' > "$W/blank.err"

unit_cases() {
	sh_cmd=$1; l=$2
	t "$l: errors only, the summary has no warning part" test "$($sh_cmd common/err_summary.sh "$W/e.err" "$W/empty.err" "$W/none.err")" = "cawk err summary    : 2 error line(s) in 1 file(s) ----
cawk err file       : $W/e.err (2) ----"
	t "$l: warnings only are listed" test "$($sh_cmd common/err_summary.sh "$W/w.err")" = "cawk err summary    : 0 error line(s), 2 warning line(s) in 1 file(s) ----
cawk err file       : $W/w.err (0 error, 2 warning) ----"
	t "$l: mixed files, errors and warnings counted apart" test "$($sh_cmd common/err_summary.sh "$W/e.err" "$W/m.err")" = "cawk err summary    : 3 error line(s), 1 warning line(s) in 2 file(s) ----
cawk err file       : $W/e.err (2 error, 0 warning) ----
cawk err file       : $W/m.err (1 error, 1 warning) ----"
	t "$l: nothing printed without any line" test -z "$($sh_cmd common/err_summary.sh "$W/empty.err" "$W/blank.err" "$W/none.err")"
	t "$l: --count prints errors warnings files" test "$($sh_cmd common/err_summary.sh --count "$W/e.err" "$W/m.err" "$W/w.err")" = "3 3 3"
	t "$l: --count of nothing is 0 0 0" test "$($sh_cmd common/err_summary.sh --count "$W/empty.err" "$W/none.err")" = "0 0 0"
	t "$l: exit status 0" $sh_cmd common/err_summary.sh "$W/e.err"
}
unit_cases sh "sh"
if command -v busybox > /dev/null 2>&1; then unit_cases "busybox sh" "busybox sh"; else echo "cawk err-warning busybox skipped (busybox not installed) ----"; fi

# ---------------------------------------------------------------------------
# gawk sync_log: the message is shown and written plain to CAWK_SYNC_LOG
# ---------------------------------------------------------------------------
gmake tests_common > /dev/null 2>&1
ROOT=$(pwd)
mkdir -p "$W/src" "$W/dst"
: > "$W/scope.txt"
echo "hostname r1" > "$W/src/conf_a"
(cd "$W/dst" && CAWK_SYNC_LOG="$W/sync_gawk.err" "$ROOT/common/sync_cawk_conf.gawk" "$W/src/,,$W/src/" "." "$W/scope.txt" ".*" none none > "$W/sync_gawk.out" 2>&1)
t "sync_log: the message goes to the file" grep -qx 'cawk error: empty directory ----' "$W/sync_gawk.err"
t "sync_log: the message is still on stdout" grep -qx 'cawk error: empty directory ----' "$W/sync_gawk.out"
t "sync_log: no escape sequence in the file" test "$(grep -c "$(printf '\033')" "$W/sync_gawk.err")" -eq 0
(cd "$W/dst" && "$ROOT/common/sync_cawk_conf.gawk" "$W/src/,,$W/src/" "." "$W/scope.txt" ".*" none none > "$W/sync_gawk2.out" 2>&1)
t "sync_log: without CAWK_SYNC_LOG only stdout (same message)" grep -qx 'cawk error: empty directory ----' "$W/sync_gawk2.out"

# ---------------------------------------------------------------------------
# temporary audit
# ---------------------------------------------------------------------------
gmake create_audit audit=$AUDIT > "$W/create.log" 2>&1 || { cat "$W/create.log"; echo "cawk error: create_audit audit=$AUDIT failed ----"; exit 1; }
LOGD=logs/run_$AUDIT

# sync_run: a new audit has no sync path (none) = one warning, no exit 1, the summary counts it
gmake sync_run audit=$AUDIT > "$W/sync.log" 2>&1
t "sync_run: exit 0 with a warning" test $? -eq 0
t "sync_run: the warning is on the screen" grep -q "^cawk warning: .*audit $AUDIT has no sync path (none), execution skipped ----" "$W/sync.log"
t "sync_run: the warning is in sync_run.<audit>.err" grep -q "^cawk warning: .*audit $AUDIT has no sync path (none), execution skipped ----" "$LOGD/sync_run.$AUDIT.err"
t "sync_run: the summary counts a warning and no error" grep -qx 'cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/sync.log"
t "sync_run: the summary names the file" grep -qx "cawk err file       : $LOGD/sync_run.$AUDIT.err (0 error, 1 warning) ----" "$W/sync.log"
t "sync_run: summary before done" test "$(grep -n 'cawk err summary' "$W/sync.log" | cut -d: -f1)" -lt "$(grep -n "cawk sync_run audit=$AUDIT done" "$W/sync.log" | cut -d: -f1)"
t "sync_run: no escape sequence in the file" test "$(grep -c "$(printf '\033')" "$LOGD/sync_run.$AUDIT.err")" -eq 0
gmake sync_run audit=$AUDIT > "$W/sync2.log" 2>&1
t "sync_run: the file is reset at each run" test "$(grep -c . "$LOGD/sync_run.$AUDIT.err")" -eq 1
if command -v busybox > /dev/null 2>&1; then
	gmake sync_run audit=$AUDIT SHELL="busybox sh" > "$W/sync3.log" 2>&1
	t "sync_run with busybox sh: same warning and summary" grep -qx 'cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/sync3.log"
else
	echo "cawk err-warning sync_run busybox skipped (busybox not installed) ----"
fi

# check_run audit=: one conf, the stale catalog warning, the check_audit warning
mkdir -p "confs/run_$AUDIT/confs.$SUP"
cp confs/repo/confs.$SUP/conf_0 "confs/run_$AUDIT/confs.$SUP/conf_0"
TPL=$(find "tests/run_$AUDIT/tests.$SUP" -type f -name '*.gawk.template' | sort | head -n 1)
[ -n "$TPL" ] && touch "$TPL"
rmdir "reports/run_$AUDIT/archives" 2>/dev/null
gmake check_run audit=$AUDIT supplier=$SUP > "$W/check.log" 2>&1
t "check_run: exit 0 with warnings" test $? -eq 0
CHK="$LOGD/check.$AUDIT.err"
t "check_run: the stale catalog warning is in check.<audit>.err" grep -q "^cawk warning: .*is older than [0-9]* test source(s) of tests/run_$AUDIT" "$CHK"
t "check_run: the check_audit warning is in check.<audit>.err" grep -q "^cawk warning: audit $AUDIT: missing directory reports/run_$AUDIT/archives created ----" "$CHK"
t "check_run: no error line in check.<audit>.err" test "$(grep -vc '^cawk warning:' "$CHK")" -eq 0
t "check_run: no escape sequence in check.<audit>.err" test "$(grep -c "$(printf '\033')" "$CHK")" -eq 0
t "check_run: execution err counts no warning" grep -qx 'cawk execution err : 0' "$W/check.log"
t "check_run: execution warn counts the warnings" grep -Eqx 'cawk execution warn: [1-9][0-9]*' "$W/check.log"
t "check_run: the summary has a warning part" grep -Eqx 'cawk err summary    : 0 error line\(s\), [1-9][0-9]* warning line\(s\) in 1 file\(s\) ----' "$W/check.log"
t "check_run: the scan shows a warning as a warning" test "$(grep -c '^cawk error: cawk warning:' "$W/check.log")" -eq 0
t "check_run: the staging directory holds nothing left" test -z "$(ls logs/phase_err_run_$AUDIT/*.err logs/phase_err_run_$AUDIT/*.warn 2>/dev/null)"

# a healthy run: no warning line in the recap, no summary
touch database/db_info.txt database/db_exception.txt
gmake check_run audit=$AUDIT supplier=$SUP > "$W/check2.log" 2>&1
t "healthy check_run: no execution warn line" test "$(grep -c '^cawk execution warn' "$W/check2.log")" -eq 0
t "healthy check_run: no err summary" test "$(grep -c '^cawk err summary' "$W/check2.log")" -eq 0

# fatal error of the flow: an invalid regex in the exceptions, error in check.<audit>.err, summary, exit 1
M4=exceptions/run_$AUDIT/exceptions.$SUP.m4
cp "$M4" "$W/exceptions.m4.orig"
printf '(\n' > "$M4"
gmake check_run audit=$AUDIT supplier=$SUP > "$W/fatal.log" 2>&1
t "fatal: check_run exits 1" test $? -ne 0
t "fatal: the error is on the screen" grep -q '^cawk error: .*holds an invalid regular expression' "$W/fatal.log"
t "fatal: the error is in check.<audit>.err" grep -q '^cawk error: .*holds an invalid regular expression' "$CHK"
t "fatal: the summary is printed before exit" grep -Eqx 'cawk err summary    : [1-9][0-9]* error line\(s\).*' "$W/fatal.log"
cp "$W/exceptions.m4.orig" "$M4"

# ---------------------------------------------------------------------------
# flows of the audit pipeline: preaudit_run, postaudit_run, collect_run, sync_psirt, email_send, sync_teststoconfs_run
# ---------------------------------------------------------------------------
TDB="$W/db"
mkdir -p "$TDB/scripts"
for k in preaudit postaudit; do
	# create_audit registers the audit: the script of the installation runs, nothing to report
	gmake ${k}_run audit=$AUDIT > "$W/${k}_ok.log" 2>&1
	t "$k: a registered audit with a working script exits 0, no summary" test $? -eq 0 -a "$(grep -c '^cawk err summary' "$W/${k}_ok.log")" -eq 0
	# an audit not in db_<k>.txt is skipped with a warning (temporary database)
	printf 'zz_other\n' > "$TDB/db_$k.txt"
	gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB" > "$W/$k.log" 2>&1
	t "$k: an audit not in db_$k.txt exits 0" test $? -eq 0
	t "$k: the skipped warning is in $k.<audit>.err" grep -q "^cawk warning: ${k}_run $AUDIT skipped" "$LOGD/$k.$AUDIT.err"
	t "$k: the summary counts one warning" grep -qx 'cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/$k.log"
done

for k in preaudit postaudit; do
	printf '%s\n' "$AUDIT" > "$TDB/db_$k.txt"
	printf '#!/bin/sh\necho "zz stderr of the script" >&2\nexit 3\n' > "$TDB/scripts/database_$k.script.sh"
	gmake ${k}_run audit=$AUDIT DATABASE_PATH="$TDB" > "$W/${k}_fail.log" 2>&1
	t "$k: a failing script exits 1" test $? -ne 0
	t "$k: the stderr of the script and the error are together in the log" test "$(grep -c . "$LOGD/$k.$AUDIT.err")" -eq 2
	t "$k: the error is in the log" grep -q "^cawk error: database_$k.script failed for $AUDIT" "$LOGD/$k.$AUDIT.err"
	t "$k: the summary is printed before exit" grep -qx 'cawk err summary    : 2 error line(s) in 1 file(s) ----' "$W/${k}_fail.log"
done

# the same flows with busybox sh as the shell of the recipes
if command -v busybox > /dev/null 2>&1; then
	printf 'zz_other\n' > "$TDB/db_preaudit.txt"
	gmake preaudit_run audit=$AUDIT DATABASE_PATH="$TDB" SHELL="busybox sh" > "$W/preaudit_bb.log" 2>&1
	t "preaudit_run with busybox sh: the skipped warning and its summary" grep -qx 'cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/preaudit_bb.log"
	printf '%s\n' "$AUDIT" > "$TDB/db_preaudit.txt"
	gmake preaudit_run audit=$AUDIT DATABASE_PATH="$TDB" SHELL="busybox sh" > "$W/preaudit_bb2.log" 2>&1
	t "preaudit_run with busybox sh: a failing script, summary before exit" grep -qx 'cawk err summary    : 2 error line(s) in 1 file(s) ----' "$W/preaudit_bb2.log"
	gmake email_send audit=$AUDIT SHELL="busybox sh" > "$W/email_bb.log" 2>&1
	t "email_send with busybox sh: the warning and its summary" grep -qx 'cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/email_bb.log"
else
	echo "cawk err-warning flows busybox skipped (busybox not installed) ----"
fi

# collect_run: nothing to collect = no line ; a collector that fails = the error, the stderr of the collector (apart) and the summary
gmake collect_run audit=$AUDIT > "$W/collect_ok.log" 2>&1
t "collect_run: no collector exits 0" test $? -eq 0
t "collect_run: no collector, no line and no summary" test "$(grep -c '^cawk err summary' "$W/collect_ok.log")" -eq 0
gmake database_collect_update audit=$AUDIT collector=local args=source_path=/zz_cawk_no_such_dir > "$W/collect_set.log" 2>&1
gmake collect_run audit=$AUDIT > "$W/collect_fail.log" 2>&1
t "collect_run: a failing collector exits 1" test $? -ne 0
t "collect_run: the error is in collect.<audit>.err" grep -q "^cawk error: collector local failed for $AUDIT" "$LOGD/collect.$AUDIT.err"
t "collect_run: the stderr of the collector is apart, in collect_tool.<audit>.err" grep -q 'is not a directory' "$LOGD/collect_tool.$AUDIT.err"
t "collect_run: the summary counts the collector lines when it fails" grep -Eqx 'cawk err summary    : [2-9] error line\(s\) in 2 file\(s\) ----' "$W/collect_fail.log"

# sync_psirt: a script that works, a script that fails
gmake sync_psirt audit=$AUDIT > "$W/psirt_ok.log" 2>&1
t "sync_psirt: exit 0, no summary" test $? -eq 0 -a "$(grep -c '^cawk err summary' "$W/psirt_ok.log")" -eq 0
printf '#!/bin/sh\necho "zz psirt stderr" >&2\nexit 4\n' > "$TDB/scripts/database_sync_psirt.script"
chmod 755 "$TDB/scripts/database_sync_psirt.script"
gmake sync_psirt audit=$AUDIT DATABASE_PATH="$TDB" > "$W/psirt_fail.log" 2>&1
t "sync_psirt: a failing script exits 1" test $? -ne 0
t "sync_psirt: stderr of the script and error are together in sync_psirt.<audit>.err" test "$(grep -c . "$LOGD/sync_psirt.$AUDIT.err")" -eq 2
t "sync_psirt: the summary is printed before exit" grep -qx 'cawk err summary    : 2 error line(s) in 1 file(s) ----' "$W/psirt_fail.log"

# email_send: dst none = a warning, exit 0
gmake email_send audit=$AUDIT > "$W/email.log" 2>&1
t "email_send: dst none exits 0" test $? -eq 0
t "email_send: the warning is in email.<audit>.err" grep -q "^cawk warning: dst is none for audit $AUDIT, email not sent ----" "$LOGD/email.$AUDIT.err"
t "email_send: the summary counts one warning" grep -qx 'cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/email.log"
gmake email_send audit=$AUDIT > "$W/email2.log" 2>&1
t "email_send: the file is reset at each run" test "$(grep -c . "$LOGD/email.$AUDIT.err")" -eq 1

# sync_teststoconfs_run: a failed rename is an error in the log (no more hidden by || true), the target goes on
if [ "$(id -u)" -ne 0 ]; then
	mkdir -p "confs/run_$AUDIT/confs.$SUP"
	chmod a-w "tests/run_$AUDIT"
	gmake sync_teststoconfs_run audit=$AUDIT > "$W/tests2confs.log" 2>&1
	rc=$?
	chmod u+w "tests/run_$AUDIT"
	t "sync_teststoconfs_run: a failed rename does not stop the target" test $rc -eq 0
	t "sync_teststoconfs_run: the failed rename is an error in sync_teststoconfs.<audit>.err" grep -q "^cawk error: sync_teststoconfs_run: cannot rename" "$LOGD/sync_teststoconfs.$AUDIT.err"
	t "sync_teststoconfs_run: the summary is printed" grep -Eq '^cawk err summary    : [1-9][0-9]* error line' "$W/tests2confs.log"
	t "sync_teststoconfs_run: no renamed message for a failed rename" test "$(grep -c 'sync_teststoconfs_run: renamed' "$W/tests2confs.log")" -eq 0
else
	echo "cawk err-warning sync_teststoconfs_run rename case skipped (root ignores the permissions) ----"
fi

# ---------------------------------------------------------------------------
# view_err_repo / view_err_run: the .err of a context read back (common/view_err.sh), nothing written
# ---------------------------------------------------------------------------
view_err_cases() {
	sh_cmd=$1; l=$2
	t "$l: view_err.sh lists the lines of every file after the summary" test "$($sh_cmd common/view_err.sh ctx yes "$W/e.err" "$W/w.err" "$W/none.err" | grep -c '^---- ')" -eq 2
	t "$l: view_err.sh VERBOSE=no prints the summary only" test "$($sh_cmd common/view_err.sh ctx no "$W/e.err" | grep -c '^---- ')" -eq 0
	t "$l: view_err.sh without any line says so" test "$($sh_cmd common/view_err.sh ctx yes "$W/empty.err" "$W/blank.err" "$W/none.err")" = "cawk view_err_ctx: no error line, no warning line ----"
	t "$l: view_err.sh exit status 0" $sh_cmd common/view_err.sh ctx yes "$W/e.err"
}
view_err_cases sh "sh"
if command -v busybox > /dev/null 2>&1; then view_err_cases "busybox sh" "busybox sh"; fi

printf 'cawk warning: zzview warning ----\ncawk error: zzview error ----\n' > "$LOGD/zzview.$AUDIT.err"
cp -p "$LOGD/zzview.$AUDIT.err" "$W/zzview.before"
gmake view_err_run audit=$AUDIT > "$W/view_err.log" 2>&1; rc=$?
t "view_err_run audit=: exit 0" test $rc -eq 0
t "view_err_run audit=: the file is in the summary" grep -q "cawk err file       : $LOGD/zzview.$AUDIT.err (1 error, 1 warning) ----" "$W/view_err.log"
t "view_err_run audit=: the lines are shown" grep -q '^cawk error: zzview error ----$' "$W/view_err.log"
gmake view_err_run audit=$AUDIT VERBOSE=no > "$W/view_err2.log" 2>&1
t "view_err_run audit= VERBOSE=no: the summary only" test "$(grep -c '^---- ' "$W/view_err2.log")" -eq 0
t "view_err_run audit=: the .err is read only" cmp -s "$LOGD/zzview.$AUDIT.err" "$W/zzview.before"
t "view_err_run audit=: an unknown audit is refused" sh -c "! gmake view_err_run audit=zzunknown > /dev/null 2>&1"
t "view_err_repo: exit 0" gmake view_err_repo
rm -f "$LOGD/zzview.$AUDIT.err"

# ---------------------------------------------------------------------------
# check_run audit= purges only the .err of the assessment, never those of the flows (FLOW_ERR_NAMES)
# ---------------------------------------------------------------------------
printf 'cawk warning: zzsync flow warning ----\n' > "$LOGD/sync_run.$AUDIT.err"
printf 'cawk error: zzpre flow error ----\n' > "$LOGD/preaudit.$AUDIT.err"
printf 'cawk error: zzcol flow error ----\n' > "$LOGD/collect.$AUDIT.err"
printf 'cawk error: zzstale assessment error ----\n' > "$LOGD/zzstale.$AUDIT.err"
for n in sync_run preaudit collect; do cp -p "$LOGD/$n.$AUDIT.err" "$W/flow.$n.before"; done
gmake check_run audit=$AUDIT supplier=$SUP > "$W/flowkeep.log" 2>&1
for n in sync_run preaudit collect; do
	t "check_run audit=: the .err of the flow $n is kept as it was" cmp -s "$LOGD/$n.$AUDIT.err" "$W/flow.$n.before"
done
t "check_run audit=: an .err of the assessment is purged" test ! -f "$LOGD/zzstale.$AUDIT.err"
t "check_run audit=: the execution counters ignore the flows" grep -qx 'cawk execution err : 0' "$W/flowkeep.log"
t "check_run audit=: the end summary does not list the flows" test "$(grep -c "preaudit.$AUDIT.err\|sync_run.$AUDIT.err\|collect.$AUDIT.err" "$W/flowkeep.log")" -eq 0
t "clean_logs_check_run without FORCE=yes: refused" sh -c "! gmake clean_logs_check_run audit=$AUDIT > /dev/null 2>&1"
gmake clean_logs_run FORCE=yes audit=$AUDIT > /dev/null 2>&1
t "clean_logs_run FORCE=yes audit=: still removes the .err of the flows" test ! -f "$LOGD/preaudit.$AUDIT.err" -a ! -f "$LOGD/sync_run.$AUDIT.err"

# ---------------------------------------------------------------------------
# tests_run_copy / exceptions_run_copy: their own .err (tests_copy, exceptions_copy), a failed copy is never silent
# ---------------------------------------------------------------------------
TCERR="$LOGD/tests_copy.$AUDIT.err"
ECERR="$LOGD/exceptions_copy.$AUDIT.err"
gmake tests_run_copy audit=$AUDIT > "$W/tc1.log" 2>&1; rc=$?
t "tests_run_copy audit=: exit 0" test $rc -eq 0
t "tests_run_copy audit=: the .err exists and is empty" test -f "$TCERR" -a ! -s "$TCERR"
t "tests_run_copy audit=: no summary when there is nothing to report" test "$(grep -c 'cawk err summary' "$W/tc1.log")" -eq 0
t "tests_run_copy audit=: the copies are shown as before (cp -v)" grep -q "^'tests/repo/tests.$SUP/.*' -> 'tests/run_$AUDIT/tests.$SUP/" "$W/tc1.log"
gmake tests_run_copy audit=$AUDIT SUPPLIER_SCOPE=zzsupplier > "$W/tc2.log" 2>&1; rc=$?
t "tests_run_copy: a missing source is an error in the .err, exit 0" test $rc -eq 0 -a "$(grep -c '^cawk error: tests/repo/tests.zzsupplier' "$TCERR")" -ge 1
t "tests_run_copy: the summary is printed" grep -Eq '^cawk err summary    : [1-9][0-9]* error line' "$W/tc2.log"
t "tests_run_copy: the .err is plain text (no escape sequence)" test "$(grep -c "$(printf '\033')" "$TCERR")" -eq 0
if [ "$(id -u)" -ne 0 ]; then
	TF=$(ls "tests/run_$AUDIT/tests.$SUP/"*.template | head -1)
	chmod a-w "$TF"
	gmake tests_run_copy audit=$AUDIT SUPPLIER_SCOPE=$SUP > "$W/tc3.log" 2>&1; rc=$?
	chmod u+w "$TF"
	t "tests_run_copy: a failed cp is one error line in the .err, exit 0" test $rc -eq 0 -a "$(grep -c '^cawk error: cannot copy' "$TCERR")" -eq 1
	t "tests_run_copy: the failed cp is shown with its summary" grep -q "^cawk err file       : $TCERR (1) ----" "$W/tc3.log"
else
	echo "cawk err-warning tests_run_copy failed cp case skipped (root ignores the permissions) ----"
fi
gmake tests_run_copy audit=$AUDIT SUPPLIER_SCOPE=$SUP > /dev/null 2>&1
t "tests_run_copy: the .err is reset at the next run" test ! -s "$TCERR"
if command -v busybox > /dev/null 2>&1; then
	gmake tests_run_copy audit=$AUDIT SHELL="busybox sh" > "$W/tc4.log" 2>&1
	t "tests_run_copy with SHELL=busybox sh: exit 0, .err empty" test -f "$TCERR" -a ! -s "$TCERR" -a "$(grep -c 'cawk error:' "$W/tc4.log")" -eq 0
fi

gmake exceptions_run_copy audit=$AUDIT > "$W/ec1.log" 2>&1; rc=$?
t "exceptions_run_copy audit=: exit 0, the .err exists and is empty" test $rc -eq 0 -a -f "$ECERR" -a ! -s "$ECERR"
if [ "$(id -u)" -ne 0 ]; then
	rm -f "exceptions/run_$AUDIT/exceptions.$SUP.m4"
	chmod a-w "exceptions/run_$AUDIT"
	gmake exceptions_run_copy audit=$AUDIT > "$W/ec2.log" 2>&1; rc=$?
	chmod u+w "exceptions/run_$AUDIT"
	t "exceptions_run_copy: a failed cp is one error line in the .err, exit 0" test $rc -eq 0 -a "$(grep -c '^cawk error: cannot copy' "$ECERR")" -eq 1
	t "exceptions_run_copy: the failed cp is shown with its summary" grep -q "^cawk err file       : $ECERR (1) ----" "$W/ec2.log"
	gmake exceptions_run_copy audit=$AUDIT > /dev/null 2>&1
	t "exceptions_run_copy: copied again and the .err reset at the next run" test -f "exceptions/run_$AUDIT/exceptions.$SUP.m4" -a ! -s "$ECERR"
fi
gmake check_run audit=$AUDIT supplier=$SUP > "$W/copykeep.log" 2>&1
t "check_run audit=: the .err of the copies are kept" test -f "$TCERR" -a -f "$ECERR"

# ---------------------------------------------------------------------------
# the errors of the data_set step, of exceptions_run and the lines of renvoi of check_run are in the .err (never screen only)
# ---------------------------------------------------------------------------
CHKERR="$LOGD/check.$AUDIT.err"
if [ "$(id -u)" -ne 0 ]; then
	mkdir -p "database/data_set/run_$AUDIT"
	chmod a-w "database/data_set/run_$AUDIT"
	gmake check_run audit=$AUDIT > "$W/dsko.log" 2>&1; rc=$?
	chmod u+w "database/data_set/run_$AUDIT"
	t "check_run audit=: a data_set write failure stops the run (exit not 0)" test $rc -ne 0
	t "check_run audit=: the data_set error is one line of check.$AUDIT.err" test "$(grep -c '^cawk error: cannot write database/data_set/run_'$AUDIT'/' "$CHKERR")" -eq 1
	t "check_run audit=: the data_set error is shown with its summary" grep -Eq "^cawk err file       : $CHKERR \\(1( error.*)?\\) ----" "$W/dsko.log"
	t "check_run audit=: the data_set error is plain text in the .err" test "$(grep -c "$(printf '\033')" "$CHKERR")" -eq 0
else
	echo "cawk err-warning data_set failure case skipped (root ignores the permissions) ----"
fi
printf '`abc\n' > "exceptions/run_$AUDIT/zzbad.m4"
gmake exceptions_run audit=$AUDIT > "$W/exko.log" 2>&1; rc=$?
rm -f "exceptions/run_$AUDIT/zzbad.m4"
t "exceptions_run audit=: an invalid exception file stops the target (exit not 0)" test $rc -ne 0
t "exceptions_run audit=: the error line of the target is in exceptions.$AUDIT.err" test "$(grep -c '^cawk error: exceptions_run failed for '$AUDIT "$LOGD/exceptions.$AUDIT.err")" -eq 1
t "exceptions_run audit=: the summary counts the m4 lines and that line" grep -q "^cawk err file       : $LOGD/exceptions.$AUDIT.err (3) ----" "$W/exko.log"
gmake exceptions_run audit=$AUDIT > /dev/null 2>&1
t "exceptions_run audit=: the .err is reset at the next run" test ! -s "$LOGD/exceptions.$AUDIT.err"
# the lines of renvoi of check_run (report.gawk, psirt in parallel) go through cawk_log_msg, into check.<tag>.err
gmake -n check_run audit=$AUDIT > "$W/chkn.log" 2>&1
t "check_run: the report.gawk renvoi line is written to check.$AUDIT.err" sh -c "grep 'report.gawk failed for' '$W/chkn.log' | grep -q 'check.$AUDIT.err'"
t "check_run (MAKE_PARALLEL=yes): the psirt renvoi lines are written to check.$AUDIT.err" sh -c "gmake -n check_run audit=$AUDIT MAKE_PARALLEL=yes 2>&1 | grep 'parallel PSIRT' | grep -q 'check.$AUDIT.err'"

# ---------------------------------------------------------------------------
# a flow refused because another target holds the audit: the error is in the .err of the flow
# ---------------------------------------------------------------------------
sleep 120 & holder=$!
mkdir -p .cawk-lock && echo "$holder check_run 1" > ".cawk-lock/run.run_$AUDIT"
: > "$LOGD/sync_run.$AUDIT.err"
env -u CAWK_RUN_OWNER gmake sync_run audit=$AUDIT > "$W/refused.log" 2>&1
t "refused flow: exit status not 0" test $? -ne 0
t "refused flow: the error is in <flow>.<audit>.err" grep -q "^cawk error: run_$AUDIT is already being assessed by pid $holder (held by check_run)" "$LOGD/sync_run.$AUDIT.err"
t "refused flow: the summary counts one error" grep -qx 'cawk err summary    : 1 error line(s) in 1 file(s) ----' "$W/refused.log"
rm -f ".cawk-lock/run.run_$AUDIT"
kill $holder 2>/dev/null

echo "cawk err-warning : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
