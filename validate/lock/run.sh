#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the db lock (support/Makefile.support.lock.mk):
#               acquire/release cycle, wait by default (CAWK_LOCK_WAIT=yes), the only
#               exit 1 is at CAWK_LOCK_TIMEOUT (0 = never), CAWK_LOCK_WAIT=no fails at
#               once, a lock whose pid is dead is stolen at once, CAWK_LOCK_HELD skips
#               the acquire and never removes a foreign lock, cawk_lock_guard refuses
#               the all-audits targets while another run holds a lock, check_database
#               takes the db lock in read (refused with CAWK_LOCK_WAIT=no while held)
# Usage       : gmake check_validate   (or: sh validate/lock/run.sh, from the cawk root)
# Note        : the real macros are tested through a mini makefile built in mktemp -d,
#               with CAWK_LOCK_DIR pointed at the temporary directory
#==============================================================================

if [ ! -f Makefile ] || [ ! -d support ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
command -v gmake > /dev/null 2>&1 || { echo "cawk error: gmake not found ----"; exit 1; }

ROOT=$(pwd)
. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 1
trap 'rm -rf "$W"' EXIT
trap 'exit 1' INT TERM

pass=0
fail=0
t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk lock case pass : $desc"
	else fail=$((fail+1)); echo "cawk lock case error : $desc"; fi
}

# mini makefile exercising the real lock macros (no variable defined here, they come from the command line)
{
	echo "include $ROOT/support/Makefile.support.lock.mk"
	echo ".PHONY: acquire hold guard begin end incr refresh"
	echo "GO ?= /nonexistent"
	printf 'acquire:\n'
	printf '\t@$(call cawk_lock_acquire,db) && $(call cawk_lock_release,db) && echo acquired\n'
	printf 'hold:\n'
	printf '\t@$(call cawk_lock_acquire,db) && { echo held; while [ ! -e $(GO) ]; do sleep 0.1; done; }; $(call cawk_lock_release,db)\n'
	printf 'guard:\n'
	printf '\t@$(call cawk_lock_guard) echo guard-ok\n'
	printf 'begin:\n'
	printf '\t@$(call cawk_run_begin,run_x) && echo begun\n'
	printf 'end:\n'
	printf '\t@$(call cawk_run_end,run_x) && echo ended\n'
	printf 'incr:\n'
	printf '\t@$(call cawk_lock_acquire,db) && trap '"'"'$(call cawk_lock_release,db)'"'"' EXIT INT TERM HUP && { n=$$(cat "$(CNT)"); sleep 0.05; echo $$((n + 1)) > "$(CNT)"; }\n'
	printf 'refresh:\n'
	printf '\t@$(call cawk_lock_acquire,db) && trap '"'"'$(call cawk_lock_release,db)'"'"' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DBF),B,echo "B;new" >> "$$CAWK_DB_OUT"; sleep 0.3); }\n'
} > "$W/t.mk"

# gm LOGFILE goal [VAR=value ...] : run the mini makefile, output in LOGFILE
gm() {
	log="$1"; shift
	gmake --no-print-directory -f "$W/t.mk" CAWK_LOCK_DIR="$W/locks" ECHO=echo "$@" > "$log" 2>&1
}

mkdir -p "$W/locks"

# No case depends on the speed of the machine: a holder keeps the lock until the file GO exists, and the test
# polls for the events it needs (lock taken, wait message printed) instead of sleeping a fixed time.
# waitfor FILE : wait (max 60s) until FILE exists; waitgrep REGEX FILE : same until REGEX is in FILE
waitfor() { n=0; while [ ! -e "$1" ] && [ $n -lt 600 ]; do sleep 0.1; n=$((n+1)); done; [ -e "$1" ]; }
waitgrep() { n=0; while ! grep -q "$1" "$2" 2>/dev/null && [ $n -lt 600 ]; do sleep 0.1; n=$((n+1)); done; grep -q "$1" "$2" 2>/dev/null; }

# 1 acquire + release: exit 0 and the lock file is removed at the end
gm "$W/1.log" acquire CAWK_LOCK_WAIT=yes CAWK_LOCK_TIMEOUT=3600 CAWK_LOCK_POLL=1
t "acquire+release exits 0" test $? -eq 0
t "lock file removed after release" test ! -e "$W/locks/db.lock"

# 2 CAWK_LOCK_WAIT=no fails at once while the lock is held by a living pid
rm -f "$W/go"
gm "$W/hold2.log" hold GO="$W/go" CAWK_LOCK_WAIT=yes CAWK_LOCK_POLL=1 & bg=$!
waitfor "$W/locks/db.lock"
gm "$W/2.log" acquire CAWK_LOCK_WAIT=no CAWK_LOCK_POLL=1
rc=$?
t "CAWK_LOCK_WAIT=no exits non-zero while held" test $rc -ne 0
t "WAIT=no error message" grep -q 'cawk error: lock db held by pid .* (CAWK_LOCK_WAIT=no) ----' "$W/2.log"
touch "$W/go"; wait $bg
t "holder exits 0" test $? -eq 0
t "holder released the lock" test ! -e "$W/locks/db.lock"

