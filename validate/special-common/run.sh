#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the working copy of the special functions of the user
#               (database/common/special_common.gawk.template, rule $(SPECIAL_COMMON), shipped reference
#               common/database/common/special_common.gawk.template): missing = created, older = saved once as .orig then replaced
#               with a cawk warning (a previous shipped version too), nothing overwritten while the .orig exists, identical
#               content with an older date = refreshed silently, newer = never touched, exit 0 in every case
# Usage       : gmake check_validate   (or: sh validate/special-common/run.sh, from the cawk root)
#               + restore_refresh (shipped references updated right after a restore_run / restore_run_audit)
# Note        : DATABASE_PATH is overridden with a temporary directory, the real file is never touched
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/special-common ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
trap 'rm -rf "$W"; rm -f logs/phase_err_run/integrity.err' EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk special-common case pass : $desc"
	else fail=$((fail+1)); echo "cawk special-common case error : $desc"; fi
}

SRC=common/database/common/special_common.gawk.template
D="$W/db"; F="$D/common/special_common.gawk.template"
# fixture: a previous shipped version of the file, versioned here because git history is not read by a suite
OLD=validate/special-common/special_common.previous.gawk.template

run() { gmake "$F" DATABASE_PATH="$D" "$@" > "$W/run.log" 2>&1; }

# missing: created from the shipped one
run; rc=$?
t "missing: exit 0" test "$rc" -eq 0
t "missing: created identical to the shipped file" cmp -s "$F" "$SRC"
t "missing: no .orig" test ! -f "$F.orig"
t "missing: trace" grep -q "cawk .*special_common.gawk.template created from $SRC" "$W/run.log"

# up to date: nothing to do
run; t "up to date: no message" test "$(grep -c '^cawk' "$W/run.log")" -eq 0

# older, identical content (a checkout gives arbitrary dates): refreshed silently
touch -d '2000-01-01' "$F"; run
t "older and identical: no warning" test "$(grep -c 'cawk warning:' "$W/run.log")" -eq 0
t "older and identical: no .orig" test ! -f "$F.orig"

# older, previous shipped version: like any other different file, saved as .orig and replaced, with a warning
if [ -f "$OLD" ]; then
	cp "$OLD" "$F"; touch -d '2000-01-01' "$F"; run
	t "older, previous shipped version: replaced" cmp -s "$F" "$SRC"
	t "older, previous shipped version: the previous file is in the .orig" cmp -s "$F.orig" "$OLD"
	t "older, previous shipped version: warning shown" grep -q 'cawk warning: .*was older than' "$W/run.log"
	rm -f "$F.orig"
else
	echo "cawk special-common case skipped : $OLD not found (previous shipped version) ----"
fi

# older with an addition of the user, no .orig: saved, replaced, warning
{ cat "$SRC"; echo 'function mine_special(x) { return x }'; } > "$F"; touch -d '2000-01-01' "$F"; run; rc=$?
t "older with an addition: exit 0" test "$rc" -eq 0
t "older with an addition: replaced by the shipped file" cmp -s "$F" "$SRC"
t "older with an addition: the function of the user is in the .orig" grep -q 'mine_special' "$F.orig"
t "older with an addition: warning shown" grep -q 'cawk warning: .*was older than .* replaced by it, the previous file is kept in' "$W/run.log"
t "older with an addition: warning staged in plain text in the phase file" grep -q '^cawk warning: .*kept in .*----$' logs/phase_err_run/integrity.err

# older with another addition, .orig exists: nothing overwritten, warning
{ cat "$SRC"; echo 'function mine2_special(x) { return x }'; } > "$F"; touch -d '2000-01-01' "$F"; cp -p "$F.orig" "$W/orig.keep"; run; rc=$?
t ".orig exists: exit 0" test "$rc" -eq 0
t ".orig exists: the file of the user is not replaced" grep -q 'mine2_special' "$F"
t ".orig exists: the .orig is not overwritten" cmp -s "$F.orig" "$W/orig.keep"
t ".orig exists: warning shown" grep -q 'cawk warning: .*already exists, .* is not replaced' "$W/run.log"
run; t ".orig exists: the warning stays at the next run" grep -q 'already exists' "$W/run.log"
t ".orig exists: not counted as an error" test "$(grep -c 'cawk error:' "$W/run.log")" -eq 0

# newer than the shipped one: never touched
{ cat "$SRC"; echo 'function mine3_special(x) { return x }'; } > "$F"; touch -d '2099-01-01' "$F"; rm -f "$F.orig"; run
t "newer: not replaced" grep -q 'mine3_special' "$F"
t "newer: no message" test "$(grep -c '^cawk' "$W/run.log")" -eq 0

