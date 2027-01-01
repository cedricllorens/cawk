#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Stress test of the parallel audits (P7): 50 audits assessed in
#               parallel (50 x gmake check_run audit=... &) must all exit 0, with no
#               cawk error, identical csv line counts and an unchanged database.
#               With STRESS_REBUILD=yes (default) every compiled file is made out of
#               date first, so the m4 / censor_regex pattern rules and the db lock
#               re-run inside the 50 parallel audits (the race window)
# Usage       : STRESS=yes sh validate/stress-50-audits/run.sh   (from the cawk root)
#               without STRESS=yes the suite skips itself (it runs 50 check_run);
#               it is NOT run by gmake check_validate by default
# Note        : creates 50 temporary audits (zzs01..zzs50, supplier cisco-ios), deleted on exit
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/stress-50-audits ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
if [ "${STRESS:-no}" != "yes" ]; then
	echo "cawk stress-50-audits skipped (STRESS=yes to run it) ----"
	exit 0
fi
command -v gmake > /dev/null 2>&1 || { echo "cawk error: gmake not found ----"; exit 1; }
command -v sha256sum > /dev/null 2>&1 || { echo "cawk error: sha256sum not found ----"; exit 1; }

SUPPLIER=cisco-ios
REBUILD=${STRESS_REBUILD:-yes}
N=50
AUDITS=""
i=1
while [ $i -le $N ]; do
	a=$(printf 'zzs%02d' $i)
	if [ -d "reports/run_$a" ] || [ -d "tests/run_$a" ]; then
		echo "cawk error: audit $a already exists, delete it first (gmake delete_audit audit=$a FORCE=yes) ----"
		exit 1
	fi
	AUDITS="$AUDITS $a"
	i=$((i + 1))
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
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk stress-50-audits case pass : $desc"
	else fail=$((fail+1)); echo "cawk stress-50-audits case error : $desc"; fi
}

csv_of() {
	c="reports/run_$1/assessment.all.censored.csv"
	[ -f "$c" ] || c="reports/run_$1/assessment.all.csv"
	echo "$c"
}
dbsha() { cat database/db_*.txt 2>/dev/null | sha256sum | cut -d' ' -f1; }

# create the 50 audits (sequential: the db writes of create_audit run under the db lock)
i=1
while [ $i -le $N ]; do
	a=$(printf 'zzs%02d' $i)
	gmake create_audit audit=$a > "$W/create.$a.log" 2>&1 || { echo "cawk error: create_audit $a failed ----"; exit 1; }
	i=$((i + 1))
done
t "$N audits created" test -d tests/run_zzs50

before=$(dbsha)

# optional forced rebuild window (the race window: pattern rules re-run inside the 50 parallel audits)
if [ "$REBUILD" = "yes" ]; then
	find common tests/repo database/censor -type f \( -name '*.m4' -o -name '*.template' -o -name '*.include' -o -name '*.sh' \) -exec touch {} +
fi

# 50 audits in parallel
for a in $AUDITS; do
	( gmake check_run audit=$a supplier=$SUPPLIER > "$W/par.$a.log" 2>&1; echo $? > "$W/rc.$a" ) &
done
wait

ok=0
for a in $AUDITS; do
	[ "$(cat "$W/rc.$a" 2>/dev/null)" = 0 ] && ok=$((ok + 1))
done
t "$N/$N parallel check_run exit 0 (got $ok)" test $ok -eq $N

bad=0
for a in $AUDITS; do
	grep -q 'cawk error' "$W/par.$a.log" 2>/dev/null && bad=$((bad + 1))
done
t "no cawk error in any of the $N logs (got $bad)" test $bad -eq 0

lines=$(wc -l < "$(csv_of zzs01)" | tr -d ' ')
diff=0
for a in $AUDITS; do
	n=$(wc -l < "$(csv_of $a)" 2>/dev/null | tr -d ' ')
	[ "$n" = "$lines" ] || diff=$((diff + 1))
done
t "every csv has the same line count as zzs01 ($lines lines, $diff differ)" test $diff -eq 0 -a "$lines" -gt 0

doneok=0
for a in $AUDITS; do
	grep -q '^cawk check_run done ----' "$W/par.$a.log" 2>/dev/null && doneok=$((doneok + 1))
done
t "recap done line in every log ($doneok/$N)" test $doneok -eq $N

t "central databases unchanged by the $N parallel runs" test "$(dbsha)" = "$before"

echo "cawk stress-50-audits : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
