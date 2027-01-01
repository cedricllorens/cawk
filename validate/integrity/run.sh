#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the integrity control run first by check_repo and check_run
#               (check_integrity: errors are shown as cawk error: without exit 1, the assessment goes on)
# Usage       : gmake check_validate   (or: sh validate/integrity/run.sh, from the cawk root)
# Note        : DEPRECATED_FILES is overridden with an existing file, nothing is created nor removed
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/integrity ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
trap 'rm -rf "$W"' EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk integrity case pass : $desc"
	else fail=$((fail+1)); echo "cawk integrity case error : $desc"; fi
}

# test file with a truncated supplier name (TESTS_PATH overridden, nothing created in the tree)
mkdir -p "$W/tests/repo/tests.fortinet-fortios"
: > "$W/tests/repo/tests.fortinet-fortios/aaa_x_set.fortinet-fortios.gawk.template"
gmake check_integrity TESTS_PATH="$W/tests" > "$W/n0.log" 2>&1
t "truncated supplier: correct name accepted" grep -qx 'cawk integrity check test file names done ----' "$W/n0.log"
: > "$W/tests/repo/tests.fortinet-fortios/aaa_y_set.fortinet.gawk.template"
gmake check_integrity TESTS_PATH="$W/tests" > "$W/n1t.log" 2>&1; rc_n1t=$?
t "truncated supplier: printed, no exit 1" test "$rc_n1t" -eq 0
t "truncated supplier: explicit message" grep -q 'cawk error: test file .*aaa_y_set.fortinet.gawk.template has a truncated supplier name (fortinet), rename it with one of: fortinet-fortios' "$W/n1t.log"
t "truncated supplier: correct file not reported" test "$(grep -c 'aaa_x_set' "$W/n1t.log")" -eq 0
gmake check_integrity TESTS_PATH="$W/tests" INTEGRITY_FATAL=yes > /dev/null 2>&1
t "truncated supplier: no exit 1 even with INTEGRITY_FATAL=yes" test "$?" -eq 0
rm -f "$W/tests/repo/tests.fortinet-fortios/aaa_y_set.fortinet.gawk.template"

OBS="DEPRECATED_FILES=Makefile:common/new_makefile"
gmake check_integrity > "$W/ok.log" 2>&1; rc_ok=$?
t "no obsolete file: exit 0" test "$rc_ok" -eq 0
t "no obsolete file: trace" grep -qx 'cawk integrity check obsolete files done ----' "$W/ok.log"

gmake check_integrity "$OBS" > "$W/ko.log" 2>&1; rc_ko=$?
t "obsolete file: error shown, no exit 1" test "$rc_ko" -eq 0
t "obsolete file: message with the action" grep -qx 'cawk error: obsolete file Makefile detected (now common/new_makefile), remove it: rm Makefile ----' "$W/ko.log"

gmake check_repo "$OBS" > "$W/repo.log" 2>&1; rc_repo=$?
t "check_repo goes on: error shown, computation runs" test "$(grep -c '^cawk compute' "$W/repo.log")" -ne 0
t "check_repo: error shown" grep -q 'cawk error: obsolete file Makefile detected' "$W/repo.log"
t "check_repo: not stopped by integrity" test "$(grep -c 'check_integrity' "$W/repo.log")" -eq 0
t "check_repo: integrity error written to logs/repo/integrity.repo.err" grep -q '^obsolete file Makefile detected (now common/new_makefile), remove it: rm Makefile ----$' logs/repo/integrity.repo.err
t "check_repo: integrity error scanned at the end" grep -q '^cawk error: obsolete file Makefile detected.*----$' "$W/repo.log"
t "check_repo: no staging file left" test -z "$(ls logs/phase_err_repo 2>/dev/null)"

