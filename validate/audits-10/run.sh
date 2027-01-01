#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Deep non-regression of the parallel audits with 10 audits at once
#               - width    : 10 create_audit, 10 check_run and 10 delete_audit in parallel
#               - depth    : the whole life of an audit (create, check_run, censor, archive,
#                            clean, delete) with the central databases checked at every step
#               - thickness: 4 option sets (default, supplier=cisco-ios, STANDARD_ONLY +
#                            HTML + JSON, PSIRT_ONLY) run in parallel together with a
#                            check_repo, a check_run of the context run, concurrent
#                            catalog_build / catalog_build_audit / exceptions_build writers
#                            and a reader loop that must never see db_info.txt empty or
#                            without its header
#               the csv of every parallel run must be identical to its sequential baseline
#               (one baseline per option set), a second check_run of an audit being assessed
#               and the deletion or the cleaning of an audit being assessed must be refused,
#               and the central databases must be back to their initial content at the end
# Usage       : AUDITS_10=yes sh validate/audits-10/run.sh   (from the cawk root)
#               without AUDITS_10=yes the suite skips itself (it runs several minutes of
#               check_run); it is NOT run by gmake check_validate by default
# Note        : creates 10 temporary audits (zzt01..zzt10), deleted on exit
# Programs    : gmake, sha256sum, sort, grep, sed, cmp, mktemp (coreutils)
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/audits-10 ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
if [ "${AUDITS_10:-no}" != "yes" ]; then
	echo "cawk audits-10 skipped (AUDITS_10=yes to run it) ----"
	exit 0
fi
for p in gmake sha256sum sort grep sed cmp mktemp; do
	command -v "$p" > /dev/null 2>&1 || { echo "cawk error: $p not found ----"; exit 1; }
done

AUDITS="zzt01 zzt02 zzt03 zzt04 zzt05 zzt06 zzt07 zzt08 zzt09 zzt10"
for a in $AUDITS; do
	if [ -d "reports/run_$a" ] || [ -d "tests/run_$a" ]; then
		echo "cawk error: audit $a already exists, delete it first (gmake delete_audit audit=$a FORCE=yes) ----"
		exit 1
	fi
done
LOCKDIR=.cawk-lock

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 1
cleanup() {
	[ -n "$mon" ] && kill "$mon" 2> /dev/null
	for a in $AUDITS; do
		[ -d "reports/run_$a" ] && gmake delete_audit audit=$a FORCE=yes > /dev/null 2>&1
	done
	rm -r -f "$W"
}
mon=""
trap cleanup EXIT
trap 'exit 1' INT TERM

pass=0
fail=0
t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk audits-10 case pass : $desc"
	else fail=$((fail+1)); echo "cawk audits-10 case error : $desc"; fi
}
skip() { echo "cawk audits-10 case skipped : $1"; }

# option set of an audit (index 1..10 -> A, B, C, D, A, B, ...), one baseline per set
set_of() { i=${1#zzt}; i=$((${i#0} - 1)); echo $((i % 4)); }
opts_of() {
	case "$(set_of "$1")" in
		0) echo "" ;;
		1) echo "supplier=cisco-ios" ;;
		2) echo "STANDARD_ONLY=yes HTML=yes JSON=yes" ;;
		3) echo "PSIRT_ONLY=yes" ;;
	esac
}
csv_of() {
	c="reports/run_$1/assessment.all.censored.csv"
	[ -f "$c" ] || c="reports/run_$1/assessment.all.csv"
	echo "$c"
}
norm() { sed 's/zzt[0-9][0-9]/zztNN/g' "$1"; }
dbsnap() { # $1 = prefix: sorted content of the central databases
	for f in db_info db_exception db_nist_mappings; do
		e=txt; [ "$f" = db_nist_mappings ] && e=json
		LC_ALL=C sort "database/$f.$e" > "$W/$1.$f" 2> /dev/null
	done
	cat database/db_sync.txt database/db_collect.txt database/db_email.txt database/db_preaudit.txt database/db_postaudit.txt 2> /dev/null | LC_ALL=C sort > "$W/$1.dbconf"
}
dbcmp() { # $1 $2 = prefixes
	for f in db_info db_exception db_nist_mappings dbconf; do cmp -s "$W/$1.$f" "$W/$2.$f" || return 1; done
}
# parallel launch of a command: rc in $W/rc.<name>, log in $W/log.<name>
launch() {
	name="$1"; shift
	( "$@" > "$W/log.$name" 2>&1; echo $? > "$W/rc.$name" ) &
}
rc_of() { cat "$W/rc.$1" 2> /dev/null; }
# "name content" of every lock and marker. A failed command leaves its marker by design (dead owner, ignored by cawk):
# those found at the start are not ours, nolockfile reports only a marker created or rewritten since
markers() {
	for m in "$LOCKDIR"/*; do
		[ -e "$m" ] && printf '%s %s\n' "${m##*/}" "$(cat "$m" 2> /dev/null)"
	done
}
markers > "$W/markers.before"
nolockfile() { [ -z "$(markers | grep -vxF -f "$W/markers.before")" ]; }

