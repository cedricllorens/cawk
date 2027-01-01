#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the compile rules of support/Makefile.support.mk:
#               - %.gawk (from .gawk.template, .gawk.m4, .gawk.include.m4): a source that no longer compiles (empty file, m4 error,
#                 gawk syntax error, function called but never defined, partial sed output) shows an error message, writes ONE line
#                 in the compile.err of the staging directory of its context (also at the second run), removes the target and exits 0
#               - %.script and checkdiff/scripts/%: a copy that fails goes to script.err / checkdiff.err, exit status 0
#               - %: %.m4 (censor_regex): the only rule that stops (exit status not 0), the line goes to censor.err and the summary is printed
#               every case for the contexts repo, run and run_<audit> (staging logs/phase_err_<context>)
# Usage       : gmake check_validate   (or: sh validate/compile-fail/run.sh, from the cawk root)
# Note        : every file lives in a mktemp -d directory ; also run with busybox sh as the make shell when
#               busybox is installed (explicit skipped message otherwise) ; the permission cases are skipped for root
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/compile-fail ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
pass=0
fail=0
CTXS="run repo run_cfcase"
keep=
for c in $CTXS; do [ -d "logs/phase_err_$c" ] && keep="$keep $c"; done
PATH_SAVE=$PATH

cleanup() {
	PATH=$PATH_SAVE
	for c in $CTXS; do
		rm -f "logs/phase_err_$c/compile.err" "logs/phase_err_$c/script.err" "logs/phase_err_$c/checkdiff.err" "logs/phase_err_$c/censor.err"
		case " $keep " in *" $c "*) ;; *) rmdir "logs/phase_err_$c" 2> /dev/null ;; esac
	done
	chmod -R u+w "$W" 2> /dev/null
	rm -rf "$W"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

ok() { pass=$((pass+1)); echo "cawk compile-fail case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk compile-fail case NOK  : $1"; }

# number of non empty lines of a file (0 when it does not exist)
lines() { c=$(grep -vc '^[[:space:]]*$' "$1" 2> /dev/null); echo "${c:-0}"; }

# $1 = shell argument (empty or SHELL=busybox sh, one make argument), the rest = make arguments ; output in $out, status in $rc
mk() {
	sa=$1; shift
	if [ -n "$sa" ]; then out=$(gmake "$sa" "$@" 2>&1); rc=$?; else out=$(gmake "$@" 2>&1); rc=$?; fi
}

# $1 = label, $2 = shell argument, $3 = kind, $4 = context
run_case() {
	label=$1; shellarg=$2; kind=$3; ctx=$4
	err="logs/phase_err_$ctx/compile.err"
	t="$W/$kind.$label.$ctx.gawk"
	name="$label $kind $ctx"
	shim=no
	case "$kind" in
	empty)   src="$t.template"; valid() { printf '#!/bin/sh\necho ok\n' > "$src"; }; broken() { : > "$src"; }; msg='failed to compile' ;;
	syntax)  src="$t.template"; valid() { printf '#!/bin/sh\necho ok\n' > "$src"; }; broken() { printf '#!/bin/sh\nBEGIN { }}}\n' > "$src"; }; msg='compile check failed' ;;
	m4err)   src="$t.m4"; valid() { printf '#!/bin/sh\necho ok\n' > "$src"; }; broken() { printf '\nm4_undefined(`unterminated\n' >> "$src"; }; msg='failed to compile' ;;
	typo)    src="$t.m4"; valid() { printf '#!/bin/sh\necho ok\n' > "$src"; }; broken() { printf '#!/bin/sh\nBEGIN { m4_cawk_parse_blok("x") }\n' > "$src"; }; msg='compile check failed' ;;
	psirt)   src="$t.include.m4"; valid() { cp tests/repo/tests.cisco-ios.psirt/CVEyyy_xxxm4_psirt.cisco-ios.gawk.include.m4 "$src"; }; broken() { printf '\nm4_undefined(`unterminated\n' >> "$src"; }; msg='failed to compile' ;;
	sedpart) src="$t.template"; valid() { printf '#!/bin/sh\necho ok\n' > "$src"; }; broken() { printf '#!/bin/sh\necho changed\n' > "$src"; }; msg='compile check failed'; shim=yes ;;
	esac
	valid
	mk "$shellarg" CAWK_CONTEXT="$ctx" "$t"
	if [ $rc -eq 0 ] && [ -x "$t" ]; then ok "$name: valid source builds"; else nok "$name: valid source does not build (rc=$rc): $out"; rm -f "$err"; return; fi
	# the previous .gawk is old, the broken source is newer: make must rebuild it
	broken
	touch -t 200001010000 "$t"
	if [ $shim = yes ]; then PATH="$W/shim:$PATH"; fi
	mk "$shellarg" CAWK_CONTEXT="$ctx" "$t"
	PATH=$PATH_SAVE
	[ $rc -eq 0 ] && ok "$name: broken source exits 0 (the procedure goes on)" || nok "$name: broken source exits $rc: $out"
	echo "$out" | grep -q "^cawk error: $msg" && ok "$name: explicit message: $msg" || nok "$name: no explicit message ($msg): $out"
	[ ! -e "$t" ] && ok "$name: the target is removed (never a stale test)" || nok "$name: the previous target is still there"
	[ "$(lines "$err")" -eq 1 ] && ok "$name: one line in $err" || nok "$name: $(lines "$err") line(s) in $err"
	# second run: the target is still out of date, the same error is not counted twice
	if [ $shim = yes ]; then PATH="$W/shim:$PATH"; fi
	mk "$shellarg" CAWK_CONTEXT="$ctx" "$t"
	PATH=$PATH_SAVE
	[ $rc -eq 0 ] && [ "$(lines "$err")" -eq 1 ] && ok "$name: second run, still one line (exit 0)" || nok "$name: second run rc=$rc, $(lines "$err") line(s) in $err"
	# the source is fixed: the target is built again
	valid
	mk "$shellarg" CAWK_CONTEXT="$ctx" "$t"
	[ $rc -eq 0 ] && [ -x "$t" ] && ok "$name: fixed source builds again" || nok "$name: fixed source does not build (rc=$rc): $out"
	rm -f "$err"
}

