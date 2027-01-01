#!/bin/sh
# non-regression of gmake check_confs: confs= mandatory (no default), a file, a directory or a regex starting with an
# existing directory (anywhere, inside or outside cawk), the supplier of each file detected by the rules of the sync
# (sync_cawk_conf.gawk detect_list = detect_conf), crlf and non conf files set aside, supplier= forced, tests of
# tests/repo by default (tests=run, audit=), out= censored by default, a failing test is a cawk error and exit 1,
# the results equal check_test_repo test by test, nothing left in tmp/
[ -f Makefile ] && [ -d support ] || { echo "cawk error: run this script from the cawk root ----"; exit 1; }
AUDIT=zz_check_confs
SUP=cisco-ios
fail=0
nok() { echo "cawk error: validate/check_confs: $1 ----"; fail=1; }
. common/cawk_tmpdir.sh
X=$(mktemp -d) || { echo "cawk error: validate/check_confs: mktemp -d failed ----"; exit 1; }
trap 'rm -rf "$X"; gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1' EXIT
tmp_before=$(find tmp -maxdepth 1 -name 'check_confs.*' | wc -l)
cc() { gmake --no-print-directory check_confs "$@" 2>&1; }

# fixtures outside cawk: 2 cisco-ios confs, 1 juniper-junos conf, 1 symbolic link, 1 crlf conf, 1 file that is no conf,
# 1 file name holding ';' ; the confs are copies of confs/repo (fake secrets only)
JUN=$(find confs/repo/confs.juniper-junos -maxdepth 1 -type f | LC_ALL=C sort | head -1)
mkdir -p "$X/routers/paris" "$X/routers/lyon" || { echo "cawk error: validate/check_confs: cannot create the fixtures ----"; exit 1; }
cp confs/repo/confs.$SUP/conf_0 "$X/routers/paris/core-1.cfg" && cp confs/repo/confs.$SUP/conf_1 "$X/routers/paris/edge-1.cfg" \
	&& cp "$JUN" "$X/routers/lyon/core-2.cfg" && ln -s ../paris/core-1.cfg "$X/routers/lyon/core-link.cfg" \
	&& sed 's/$/\r/' confs/repo/confs.$SUP/conf_0 > "$X/routers/paris/core-crlf.cfg" \
	&& printf 'not a configuration\n' > "$X/routers/README" && cp confs/repo/confs.$SUP/conf_0 "$X/routers/paris/semi;colon.cfg" \
	|| { echo "cawk error: validate/check_confs: cannot create the fixtures ----"; exit 1; }

# 1 confs= is mandatory: absent, empty, blank -> cawk error, exit 1, nothing run
for arg in "" "confs=" "confs=   "; do
	out=$(cc $arg) && nok "check_confs <$arg> must fail"
	echo "$out" | grep -q '^cawk error: confs= must be set (usage: gmake check_confs confs=' || nok "no confs= error for <$arg>, got: $out"
	echo "$out" | grep -q 'cawk check_confs done' && nok "done line for <$arg>"
done

# 2 bad confs= values
out=$(cc confs='.*core.*') && nok "a regex without a directory must fail"
echo "$out" | grep -q 'as a regex it must start with an existing directory' || nok "no regex base error, got: $out"
out=$(cc confs="$X/routers/(paris") && nok "an invalid regex must fail"
echo "$out" | grep -q 'is not a valid regex' || nok "no invalid regex error, got: $out"
out=$(cc confs="$X/routers/zz_nothing_.*") && nok "a regex matching nothing must fail"
echo "$out" | grep -q '^cawk error: no conf matches confs=' || nok "no no-match error, got: $out"
out=$(cc confs="$X/routers/README") && nok "a file that is no conf must fail (nothing left to test)"
echo "$out" | grep -q 'no supplier detected' && echo "$out" | grep -q '^cawk error: no conf left to test' || nok "no nothing-left error, got: $out"

# 3 bad parameters
out=$(cc confs="$X/routers" tests=repo) && nok "tests=repo must fail"
echo "$out" | grep -q 'cawk error: tests=repo must be run' || nok "no tests= error, got: $out"
out=$(cc confs="$X/routers" tests=run audit=$AUDIT) && nok "tests=run with audit= must fail"
echo "$out" | grep -q 'cawk error: tests=run and audit= exclude each other' || nok "no tests/audit error, got: $out"
out=$(cc confs="$X/routers" PSIRT_ONLY=yes) && nok "PSIRT_ONLY=yes must fail"
echo "$out" | grep -q 'PSIRT_ONLY=yes is refused' || nok "no PSIRT_ONLY error, got: $out"
out=$(cc confs="$X/routers" out="$X/zz_no_dir/out.csv") && nok "out= in a missing directory must fail"
echo "$out" | grep -q 'cawk error: cannot write out=' || nok "no out= error, got: $out"
out=$(cc confs="$X/routers" supplier=zz-nosuch) && nok "an unknown supplier must fail"
out=$(cc confs="$X/routers" audit=zz_no_such_audit) && nok "an unknown audit must fail"
echo "$out" | grep -q 'cawk error: audit zz_no_such_audit does not exist' || nok "no unknown audit error, got: $out"

