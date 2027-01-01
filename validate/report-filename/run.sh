#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of common/report.gawk: the kind of file (assessment, exceptions, deadbeef, badformat, crlf,
#               db_info) is read from the name of the file, never from its directory: an audit named like a kind
#               (reports/run_crlf_site, run_exception_x, ...) gets the same counters as any other audit
# Usage       : gmake check_validate   (or: sh validate/report-filename/run.sh, from the cawk root)
# Note        : fixtures in a mktemp -d directory, no audit, no assessment ; NIST files given by -v (no database/ read)
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/report-filename ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
trap 'rm -rf "$W"' EXIT
trap 'exit 2' INT TERM

ok() { pass=$((pass+1)); echo "cawk report-filename case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk report-filename case NOK  : $1"; }

# common/common.gawk first: report.gawk includes it, and on a fresh tree its compile check fails without it
gmake --no-print-directory common/common.gawk common/report.gawk > "$W/build.log" 2>&1 && [ -x common/report.gawk ] || { cat "$W/build.log"; echo "cawk error: cannot build common/report.gawk ----"; exit 1; }

printf 'audit;supplier;test_name;purpose;description;actions;nist800-53_ref;risk_level;authors\n' > "$W/db_info.txt"
printf 'nist_id;control;category\n' > "$W/nist.txt"

# 1 pass, 1 error (high), 1 warning (low), 1 psirt (high) on 2 configurations
make_csv() {
	printf 'c1;t_a.cisco-ios.gawk;ok;1;high;pass\nc1;t_b.cisco-ios.gawk;bad;2;high;error\nc2;t_c.cisco-ios.gawk;warn;3;low;warning\nc2;t_d.cisco-ios.psirt.gawk;vuln;4;high;psirt\n' > "$1"
}

# directories named like every kind the report recognises, and plain ones
for d in run_plain repo run_crlf_site run_exception_x run_exceptions run_deadbeef_x run_badformat_x run_db_info_x run_assessment_x run_txt.csv_x; do
	mkdir -p "$W/$d"
	make_csv "$W/$d/assessment.all.csv"
	for k in deadbeef badformat crlf exception; do : > "$W/$d/assessment.all.$k.csv"; done
	out=$(common/report.gawk -v DATABASE_NIST_INFO="$W/db_info.txt" -v DATABASE_NIST_REFERENCE="$W/nist.txt" \
		"$W/db_info.txt" "$W/$d/assessment.all.deadbeef.csv" "$W/$d/assessment.all.badformat.csv" "$W/$d/assessment.all.crlf.csv" \
		"$W/$d/assessment.all.exception.csv" "$W/$d/assessment.all.csv" 2>&1); rc=$?
	if [ $rc -ne 0 ]; then nok "$d: report.gawk exit $rc: $out"; continue; fi
	got=$(echo "$out" | gawk '/^number_of_confs / { c = $3 } /^number_of_checks =/ { k = $3 } /^number_of_pass =/ { p = $3 } /^number_of_error =/ { e = $3 } /^number_of_warning =/ { w = $3 } /^number_of_psirt =/ { s = $3 } END { print c, k, p, e, w, s }')
	if [ "$got" = "2 4 1 1 1 1" ]; then ok "$d: counters 2 confs, 4 checks, 1 pass, 1 error, 1 warning, 1 psirt"; else nok "$d: counters <$got> instead of <2 4 1 1 1 1>"; fi
done

# an exceptions file of an audit named like a kind is still the exceptions file: its errors count as exceptions
d=run_crlf_site
printf 'c9;t_x.cisco-ios.gawk;excepted;9;medium;error\n' > "$W/$d/assessment.all.exception.csv"
out=$(common/report.gawk -v DATABASE_NIST_INFO="$W/db_info.txt" -v DATABASE_NIST_REFERENCE="$W/nist.txt" \
	"$W/db_info.txt" "$W/$d/assessment.all.deadbeef.csv" "$W/$d/assessment.all.badformat.csv" "$W/$d/assessment.all.crlf.csv" \
	"$W/$d/assessment.all.exception.csv" "$W/$d/assessment.all.csv" 2>&1)
echo "$out" | grep -q '^number_of_checks_exceptions = 1$' && ok "$d: the exceptions file is counted as exceptions (1)" || nok "$d: exceptions not counted: $(echo "$out" | grep number_of_checks_exceptions)"

echo "cawk report-filename: $pass pass, $fail NOK ----"
[ $fail -eq 0 ]