# a sed that writes its first three lines then fails when it runs a script file (sed -f, the compile rules): a partial file ;
# every other call (option checks of the Makefile, messages) goes to the real sed
mkdir "$W/shim"
real_sed=$(command -v sed)
printf '#!/bin/sh\ncase "$1" in -f) %s "$@" | head -n 3; exit 1 ;; esac\nexec %s "$@"\n' "$real_sed" "$real_sed" > "$W/shim/sed"
chmod 755 "$W/shim/sed"

for ctx in $CTXS; do
	for kind in empty syntax m4err typo psirt sedpart; do
		run_case default "" "$kind" "$ctx"
	done
done

if command -v busybox > /dev/null 2>&1; then
	# busybox sh runs sed as an internal applet: a sed shim in the PATH is never called, the sedpart case does not apply
	for kind in empty syntax m4err typo psirt; do
		run_case busybox "SHELL=busybox sh" "$kind" run
	done
	echo "cawk compile-fail busybox sedpart case skipped, busybox sh runs sed as an applet (no PATH shim) ----"
else
	echo "cawk compile-fail busybox cases skipped, busybox is not installed ----"
fi

# %.script: a copy that fails (directory not writable) goes to script.err, not to compile.err, exit status 0 ; root ignores the permissions
if [ "$(id -u)" -eq 0 ]; then
	echo "cawk compile-fail script and checkdiff cases skipped, root ignores the directory permissions ----"