# ---------------------------------------------------------------- 0 initial state
gmake catalog_build exceptions_build > "$W/init.log" 2>&1 || { echo "cawk error: initial catalog_build failed ----"; tail -n 10 "$W/init.log"; exit 1; }
dbsnap init
t "initial: db_info.txt holds its header once" test "$(grep -c '^audit;supplier;test_name' database/db_info.txt)" = 1

# ---------------------------------------------------------------- 1 width: 10 create_audit in parallel
for a in $AUDITS; do launch "create.$a" gmake create_audit audit=$a; done
wait
ok=0; err=0
for a in $AUDITS; do
	[ "$(rc_of create.$a)" = 0 ] && ok=$((ok+1))
	grep -q 'cawk error' "$W/log.create.$a" && err=$((err+1))
done
t "10 create_audit in parallel: 10/10 exit 0" test $ok -eq 10
t "10 create_audit in parallel: no cawk error" test $err -eq 0
t "db_info.txt holds its header once after the 10 creations" test "$(grep -c '^audit;supplier;test_name' database/db_info.txt)" = 1
t "db_exception.txt holds its header once after the 10 creations" test "$(grep -c '^audit;supplier;exception_id' database/db_exception.txt)" = 1
repo_n=$(grep -c '^repo;' database/db_info.txt)
same=0
for a in $AUDITS; do [ "$(grep -c "^$a;" database/db_info.txt)" = "$repo_n" ] && same=$((same+1)); done
t "every audit has the $repo_n catalog lines of repo in db_info.txt ($same/10)" test $same -eq 10
t "no temporary file left in database/ after the creations" test -z "$(ls database | grep -E '\.new\.|\.swap\.|\.stale\.')"
t "no lock or marker left after the creations" nolockfile

# ---------------------------------------------------------------- 2 baselines: sequential, one per option set
gmake check_repo > "$W/base.repo.log" 2>&1 || { echo "cawk error: baseline check_repo failed ----"; tail -n 10 "$W/base.repo.log"; exit 1; }
cp reports/repo/assessment.all.censored.csv "$W/base.repo.csv" 2> /dev/null || cp reports/repo/assessment.all.csv "$W/base.repo.csv"
for a in zzt01 zzt02 zzt03 zzt04; do
	# shellcheck disable=SC2046
	gmake check_run audit=$a $(opts_of $a) > "$W/base.$a.log" 2>&1 || { echo "cawk error: baseline check_run $a failed ----"; tail -n 10 "$W/base.$a.log"; exit 1; }
	norm "$(csv_of $a)" > "$W/base.set$(set_of $a).csv"
done
t "baselines saved (4 option sets + repo)" test -s "$W/base.set0.csv" -a -s "$W/base.set3.csv" -a -s "$W/base.repo.csv"
dbsnap before

