#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the exceptions filter of check_run (cawk_chk_exceptions_split of
#               support/Makefile.support.check.scope.mk): an exceptions file that is missing or holds an invalid regular
#               expression stops the assessment with a cawk error: (it used to drop every result of the supplier
#               silently), an empty one filters nothing, a valid one moves the matching errors to the exceptions csv
# Usage       : gmake check_validate   (or: sh validate/exceptions-guard/run.sh, from the cawk root)
# Note        : a temporary audit is created and deleted ; every case is run with the grep of the machine and, when
#               busybox is installed, with the busybox grep (EGREP=), explicit skipped message otherwise
#==============================================================================

AUDIT=zz_excguard
SUP=cisco-ios

if [ ! -f Makefile ] || [ ! -d validate/exceptions-guard ]; then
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

ok() { pass=$((pass+1)); echo "cawk exceptions-guard case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk exceptions-guard case NOK  : $1"; }

gmake create_audit audit=$AUDIT > "$W/create.log" 2>&1 || { cat "$W/create.log"; echo "cawk error: create_audit audit=$AUDIT failed ----"; exit 1; }

M4=exceptions/run_$AUDIT/exceptions.$SUP.m4
OUT=exceptions/run_$AUDIT/exceptions.$SUP
[ -f "$M4" ] || { echo "cawk error: $M4 does not exist after create_audit ----"; exit 1; }
cp "$M4" "$W/exceptions.m4.orig"

# the csv of the audit, censored or not (SECRETSCAN)
csv_of() { for f in "reports/run_$AUDIT/$1.censored.csv" "reports/run_$AUDIT/$1.csv"; do [ -f "$f" ] && { echo "$f"; return; }; done; }

# $1 = label, $2 = EGREP value (empty: the grep of the machine)
run_check() {
	if [ -n "$2" ]; then gmake check_run audit=$AUDIT supplier=$SUP EGREP="$2" > "$W/run.log" 2>&1; else gmake check_run audit=$AUDIT supplier=$SUP > "$W/run.log" 2>&1; fi
}

# $1 = label, $2 = EGREP value (empty: the grep of the machine)
cases() {
	label=$1; eg=$2

	# 1 the exceptions of the repo: the assessment passes
	cp "$W/exceptions.m4.orig" "$M4"
	run_check "$label" "$eg"; rc=$?
	c=$(csv_of assessment.all)
	[ $rc -eq 0 ] && [ -n "$c" ] && [ "$(wc -l < "$c")" -gt 0 ] && ok "$label: valid exceptions, assessment passes with results" || { nok "$label: valid exceptions, rc=$rc: $(tail -3 "$W/run.log")"; return; }
	base=$(wc -l < "$c")

	# 2 empty exceptions file: nothing filtered, the supplier keeps all its results
	: > "$M4"
	run_check "$label" "$eg"; rc=$?
	c=$(csv_of assessment.all)
	[ $rc -eq 0 ] && [ -n "$c" ] && [ "$(wc -l < "$c")" -ge "$base" ] && ok "$label: empty exceptions file filters nothing (results kept)" || nok "$label: empty exceptions file, rc=$rc, lines $( [ -n "$c" ] && wc -l < "$c" ) < $base"

	# 3 one exception naming a test that has errors: the errors move to the exceptions csv
	t=$(gawk -F';' '$NF == "error" { print $2; exit }' "$(csv_of assessment.all)")
	printf '%s\n' "$t" > "$M4"
	run_check "$label" "$eg"; rc=$?
	c=$(csv_of assessment.all); e=$(csv_of assessment.all.exception)
	if [ $rc -eq 0 ] && [ -n "$t" ] && [ -n "$e" ] && [ -s "$e" ] && ! grep -q ";$t;.*;error$" "$c" && grep -q ";$t;" "$e"; then
		ok "$label: an exception on $t moves its errors to the exceptions csv"
	else
		nok "$label: exception on <$t> not applied (rc=$rc)"
	fi

	# 4 invalid regular expression: cawk error, exit not 0
	printf '(unclosed\n' > "$M4"
	run_check "$label" "$eg"; rc=$?
	[ $rc -ne 0 ] && grep -q "^cawk error: $OUT holds an invalid regular expression" "$W/run.log" && ok "$label: invalid regex stops the assessment with a cawk error" || nok "$label: invalid regex, rc=$rc: $(grep 'cawk error' "$W/run.log" | head -2)"

	# 5 exceptions file missing (source and compiled): cawk error, exit not 0
	rm -f "$M4" "$OUT"
	run_check "$label" "$eg"; rc=$?
	[ $rc -ne 0 ] && grep -q "^cawk error: $OUT is missing or not readable" "$W/run.log" && ok "$label: missing exceptions file stops the assessment with a cawk error" || nok "$label: missing file, rc=$rc: $(grep 'cawk error' "$W/run.log" | head -2)"
	cp "$W/exceptions.m4.orig" "$M4"
}

cases "default grep" ""

if command -v busybox > /dev/null 2>&1; then
	cases "busybox grep" "busybox grep -E"
else
	echo "cawk exceptions-guard busybox cases skipped, busybox is not installed ----"
fi

echo "cawk exceptions-guard: $pass pass, $fail NOK ----"
[ $fail -eq 0 ]
