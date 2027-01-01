#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the rebuild of what cawk runs: a compiled test is rebuilt when its source,
#               support/tests.sed or m4/cawk.m4 is newer (pattern rules), check_test and check_confs run the
#               rebuilt test (never a stale .gawk), a *.script is copied again when its .script.sh content
#               differs whatever the dates, and check_run warns when db_info.txt / db_exception.txt are older
#               than a source of the context
# Usage       : gmake check_validate   (or: sh validate/rebuild/run.sh, from the cawk root)
# Note        : fixtures in mktemp -d, dates set with touch -d (never sleep), a temporary audit created and deleted
#==============================================================================

AUDIT=zz_rebuild
SUP=cisco-ios

if [ ! -f Makefile ] || [ ! -d validate/rebuild ]; then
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

ok() { pass=$((pass+1)); echo "cawk rebuild case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk rebuild case NOK  : $1"; }

# 1 pattern rules: a stale .gawk older than support/tests.sed (and m4/cawk.m4) is rebuilt, a fresh one is kept
tpl=$(find tests/repo/tests.$SUP -maxdepth 1 -name '*.gawk.template' | LC_ALL=C sort | head -n 1)
m4f=$(find tests/repo/tests.$SUP -maxdepth 1 -name '*.gawk.m4' | LC_ALL=C sort | head -n 1)
[ -n "$tpl" ] && [ -n "$m4f" ] || { echo "cawk error: no .gawk.template or .gawk.m4 test in tests/repo/tests.$SUP ----"; exit 2; }
cp "$tpl" "$W/zz_t.$SUP.gawk.template" && cp "$m4f" "$W/zz_m.$SUP.gawk.m4" || exit 2
for k in t m; do
	g="$W/zz_$k.$SUP.gawk"
	gmake --no-print-directory "$g" > "$W/build.$k.log" 2>&1 && [ -s "$g" ] && ok "zz_$k: compiled" || nok "zz_$k: not compiled: $(tail -2 "$W/build.$k.log")"
	gmake --no-print-directory -q "$g" > /dev/null 2>&1 && ok "zz_$k: up to date after the build" || nok "zz_$k: out of date right after the build"
	cp "$g" "$W/fresh.$k" || exit 2
	# source older than the .gawk, the .gawk older than support/tests.sed and m4/cawk.m4 (true on any checkout)
	echo "zz stale" > "$g"
	touch -d '1999-01-01 00:00:00' "$W"/zz_$k.$SUP.gawk.* && touch -d '2000-01-01 00:00:00' "$g" || exit 2
	gmake --no-print-directory "$g" > "$W/rebuild.$k.log" 2>&1
	cmp -s "$g" "$W/fresh.$k" && ok "zz_$k: rebuilt when support/tests.sed or m4/cawk.m4 is newer" || nok "zz_$k: stale .gawk kept although support/tests.sed or m4/cawk.m4 is newer"
done

# 2 *.script: copied on a content change whatever the dates, an identical copy is left untouched, made executable again
printf '#!/bin/sh\necho zz v1\n' > "$W/zz.script.sh"
gmake --no-print-directory "$W/zz.script" > /dev/null 2>&1
[ "$("$W/zz.script" 2>/dev/null)" = "zz v1" ] && ok "script: built and executable" || nok "script: not built"
printf '#!/bin/sh\necho zz v2\n' > "$W/zz.script.sh"
touch -d '2000-01-01 00:00:00' "$W/zz.script.sh" || exit 2
gmake --no-print-directory "$W/zz.script" > /dev/null 2>&1
[ "$("$W/zz.script" 2>/dev/null)" = "zz v2" ] && ok "script: a changed .script.sh older than the copy is copied again" || nok "script: stale copy kept for a changed .script.sh with an older date"
touch -d '2001-01-01 00:00:00' "$W/zz.script" || exit 2
gmake --no-print-directory "$W/zz.script" > /dev/null 2>&1
[ "$(date -r "$W/zz.script" +%Y)" = 2001 ] && ok "script: an identical copy is not rewritten" || nok "script: an identical copy was rewritten"
chmod 640 "$W/zz.script" || exit 2
gmake --no-print-directory "$W/zz.script" > /dev/null 2>&1
[ -x "$W/zz.script" ] && ok "script: a copy that lost its executable bit is rebuilt" || nok "script: a non executable copy is kept"

