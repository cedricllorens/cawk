#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the flows backup and restore (golden rule "errors and warnings in the .err"):
#               backup_run, backup_run_audit, restore_run, restore_run_audit write the messages of cawk
#               (errors and warnings together) in backup.<audit>.err / restore.<audit>.err (logs/backup.all.err,
#               logs/restore.all.err without audit=), the stderr of tar in backup_tool / restore_tool, the
#               warnings of restore_refresh (.orig of a shipped reference) are copied into the restore .err,
#               view_err_* does not count the *_tool files
# Usage       : gmake check_validate   (or: sh validate/backup-restore/run.sh, from the cawk root)
# Note        : runs in turn (backup_run and restore_run run the global clean); a temporary audit is created and
#               deleted, its archives, database/db_nist800-53.txt and the logs/*.all.err files are put back;
#               restore_run_audit only restores a minimal archive (one file of tmp/), never a real database/;
#               the main cases also run with busybox sh when it is installed
#==============================================================================

AUDIT=zzbkrs
NIST=database/db_nist800-53.txt

if [ ! -f Makefile ] || [ ! -d validate/backup-restore ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi
if [ -d "reports/run_$AUDIT" ] || [ -d "tests/run_$AUDIT" ]; then
	echo "cawk error: audit $AUDIT already exists, delete it first ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
LOGD="logs/run_$AUDIT"
[ -f $NIST ] && cp -p $NIST "$W/nist.before"
[ -f $NIST.orig ] && cp -p $NIST.orig "$W/nist.orig.before"
for f in backup.all.err backup_tool.all.err restore.all.err restore_tool.all.err; do
	[ -f "logs/$f" ] && cp -p "logs/$f" "$W/$f.before"
done

cleanup() {
	chmod u+w backup 2> /dev/null
	gmake delete_audit audit=$AUDIT FORCE=yes > /dev/null 2>&1
	rm -f "backup/run_audit_${AUDIT}_"* tmp/zzbkrs_file
	if [ -f "$W/nist.before" ]; then cp -p "$W/nist.before" $NIST; fi
	if [ -f "$W/nist.orig.before" ]; then cp -p "$W/nist.orig.before" $NIST.orig; else rm -f $NIST.orig; fi
	for f in backup.all.err backup_tool.all.err restore.all.err restore_tool.all.err; do
		if [ -f "$W/$f.before" ]; then cp -p "$W/$f.before" "logs/$f"; else rm -f "logs/$f"; fi
	done
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk backup-restore case pass : $desc"
	else fail=$((fail+1)); echo "cawk backup-restore case NOK  : $desc"; fi
}

mkdir -p backup tmp
gmake create_audit audit=$AUDIT > "$W/create.log" 2>&1

# ---------------------------------------------------------------------------
# backup_run
# ---------------------------------------------------------------------------
gmake backup_run > "$W/b0.log" 2>&1; rc=$?
t "backup_run without audit=: exit 1, error on the screen" test $rc -ne 0 -a "$(grep -c '^cawk error: audit= must be set' "$W/b0.log")" -ge 1

run_backup_cases() {
	sh_arg=$1; l=$2
	gmake backup_run audit=$AUDIT ${sh_arg:+"$sh_arg"} > "$W/b1.log" 2>&1; rc=$?
	ARC="backup/run_audit_${AUDIT}_$(date +%Y-%m-%d).tar.gz"
	t "$l backup_run audit=: exit 0, archive written" test $rc -eq 0 -a -s "$ARC"
	t "$l backup_run audit=: backup.$AUDIT.err exists and is empty" test -f "$LOGD/backup.$AUDIT.err" -a ! -s "$LOGD/backup.$AUDIT.err"
	t "$l backup_run audit=: backup_tool.$AUDIT.err exists" test -f "$LOGD/backup_tool.$AUDIT.err"
	t "$l backup_run audit=: no summary when there is nothing to report" test "$(grep -c 'cawk err summary' "$W/b1.log")" -eq 0
	t "$l backup_run audit=: no tool file left in tmp/" test "$(ls tmp/backup_tool.* 2> /dev/null | wc -l)" -eq 0
}
run_backup_cases "" "default shell:"
# busybox sh runs its own tar applet (no --null): the case is valid only when the tar found by busybox sh is the GNU tar, as on Alpine with the tar package
BB=no
if command -v busybox > /dev/null 2>&1; then
	if busybox sh -c 'tar --version' 2>&1 | grep -q 'GNU tar'; then BB=yes; else echo "cawk backup-restore busybox skipped (busybox sh uses its own tar applet, not the GNU tar of the Alpine package) ----"; fi
else
	echo "cawk backup-restore busybox skipped (busybox not installed) ----"
fi
if [ "$BB" = yes ]; then run_backup_cases 'SHELL=busybox sh' "busybox sh:"; fi

if [ "$(id -u)" -ne 0 ]; then
	chmod a-w backup
	gmake backup_run audit=$AUDIT > "$W/b2.log" 2>&1; rc=$?
	t "backup_run: archive not writable, exit 1" test $rc -ne 0
	t "backup_run: the failure is one error line in backup.$AUDIT.err" test "$(grep -c '^cawk error: backup for '$AUDIT' failed' "$LOGD/backup.$AUDIT.err")" -eq 1
	t "backup_run: the stderr of tar is in backup_tool.$AUDIT.err" test -s "$LOGD/backup_tool.$AUDIT.err"
	t "backup_run: the summary names both files" grep -q "backup_tool.$AUDIT.err" "$W/b2.log"
	t "backup_run: the .err is plain text (no escape sequence)" test "$(grep -c "$(printf '\033')" "$LOGD/backup.$AUDIT.err")" -eq 0
	gmake backup_run_audit > "$W/b3.log" 2>&1; rc=$?
	t "backup_run_audit: archive not writable, exit 1" test $rc -ne 0
	t "backup_run_audit: one error line in logs/backup.all.err" test "$(grep -c '^cawk error: backup for all audits failed' logs/backup.all.err)" -eq 1
	t "backup_run_audit: the stderr of tar is in logs/backup_tool.all.err" test -s logs/backup_tool.all.err
	chmod u+w backup
	gmake view_err_run > "$W/v1.log" 2>&1
	t "view_err_run: reads logs/backup.all.err" grep -q 'logs/backup.all.err' "$W/v1.log"
	t "view_err_run: does not count the *_tool file" test "$(grep -c '^cawk err file .*_tool' "$W/v1.log")" -eq 0
else
	echo "cawk backup-restore failed backup cases skipped (root ignores the permissions) ----"
fi

# ---------------------------------------------------------------------------
# restore_run
# ---------------------------------------------------------------------------
ARC="backup/run_audit_${AUDIT}_$(date +%Y-%m-%d).tar.gz"
gmake restore_run > "$W/r0.log" 2>&1; rc=$?
t "restore_run without audit=: exit 1, error on the screen" test $rc -ne 0 -a "$(grep -c '^cawk error: audit= and file= must be set' "$W/r0.log")" -ge 1
gmake restore_run audit=$AUDIT > "$W/r0b.log" 2>&1; rc=$?
t "restore_run without file=: exit 1, error on the screen" test $rc -ne 0 -a "$(grep -c '^cawk error: audit= and file= must be set' "$W/r0b.log")" -ge 1

run_restore_cases() {
	sh_arg=$1; l=$2
	gmake restore_run audit=$AUDIT file=$ARC ${sh_arg:+"$sh_arg"} > "$W/r1.log" 2>&1; rc=$?
	t "$l restore_run: exit 0" test $rc -eq 0
	t "$l restore_run: restore.$AUDIT.err exists and is empty" test -f "$LOGD/restore.$AUDIT.err" -a ! -s "$LOGD/restore.$AUDIT.err"
	t "$l restore_run: restore_tool.$AUDIT.err exists" test -f "$LOGD/restore_tool.$AUDIT.err"
	t "$l restore_run: no summary when there is nothing to report" test "$(grep -c 'cawk err summary' "$W/r1.log")" -eq 0
	t "$l restore_run: done is the last line" test "$(tail -n 1 "$W/r1.log")" = "cawk restore_run audit=$AUDIT done ----"
	gmake restore_run audit=$AUDIT file=nofile.tar.gz ${sh_arg:+"$sh_arg"} > "$W/r2.log" 2>&1; rc=$?
	t "$l restore_run: missing file, exit 1" test $rc -ne 0
	t "$l restore_run: missing file is one error line in restore.$AUDIT.err" test "$(grep -c '^cawk error: file nofile.tar.gz does not exist' "$LOGD/restore.$AUDIT.err")" -eq 1
	t "$l restore_run: the summary is printed" grep -q '^cawk err summary    : 1 error line' "$W/r2.log"
	echo "not a gzip file" > "$W/bad.tar.gz"
	gmake restore_run audit=$AUDIT file="$W/bad.tar.gz" ${sh_arg:+"$sh_arg"} > "$W/r3.log" 2>&1; rc=$?
	t "$l restore_run: corrupt archive, exit 1" test $rc -ne 0
	t "$l restore_run: corrupt archive is one error line in restore.$AUDIT.err" test "$(grep -c '^cawk error: restore_run '$AUDIT' failed' "$LOGD/restore.$AUDIT.err")" -eq 1
	t "$l restore_run: the stderr of tar is in restore_tool.$AUDIT.err" test -s "$LOGD/restore_tool.$AUDIT.err"
	gmake view_err_run audit=$AUDIT > "$W/v2.log" 2>&1
	t "$l view_err_run audit=: counts the restore .err, not the *_tool file" grep -q '^cawk err summary    : 1 error line(s) in 1 file(s) ----' "$W/v2.log"
}
run_restore_cases "" "default shell:"
if [ "$BB" = yes ]; then run_restore_cases 'SHELL=busybox sh' "busybox sh:"; fi

# an archive bringing back an older NIST reference: the .orig warning of restore_refresh is in the restore .err and its summary
if [ -f $NIST ]; then
	mkdir -p "$W/arch/database" && cp -p $NIST "$W/arch/database/" && echo "OLD LINE" >> "$W/arch/database/db_nist800-53.txt" && touch -d 2020-01-01 "$W/arch/database/db_nist800-53.txt" \
		&& (cd "$W/arch" && tar czf ../old_nist.tar.gz database)
	rm -f $NIST.orig
	gmake restore_run audit=$AUDIT file="$W/old_nist.tar.gz" > "$W/r4.log" 2>&1; rc=$?
	t "restore_run: an older shipped reference restored, exit 0" test $rc -eq 0
	t "restore_run: the .orig warning is in restore.$AUDIT.err" test "$(grep -c '^cawk warning: database/db_nist800-53.txt was older' "$LOGD/restore.$AUDIT.err")" -eq 1
	t "restore_run: the summary counts the warning, no error" grep -q '^cawk err summary    : 0 error line(s), 1 warning line(s) in 1 file(s) ----' "$W/r4.log"
	t "restore_run: the warning is still shown on the screen" grep -q '^cawk warning: database/db_nist800-53.txt was older' "$W/r4.log"
	t "restore_run: the .orig exists" test -f $NIST.orig
	cp -p "$W/nist.before" $NIST
	rm -f $NIST.orig
fi

# ---------------------------------------------------------------------------
# restore_run_audit: only the early errors and a minimal archive (one file of tmp/), never a real database/
# ---------------------------------------------------------------------------
gmake restore_run_audit > "$W/a0.log" 2>&1; rc=$?
t "restore_run_audit without file=: exit 1, error on the screen" test $rc -ne 0 -a "$(grep -c '^cawk error: file= must be set' "$W/a0.log")" -ge 1
gmake restore_run_audit file=nofile.tar.gz > "$W/a1.log" 2>&1; rc=$?
t "restore_run_audit: missing file, exit 1" test $rc -ne 0
t "restore_run_audit: one error line in logs/restore.all.err" test "$(grep -c '^cawk error: file nofile.tar.gz does not exist' logs/restore.all.err)" -eq 1
t "restore_run_audit: the summary names logs/restore.all.err" grep -q '^cawk err file       : logs/restore.all.err (1) ----' "$W/a1.log"
gmake view_err_run > "$W/v3.log" 2>&1
t "view_err_run: reads logs/restore.all.err" grep -q 'logs/restore.all.err' "$W/v3.log"
gmake restore_run_audit file="$W/bad.tar.gz" > "$W/a2.log" 2>&1; rc=$?
t "restore_run_audit: corrupt archive, exit 1, error in logs/restore.all.err, tar stderr in logs/restore_tool.all.err" test $rc -ne 0 -a "$(grep -c '^cawk error: restore_run_audit failed' logs/restore.all.err)" -eq 1 -a -s logs/restore_tool.all.err
mkdir -p "$W/min/tmp" && echo zz > "$W/min/tmp/zzbkrs_file" && (cd "$W/min" && tar czf ../min.tar.gz tmp)
gmake restore_run_audit file="$W/min.tar.gz" > "$W/a3.log" 2>&1; rc=$?
t "restore_run_audit: minimal archive, exit 0, file extracted" test $rc -eq 0 -a -f tmp/zzbkrs_file
t "restore_run_audit: logs/restore.all.err is empty, no summary" test ! -s logs/restore.all.err -a "$(grep -c 'cawk err summary' "$W/a3.log")" -eq 0
t "restore_run_audit: done is the last line" test "$(tail -n 1 "$W/a3.log")" = "cawk restore_run_audit done ----"

echo "cawk backup-restore : $pass pass, $fail NOK ----"
[ "$fail" -eq 0 ]
