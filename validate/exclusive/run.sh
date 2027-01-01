#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the exclusive operations (backup_run*, restore_run*, migrate) of
#               support/Makefile.support.lock.mk: the marker CAWK_LOCK_DIR/exclusive
#               (cawk_excl_begin / cawk_excl_end / cawk_excl_check, check_not_exclusive):
#               refused while an assessment (any run marker) or a db lock of another living process
#               exists, a dead owner is ignored, a second exclusive operation is refused, the sub-makes
#               of the same gmake (same CAWK_RUN_OWNER) pass and only the gmake that wrote the marker
#               removes it; while it lives, cawk_lock_acquire, cawk_run_begin (the run marker is
#               removed again), cawk_run_guard and check_not_exclusive refuse
# Usage       : gmake check_validate   (or: sh validate/exclusive/run.sh, from the cawk root)
# Note        : the real macros are tested through a mini makefile built in mktemp -d, with
#               CAWK_LOCK_DIR pointed at the temporary directory and CAWK_RUN_OWNER set by the suite
#==============================================================================

if [ ! -f Makefile ] || [ ! -d support ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
command -v gmake > /dev/null 2>&1 || { echo "cawk error: gmake not found ----"; exit 1; }

ROOT=$(pwd)
. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 1
sleep 300 &
LIVE=$!
trap 'kill $LIVE 2>/dev/null; rm -rf "$W"' EXIT
trap 'exit 1' INT TERM

DEAD=$( (sh -c 'echo $$') )
XSHELL=${XSHELL:-}
pass=0
fail=0
ok() { pass=$((pass+1)); echo "cawk exclusive case pass : $1"; }
ko() { fail=$((fail+1)); echo "cawk exclusive case error : $1"; }

{
	echo "include $ROOT/support/Makefile.support.lock.mk"
	echo ".PHONY: xbegin xend xcheck acquire rbegin rguard"
	printf 'xbegin:\n\t@$(call cawk_excl_begin) && echo begun\n'
	printf 'xend:\n\t@$(call cawk_excl_end) && echo ended\n'
	printf 'xcheck:\n\t@$(call cawk_excl_check) && echo free\n'
	printf 'acquire:\n\t@$(call cawk_lock_acquire,db) && $(call cawk_lock_release,db) && echo acquired\n'
	printf 'rbegin:\n\t@$(call cawk_run_begin,run_x) && echo begun\n'
	printf 'rguard:\n\t@$(call cawk_run_guard,run_x) echo guard-ok\n'
} > "$W/t.mk"

# gm OWNER goal [VAR=value ...] : run the mini makefile as the gmake of pid OWNER, output in $W/log
gm() {
	o="$1"; shift
	if [ -n "$XSHELL" ]; then
		CAWK_RUN_OWNER="$o" gmake --no-print-directory -f "$W/t.mk" SHELL="$XSHELL" CAWK_LOCK_DIR="$W/locks" ECHO=echo CAWK_LOCK_WAIT=no "$@" > "$W/log" 2>&1
	else
		CAWK_RUN_OWNER="$o" gmake --no-print-directory -f "$W/t.mk" CAWK_LOCK_DIR="$W/locks" ECHO=echo CAWK_LOCK_WAIT=no "$@" > "$W/log" 2>&1
	fi
}
reset() { rm -rf "$W/locks"; mkdir -p "$W/locks"; }
xowner() { cut -d' ' -f1 "$W/locks/exclusive" 2>/dev/null; }

# 1 nothing else runs: begin writes the marker (owner = this gmake), end removes it
reset
if gm 1001 xbegin MAKECMDGOALS=x && [ "$(xowner)" = 1001 ] && gm 1001 xend MAKECMDGOALS=x && [ ! -e "$W/locks/exclusive" ]; then ok "begin writes the marker, end removes it"; else ko "begin writes the marker, end removes it"; fi

# 2 a living run marker of another process: refused, no marker left
reset; echo "$LIVE run_x 1" > "$W/locks/run.run_a"
if ! gm 1001 xbegin && grep -q "needs the cawk tree alone" "$W/log" && [ ! -e "$W/locks/exclusive" ]; then ok "refused while an audit is assessed (living run marker)"; else ko "refused while an audit is assessed (living run marker)"; fi

# 3 a living db lock of another process: refused
reset; echo "$LIVE hold 1" > "$W/locks/db.lock"
if ! gm 1001 xbegin && grep -q "db.lock is held" "$W/log" && [ ! -e "$W/locks/exclusive" ]; then ok "refused while a db lock is held"; else ko "refused while a db lock is held"; fi

# 4 dead owners are stale: run marker, db lock and exclusive marker are ignored
reset; echo "$DEAD run_x 1" > "$W/locks/run.run_a"; echo "$DEAD hold 1" > "$W/locks/db.lock"; echo "$DEAD migrate 1" > "$W/locks/exclusive"
if gm 1001 xbegin && [ "$(xowner)" = 1001 ]; then ok "markers and locks of a dead pid are ignored"; else ko "markers and locks of a dead pid are ignored"; fi

# 5 the markers of the same gmake (sub-makes) do not block
reset; echo "1001 run_x 1" > "$W/locks/run.run_a"
if gm 1001 xbegin; then ok "a run marker of the same owner passes"; else ko "a run marker of the same owner passes"; fi

# 6 a second exclusive operation is refused and leaves the first marker untouched
reset; echo "$LIVE migrate 1" > "$W/locks/exclusive"
if ! gm 1001 xbegin && grep -q "already running" "$W/log" && [ "$(xowner)" = "$LIVE" ]; then ok "a second exclusive operation is refused, the first marker stays"; else ko "a second exclusive operation is refused, the first marker stays"; fi

# 7 sub-make of the same gmake (same owner, other goals): passes, and its end never removes the parent marker
reset
if gm 1001 xbegin MAKECMDGOALS=migrate && gm 1001 xbegin MAKECMDGOALS=restore_run_audit && gm 1001 xend MAKECMDGOALS=restore_run_audit && [ -e "$W/locks/exclusive" ] && gm 1001 xend MAKECMDGOALS=migrate && [ ! -e "$W/locks/exclusive" ]; then ok "a sub-make passes and only the gmake that wrote the marker removes it"; else ko "a sub-make passes and only the gmake that wrote the marker removes it"; fi

# 8 while the marker of another living gmake exists: db lock, run marker, run guard and check refuse
reset; echo "$LIVE migrate 1" > "$W/locks/exclusive"
for g in acquire rbegin rguard xcheck; do
	if ! gm 1001 $g && grep -q "exclusive operation" "$W/log"; then ok "$g refused while an exclusive operation runs"; else ko "$g refused while an exclusive operation runs"; fi
done
[ ! -e "$W/locks/run.run_x" ] && ok "the run marker of the refused assessment is removed again" || ko "the run marker of the refused assessment is removed again"

# 9 the owner itself, and a dead owner, are not refused
if gm "$LIVE" acquire && gm "$LIVE" rbegin; then ok "the owner of the exclusive marker is not refused"; else ko "the owner of the exclusive marker is not refused"; fi
reset; echo "$DEAD migrate 1" > "$W/locks/exclusive"
if gm 1001 acquire && gm 1001 xcheck; then ok "a dead exclusive owner does not refuse"; else ko "a dead exclusive owner does not refuse"; fi

echo "cawk exclusive: $pass pass, $fail error ----"
[ "$fail" -eq 0 ] || exit 1

# the same cases again with busybox ash as the recipe shell (Alpine), when busybox is installed
if [ -z "$XSHELL" ]; then
	if command -v busybox > /dev/null 2>&1; then XSHELL="busybox sh" sh "$0" || exit 1
	else echo "cawk exclusive busybox skipped (busybox not found) ----"; fi
fi