# ---------------------------------------------------------------- 3 thickness: 10 audits + repo + run + writers + reader
# reader loop: db_info.txt and db_exception.txt must never be empty nor without their header
( while :; do
	[ "$(head -n 1 database/db_info.txt 2> /dev/null | cut -c1-15)" = "audit;supplier;" ] || echo "db_info" >> "$W/reader.bad"
	[ "$(head -n 1 database/db_exception.txt 2> /dev/null | cut -c1-15)" = "audit;supplier;" ] || echo "db_exception" >> "$W/reader.bad"
	sleep 0.02
done ) &
mon=$!

for a in $AUDITS; do
	# shellcheck disable=SC2046
	launch "run.$a" gmake check_run audit=$a $(opts_of $a)
done
launch "run.repo" gmake check_repo
launch "run.default" gmake check_run

# concurrent writers of the central databases while the assessments run
launch "w.cb1" gmake catalog_build
launch "w.eb1" gmake exceptions_build
for a in zzt05 zzt06 zzt07 zzt08; do launch "w.cba.$a" gmake catalog_build_audit audit=$a; done
launch "w.cb2" gmake catalog_build
launch "w.eb2" gmake exceptions_build

# an assessment in progress is protected: wait for the marker of zzt01, then try to break it
n=0
while [ ! -s "$LOCKDIR/run.run_zzt01" ] && [ $n -lt 100 ]; do sleep 0.3; n=$((n+1)); done
if [ -s "$LOCKDIR/run.run_zzt01" ] && [ -z "$(rc_of run.zzt01)" ]; then
	gmake check_run audit=zzt01 > "$W/dup.log" 2>&1; dup=$?
	t "a second check_run of an audit being assessed is refused" test $dup -ne 0
	t "the refusal says the audit is already being assessed" grep -q 'cawk error: run_zzt01 is already being assessed by pid' "$W/dup.log"
else
	skip "second check_run refused (zzt01 finished before the marker was seen)"
fi
if [ -s "$LOCKDIR/run.run_zzt02" ] && [ -z "$(rc_of run.zzt02)" ]; then
	gmake delete_audit audit=zzt02 FORCE=yes > "$W/del.log" 2>&1; del=$?
	t "delete_audit of an audit being assessed is refused" test $del -ne 0
	t "the audit zzt02 still exists after the refused deletion" test -d reports/run_zzt02
	gmake clean_report_run audit=zzt02 > "$W/clean.log" 2>&1; cl=$?
	t "clean_report_run of an audit being assessed is refused" test $cl -ne 0
else
	skip "delete_audit / clean_report_run refused (zzt02 finished before the marker was seen)"
fi
# the names of the contexts are reserved
gmake create_audit audit=run > "$W/reserved.log" 2>&1; rs=$?
t "an audit named run is refused (reserved tag)" test $rs -ne 0
t "the reserved name message" grep -q 'cawk error: audit name <run> is reserved' "$W/reserved.log"
t "no audit run was created by the refused name" test ! -d reports/run_run

# wait for every result file (a plain wait would also wait for the reader loop)
n=0
while :; do
	missing=0
	for a in $AUDITS repo default; do [ -n "$(rc_of run.$a)" ] || missing=1; done
	for w in cb1 eb1 cba.zzt05 cba.zzt06 cba.zzt07 cba.zzt08 cb2 eb2; do [ -n "$(rc_of w.$w)" ] || missing=1; done
	[ $missing -eq 0 ] && break
	n=$((n+1)); [ $n -gt 1200 ] && break
	sleep 0.5
done
kill "$mon" 2> /dev/null; mon=""

ok=0; same=0; clean=0
for a in $AUDITS; do
	[ "$(rc_of run.$a)" = 0 ] && ok=$((ok+1))
	grep -q 'cawk error' "$W/log.run.$a" || clean=$((clean+1))
	norm "$(csv_of $a)" | cmp -s - "$W/base.set$(set_of $a).csv" && same=$((same+1))
