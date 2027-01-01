#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the generated databases read by the reports and catalogs
#               (database/db_info.txt, database/db_exception.txt): every target reading one has its rule as
#               prerequisite, so a missing file is rebuilt (catalog_build, exceptions_build), also with CATALOG_BUILD=no
# Usage       : gmake check_validate   (or: sh validate/generated-db/run.sh, from the cawk root)
# Note        : both files and db_nist_mappings.json are saved and put back at the end, no audit is created
#==============================================================================

INFO=database/db_info.txt
EXC=database/db_exception.txt
MAP=database/db_nist_mappings.json

if [ ! -f Makefile ] || [ ! -d validate/generated-db ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
for f in "$INFO" "$EXC" "$MAP"; do
	b=$(basename "$f")
	if [ -f "$f" ]; then cp -p "$f" "$W/$b.before" || exit 2; fi
done

cleanup() {
	for f in "$INFO" "$EXC" "$MAP"; do
		b=$(basename "$f")
		if [ -f "$W/$b.before" ]; then cp -p "$W/$b.before" "$f"; else rm -f "$f"; fi
	done
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk generated-db case pass : $desc"
	else fail=$((fail+1)); echo "cawk generated-db case error : $desc"; fi
}

# dry run: count the rebuild commands planned for a target (the rebuild rule runs under the db lock,
# so the planned line is the lock-wrapped one: ... && { gmake catalog_build; } — match the sub-make anywhere in the line)
# (the cawk warning: lines only name the command to run, they are not a rebuild)
plans() { gmake -n "$@" 2> /dev/null | grep -v "cawk warning:" | grep -cE "gmake $REBUILD([^a-zA-Z_]|$)"; }
rebuilds() { [ "$(plans "$@")" -ge 1 ]; }
no_rebuild() { [ "$(plans "$@")" -eq 0 ]; }

REBUILD=catalog_build
rm -f "$INFO"
for target in "check_repo CATALOG_BUILD=no" "check_run CATALOG_BUILD=no" catalog_nist_mappings nist_coverage_official nist_coverage_repo nist_coverage_run catalog_repo catalog_run; do
	# shellcheck disable=SC2086
	t "missing $INFO: $target rebuilds it" rebuilds $target
done
[ -f "$W/db_info.txt.before" ] && cp -p "$W/db_info.txt.before" "$INFO"
for target in "check_repo CATALOG_BUILD=no" catalog_nist_mappings catalog_repo; do
	# shellcheck disable=SC2086
	t "present $INFO: $target does not rebuild it" no_rebuild $target
done

REBUILD=exceptions_build
rm -f "$EXC"
for target in catalog_exceptions_repo catalog_exceptions_run; do
	t "missing $EXC: $target rebuilds it" rebuilds "$target"
done
[ -f "$W/db_exception.txt.before" ] && cp -p "$W/db_exception.txt.before" "$EXC"
t "present $EXC: catalog_exceptions_repo does not rebuild it" no_rebuild catalog_exceptions_repo

# real run: a missing file is recreated by the rule, not empty
rm -f "$INFO"
gmake catalog_nist_mappings > "$W/real.log" 2>&1
t "missing $INFO: catalog_nist_mappings recreates it, not empty" test -s "$INFO"
rm -f "$EXC"
gmake catalog_exceptions_repo > "$W/real_exc.log" 2>&1
t "missing $EXC: catalog_exceptions_repo recreates it" test -f "$EXC"

# clean touches the sources: a catalog up to date must stay up to date (no false cawk_catalog_stale warning), a stale one
# stays stale, a missing one is not created (macro cawk_clean_touch_sources, run from a mini makefile in $W, with /bin/sh
# and with busybox sh when installed)
sed -n '/^define cawk_clean_touch_sources/,/^endef/p' support/Makefile.support.mk > "$W/macro.mk"
cat > "$W/touch.mk" <<MKEOF
NIST_REFERENCE_SRC = $W/fx/common/nist.txt
include $W/macro.mk
go:
	\$(call cawk_clean_touch_sources,$W/fx/tests,$W/fx/exceptions,$W/fx/common $W/fx/scripts,$W/fx/db_info.txt,$W/fx/db_exception.txt)
MKEOF
# fixture: every source dated 2020, the catalogs dated by the case
mkfx() {
	rm -rf "$W/fx"
	mkdir -p "$W/fx/tests/repo/tests.x" "$W/fx/tests/run_a/tests.x" "$W/fx/exceptions/repo" "$W/fx/common" "$W/fx/scripts"
	for f in tests/repo/tests.x/a.gawk.template tests/run_a/tests.x/b.gawk.m4 exceptions/repo/e.m4 common/c.txt common/nist.txt scripts/s.sh; do
		echo x > "$W/fx/$f"; touch -d "2020-01-01 00:00:00" "$W/fx/$f"
	done
}
# catalogs: $1 = date of db_info.txt, $2 = date of db_exception.txt
mkcat() {
	echo i > "$W/fx/db_info.txt"; echo e > "$W/fx/db_exception.txt"
	touch -d "$1 00:00:00" "$W/fx/db_info.txt"; touch -d "$2 00:00:00" "$W/fx/db_exception.txt"
}
year() { [ "$(date -r "$W/fx/$1" +%Y)" = "$2" ]; }
# no file of $1 is newer than catalog $2 (what cawk_catalog_stale tests)
fresh() { [ -z "$(find "$W/fx/$1" -type f -newer "$W/fx/$2")" ]; }
for sh in /bin/sh busybox; do
	if [ "$sh" = busybox ]; then
		if ! command -v busybox > /dev/null 2>&1; then echo "cawk generated-db busybox cases skipped (busybox not installed) ----"; continue; fi
		sh="busybox sh"
	fi
	run_touch() { gmake -f "$W/touch.mk" "SHELL=$sh" go > "$W/touch.log" 2>&1; }
	mkfx; mkcat 2021-01-01 2021-01-01; run_touch
	t "clean touch ($sh): runs" test $? -eq 0
	t "clean touch ($sh): the sources are touched" test "$(date -r "$W/fx/tests/repo/tests.x/a.gawk.template" +%Y)" != 2020
	t "clean touch ($sh): the sources of run_<audit> are touched" test "$(date -r "$W/fx/tests/run_a/tests.x/b.gawk.m4" +%Y)" != 2020
	t "clean touch ($sh): the shipped NIST reference is not touched" year common/nist.txt 2020
	t "clean touch ($sh): a fresh tests catalog stays fresh" fresh tests db_info.txt
	t "clean touch ($sh): a fresh exceptions catalog stays fresh" fresh exceptions db_exception.txt

	mkfx; mkcat 2019-01-01 2021-01-01; run_touch
	t "clean touch ($sh): a stale tests catalog stays stale" year db_info.txt 2019
	t "clean touch ($sh): a fresh exceptions catalog stays fresh beside a stale tests catalog" fresh exceptions db_exception.txt

	mkfx; mkcat 2021-01-01 2019-01-01; run_touch
	t "clean touch ($sh): a stale exceptions catalog stays stale" year db_exception.txt 2019
	t "clean touch ($sh): a fresh tests catalog stays fresh beside a stale exceptions catalog" fresh tests db_info.txt

	mkfx; run_touch
	t "clean touch ($sh): missing catalogs are not created" test ! -e "$W/fx/db_info.txt" -a ! -e "$W/fx/db_exception.txt"
done

echo "cawk generated-db: $pass pass, $fail error ----"
[ "$fail" -eq 0 ] || exit 1