# 4 a directory outside cawk: 4 confs tested (the symbolic link included), README, crlf conf and ';' name set aside
out=$(cc confs="$X/routers") || nok "check_confs on a directory failed: $out"
echo "$out" | grep -q "(directory) : 7 file(s) found, 4 tested, 3 not tested" || nok "directory: expected 7 found 4 tested, got: $out"
echo "$out" | grep -q 'README : no supplier detected' || nok "directory: README not set aside, got: $out"
echo "$out" | grep -q 'core-crlf.cfg : crlf' || nok "directory: crlf conf not set aside, got: $out"
echo "$out" | grep -q 'semi;colon.cfg : unsupported character' || nok "directory: ';' name not set aside, got: $out"
echo "$out" | grep -q "cawk check_confs : $SUP  *3 conf(s)" || nok "directory: expected 3 $SUP confs, got: $out"
echo "$out" | grep -q 'cawk check_confs : juniper-junos  *1 conf(s)' || nok "directory: expected 1 juniper-junos conf, got: $out"
echo "$out" | grep -q 'core-link.cfg |' || nok "directory: the symbolic link was not tested, got: $out"
echo "$out" | grep -q 'tests of tests/repo' || nok "directory: tests/repo is not the default, got: $out"
echo "$out" | grep -q '^cawk check_confs done ----' || nok "directory: no done line"
out=$(cc confs="$X/routers/paris" CRLF=no) || nok "check_confs CRLF=no failed: $out"
echo "$out" | grep -q "cawk check_confs : $SUP  *3 conf(s)" || nok "CRLF=no: the crlf conf must be tested, got: $out"

# 5 a file, a regex outside cawk, a regex inside cawk (relative to the cawk root)
out=$(cc confs="$X/routers/paris/core-1.cfg") || nok "check_confs on a file failed: $out"
echo "$out" | grep -q "(file) : 1 file(s) found, 1 tested" || nok "file: expected 1 tested, got: $out"
out=$(cc confs="$X/routers/(paris|lyon)/core-[0-9].*") || nok "check_confs on a regex failed: $out"
echo "$out" | grep -q "(regex, base $X/routers) : 2 file(s) found, 2 tested" || nok "regex: expected base $X/routers and 2 tested, got: $out"
out=$(cc confs='^confs/repo/confs.cisco-ios/conf_[01]$') || nok "check_confs on a regex of confs/repo failed: $out"
echo "$out" | grep -q "(regex, base confs/repo/confs.cisco-ios) : 2 file(s) found, 2 tested" || nok "regex confs/repo: expected base confs/repo/confs.cisco-ios and 2 tested, got: $out"

# 6 supplier= forced: the 7 files of confs/repo/confs.cisco-ios are tested, 3 of them undetected otherwise
out=$(cc confs=confs/repo/confs.$SUP) || nok "check_confs on confs/repo/confs.$SUP failed: $out"
echo "$out" | grep -q "7 file(s) found, 4 tested, 3 not tested" || nok "detection: expected 4 tested, got: $out"
out=$(cc confs=confs/repo/confs.$SUP supplier=$SUP) || nok "check_confs supplier=$SUP failed: $out"
echo "$out" | grep -q "7 file(s) found, 7 tested, 0 not tested" || nok "supplier=: expected 7 tested, got: $out"

