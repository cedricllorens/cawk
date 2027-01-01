#!/bin/sh
# non-regression of the check_test target: audit=, supplier= and test= are all mandatory (no default run context),
# the test is compiled when the compiled .gawk is missing, then run on every conf (files and symbolic links)
# of confs/run_<audit>/confs.<supplier> (find -type f -o -type l -exec ... {} +);
# check_test_repo and check_test_run run the same recipe in the contexts repo and run, with only supplier= and test=
[ -f Makefile ] && [ -d support ] || { echo "cawk error: run this script from the cawk root ----"; exit 1; }
AUDIT=zz_check_test_target
SUP=cisco-ios
TEST=aaa_user_notset.cisco-ios.gawk
TDIR="tests/run_$AUDIT/tests.$SUP"
CDIR="confs/run_$AUDIT/confs.$SUP"
fail=0
nok() { echo "cawk error: validate/check_test_target: $1 ----"; fail=1; }
gmake create_audit audit=$AUDIT > /dev/null 2>&1 || { echo "cawk error: validate/check_test_target: cannot create the audit $AUDIT ----"; exit 1; }
trap 'gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1' EXIT

# one source test without its compiled file (the compile step must build it), two confs: one file, one symbolic link
rm -f "$TDIR/$TEST"
find "$CDIR" -mindepth 1 -maxdepth 1 ! -name 'conf_zz_*' -exec rm -rf {} +
printf 'hostname r1\n' > "$CDIR/conf_zz_file"
ln -s conf_zz_file "$CDIR/conf_zz_link"

# mandatory parameters: each missing one is a cawk error and exit 1
out=$(gmake --no-print-directory check_test supplier=$SUP test=$TEST 2>&1) && nok "check_test without audit= must fail"
echo "$out" | grep -q 'cawk error: audit= must be set' || nok "no audit= error, got: $out"
out=$(gmake --no-print-directory check_test audit=$AUDIT test=$TEST 2>&1) && nok "check_test without supplier= must fail"
echo "$out" | grep -q 'cawk error: supplier= must be set' || nok "no supplier= error, got: $out"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP 2>&1) && nok "check_test without test= must fail"
echo "$out" | grep -q 'cawk error: test= must be set' || nok "no test= error, got: $out"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=foo.txt 2>&1) && nok "check_test with test=foo.txt must fail"
echo "$out" | grep -q 'must be the compiled test file name, ending with .gawk' || nok "no .gawk error, got: $out"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=aaa_config_set.arista-eos.gawk 2>&1) && nok "check_test with a test of another supplier must fail"
echo "$out" | grep -q "does not end with .$SUP.gawk" || nok "no supplier-suffix error, got: $out"
out=$(gmake --no-print-directory check_test audit=zz_no_such_audit supplier=$SUP test=$TEST 2>&1) && nok "check_test with an unknown audit must fail"
echo "$out" | grep -q 'cawk error: audit zz_no_such_audit does not exist' || nok "no unknown-audit error, got: $out"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=zz-nosuch test=$TEST 2>&1) && nok "check_test with an unknown supplier must fail"
echo "$out" | grep -q 'is not in the list of suppliers' || nok "no unknown-supplier error, got: $out"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=zz_nosource.cisco-ios.gawk 2>&1) && nok "check_test without compilable source must fail"
echo "$out" | grep -q 'no compiled test and no compilable source' || nok "no no-source error, got: $out"

# happy path: the test is compiled, then run on the 2 confs (the symbolic link proves find -type f -o -type l)
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) || nok "check_test failed: $out"
[ -f "$TDIR/$TEST" ] || nok "the compiled test $TDIR/$TEST was not built"
echo "$out" | grep -q 'compiling' || nok "no compiling line, got: $out"
echo "$out" | grep -q '2 conf(s)' || nok "expected 2 conf(s), got: $out"
echo "$out" | grep -q 'conf_zz_file' || nok "the conf file was not run, got: $out"
echo "$out" | grep -q 'conf_zz_link' || nok "the symbolic link was not run, got: $out"
echo "$out" | grep -q 'cawk check_test audit=.*done ----' || nok "no done line, got: $out"

