#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the parallel audits (Niveau 2): 4 audits assessed
#               in parallel (gmake check_run audit=A & ... &) must give exactly the
#               same csv reports as the sequential runs, with a forced rebuild
#               window (every compiled file out of date, the m4 / censor_regex
#               pattern rules re-run inside the parallel audits), and the central
#               databases (database/db_*.txt) must be unchanged
# Usage       : PARALLEL_AUDITS=yes sh validate/parallel-audits/run.sh   (from the cawk root)
#               without PARALLEL_AUDITS=yes the suite skips itself (it runs several
#               minutes of check_run); it is NOT run by gmake check_validate by default
# Note        : creates 4 temporary audits (zzpa1..zzpa4, supplier cisco-ios), deleted on exit
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/parallel-audits ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
if [ "${PARALLEL_AUDITS:-no}" != "yes" ]; then
	echo "cawk parallel-audits skipped (PARALLEL_AUDITS=yes to run it) ----"
	exit 0
fi
command -v gmake > /dev/null 2>&1 || { echo "cawk error: gmake not found ----"; exit 1; }
command -v sha256sum > /dev/null 2>&1 || { echo "cawk error: sha256sum not found ----"; exit 1; }

SUPPLIER=cisco-ios
AUDITS="zzpa1 zzpa2 zzpa3 zzpa4"
for a in $AUDITS; do
	if [ -d "reports/run_$a" ] || [ -d "tests/run_$a" ]; then
		echo "cawk error: audit $a already exists, delete it first (gmake delete_audit audit=$a FORCE=yes) ----"
		exit 1
	fi
done

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 1
cleanup() {
	for a in $AUDITS; do gmake delete_audit audit=$a FORCE=yes > /dev/null 2>&1; done
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

pass=0
fail=0
t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk parallel-audits case pass : $desc"
	else fail=$((fail+1)); echo "cawk parallel-audits case error : $desc"; fi
}

csv_of() {
	c="reports/run_$1/assessment.all.censored.csv"
	[ -f "$c" ] || c="reports/run_$1/assessment.all.csv"
	echo "$c"
}
dbsha() { cat database/db_*.txt 2>/dev/null | sha256sum | cut -d' ' -f1; }

# create the 4 audits (sequential: the db writes of create_audit run under the db lock)
for a in $AUDITS; do
	gmake create_audit audit=$a > "$W/create.$a.log" 2>&1 || { echo "cawk error: create_audit $a failed ----"; exit 1; }
done
t "4 audits created" test -d tests/run_zzpa4 -a -d confs/run_zzpa4

# baseline: sequential runs, csv saved per audit
for a in $AUDITS; do
	gmake check_run audit=$a supplier=$SUPPLIER > "$W/seq.$a.log" 2>&1 || { echo "cawk error: sequential check_run $a failed (see the log below) ----"; tail -n 20 "$W/seq.$a.log"; exit 1; }
	cp "$(csv_of $a)" "$W/base.$a.csv" || { echo "cawk error: no csv for $a ----"; exit 1; }
done
t "baseline csv saved for the 4 audits" test -s "$W/base.zzpa1.csv" -a -s "$W/base.zzpa4.csv"
before=$(dbsha)

# forced rebuild window: every source newer than its compiled file, so the pattern rules
# (%.gawk:%.gawk.m4, %.gawk:%.gawk.template, %:%.m4 for censor_regex) re-run inside each parallel audit
find common tests/repo database/censor -type f \( -name '*.m4' -o -name '*.template' -o -name '*.include' -o -name '*.sh' \) -exec touch {} +

# parallel rerun of the 4 audits
for a in $AUDITS; do
	( gmake check_run audit=$a supplier=$SUPPLIER > "$W/par.$a.log" 2>&1; echo $? > "$W/rc.$a" ) &
done
wait

for a in $AUDITS; do
	t "parallel check_run $a exits 0" test "$(cat "$W/rc.$a" 2>/dev/null)" = 0
	t "no cawk error in the log of $a" sh -c "! grep -q 'cawk error' '$W/par.$a.log'"
	t "csv of $a identical to the sequential baseline" cmp -s "$W/base.$a.csv" "$(csv_of $a)"
	t "recap of $a prints the locks line" grep -q '^cawk locks         : CAWK_LOCK_WAIT=yes CAWK_LOCK_TIMEOUT=3600 CAWK_LOCK_POLL=1' "$W/par.$a.log"
done
t "central databases unchanged by the 4 parallel runs" test "$(dbsha)" = "$before"

echo "cawk parallel-audits : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