# 3 wait by default: waits for the holder, then succeeds (never exit 1 when the lock frees in time)
rm -f "$W/go"
gm "$W/hold3.log" hold GO="$W/go" CAWK_LOCK_WAIT=yes CAWK_LOCK_POLL=1 & bg=$!
waitfor "$W/locks/db.lock"
gm "$W/3.log" acquire CAWK_LOCK_WAIT=yes CAWK_LOCK_TIMEOUT=600 CAWK_LOCK_POLL=1 & bg2=$!
waitgrep '^cawk wait:' "$W/3.log"
touch "$W/go"
wait $bg2
t "CAWK_LOCK_WAIT=yes waits then exits 0" test $? -eq 0
t "wait message printed while waiting" grep -q '^cawk wait: lock db held by pid .* waiting (CAWK_LOCK_WAIT=yes' "$W/3.log"
wait $bg
t "lock free after the holder" test ! -e "$W/locks/db.lock"

# 4 the only exit 1 while waiting: CAWK_LOCK_TIMEOUT reached
rm -f "$W/go"
gm "$W/hold4.log" hold GO="$W/go" CAWK_LOCK_WAIT=yes CAWK_LOCK_POLL=1 & bg=$!
waitfor "$W/locks/db.lock"
start=$(date +%s)
gm "$W/4.log" acquire CAWK_LOCK_WAIT=yes CAWK_LOCK_TIMEOUT=2 CAWK_LOCK_POLL=1
rc=$?; dur=$(( $(date +%s) - start ))
t "CAWK_LOCK_TIMEOUT reached: exit 1" test $rc -ne 0
t "timeout error message" grep -q 'cawk error: lock db still held by pid .* after 2s (CAWK_LOCK_TIMEOUT) ----' "$W/4.log"
t "waited at least TIMEOUT (>= 2s, got ${dur}s)" test $dur -ge 2
touch "$W/go"; wait $bg

# 5 CAWK_LOCK_TIMEOUT=0 waits forever: exit 0 as soon as the lock frees, never exit 1
rm -f "$W/go"
gm "$W/hold5.log" hold GO="$W/go" CAWK_LOCK_WAIT=yes CAWK_LOCK_POLL=1 & bg=$!
waitfor "$W/locks/db.lock"
gm "$W/5.log" acquire CAWK_LOCK_WAIT=yes CAWK_LOCK_TIMEOUT=0 CAWK_LOCK_POLL=1 & bg2=$!
waitgrep '^cawk wait:' "$W/5.log"
touch "$W/go"
wait $bg2
t "CAWK_LOCK_TIMEOUT=0: waits and exits 0 (never exit 1)" test $? -eq 0
wait $bg

# 6 a lock whose pid is dead is stolen at once
dead=$(sh -c 'echo $$'); sleep 1   # that sh is gone, its pid is dead
echo "$dead lock_test 0" > "$W/locks/db.lock"
gm "$W/6.log" acquire CAWK_LOCK_WAIT=yes CAWK_LOCK_POLL=1
rc=$?
t "dead-pid lock stolen, exit 0" test $rc -eq 0
t "stolen at once (no wait message)" test -z "$(grep '^cawk wait:' "$W/6.log")"
t "own lock released at the end" test ! -e "$W/locks/db.lock"

# 7 CAWK_LOCK_HELD=db skips the acquire and the release never removes the foreign lock
echo "$$ lock_test 0" > "$W/locks/db.lock"   # $$ of this script is alive
CAWK_LOCK_HELD=db gm "$W/7.log" acquire CAWK_LOCK_WAIT=no CAWK_LOCK_POLL=1
t "CAWK_LOCK_HELD=db skips the acquire (even with WAIT=no)" test $? -eq 0
t "foreign lock file kept (release only removes an owned lock)" test -e "$W/locks/db.lock"
rm -f "$W/locks/db.lock"