# the same rule with the busybox shell of Alpine (skipped when busybox is not installed)
if command -v busybox > /dev/null 2>&1; then
	rm -rf "$D"; run SHELL="busybox sh"
	t "busybox sh: missing, created" cmp -s "$F" "$SRC"
	{ cat "$SRC"; echo 'function mine_special(x) { return x }'; } > "$F"; touch -d '2000-01-01' "$F"; run SHELL="busybox sh"
	t "busybox sh: older with an addition, saved in the .orig and replaced" grep -q 'mine_special' "$F.orig"
else
	echo "cawk special-common case skipped : busybox not installed (SHELL=busybox sh) ----"
fi

# restore_refresh: what cawk ships is updated right after a restore (the tree of an old backup is rebuilt by hand in a temporary DATABASE_PATH, a real restore would overwrite database/)
R="$W/rr"; mkdir -p "$R/common" "$R/censor"
{ cat "$SRC"; echo 'function mine_special(x) { return x }'; } > "$R/common/special_common.gawk.template"
cp common/database/db_nist800-53.txt "$R/db_nist800-53.txt"; echo 'old line' >> "$R/db_nist800-53.txt"
grep -v '^include(' common/censor/censor_regex.m4 > "$R/censor/censor_regex.m4"; echo 'MYSECRET' >> "$R/censor/censor_regex.m4"
echo 'stale generated rules' > "$R/censor/censor_regex"
touch -d '2000-01-01' "$R/common/special_common.gawk.template" "$R/db_nist800-53.txt" "$R/censor/censor_regex.m4" "$R/censor/censor_regex"
cp -p database/censor/censor_regex "$W/censor_regex.real"
gmake restore_refresh DATABASE_PATH="$R" > "$W/rr.log" 2>&1; rc=$?
t "restore_refresh: exit 0" test "$rc" -eq 0
t "restore_refresh: NIST reference replaced, the old copy in the .orig" test -f "$R/db_nist800-53.txt.orig" -a "$(cmp -s "$R/db_nist800-53.txt" common/database/db_nist800-53.txt; echo $?)" -eq 0
t "restore_refresh: special functions replaced, the function of the user in the .orig" grep -q 'mine_special' "$R/common/special_common.gawk.template.orig"
t "restore_refresh: special functions warning shown" grep -q 'cawk warning: .*special_common.gawk.template was older than' "$W/rr.log"
t "restore_refresh: include of the censor core put back, the rules of the user in the .orig" grep -q 'MYSECRET' "$R/censor/censor_regex.m4.orig"
t "restore_refresh: censor_regex rebuilt from the shipped core (not the stale restored one)" test "$(grep -c 'stale generated rules' "$R/censor/censor_regex")" -eq 0 -a -s "$R/censor/censor_regex"
t "restore_refresh: done line" grep -qx 'cawk restore_refresh done ----' "$W/rr.log"
t "restore_refresh: the real censor_regex of database/ untouched" cmp -s database/censor/censor_regex "$W/censor_regex.real"
# restore_run and restore_run_audit call it as their last step (migrate runs restore_run_audit)
t "restore_run_audit calls restore_refresh" sh -c "gmake -n restore_run_audit file=/dev/null | grep -q 'restore_refresh'"
t "restore_run calls restore_refresh" sh -c "gmake -n restore_run audit=x file=/dev/null | grep -q 'restore_refresh'"
if command -v busybox > /dev/null 2>&1; then
	rm -f "$R/db_nist800-53.txt.orig"; echo 'old line' >> "$R/db_nist800-53.txt"; touch -d '2000-01-01' "$R/db_nist800-53.txt"
	gmake restore_refresh DATABASE_PATH="$R" SHELL="busybox sh" > "$W/rr2.log" 2>&1
	t "restore_refresh with SHELL=busybox sh: NIST reference replaced again" cmp -s "$R/db_nist800-53.txt" common/database/db_nist800-53.txt
else
	echo "cawk special-common case skipped : busybox not installed (restore_refresh with SHELL=busybox sh) ----"
fi

# the shipped reference equals the original of database/ (iso-identical until the user edits it)
t "shipped reference defines every function of the file of database/" sh -c "gawk '\$1 == \"function\" { split(\$0, a, /[ \\t(]+/); print a[2] }' database/common/special_common.gawk.template | while read n; do grep -q \"^function \$n(\" $SRC || exit 1; done"

echo "cawk special-common cases : $pass pass, $fail error ----"
[ "$fail" -eq 0 ]