else
	for ctx in $CTXS; do
		d="$W/ro.$ctx"; mkdir "$d"; s="$d/x.script"
		printf '#!/bin/sh\nexit 0\n' > "$s.sh"
		mk "" CAWK_CONTEXT="$ctx" "$s"
		[ $rc -eq 0 ] && [ -x "$s" ] && ok "script $ctx: valid source builds" || nok "script $ctx: valid source does not build (rc=$rc): $out"
		printf '#!/bin/sh\nexit 1\n' > "$s.sh"
		chmod a-w "$d"
		mk "" CAWK_CONTEXT="$ctx" "$s"
		rc1=$rc; out1=$out
		mk "" CAWK_CONTEXT="$ctx" "$s"
		chmod u+w "$d"
		[ $rc1 -eq 0 ] && [ $rc -eq 0 ] && ok "script $ctx: failed copy exits 0 (twice)" || nok "script $ctx: failed copy exits $rc1 then $rc: $out1"
		echo "$out1" | grep -q "^cawk error: cannot build $s from $s.sh" && ok "script $ctx: explicit message" || nok "script $ctx: no explicit message: $out1"
		[ "$(lines "logs/phase_err_$ctx/script.err")" -eq 1 ] && ok "script $ctx: one line in script.err (also at the second run)" || nok "script $ctx: $(lines "logs/phase_err_$ctx/script.err") line(s) in script.err"
		[ "$(lines "logs/phase_err_$ctx/compile.err")" -eq 0 ] && ok "script $ctx: nothing in compile.err" || nok "script $ctx: the script error is in compile.err"
		rm -f "logs/phase_err_$ctx/script.err"
	done
	# checkdiff/scripts/% only exists for that relative path: a minimal clone of the build system in the temporary directory
	C="$W/clone"
	mkdir -p "$C/checkdiff/scripts" "$C/common"
	cp Makefile "$C/" && cp -R support m4 "$C/"
	printf '#!/bin/sh\nexit 0\n' > "$C/checkdiff/scripts/zz.sh"
	( cd "$C" && gmake checkdiff/scripts/zz > "$W/cd.log" 2>&1 ) && [ -x "$C/checkdiff/scripts/zz" ] && ok "checkdiff: valid source builds" || nok "checkdiff: valid source does not build: $(cat "$W/cd.log")"
	printf '#!/bin/sh\nexit 1\n' > "$C/checkdiff/scripts/zz.sh"
	chmod a-w "$C/checkdiff/scripts"
	( cd "$C" && gmake checkdiff/scripts/zz > "$W/cd.log" 2>&1; echo $? > "$W/cd.rc"; gmake checkdiff/scripts/zz > "$W/cd2.log" 2>&1 )
	chmod u+w "$C/checkdiff/scripts"
	[ "$(cat "$W/cd.rc")" -eq 0 ] && ok "checkdiff: failed copy exits 0" || nok "checkdiff: failed copy exits $(cat "$W/cd.rc")"
	grep -q "^cawk error: cannot build checkdiff/scripts/zz from checkdiff/scripts/zz.sh" "$W/cd.log" && ok "checkdiff: explicit message" || nok "checkdiff: no explicit message: $(cat "$W/cd.log")"
	[ "$(lines "$C/logs/phase_err_run/checkdiff.err")" -eq 1 ] && ok "checkdiff: one line in checkdiff.err (also at the second run)" || nok "checkdiff: $(lines "$C/logs/phase_err_run/checkdiff.err") line(s) in checkdiff.err"
fi

# %: %.m4 (censor_regex): the one compile rule that stops the procedure: exit status not 0, censor.err, summary printed before the stop
for ctx in $CTXS; do
	m="$W/cr.$ctx"
	printf 'define(`X'"'"',`1'"'"')dnl\nX\n' > "$m.m4"
	mk "" CAWK_CONTEXT="$ctx" "$m"
	[ $rc -eq 0 ] && [ -s "$m" ] && ok "censor $ctx: valid source builds" || nok "censor $ctx: valid source does not build (rc=$rc): $out"
	printf '\nm4_undefined(`unterminated\n' >> "$m.m4"
	touch -t 200001010000 "$m"
	mk "" CAWK_CONTEXT="$ctx" "$m"
	[ $rc -ne 0 ] && ok "censor $ctx: broken source stops (rc=$rc)" || nok "censor $ctx: broken source exits 0"
	echo "$out" | grep -q "^cawk error: m4 failed for $m.m4" && ok "censor $ctx: explicit message" || nok "censor $ctx: no explicit message: $out"
	[ "$(lines "logs/phase_err_$ctx/censor.err")" -eq 1 ] && ok "censor $ctx: one line in censor.err" || nok "censor $ctx: $(lines "logs/phase_err_$ctx/censor.err") line(s) in censor.err"
	echo "$out" | grep -q "^cawk err summary    : 1 error line(s) in 1 file(s) ----" && echo "$out" | grep -q "^cawk err file       : logs/phase_err_$ctx/censor.err (1) ----" && ok "censor $ctx: summary printed before the stop" || nok "censor $ctx: no summary: $out"
	[ "$(lines "logs/phase_err_$ctx/compile.err")" -eq 0 ] && ok "censor $ctx: nothing in compile.err" || nok "censor $ctx: the censor error is in compile.err"
	rm -f "logs/phase_err_$ctx/censor.err"
done

echo "cawk compile-fail: $pass pass, $fail NOK ----"
[ $fail -eq 0 ]