done
t "10 parallel check_run: 10/10 exit 0 (got $ok)" test $ok -eq 10
t "10 parallel check_run: no cawk error in the 10 logs (got $clean/10 clean)" test $clean -eq 10
t "10 parallel check_run: csv identical to the sequential baseline of their option set (got $same/10)" test $same -eq 10
t "check_repo run beside the 10 audits exits 0" test "$(rc_of run.repo)" = 0
t "check_repo run beside the 10 audits: csv identical to its baseline" sh -c "cmp -s '$W/base.repo.csv' reports/repo/assessment.all.censored.csv || cmp -s '$W/base.repo.csv' reports/repo/assessment.all.csv"
t "check_run of the context run beside the 10 audits exits 0" test "$(rc_of run.default)" = 0
t "check_run of the context run: no cawk error" sh -c "! grep -q 'cawk error' '$W/log.run.default'"
bad=0
for w in cb1 eb1 cba.zzt05 cba.zzt06 cba.zzt07 cba.zzt08 cb2 eb2; do [ "$(rc_of w.$w)" = 0 ] || bad=$((bad+1)); done
t "8 concurrent database writers (catalog_build x2, exceptions_build x2, catalog_build_audit x4) all exit 0 (failed: $bad)" test $bad -eq 0
t "the reader loop never saw db_info.txt or db_exception.txt empty or without its header" test ! -s "$W/reader.bad"
dbsnap after
t "central databases identical to their state before the parallel runs (sorted content)" dbcmp before after
t "db_info.txt still holds its header once" test "$(grep -c '^audit;supplier;test_name' database/db_info.txt)" = 1
t "no temporary file left in database/ after the parallel runs" test -z "$(ls database | grep -E '\.new\.|\.swap\.|\.stale\.')"
t "no run marker left after the parallel runs" nolockfile

# ---------------------------------------------------------------- 4 depth: post processing in parallel, then the deletion
for a in $AUDITS; do launch "censor.$a" gmake censor_report_run audit=$a; done
wait
ok=0; for a in $AUDITS; do [ "$(rc_of censor.$a)" = 0 ] && ok=$((ok+1)); done
t "10 censor_report_run in parallel: 10/10 exit 0 (got $ok)" test $ok -eq 10
for a in $AUDITS; do launch "cclean.$a" gmake clean_censor_report_run audit=$a; done
wait
ok=0; for a in $AUDITS; do [ "$(rc_of cclean.$a)" = 0 ] && ok=$((ok+1)); done
t "10 clean_censor_report_run in parallel: 10/10 exit 0 (got $ok)" test $ok -eq 10
for a in $AUDITS; do launch "arch.$a" gmake archive_run audit=$a; done
wait
ok=0; for a in $AUDITS; do [ "$(rc_of arch.$a)" = 0 ] && ok=$((ok+1)); done
t "10 archive_run in parallel: 10/10 exit 0 (got $ok)" test $ok -eq 10
dbsnap beforedel
t "central databases untouched by the post processing" dbcmp after beforedel

for a in $AUDITS; do launch "del.$a" gmake delete_audit audit=$a FORCE=yes; done
wait
ok=0; gone=0
for a in $AUDITS; do
	[ "$(rc_of del.$a)" = 0 ] && ok=$((ok+1))
	[ ! -d "reports/run_$a" ] && [ ! -d "tests/run_$a" ] && [ ! -d "confs/run_$a" ] && gone=$((gone+1))
done
t "10 delete_audit in parallel: 10/10 exit 0 (got $ok)" test $ok -eq 10
t "10 delete_audit in parallel: the 10 audits are gone (got $gone)" test $gone -eq 10
dbsnap final
t "central databases back to their initial content after the 10 deletions" dbcmp init final
t "db_info.txt holds no line of a deleted audit" test "$(grep -c '^zzt[0-9][0-9];' database/db_info.txt)" = 0
t "no temporary file left in database/ at the end" test -z "$(ls database | grep -E '\.new\.|\.swap\.|\.stale\.')"
t "no lock or marker left at the end" nolockfile
t "no file of the deleted audits left in tmp/ (delete_audit cleans them)" test -z "$(ls tmp | grep -E 'zzt[0-9][0-9]')"

echo "cawk audits-10 : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
