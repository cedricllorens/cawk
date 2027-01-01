#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the context markers (support/Makefile.support.lock.mk): every flow that writes,
#               reads or removes the files of a context takes or respects its marker (sync, collect, tests,
#               exceptions, email, pre/post-audit, archive, censor, delete_audit, clean), a prerequisite or a
#               sub-make never removes the marker of its parent, backup/restore are refused during a flow
# Usage       : gmake check_validate   (or: sh validate/flow-locks/run.sh, from the cawk root)
# Note        : everything runs in a copy of the cawk tree in mktemp -d, with stub user scripts: a guard that
#               fails removes files of the copy only
#==============================================================================

if [ ! -f Makefile ] || [ ! -d support ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 1
fi
command -v gmake > /dev/null 2>&1 || { echo "cawk error: gmake not found ----"; exit 1; }

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 1
HOLDER=
FLOW=
cleanup() {
	[ -z "$FLOW" ] || { : > "$W/go"; wait "$FLOW" 2>/dev/null; }
	[ -z "$HOLDER" ] || kill "$HOLDER" 2>/dev/null
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

T="$W/tree"
mkdir -p "$T/logs" "$T/reports/repo/archives" "$T/reports/run/archives" "$T/backup" "$T/tmp" || exit 1
cp -R Makefile support common m4 system database tests confs exceptions checkdiff docs "$T/" || { echo "cawk error: cannot copy the cawk tree ----"; exit 1; }
rm -rf "$T"/tests/run_* "$T"/confs/run_* "$T"/confs/collect_* "$T"/exceptions/run_* "$T"/database/data_set/*
for f in database/scripts/*.script.sh; do
	printf '#!/bin/sh\n# stub of the suite: waits for the file GO when STUB_GO is set\nif [ -n "${STUB_GO:-}" ]; then : > "$STUB_GO.started"; n=0; while [ ! -e "$STUB_GO" ] && [ $n -lt 1200 ]; do sleep 0.1; n=$((n+1)); done; fi\nexit 0\n' > "$T/$f"
done
rm -f "$T"/database/scripts/*.script
for f in db_sync db_collect db_email db_preaudit db_postaudit; do : > "$T/database/$f.txt"; done
cd "$T" || exit 1

pass=0
fail=0
ok() { pass=$((pass+1)); echo "cawk flow-locks case pass : $1"; }
ko() { fail=$((fail+1)); echo "cawk flow-locks case error : $1"; [ ! -s "$W/out" ] || tail -n 4 "$W/out"; }

# gm [VAR=value] target ... : gmake of the copy, outside the make environment of the caller, output in $W/out
gm() { env -u FORCE -u MAKEFLAGS -u MFLAGS -u MAKELEVEL -u CAWK_RUN_OWNER -u CAWK_LOCK_HELD gmake --no-print-directory "$@" < /dev/null > "$W/out" 2>&1; }
# hold TARGET TAG : the context TAG is held by the living process HOLDER, as taken by TARGET; free : no marker
free() { mkdir -p .cawk-lock; rm -f .cawk-lock/*; }
hold() { free; echo "$HOLDER $1 1" > ".cawk-lock/run.$2"; }
# refused DESC TAG TARGET [ARG ...] : the target fails on the marker TAG, held by check_run
refused() {
	desc="$1"; tag="$2"; shift 2
	hold check_run "$tag"
	if ! gm "$@" && grep -q "cawk error: ${tag} is .*held by" "$W/out" && [ -s ".cawk-lock/run.$tag" ]; then ok "$desc"; else ko "$desc"; fi
}
nomarker() { [ -z "$(ls .cawk-lock 2>/dev/null)" ]; }

sleep 1800 & HOLDER=$!
A=zzflow
gm create_audit audit=$A || { echo "cawk error: create_audit failed in the copy ----"; tail "$W/out"; exit 1; }

# 1 flows of an audit
for t in sync_run sync_psirt sync_teststoconfs_run sync_exceptionstoconfs_run collect_run tests_run_copy exceptions_run_copy tests_run tests_check tests_check_nok exceptions_run email_send preaudit_run postaudit_run archive_run censor_run censor_logs_run censor_report_run; do
	refused "$t refused while the audit is held" run_$A $t audit=$A
done
refused "delete_audit refused while the audit is held" run_$A delete_audit audit=$A FORCE=yes
refused "delete_audit_force refused while the audit is held" run_$A delete_audit_force audit=$A FORCE=yes
t=aaa_user_notset.cisco-ios.gawk
refused "check_test refused while the audit is held" run_$A check_test audit=$A supplier=cisco-ios test=$t
refused "check_test_repo refused while repo is held" repo check_test_repo supplier=cisco-ios test=$t
refused "check_test_run refused while run is held" run check_test_run supplier=cisco-ios test=$t

# 2 flows of the context repo
for t in tests_repo exceptions_repo archive_repo censor_repo censor_logs_repo censor_report_repo; do
	refused "$t refused while repo is held" repo $t
done

# 3 removals: refused, and nothing removed
: > tmp/Makefile.$A.sentinel; : > reports/repo/sentinel; : > backup/sentinel.tar.gz
for t in clean clean_tmp "clean_force FORCE=yes" "clean_archive_force FORCE=yes" "clean_logs FORCE=yes"; do
	refused "$t refused while any audit is held" run_$A $t
done
for t in clean_report_repo clean_archive_repo clean_censor_repo clean_censor_logs_repo clean_censor_report_repo "clean_logs_repo FORCE=yes" "clean_logs_check_repo FORCE=yes" clean_tmp_repo; do
	refused "$t refused while repo is held" repo $t
done
for t in clean_censor_run clean_censor_logs_run clean_censor_report_run clean_tmp_audit; do
	refused "$t audit= refused while the audit is held" run_$A $t audit=$A
done
refused "clean_tmp_run refused while run is held" run clean_tmp_run
if [ -e tmp/Makefile.$A.sentinel ] && [ -e reports/repo/sentinel ] && [ -e backup/sentinel.tar.gz ]; then ok "no file removed by a refused target"; else ko "no file removed by a refused target"; fi
rm -f tmp/Makefile.$A.sentinel reports/repo/sentinel backup/sentinel.tar.gz
free; mkdir -p tmp/zz.dir tmp/work; : > tmp/.gitkeep; : > tmp/zz.err; : > tmp/zz.out; : > tmp/zz.dir/f; : > tmp/work/zz
if gm clean_tmp && [ "$(ls -A tmp | LC_ALL=C sort | tr '\n' ' ')" = ".gitkeep work " ] && [ -e tmp/work/zz ]; then ok "clean_tmp empties tmp/ but .gitkeep and work/"; else ko "clean_tmp empties tmp/ but .gitkeep and work/"; fi
rm -f tmp/work/zz
free; echo "$HOLDER restore_run 1" > .cawk-lock/exclusive
for t in clean_backup restore_refresh; do
	if ! gm $t && grep -q 'cawk error: an exclusive operation' "$W/out"; then ok "$t refused during an exclusive operation"; else ko "$t refused during an exclusive operation"; fi
done
hold check_run run_$A
if ! gm update_custom_run FORCE=yes && grep -q 'needs the cawk tree alone' "$W/out"; then ok "update_custom_run refused while an audit is held"; else ko "update_custom_run refused while an audit is held"; fi

# 4 the refusal of a flow is written in its .err, not when the holder is the same flow
: > logs/run_$A/sync_run.$A.err
hold check_run run_$A; gm sync_run audit=$A
if grep -q "^cawk error: run_$A is already being assessed by pid .* (held by check_run)" logs/run_$A/sync_run.$A.err; then ok "refusal written in the .err of the flow"; else ko "refusal written in the .err of the flow"; fi
: > logs/run_$A/sync_run.$A.err
hold sync_run run_$A; gm sync_run audit=$A
if [ $? -ne 0 ] && [ ! -s logs/run_$A/sync_run.$A.err ]; then ok "the .err of the running flow is left alone"; else ko "the .err of the running flow is left alone"; fi

# 5 free context: the flows succeed and leave no marker
for t in tests_run exceptions_run censor_run archive_run sync_teststoconfs_run sync_psirt tests_run_copy preaudit_run; do
	free
	if gm $t audit=$A && nomarker; then ok "$t succeeds and releases its marker"; else ko "$t succeeds and releases its marker"; fi
done
for t in tests_repo exceptions_repo; do
	free
	if gm $t && nomarker; then ok "$t succeeds and releases its marker"; else ko "$t succeeds and releases its marker"; fi
done
free
if gm check_test audit=$A supplier=cisco-ios test=aaa_user_notset.cisco-ios.gawk && nomarker; then ok "check_test succeeds and releases its marker"; else ko "check_test succeeds and releases its marker"; fi
free
if gm check_run audit=$A && nomarker; then ok "check_run passes its prerequisites and sub-makes, releases its marker"; else ko "check_run passes its prerequisites and sub-makes, releases its marker"; fi

# 6 a flow in progress (sync_run waiting in the user script) protects its audit
free; rm -f "$W/go" "$W/go.started"
env -u MAKEFLAGS -u MFLAGS -u MAKELEVEL -u CAWK_RUN_OWNER -u CAWK_LOCK_HELD STUB_GO="$W/go" gmake --no-print-directory sync_run audit=$A < /dev/null > "$W/flow.log" 2>&1 & FLOW=$!
n=0; while [ ! -e "$W/go.started" ] && [ $n -lt 1200 ]; do sleep 0.1; n=$((n+1)); done
if ! gm check_run audit=$A && grep -q 'held by sync_run' "$W/out"; then ok "check_run refused during sync_run"; else ko "check_run refused during sync_run"; fi
if ! gm restore_run audit=$A file=none && grep -q 'needs the cawk tree alone' "$W/out"; then ok "restore_run refused during sync_run"; else ko "restore_run refused during sync_run"; fi
if ! gm backup_run audit=$A && grep -q 'needs the cawk tree alone' "$W/out"; then ok "backup_run refused during sync_run"; else ko "backup_run refused during sync_run"; fi
: > "$W/go"
if wait $FLOW && nomarker; then ok "sync_run ends and releases its marker"; else ko "sync_run ends and releases its marker"; fi
FLOW=

# 7 delete_audit holds the context while it waits for the db lock: no assessment can start meanwhile
gm create_audit audit=${A}del || ko "create_audit of the audit to delete"
free; echo "$HOLDER holder 1" > .cawk-lock/db.lock
env -u MAKEFLAGS -u MFLAGS -u MAKELEVEL -u CAWK_RUN_OWNER -u CAWK_LOCK_HELD gmake --no-print-directory delete_audit audit=${A}del FORCE=yes CAWK_LOCK_POLL=1 < /dev/null > "$W/flow.log" 2>&1 & FLOW=$!
n=0; while ! grep -q 'cawk wait:' "$W/flow.log" && [ $n -lt 1200 ]; do sleep 0.1; n=$((n+1)); done
if ! gm check_run audit=${A}del && grep -q 'held by delete_audit' "$W/out"; then ok "check_run refused during delete_audit"; else ko "check_run refused during delete_audit"; fi
rm -f .cawk-lock/db.lock
if wait $FLOW && nomarker && [ ! -e tests/run_${A}del ]; then ok "delete_audit ends and releases its marker"; else ko "delete_audit ends and releases its marker"; fi
FLOW=

# 8 the macros: only the target that took a marker removes it (also with busybox sh)
{
	echo "include $T/support/Makefile.support.lock.mk"
	printf 't:\n\t@$(call cawk_run_begin,x,parent) && { $(call cawk_run_begin,x,child); } && { $(call cawk_run_end,x,child); } && test -s $(CAWK_LOCK_DIR)/run.x && { $(call cawk_run_end,x,parent); } && test ! -e $(CAWK_LOCK_DIR)/run.x\n'
} > "$W/t.mk"
if env -u MAKEFLAGS CAWK_RUN_OWNER=$$ gmake -f "$W/t.mk" t CAWK_LOCK_DIR="$W/l" ECHO=echo > "$W/out" 2>&1; then ok "a sub-make never removes the marker of its parent"; else ko "a sub-make never removes the marker of its parent"; fi
if command -v busybox > /dev/null 2>&1; then
	rm -rf "$W/l"
	if env -u MAKEFLAGS CAWK_RUN_OWNER=$$ gmake -f "$W/t.mk" t SHELL="busybox sh" CAWK_LOCK_DIR="$W/l" ECHO=echo > "$W/out" 2>&1; then ok "same with busybox sh"; else ko "same with busybox sh"; fi
	refused "sync_run refused with busybox sh" run_$A sync_run audit=$A SHELL="busybox sh"
	refused "clean refused with busybox sh" run_$A clean SHELL="busybox sh"
	free
	if gm sync_run audit=$A SHELL="busybox sh" && nomarker; then ok "sync_run succeeds and releases its marker with busybox sh"; else ko "sync_run succeeds and releases its marker with busybox sh"; fi
else
	echo "cawk flow-locks busybox cases skipped ----"
fi

# 9 after gmake clean, sync_psirt and catalog_nist_mappings rebuild what they run
free
if gm clean && gm sync_psirt audit=$A; then ok "sync_psirt after clean"; else ko "sync_psirt after clean"; fi
if gm clean && gm catalog_nist_mappings; then ok "catalog_nist_mappings after clean"; else ko "catalog_nist_mappings after clean"; fi

echo "cawk flow-locks : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