# a failing test (non-zero exit status) is a cawk error and exit 1, never a done line
# the compiled test is rebuilt from its source at every run: set the source aside so the failing compiled test is kept
mkdir -p "$TDIR/zz_save"
cp "$TDIR/$TEST" "$TDIR/$TEST.zz_save"
for x in "$TDIR/$TEST".template "$TDIR/$TEST".m4 "$TDIR/$TEST".include "$TDIR/$TEST".include.m4; do [ -f "$x" ] && mv -f "$x" "$TDIR/zz_save/"; done
printf '#!/bin/sh\nexit 3\n' > "$TDIR/$TEST"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) && nok "check_test with a failing test must fail"
echo "$out" | grep -q "cawk error: check_test audit=$AUDIT .* failed" || nok "no failing-test error, got: $out"
echo "$out" | grep -q 'cawk check_test audit=.*done ----' && nok "done line printed for a failing test, got: $out"
mv -f "$TDIR/$TEST.zz_save" "$TDIR/$TEST"
for x in "$TDIR"/zz_save/*; do [ -f "$x" ] && mv -f "$x" "$TDIR/"; done; rmdir "$TDIR/zz_save"

# compiled test without source is kept (never removed); with a source it is removed and rebuilt at every run
cp "$TDIR/$TEST" "$TDIR/$TEST.zz_save"; printf '#!/bin/sh\necho zz_stale\n' > "$TDIR/$TEST"; chmod +x "$TDIR/$TEST"
printf 'hostname r1\n' > "$CDIR/conf_zz_file"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) || nok "check_test (rebuild) failed: $out"
echo "$out" | grep -q 'compiling .*aaa_user_notset.cisco-ios.gawk (removed, rebuilt from its source)' || nok "no rebuild line, got: $out"
echo "$out" | grep -q 'zz_stale' && nok "the stale compiled test was run instead of the rebuilt one, got: $out"
mv -f "$TDIR/$TEST.zz_save" "$TDIR/$TEST"
rm -f "$CDIR/conf_zz_file"

# exceptions_run: unknown audit = cawk error, valid audit = one start and one done line with audit=
out=$(gmake --no-print-directory exceptions_run audit=zz_no_such_audit 2>&1) && nok "exceptions_run with an unknown audit must fail"
echo "$out" | grep -q 'cawk error: audit zz_no_such_audit does not exist' || nok "no unknown-audit error for exceptions_run, got: $out"
out=$(gmake --no-print-directory exceptions_run audit=$AUDIT 2>&1) || nok "exceptions_run failed: $out"
[ "$(echo "$out" | grep -c "^cawk exceptions_run audit=$AUDIT start ----")" -eq 1 ] || nok "expected one exceptions_run start line with audit=, got: $out"
[ "$(echo "$out" | grep -c "^cawk exceptions_run audit=$AUDIT done ----")" -eq 1 ] || nok "expected one exceptions_run done line with audit=, got: $out"

# exceptions: the compiled exceptions file is removed and rebuilt from its .m4, then applied to the results
EXC="exceptions/run_$AUDIT/exceptions.$SUP"
if [ -f "$EXC.m4" ]; then
	cp "$EXC.m4" "$EXC.m4.zz_save"
	printf 'hostname r1\n' > "$CDIR/conf_zz_file"
	cat >> "$EXC.m4" <<'EOF_EXC'
m4_cawk_exception(`conf_zz_file',`.*',`.*')
EOF_EXC
	printf 'zz stale\n' > "$EXC"
	out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) || nok "check_test (exceptions) failed: $out"
	echo "$out" | grep -q 'compiling exceptions/run_.*/exceptions.cisco-ios (removed, rebuilt from its source)' || nok "no exceptions rebuild line, got: $out"
	echo "$out" | grep -q 'error(s) covered by an exception' || nok "no covered-errors line, got: $out"
	grep -q 'zz stale' "$EXC" && nok "the stale compiled exceptions were not rebuilt"
	# invalid regular expression: cawk error, exit 1
	cat >> "$EXC.m4" <<'EOF_EXC'
m4_cawk_exception(`conf_zz_file',`[[:zz:]]',`.*')
EOF_EXC
	out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) && nok "check_test with an invalid exception must fail"
	echo "$out" | grep -q 'invalid regular expression' || nok "no invalid-regex error, got: $out"
	mv -f "$EXC.m4.zz_save" "$EXC.m4"; gmake --no-print-directory exceptions_run audit=$AUDIT > /dev/null 2>&1
	rm -f "$CDIR/conf_zz_file"
fi

# empty conf directory: cawk warning, exit 0, nothing run (no done line)
rm -f "$CDIR/conf_zz_file" "$CDIR/conf_zz_link"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) || nok "check_test with an empty confs dir must exit 0, got: $out"
echo "$out" | grep -q "cawk warning: check_test audit=$AUDIT .* holds no conf, nothing tested" || nok "no empty-dir warning, got: $out"
echo "$out" | grep -q 'cawk check_test audit=.*done ----' && nok "done line printed for an empty confs dir, got: $out"

# missing conf directory
rm -rf "$CDIR"
out=$(gmake --no-print-directory check_test audit=$AUDIT supplier=$SUP test=$TEST 2>&1) && nok "check_test with a missing confs dir must fail"
echo "$out" | grep -q "cawk error: $CDIR does not exist" || nok "no missing-dir error, got: $out"

# check_test_repo and check_test_run: supplier=/test= only (the target sets the context, an audit= is ignored), the test read in tests/<context>
for ctx in repo run; do
	out=$(gmake --no-print-directory check_test_$ctx audit=$AUDIT supplier=$SUP test=$TEST 2>&1) || nok "check_test_$ctx with audit= failed: $out"
	echo "$out" | grep -q "run_$AUDIT" && nok "check_test_$ctx read the audit $AUDIT instead of the context $ctx, got: $out"
	out=$(gmake --no-print-directory check_test_$ctx test=$TEST 2>&1) && nok "check_test_$ctx without supplier= must fail"
	echo "$out" | grep -q "cawk error: supplier= must be set (usage: gmake check_test_$ctx " || nok "no supplier= error for check_test_$ctx, got: $out"
	out=$(gmake --no-print-directory check_test_$ctx supplier=$SUP test=aaa_config_set.arista-eos.gawk 2>&1) && nok "check_test_$ctx with a test of another supplier must fail"
	echo "$out" | grep -q "the test is read in tests/$ctx/tests.$SUP/" || nok "check_test_$ctx does not read tests/$ctx, got: $out"
	# the confs of repo and run are only read: a done line, or the empty-dir warning when confs/run holds no conf
	out=$(gmake --no-print-directory check_test_$ctx supplier=$SUP test=$TEST 2>&1) || nok "check_test_$ctx failed: $out"
	echo "$out" | grep -Eq "cawk check_test_$ctx supplier=$SUP test=$TEST done ----|cawk warning: check_test_$ctx .* holds no conf" || nok "no done line for check_test_$ctx, got: $out"
done

[ $fail -eq 0 ] || exit 1
echo "cawk validate check_test_target done ----"