[ -d "reports/run_integrtest" ] && { echo "cawk error: audit integrtest already exists, delete it first ----"; exit 2; }
trap 'gmake delete_audit audit=integrtest FORCE=yes > /dev/null 2>&1; rm -rf "$W"' EXIT
gmake create_audit audit=integrtest > /dev/null 2>&1
gmake check_run audit=integrtest "$OBS" > "$W/run.log" 2>&1; rc_run=$?
t "check_run goes on: error shown" grep -q 'cawk error: obsolete file Makefile detected' "$W/run.log"
t "check_run goes on: computation runs" test "$(grep -c '^cawk compute' "$W/run.log")" -ne 0
t "check_run: integrity error written to logs/run_integrtest/integrity.integrtest.err" grep -q '^obsolete file Makefile detected' logs/run_integrtest/integrity.integrtest.err
# tests of the audit (check_tests_audit): a truncated supplier name is reported, never exit 1, the run goes on
D=tests/run_integrtest/tests.fortinet-fortios
mkdir -p "$D"; : > "$D/aaa_y_set.fortinet.gawk.template"
# a test that compiles but is not compliant (no @field): the checker fails on it ; the empty template above no longer fails the run (a compile error exits 0)
printf '#%%SED_GAWK_PATH%%\n' > "$D/aaa_z_set.fortinet-fortios.gawk.template"
gmake check_integrity audit=integrtest INTEGRITY_FATAL=yes > "$W/ta.log" 2>&1; rc_ta=$?
t "audit tests: no exit 1 even with INTEGRITY_FATAL=yes" test "$rc_ta" -eq 0
t "audit tests: truncated supplier name shown" grep -q 'cawk error: test file tests/run_integrtest/.*aaa_y_set.fortinet.gawk.template has a truncated supplier name (fortinet)' "$W/ta.log"
t "audit tests: not compliant message" grep -qx 'cawk error: tests of audit integrtest are not cawk compliant (see the lines above) ----' "$W/ta.log"
t "audit tests: empty template, compile error shown (exit status 0)" grep -q 'cawk error: failed to compile tests/run_integrtest/.*aaa_y_set.fortinet.gawk.template (empty file) ----' "$W/ta.log"
rm -f "$D/aaa_y_set.fortinet.gawk.template" "$D/aaa_y_set.fortinet.gawk" "$D/aaa_z_set.fortinet-fortios.gawk.template" "$D/aaa_z_set.fortinet-fortios.gawk"
gmake check_integrity audit=integrtest > "$W/tb.log" 2>&1
t "audit tests: compliant tests, tests_check done of the audit" grep -qx 'cawk integrity tests_check audit=integrtest done ----' "$W/tb.log"
gmake check_integrity > "$W/tc.log" 2>&1
t "no audit: no audit tests message" test "$(grep -c 'tests of audit' "$W/tc.log")" -eq 0
gmake check_repo > "$W/repo_ok.log" 2>&1
t "check_repo without error: no integrity log" test ! -e logs/repo/integrity.repo.err

# special functions of the installation (database/common/special_common.gawk.template): every `<name>_special` called by common/common.gawk.template must be defined there
# (DATABASE_PATH overridden with a temporary copy, the real file is never touched): an old backup restore can bring back an older or an empty file
SD="$W/dbp"; mkdir -p "$SD/common" "$SD/censor"
cp -p database/censor/censor_regex.m4 "$SD/censor/censor_regex.m4"
SF="$SD/common/special_common.gawk.template"
cp -p database/common/special_common.gawk.template "$SF"
gmake check_special_common DATABASE_PATH="$SD" > "$W/s0.log" 2>&1; rc_s0=$?
t "special_common complete: exit 0" test "$rc_s0" -eq 0
t "special_common complete: no error" test "$(grep -c 'cawk error:' "$W/s0.log")" -eq 0
: > "$SF"
gmake check_special_common DATABASE_PATH="$SD" > "$W/s1.log" 2>&1; rc_s1=$?
t "special_common empty: error shown, no exit 1" test "$rc_s1" -eq 0
t "special_common empty: names the missing functions and the action" grep -q 'cawk error: .*special_common.gawk.template does not define the special function(s) called by common/common.gawk.template: .*rm_semicolon_special .*add the missing function' "$W/s1.log"
grep -v 'rm_semicolon_special' database/common/special_common.gawk.template > "$SF"
gmake check_special_common DATABASE_PATH="$SD" > "$W/s2.log" 2>&1
t "special_common without one function: only that one reported" grep -q 'called by common/common.gawk.template: rm_semicolon_special (an old backup' "$W/s2.log"
gmake check_special_common DATABASE_PATH="$SD" INTEGRITY_FATAL=yes > /dev/null 2>&1
t "special_common incomplete: exit 1 only with INTEGRITY_FATAL=yes" test "$?" -ne 0
rm -f "$SF"
gmake check_special_common DATABASE_PATH="$SD" > "$W/s3.log" 2>&1; rc_s3=$?
t "special_common missing: recreated from the shipped one, no error" test "$rc_s3" -eq 0 -a "$(grep -c 'cawk error:' "$W/s3.log")" -eq 0
t "special_common missing: identical to the shipped file" cmp -s "$SF" common/database/common/special_common.gawk.template
: > "$SF"; touch -d '2099-01-01' "$SF"
gmake check_integrity DATABASE_PATH="$SD" > "$W/s4.log" 2>&1; rc_s4=$?
t "check_integrity runs the special_common control (empty file newer than the shipped one, kept): error shown, no exit 1" test "$rc_s4" -eq 0
t "check_integrity runs the special_common control: message" grep -q 'does not define the special function(s)' "$W/s4.log"
cp -p database/common/special_common.gawk.template "$SF"
gmake check_integrity DATABASE_PATH="$SD" > "$W/s5.log" 2>&1
t "check_integrity with a complete special_common: no error" test "$(grep -c 'cawk error:' "$W/s5.log")" -eq 0
printf 'previous\n' > "$SF.orig"
gmake check_integrity DATABASE_PATH="$SD" > "$W/s5b.log" 2>&1
t "special_common .orig existing: warning at every run, with the action" grep -q "cawk warning: .*special_common.gawk.template.orig exists.*rm .*special_common.gawk.template.orig && gmake clean" "$W/s5b.log"
t "special_common .orig existing: the warning is a warning, not an error" test "$(grep -c 'cawk error:' "$W/s5b.log")" -eq 0
rm -f "$SF.orig"
gmake check_integrity DATABASE_PATH="$SD" > "$W/s5c.log" 2>&1
t "special_common .orig destroyed: no reminder" test "$(grep -c 'special_common.gawk.template.orig' "$W/s5c.log")" -eq 0
# the same control with the busybox shell of Alpine (skipped when busybox is not installed)
if command -v busybox > /dev/null 2>&1; then
	: > "$SF"
	gmake check_special_common DATABASE_PATH="$SD" SHELL="busybox sh" > "$W/s6.log" 2>&1
	t "special_common empty with SHELL=busybox sh: error shown" grep -q 'does not define the special function(s)' "$W/s6.log"
