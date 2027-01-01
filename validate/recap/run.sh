#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the final recap of check_run (cawk_check_recap, error summary included) and of VERBOSE, preaudit and postaudit
#               lines of the recap and of gmake status
# Usage       : gmake check_validate   (or: sh validate/recap/run.sh, from the cawk root)
# Note        : a temporary audit is created and deleted ; the recap totals are compared with
#               assessment.all.csv and with the files of the audit
#==============================================================================

AUDIT=recaptest
SUPPLIER=cisco-ios

if [ ! -f Makefile ] || [ ! -d validate/recap ]; then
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

cleanup() {
	gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk recap case pass : $desc"
	else fail=$((fail+1)); echo "cawk recap case error : $desc"; fi
}

gmake create_audit audit=$AUDIT > /dev/null 2>&1 || { echo "cawk error: create_audit failed ----"; exit 2; }

# a symbolic link to a configuration (as created by the sync) is a configuration like a regular file
CONFDIR="confs/run_$AUDIT/confs.$SUPPLIER"
first=$(ls -1 "$CONFDIR" | head -n 1)
[ -n "$first" ] || { echo "cawk error: no configuration in $CONFDIR ----"; exit 2; }
ln -s "$first" "$CONFDIR/zz_link_cawk.cfg" || { echo "cawk error: cannot create the symbolic link in $CONFDIR ----"; exit 2; }

# VERBOSE=no: the recap is the only informative output ; VERBOSE=yes (default): the phase lines too
gmake check_run audit=$AUDIT supplier=$SUPPLIER VERBOSE=no > "$W/quiet.log" 2>&1
t "check_run exits 0" test $? -eq 0
gmake check_run audit=$AUDIT supplier=$SUPPLIER VERBOSE=yes > "$W/verbose.log" 2>&1
t "check_run VERBOSE=yes exits 0" test $? -eq 0
gmake check_run audit=$AUDIT supplier=$SUPPLIER VERBOSE=no > "$W/quiet.log" 2>&1

t "VERBOSE=no: no compute line" test "$(grep -c '^cawk compute' "$W/quiet.log")" -eq 0
t "VERBOSE=yes: compute line" test "$(grep -c '^cawk compute' "$W/verbose.log")" -eq 1
t "VERBOSE=no: shorter than VERBOSE=yes" test "$(wc -l < "$W/quiet.log")" -lt "$(wc -l < "$W/verbose.log")"
t "recap header" grep -qx 'cawk recap check_run ----' "$W/quiet.log"
t "recap in VERBOSE=yes too" grep -qx 'cawk recap check_run ----' "$W/verbose.log"
t "done line kept" grep -qx 'cawk check_run done ----' "$W/quiet.log"

csv="reports/run_$AUDIT/assessment.all.censored.csv"; [ -f "$csv" ] || csv="reports/run_$AUDIT/assessment.all.csv"   # SECRETSCAN=yes by default
total=$(sed -n 's/^cawk results       : error \([0-9]*\) | warning \([0-9]*\) | psirt \([0-9]*\) | pass \([0-9]*\)$/\1 \2 \3 \4/p' "$W/quiet.log" | awk '{ print $1 + $2 + $3 + $4 }')
t "results total = lines of the final assessment.all csv" test "$total" = "$(wc -l < "$csv" | tr -d ' ')"
t "report path" grep -qx "cawk report        : $csv" "$W/quiet.log"

# 1 supplier, tests x confs counted on the files of the audit
nt=$(find "tests/run_$AUDIT/tests.$SUPPLIER" "tests/run_$AUDIT/tests.$SUPPLIER.psirt" -type f -name '*.gawk' 2>/dev/null | wc -l | tr -d ' ')
nc=$(find "confs/run_$AUDIT/confs.$SUPPLIER" -maxdepth 1 \( -type f -o -type l \) | wc -l | tr -d ' ')
t "confs counted = every entry of the folder (files and symbolic links)" test "$nc" -eq "$(ls -1 "$CONFDIR" | wc -l | tr -d ' ')"
t "symbolic link listed in assessment.all.idx" grep -q 'zz_link_cawk.cfg' "reports/run_$AUDIT/assessment.all.idx"
t "tests x confs line" grep -qx "cawk tests x confs : $nt tests, $nc confs, $((nt*nc)) executions" "$W/quiet.log"
t "suppliers line" grep -qx 'cawk suppliers     : 1' "$W/quiet.log"
t "execution err line" grep -qx 'cawk execution err : 0' "$W/quiet.log"
t "err path line, the logs of the audit" grep -qx "cawk err path      : logs/run_$AUDIT" "$W/quiet.log"