# 8 cawk_lock_guard (context run): refuses while another LIVING gmake assesses the context run, passes for the
# owner of the marker, for a dead owner and without marker; a transient db lock never triggers it
echo "$$ lock_test 0" > "$W/locks/db.lock"
gm "$W/8a.log" guard
t "a held db lock alone does not trigger the guard" test $? -eq 0
rm -f "$W/locks/db.lock"
echo "$$ run_test 0" > "$W/locks/run.run"   # $$ of this script is alive
CAWK_RUN_OWNER=999999 gm "$W/8.log" guard
t "guard refuses while another living gmake assesses run" test $? -ne 0
t "guard error message" grep -q 'cawk error: run is being assessed by pid .* refused until its end ----' "$W/8.log"
CAWK_RUN_OWNER=$$ gm "$W/8b.log" guard
t "guard passes for the owner of the marker (sub-makes of the assessment)" test $? -eq 0
dead=$(sh -c 'echo $$'); sleep 1
echo "$dead run_test 0" > "$W/locks/run.run"
CAWK_RUN_OWNER=999999 gm "$W/8c.log" guard
t "guard ignores a marker whose owner is dead" test $? -eq 0
rm -f "$W/locks/run.run"

# 9 run markers: begin refuses a second living gmake on the same context, steals a dead one, end removes only its own
CAWK_RUN_OWNER=$$ gm "$W/9a.log" begin
t "begin creates the marker" test -s "$W/locks/run.run_x"
CAWK_RUN_OWNER=999999 gm "$W/9b.log" begin
t "second assessment of the same context refused" test $? -ne 0
t "refusal message" grep -q 'cawk error: run_x is already being assessed by pid .* ----' "$W/9b.log"
CAWK_RUN_OWNER=999999 gm "$W/9c.log" end
t "end of a foreign owner keeps the marker" test -s "$W/locks/run.run_x"
CAWK_RUN_OWNER=$$ gm "$W/9d.log" end
t "end of the owner removes the marker" test ! -e "$W/locks/run.run_x"
echo "$dead run_test 0" > "$W/locks/run.run_x"
CAWK_RUN_OWNER=999999 gm "$W/9e.log" begin
t "begin steals a marker whose owner is dead" test $? -eq 0
rm -f "$W/locks/run.run_x"

# 10 mutual exclusion under contention, starting from a stale lock (dead pid): 20 critical sections, no lost update
echo 0 > "$W/cnt"
echo "$dead lock_test 0" > "$W/locks/db.lock"
i=0
while [ $i -lt 20 ]; do
	gm "$W/10.$i.log" incr CNT="$W/cnt" CAWK_LOCK_WAIT=yes CAWK_LOCK_TIMEOUT=60 CAWK_LOCK_POLL=1 &
	i=$((i + 1))
done
wait
t "20 concurrent critical sections: counter = 20 (mutual exclusion, no double steal)" test "$(cat "$W/cnt")" = 20
t "no lock left" test ! -e "$W/locks/db.lock"

# 11 cawk_db_refresh is atomic: a reader polling the file never sees it empty or without its header
printf 'audit;x\nA;1\nB;old\n' > "$W/db.txt"
( gm "$W/11.log" refresh DBF="$W/db.txt" CAWK_LOCK_POLL=1 ) &
bg=$!
bad=0
while kill -0 $bg 2>/dev/null; do
	[ "$(head -n 1 "$W/db.txt" 2>/dev/null)" = "audit;x" ] || bad=1
	[ "$(grep -c '^A;1$' "$W/db.txt" 2>/dev/null)" = 1 ] || bad=1
done
wait $bg
t "refresh: the file was never empty, headerless or without its untouched lines (reader loop)" test $bad -eq 0
t "refresh: lines of B replaced, the others kept" test "$(tr '\n' ' ' < "$W/db.txt")" = "audit;x A;1 B;new "
t "refresh: no temporary file left" test -z "$(ls "$W" | grep 'db.txt.new')"

# 12 check_database takes the db lock in read: with a living pid holding it and CAWK_LOCK_WAIT=no it fails at
#    once (temporary CAWK_LOCK_DIR: the check itself does not run); with the real lock dir free it runs.
#    Its verdict on the shared databases is not tested: a suite running in parallel may leave them invalid for a
#    moment without the lock (sync-scope removes its scope file), only the check reaching its end is
echo "$$ lock_test 0" > "$W/locks/db.lock"   # $$ of this script is alive
out=$(gmake --no-print-directory check_database CAWK_LOCK_DIR="$W/locks" CAWK_LOCK_WAIT=no 2>&1); rc=$?
t "check_database with a held db lock and CAWK_LOCK_WAIT=no exits non-zero" test $rc -ne 0
t "check_database held-lock error message" printf '%s\n' "$out" | grep -q 'cawk error: lock db held by pid .* (CAWK_LOCK_WAIT=no) ----'
rm -f "$W/locks/db.lock"
gmake --no-print-directory check_database > "$W/12.log" 2>&1
t "check_database acquires the db lock and runs when it is free" grep -E -q 'cawk check_database done ----|cawk error: check_database found badly formatted lines' "$W/12.log"

echo "cawk lock : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