else
	echo "cawk integrity case skipped : busybox not installed (special_common with SHELL=busybox sh) ----"
fi
gmake check_integrity > /dev/null 2>&1

# working copy of the NIST reference (database/db_nist800-53.txt): saved and put back at the end
N=database/db_nist800-53.txt; S=common/database/db_nist800-53.txt
cp -p "$N" "$W/nist.keep"; [ -f "$N.orig" ] && cp -p "$N.orig" "$W/nist.orig.keep"
trap 'cp -p "$W/nist.keep" "$N"; rm -f "$N.orig"; [ -f "$W/nist.orig.keep" ] && cp -p "$W/nist.orig.keep" "$N.orig"; gmake delete_audit audit=integrtest FORCE=yes > /dev/null 2>&1; rm -rf "$W"' EXIT
rm -f "$N.orig"
printf '\nadded by the user\n' >> "$N"; touch "$N"
gmake check_integrity > "$W/n1.log" 2>&1
t "NIST copy newer than the shipped one: kept" grep -q '^added by the user$' "$N"
t "NIST copy newer: no update trace" test "$(grep -c 'updated from' "$W/n1.log")" -eq 0
touch -d '2000-01-01' "$N"
gmake check_integrity > "$W/n2.log" 2>&1
t "NIST copy older: replaced by the shipped one" cmp -s "$N" "$S"
t "NIST copy older: .orig keeps the previous copy" grep -q "added by the user" "$N.orig"
gmake check_integrity > "$W/n2b.log" 2>&1
t "NIST .orig still there: warning at every run" grep -q 'cawk warning: database/db_nist800-53.txt.orig exists.*rm database/db_nist800-53.txt.orig && gmake clean' "$W/n2b.log"
t "NIST copy older: update trace" grep -q 'cawk database/db_nist800-53.txt updated from common/database/db_nist800-53.txt' "$W/n2.log"
rm -f "$N" "$N.orig"
gmake check_integrity > "$W/n3.log" 2>&1
t "NIST copy missing: created from the shipped one" cmp -s "$N" "$S"
t "NIST copy missing: no .orig" test ! -f "$N.orig"
gmake clean > /dev/null 2>&1
printf '\nadded again\n' >> "$N"; touch "$N"
gmake check_integrity > /dev/null 2>&1
t "clean does not touch the shipped NIST file (the copy stays)" grep -q '^added again$' "$N"