# a temporary audit for check_test, check_confs and check_run
gmake create_audit audit=$AUDIT > "$W/create.log" 2>&1 || { cat "$W/create.log"; echo "cawk error: create_audit audit=$AUDIT failed ----"; exit 1; }
gmake tests_run audit=$AUDIT > "$W/tests_run.log" 2>&1 || { tail -5 "$W/tests_run.log"; echo "cawk error: tests_run audit=$AUDIT failed ----"; exit 1; }
TD="tests/run_$AUDIT/tests.$SUP"
t1=$(basename "$tpl" .template)
t2=$(find "$TD" -maxdepth 1 -name '*.gawk.template' ! -name "$t1.template" | LC_ALL=C sort | head -n 1); t2=$(basename "$t2" .template)
[ -f "$TD/$t1" ] && [ -f "$TD/$t2" ] || { echo "cawk error: $TD/$t1 or $TD/$t2 not compiled ----"; exit 1; }

# 3 check_test: a test compiled and up to date is rebuilt anyway, a changed source is compiled before the run
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test="$t1" 2>&1)
printf '%s' "$out" | grep -q 'compiling .* (removed, rebuilt from its source)' && ok "check_test: an up to date test is removed and rebuilt at every run" || nok "check_test: an up to date test was not rebuilt"
printf '# zz_rebuild_marker_1\n' >> "$TD/$t1.template"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test="$t1" 2>&1); rc=$?
[ $rc -eq 0 ] && printf '%s' "$out" | grep -q "compiling $TD/$t1" && grep -q 'zz_rebuild_marker_1' "$TD/$t1" && ok "check_test: a changed source is compiled before the run" || nok "check_test: stale test run (exit $rc): $(printf '%s' "$out" | tail -2)"
echo "zz stale" > "$TD/$t1"
touch -d '1999-01-01 00:00:00' "$TD/$t1.template" && touch -d '2000-01-01 00:00:00' "$TD/$t1" || exit 2
gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test="$t1" > "$W/check_test.log" 2>&1
grep -q 'zz_rebuild_marker_1' "$TD/$t1" && ok "check_test: a test older than support/tests.sed is compiled again" || nok "check_test: a test older than support/tests.sed is run as is"

# 4 check_confs: a changed source is compiled before the run
printf '# zz_rebuild_marker_2\n' >> "$TD/$t2.template"
out=$(gmake --no-print-directory check_confs audit=$AUDIT confs="confs/run_$AUDIT/confs.$SUP" 2>&1); rc=$?
[ $rc -eq 0 ] && grep -q 'zz_rebuild_marker_2' "$TD/$t2" && ok "check_confs: a changed source is compiled before the run" || nok "check_confs: stale test run (exit $rc): $(printf '%s' "$out" | tail -2)"

# 5 check_run: no warning with up to date catalogs, one warning per catalog older than a source of the context
gmake catalog_build_audit audit=$AUDIT > "$W/catalog.log" 2>&1 && gmake exceptions_build_run audit=$AUDIT > "$W/exceptions.log" 2>&1 || { echo "cawk error: catalog_build_audit or exceptions_build_run failed ----"; exit 1; }
gmake check_run audit=$AUDIT supplier=$SUP > "$W/run1.log" 2>&1 || nok "check_run audit=$AUDIT failed: $(tail -3 "$W/run1.log")"
grep -q 'is older than' "$W/run1.log" && nok "check_run: catalog warning with up to date catalogs" || ok "check_run: no catalog warning with up to date catalogs"
touch "$TD/$t2.template" "exceptions/run_$AUDIT/exceptions.$SUP.m4" || exit 2
gmake check_run audit=$AUDIT supplier=$SUP > "$W/run2.log" 2>&1 || nok "check_run audit=$AUDIT failed: $(tail -3 "$W/run2.log")"
grep -q "^cawk warning: database/db_info.txt is older than 1 test source(s) of tests/run_$AUDIT, .*catalog_build) ----\$" "$W/run2.log" && ok "check_run: warning on db_info.txt older than a test source" || nok "check_run: no warning on db_info.txt older than a test source"
grep -q "^cawk warning: database/db_exception.txt is older than 1 exception source(s) of exceptions/run_$AUDIT, .*exceptions_build) ----\$" "$W/run2.log" && ok "check_run: warning on db_exception.txt older than an exception source" || nok "check_run: no warning on db_exception.txt older than an exception source"

