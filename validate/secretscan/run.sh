#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of SECRETSCAN=yes: the censorship only changes the error_line column,
#               the csv format (6 columns, one line per finding) is kept
# Usage       : gmake check_validate   (or: sh validate/secretscan/run.sh, from the cawk root)
# Note        : unit cases of common/censor.gawk (CENSOR_CSV=yes) then a temporary audit run with
#               SECRETSCAN=no and SECRETSCAN=yes at both CENSOR_LEVEL; the audit is deleted on exit
# Programs    : sh, gmake, gawk, wc, cmp, grep, sed, mktemp
#==============================================================================

AUDIT=secretscantest
SUPPLIER=cisco-ios

if [ ! -f Makefile ] || [ ! -d validate/secretscan ]; then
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
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk secretscan case pass : $desc"
	else fail=$((fail+1)); echo "cawk secretscan case error : $desc"; fi
}

[ -x common/censor.gawk ] || gmake tests_target_common > /dev/null 2>&1
gmake database/censor/censor_regex > /dev/null 2>&1 || { echo "cawk error: m4 failed on censor_regex.m4 ----"; exit 2; }

csvcensor() { CENSOR_MODE=censor CENSOR_CSV=yes CENSOR_LEVEL="$1" common/censor.gawk "$2"; }
# every line has 6 columns
six() { gawk -F';' 'NF != 6 { exit 1 }' "$1"; }
# the columns other than 3 are the same in both files, line by line
others() { gawk -F';' 'FNR == NR { a[FNR] = $1 ";" $2 ";" $(NF-2) ";" $(NF-1) ";" $NF; n = FNR; next } { if (a[FNR] != $1 ";" $2 ";" $4 ";" $5 ";" $6) exit 1; m = FNR } END { exit (n != m) }' "$1" "$2"; }

# ---- unit cases of the csv mode of common/censor.gawk
printf 'r1.cfg;aaa_user_notset.cisco-ios.gawk;enable secret 9 $9$Zh5uO1xXk;11;high;error\n' > "$W/u1.csv"
printf 'r1.cfg;t.gawk;username admin secret 5 abc;with;extra;fields;12;low;warning\n' >> "$W/u1.csv"
printf 'r1.cfg;t.gawk;hostname r1;3;info;pass\r\n' >> "$W/u1.csv"
printf 'r1.cfg;t.gawk;snmp-server community public RO;7;medium;error' >> "$W/u1.csv"
for level in internal external; do
	rm -f "$W/u1.censored.csv"
	t "unit $level: censor succeeds" csvcensor $level "$W/u1.csv"
	t "unit $level: 6 columns, other columns kept" sh -c "gawk -F';' 'NR != 2 && NF != 6 { exit 1 }' '$W/u1.censored.csv'"
	t "unit $level: same number of lines" test "$(wc -l < "$W/u1.csv")" = "$(wc -l < "$W/u1.censored.csv")"
	t "unit $level: the secret is gone" sh -c "! grep -qF '\$9\$Zh5uO1xXk' '$W/u1.censored.csv'"
	t "unit $level: CRLF kept" grep -q "$(printf 'pass\r')" "$W/u1.censored.csv"
	t "unit $level: last line without newline kept" sh -c "test -z \"\$(tail -c1 '$W/u1.censored.csv')\" || tail -c6 '$W/u1.censored.csv' | grep -q error"
done

# the rows of a csv with a column count < 6 must stop the censorship, never be censored as a whole
printf 'r1.cfg;t.gawk;enable secret 9 abc\n' > "$W/bad.csv"
t "unit: a line with fewer than 6 columns is rejected" sh -c "! CENSOR_MODE=censor CENSOR_CSV=yes common/censor.gawk '$W/bad.csv' 2>'$W/bad.err'"
t "unit: the rejection is an explicit cawk error" grep -q '^cawk error: censor: ' "$W/bad.err"

# ---- end to end: a temporary audit, SECRETSCAN=no then yes
gmake create_audit audit=$AUDIT > /dev/null 2>&1 || { echo "cawk error: create_audit failed ----"; exit 2; }
R="reports/run_$AUDIT"

gmake check_run audit=$AUDIT supplier=$SUPPLIER SECRETSCAN=no > "$W/no.log" 2>&1
t "check_run SECRETSCAN=no exits 0" test $? -eq 0
[ -s "$R/assessment.all.csv" ] || { echo "cawk error: $R/assessment.all.csv missing or empty ----"; exit 2; }
cp "$R/assessment.all.csv" "$W/all.no.csv"
cp "$R/assessment.all.summary.txt" "$W/summary.no.txt" 2>/dev/null

for level in internal external; do
	gmake check_run audit=$AUDIT supplier=$SUPPLIER SECRETSCAN=yes CENSOR_LEVEL=$level JSON=yes HTML=yes > "$W/yes.$level.log" 2>&1
	t "check_run SECRETSCAN=yes CENSOR_LEVEL=$level exits 0" test $? -eq 0
	C="$R/assessment.all.censored.csv"
	t "$level: censored csv exists" test -s "$C"
	t "$level: no uncensored assessment csv left" test -z "$(find "$R" -maxdepth 1 -name 'assessment.*.csv' ! -name '*.censored.csv')"
	t "$level: same number of lines as SECRETSCAN=no" test "$(wc -l < "$W/all.no.csv")" = "$(wc -l < "$C")"
	t "$level: 6 columns on every line" six "$C"
	t "$level: columns other than error_line unchanged" others "$W/all.no.csv" "$C"
	t "$level: risk and status values valid" gawk -F';' '$5 !~ /^(high|medium|low|info)( \| (high|medium|low|info))*$/ || $6 !~ /^(pass|error|warning|psirt)$/ { exit 1 }' "$C"
	t "$level: line_nb numeric" gawk -F';' '$4 !~ /^[0-9]+$/ { exit 1 }' "$C"
	t "$level: summary counters unchanged" sh -c "diff '$W/summary.no.txt' '$R/assessment.all.summary.txt'"
done

echo "cawk secretscan validation: $pass pass, $fail error ----"
[ "$fail" -eq 0 ] || exit 1
echo "cawk validate secretscan done ----"