# censor rules of the installation: the include of the core rules shipped by cawk is mandatory
C=database/censor/censor_regex.m4; T=common/censor/censor_regex.m4
cp -p "$C" "$W/censor.keep"; [ -f "$C.orig" ] && cp -p "$C.orig" "$W/censor.orig.keep"
trap 'cp -p "$W/censor.keep" "$C"; rm -f "$C.orig"; [ -f "$W/censor.orig.keep" ] && cp -p "$W/censor.orig.keep" "$C.orig"; cp -p "$W/nist.keep" "$N"; rm -f "$N.orig"; [ -f "$W/nist.orig.keep" ] && cp -p "$W/nist.orig.keep" "$N.orig"; gmake delete_audit audit=integrtest FORCE=yes > /dev/null 2>&1; rm -rf "$W"' EXIT
rm -f "$C.orig"
printf 'censor_match(`MYSECRET-[0-9]+\x27)\n' | sed "s/\\x27/'/" > "$W/mine.rule"
{ grep -v '^include(' "$T"; cat "$W/mine.rule"; } > "$C"
gmake check_integrity > "$W/c1.log" 2>&1; rc_c1=$?
t "censor file without include: replaced by the template" cmp -s "$C" "$T"
t "censor file without include: previous file saved in .orig with the user rule" grep -q 'MYSECRET' "$C.orig"
t "censor file without include: check_integrity reports without exit 1" test "$rc_c1" -eq 0
t "censor file without include: warning with the action" grep -q 'cawk warning: database/censor/censor_regex.m4 had no include of censor_regex_core.m4.*rm database/censor/censor_regex.m4.orig && gmake clean' "$W/c1.log"
gmake check_integrity > "$W/c2.log" 2>&1; rc_c2=$?
t "censor .orig still there: warning at every run, no exit 1" test "$rc_c2" -eq 0
t "censor .orig still there: the reminder is a warning" grep -q 'cawk warning: database/censor/censor_regex.m4.orig exists' "$W/c2.log"
cp "$C.orig" "$W/orig.copy"; rm -f "$C.orig"
t "censor .orig destroyed: check_integrity passes" gmake check_integrity
printf 'previous\n' > "$C.orig"; grep -v '^include(' "$T" > "$C"
gmake check_integrity > "$W/c3.log" 2>&1
t "censor file without include and .orig existing: nothing overwritten" grep -qx 'previous' "$C.orig"
t "censor file without include and .orig existing: explicit error (the shipped rules are not applied)" grep -q 'cawk error: .*already exists' "$W/c3.log"
rm -f "$C.orig"; cp -p "$W/censor.keep" "$C"
t "censor file with the core include: check_integrity passes" gmake check_integrity

# the censor_* targets run the same control first: the warning is shown (an error and exit 1 only with INTEGRITY_FATAL=yes when the .orig blocks the replacement)
grep -v '^include(' "$T" > "$C"
gmake censor_stdout in=Makefile > "$W/c4.log" 2>&1; rc_c4=$?
t "censor_stdout with a censor file without include: warning shown, no exit 1" test "$rc_c4" -eq 0
t "censor_stdout with a censor file without include: explicit message" grep -q 'cawk warning: database/censor/censor_regex.m4 had no include of censor_regex_core.m4' "$W/c4.log"
rm -f "$C.orig"; cp -p "$W/censor.keep" "$C"
t "censor_stdout with the core include: runs" gmake censor_stdout in=Makefile

# phases run before the logs of the context exist: the error is staged in logs/phase_err_<context> (per context, so concurrent runs never reset each other's staging), then moved into the logs of the context
gmake check_integrity > /dev/null 2>&1
gmake catalog_build_run audit=nophaseaudit > "$W/p1.log" 2>&1
gmake exceptions_build_run audit=nophaseaudit > "$W/p2.log" 2>&1
t "catalog_dir: error shown" grep -q 'cawk error: tests/run_nophaseaudit directory does not exist ----' "$W/p1.log"
t "catalog_dir: error staged in the staging dir of the context" grep -qx 'tests/run_nophaseaudit directory does not exist ----' logs/phase_err_run_nophaseaudit/catalog_dir.err
t "exceptions_dir: error staged in the staging dir of the context" grep -qx 'exceptions/run_nophaseaudit directory does not exist ----' logs/phase_err_run_nophaseaudit/exceptions_dir.err
gmake check_integrity audit=nophaseaudit > /dev/null 2>&1
t "check_integrity resets the staging of its context" test -z "$(ls logs/phase_err_run_nophaseaudit 2>/dev/null)"
gmake catalog_build_run audit=nophaseaudit > /dev/null 2>&1
gmake check_run audit=integrtest > "$W/p3.log" 2>&1
t "check_run: staged error of a previous phase is not carried into the context logs" test ! -e logs/run_integrtest/catalog_dir.integrtest.err

echo "cawk integrity cases : $pass pass, $fail error ----"
[ "$fail" -eq 0 ]