# 6 tests_run (parallel compilation, MAKE_J): 4 valid fixtures and 2 broken ones in the audit, built with the same files whatever MAKE_J
for k in 1 2 3 4; do cp "$TD/$t1.template" "$TD/zz_par$k.$SUP.gawk.template" || exit 2; done
: > "$TD/zz_bad1.$SUP.gawk.template"; : > "$TD/zz_bad2.$SUP.gawk.template"
ERRF="logs/phase_err_run_$AUDIT/compile.err"
par_clean() { rm -f "$TD"/zz_par?.$SUP.gawk "$TD"/zz_bad?.$SUP.gawk "$ERRF"; }
par_sum() { for k in 1 2 3 4; do cat "$TD/zz_par$k.$SUP.gawk" 2> /dev/null; done | cksum; }
par_build() { par_clean; out=$(gmake --no-print-directory tests_run audit=$AUDIT "$@" 2>&1); rc=$?; }
par_check() {
	n=0; for k in 1 2 3 4; do [ -s "$TD/zz_par$k.$SUP.gawk" ] && n=$((n+1)); done
	bad=0; for k in 1 2; do [ -e "$TD/zz_bad$k.$SUP.gawk" ] && bad=$((bad+1)); done
	l1=$(grep -c "zz_bad1" "$ERRF" 2> /dev/null); l2=$(grep -c "zz_bad2" "$ERRF" 2> /dev/null)
	[ $rc -eq 0 ] && [ $n -eq 4 ] && [ $bad -eq 0 ] && [ "${l1:-0}" = 1 ] && [ "${l2:-0}" = 1 ] && ok "$1: 4 valid tests compiled, 2 broken ones removed, one compile.err line each, exit 0" || nok "$1: exit $rc, $n/4 compiled, $bad broken kept, compile.err lines ${l1:-0}/${l2:-0}"
}
par_build MAKE_J=8; par_check "tests_run MAKE_J=8"; sum8=$(par_sum)
par_build MAKE_J=1; par_check "tests_run MAKE_J=1"; sum1=$(par_sum)
[ "$sum8" = "$sum1" ] && [ "$sum1" != "4294967295 0" ] && ok "tests_run: same compiled files with MAKE_J=1 and MAKE_J=8" || nok "tests_run: the compiled files depend on MAKE_J ($sum1 / $sum8)"
par_build; par_check "tests_run default MAKE_J"
par_build MAKE_J=abc
[ $rc -ne 0 ] && printf '%s' "$out" | grep -q 'cawk error: MAKE_J=abc is not a number >= 1 ----' && ok "tests_run: MAKE_J=abc is a cawk error, exit not 0" || nok "tests_run: MAKE_J=abc accepted (exit $rc): $(printf '%s' "$out" | tail -2)"
par_clean; out=$(gmake --no-print-directory -j4 tests_run audit=$AUDIT 2>&1); rc=$?
printf '%s' "$out" | grep -q 'forced in submake' && nok "tests_run: gmake -j4 shows the forced in submake warning" || ok "tests_run: gmake -j4 shares its jobserver (no forced in submake warning)"
if command -v busybox > /dev/null 2>&1; then
	par_build "SHELL=busybox sh" MAKE_J=8; par_check "tests_run with SHELL=busybox sh"
	[ "$(par_sum)" = "$sum1" ] && ok "tests_run: same compiled files with SHELL=busybox sh" || nok "tests_run: the compiled files depend on the shell"
else
	echo "cawk rebuild case skipped : tests_run with SHELL=busybox sh (busybox not installed) ----"
fi
par_clean; rm -f "$TD"/zz_par?.$SUP.gawk.template "$TD"/zz_bad?.$SUP.gawk.template

echo "cawk rebuild: $pass pass, $fail NOK ----"
[ $fail -eq 0 ] || { echo "cawk error: validate/rebuild failed ----"; exit 1; }
echo "cawk validate rebuild done ----"