# pre- and post-audit scripts: never run by check_run, the recap and status say whether the audit is registered (create_audit registers it)
t "preaudit line" grep -qx "cawk preaudit      : $AUDIT in database/db_preaudit.txt, not run by check_run (run it with: gmake preaudit_run audit=$AUDIT)" "$W/quiet.log"
t "postaudit line" grep -qx "cawk postaudit     : $AUDIT in database/db_postaudit.txt, not run by check_run (run it with: gmake postaudit_run audit=$AUDIT)" "$W/quiet.log"
gmake status audit=$AUDIT > "$W/status.log" 2>&1
t "status preaudit line" grep -qx "  preaudit   : in database/db_preaudit.txt, not run by check_run (run it with: gmake preaudit_run audit=$AUDIT)" "$W/status.log"
gmake database_postaudit_del audit=$AUDIT > /dev/null 2>&1
gmake status audit=$AUDIT > "$W/status.log" 2>&1
t "status postaudit line, audit not registered" grep -qx "  postaudit  : not in database/db_postaudit.txt (add it with: gmake database_postaudit_add audit=$AUDIT)" "$W/status.log"

# STANDARD_ONLY / PSIRT_ONLY are honoured by the count
gmake check_run audit=$AUDIT supplier=$SUPPLIER STANDARD_ONLY=yes > "$W/std.log" 2>&1
nts=$(find "tests/run_$AUDIT/tests.$SUPPLIER" -type f -name '*.gawk' | wc -l | tr -d ' ')
t "STANDARD_ONLY counts the standard tests only" grep -qx "cawk tests x confs : $nts tests, $nc confs, $((nts*nc)) executions" "$W/std.log"
t "postaudit line, audit not registered" grep -qx "cawk postaudit     : $AUDIT not in database/db_postaudit.txt, no postaudit script (add it with: gmake database_postaudit_add audit=$AUDIT)" "$W/std.log"

# end-of-procedure summary of the error lines (cawk_err_summary): none for a healthy audit ; a test that no longer compiles
# is listed with the number of error lines and its file (compile.<audit>.err), check_run exits 0 and the other tests still run
t "healthy audit: no error summary" test "$(grep -c '^cawk err summary' "$W/quiet.log")" -eq 0
BT="tests/run_$AUDIT/tests.$SUPPLIER/global_timestamps_set.$SUPPLIER.gawk"
cp -p "$BT.template" "$W/bt.template.sv"
printf '}}}\n' >> "$BT.template"
touch "$BT.template"
gmake check_run audit=$AUDIT supplier=$SUPPLIER VERBOSE=no > "$W/broken.log" 2>&1
t "broken test: check_run exits 0" test $? -eq 0
t "broken test: error message on the screen" grep -q "^cawk error: compile check failed for $BT.template, $BT not installed" "$W/broken.log"
t "broken test: execution err counts the error line" grep -qx 'cawk execution err : 1' "$W/broken.log"
t "broken test: err path line" grep -qx "cawk err path      : logs/run_$AUDIT" "$W/broken.log"
# the touched template is also newer than the catalog: the stale catalog warning (check.<audit>.err) is counted apart, as a warning line
t "broken test: summary, one error line (and the stale catalog warning lines) " grep -Eqx 'cawk err summary    : 1 error line\(s\), [1-9][0-9]* warning line\(s\) in [12] file\(s\) ----' "$W/broken.log"
t "broken test: summary names the file" grep -qx "cawk err file       : logs/run_$AUDIT/compile.$AUDIT.err (1 error, 0 warning) ----" "$W/broken.log"
t "broken test: the .err file holds the line" test "$(grep -vc '^[[:space:]]*$' "logs/run_$AUDIT/compile.$AUDIT.err")" -eq 1
t "broken test: the compiled test is not installed" test ! -e "$BT"
t "broken test: the other tests still run" grep -qx "cawk tests x confs : $((nt-1)) tests, $nc confs, $(((nt-1)*nc)) executions" "$W/broken.log"
t "broken test: done line reached" grep -qx 'cawk check_run done ----' "$W/broken.log"
cp -p "$W/bt.template.sv" "$BT.template"
touch "$BT.template"
gmake check_run audit=$AUDIT supplier=$SUPPLIER VERBOSE=no > "$W/fixed.log" 2>&1
t "fixed test: no error line in the summary again" test "$(grep -Ec '^cawk err summary    : [1-9][0-9]* error' "$W/fixed.log")" -eq 0
t "fixed test: the compiled test is back" test -x "$BT"

echo "cawk recap : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