# 7 out=: raw with SECRETSCAN=no, censored by default: same lines, 6 fields at least, and exactly the csv censoring of
# SECRETSCAN (censor.gawk CENSOR_CSV=yes) applied to the raw csv (censor_check is not used: it flags lines already censored)
out=$(cc confs=confs/repo/confs.$SUP supplier=$SUP out="$X/raw.csv" SECRETSCAN=no) || nok "out= SECRETSCAN=no failed: $out"
echo "$out" | grep -q 'not censored, SECRETSCAN=no' || nok "out= raw: no written line, got: $out"
out=$(cc confs=confs/repo/confs.$SUP supplier=$SUP out="$X/censored.csv") || nok "out= censored failed: $out"
echo "$out" | grep -q '(censored, CENSOR_LEVEL=' || nok "out= censored: no written line, got: $out"
[ -s "$X/raw.csv" ] && [ "$(wc -l < "$X/raw.csv")" = "$(wc -l < "$X/censored.csv")" ] || nok "out=: raw and censored csv differ in line count"
gawk -F';' 'NF < 6 { bad = 1 } END { exit bad }' "$X/censored.csv" || nok "out=: a censored line has less than 6 fields"
cmp -s "$X/raw.csv" "$X/censored.csv" && nok "out=: the censored csv equals the raw one (nothing censored)"
mkdir -p "$X/ref" && cp "$X/raw.csv" "$X/ref/results.csv" \
	&& CENSOR_MODE=censor CENSOR_CSV=yes CENSOR_LEVEL=internal ./common/censor.gawk "$X/ref/results.csv" 2>/dev/null \
	&& cmp -s "$X/ref/results.censored.csv" "$X/censored.csv" || nok "out=: the censored csv is not the SECRETSCAN censoring of the raw csv"

# 8 detect_list gives the supplier of detect_conf for every file of confs/repo
find confs/repo \( -type f -o -type l \) | LC_ALL=C sort > "$X/all.list"
./common/sync_cawk_conf.gawk detect_list "$X/all.list" > "$X/detect.tsv" || nok "detect_list failed"
[ "$(wc -l < "$X/all.list")" = "$(wc -l < "$X/detect.tsv")" ] || nok "detect_list: one line per file expected"
while IFS="$(printf '\t')" read -r s f w; do
	e=$(./common/sync_cawk_conf.gawk detect_conf "$f" | sed 's/.*: supplier \([^ ]*\) .*/\1/')
	[ "$e" = "$s" ] || nok "detect_list $f: $s, detect_conf: $e"
done < "$X/detect.tsv"

# 9 same results as check_test_repo, test by test (both run under gmake: same exported options)
for t in aaa_user_notset aaa_config_set acl_configconsistency_set; do
	t="$t.$SUP.gawk"
	gmake --no-print-directory check_test_repo supplier=$SUP test=$t 2>&1 | grep ';' | LC_ALL=C sort > "$X/ref.$t" || nok "check_test_repo $t failed"
	# check_test_repo applies exceptions/repo/exceptions.<supplier>, check_confs reads the raw results: same filter on its side
	if [ -s "exceptions/repo/exceptions.$SUP" ]; then
		grep "^[^;]*;$t;" "$X/raw.csv" | grep -E -v -f "exceptions/repo/exceptions.$SUP" | LC_ALL=C sort > "$X/got.$t"
	else
		grep "^[^;]*;$t;" "$X/raw.csv" | LC_ALL=C sort > "$X/got.$t"
	fi
	[ -s "$X/ref.$t" ] && cmp -s "$X/ref.$t" "$X/got.$t" || nok "$t: check_confs differs from check_test_repo"
done

# 10 tests=run and audit= read their own tests; a failing test is a cawk error and exit 1, never a done line
out=$(cc confs="$X/routers/paris/core-1.cfg" tests=run) || nok "tests=run failed: $out"
echo "$out" | grep -q 'tests of tests/run ' || nok "tests=run: tests/run not used, got: $out"
gmake create_audit audit=$AUDIT > /dev/null 2>&1 || nok "cannot create the audit $AUDIT"
out=$(cc confs="$X/routers/paris/core-1.cfg" audit=$AUDIT) || nok "audit= failed: $out"
echo "$out" | grep -q "tests of tests/run_$AUDIT " || nok "audit=: tests/run_$AUDIT not used, got: $out"
T="tests/run_$AUDIT/tests.$SUP/aaa_user_notset.$SUP.gawk"
if [ -f "$T" ]; then
	printf '#!/bin/sh\nexit 3\n' > "$T"
	out=$(cc confs="$X/routers/paris/core-1.cfg" audit=$AUDIT) && nok "a failing test must fail"
	echo "$out" | grep -q 'cawk error: check_confs : .*aaa_user_notset.cisco-ios.gawk did not exit 0' || nok "no failing test error, got: $out"
	echo "$out" | grep -q 'cawk check_confs done' && nok "done line printed for a failing test"
else
	nok "audit=: $T was not compiled"
fi

# 11 nothing left in tmp/
[ "$(find tmp -maxdepth 1 -name 'check_confs.*' | wc -l)" -le "$tmp_before" ] || nok "tmp/check_confs.* left behind"

[ $fail -eq 0 ] || exit 1
echo "cawk validate check_confs done ----"
