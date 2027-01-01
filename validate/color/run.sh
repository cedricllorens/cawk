#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of the color of the cawk messages: a cawk error in red and a cawk warning in orange on a
#               terminal, never a color code in a file, a pipe or a $(...), NO_COLOR and TERM=dumb honored; the three
#               emitters (ECHO of the recipes, common/cawk_color.sh, common/cawk_color.gawk.template) and a scan that no
#               message of the recipes and scripts bypasses them
# Usage       : gmake check_validate   (or: sh validate/color/run.sh, from the cawk root)
# Note        : the terminal cases need `script` (util-linux), skipped with a message when it is missing (Alpine); no audit,
#               nothing written in the cawk tree
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/color ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
trap 'exit 2' INT TERM
pass=0
fail=0
ESC=$(printf '\033')
RED="${ESC}[31m"
ORANGE="${ESC}[38;5;208m"

ok() { pass=$((pass+1)); echo "cawk color case pass : $1"; }
nok() { fail=$((fail+1)); echo "cawk color case NOK  : $1"; }
# t "label" command...: the command exits 0
t() { l=$1; shift; "$@" > /dev/null 2>&1 && ok "$l" || nok "$l"; }
# fixed strings: the color codes hold [ and ; (a regex would misread them)
has() { grep -Fxq -- "$1" "$2"; }
hasp() { grep -Fq -- "$1" "$2"; }
# term "command": runs the command on a pseudo terminal, the output in $W/tty.out (carriage returns removed)
term() {
	script -qec "$1" /dev/null > "$W/tty.raw" 2>&1
	tr -d '\r' < "$W/tty.raw" > "$W/tty.out"
}

# 1 off a terminal: no color code, whatever the redirection
gmake clean_logs_repo > "$W/p.out" 2>&1
has 'cawk error: FORCE=yes must be set to run clean_logs_repo ----' "$W/p.out" && ok "pipe or file: the error is plain" || nok "pipe or file: the error is not plain"
t "pipe or file: no color code" sh -c "! grep -q '$ESC' '$W/p.out'"

# 2 the emitters, off a terminal
sh common/cawk_echo.sh "cawk error: x ----" > "$W/e.out" 2>&1
t "common/cawk_echo.sh off a terminal: plain" test "$(cat "$W/e.out")" = "cawk error: x ----"
out=$(MAKE_TERMOUT=x gawk -i common/cawk_color.gawk.template 'BEGIN { print cawk_paint("cawk error: x ----", 1) }')
t "cawk_paint off a terminal (MAKE_TERMOUT set): plain" test "$out" = "cawk error: x ----"

printf 'cawk warning: w ----\n' > "$W/w0.err"
sh common/err_summary.sh "$W/w0.err" > "$W/s0.out" 2>&1
t "err summary off a terminal: plain" sh -c "! grep -q '$ESC' '$W/s0.out' && grep -q 'cawk err file' '$W/s0.out'"

# 3 the scan: no message of the recipes and scripts bypasses the three emitters
scan=$(for f in support/*.mk support/*.sh common/*.template common/*.sh system/cawk_check_system checkdiff/scripts/*.sh checkdiff/track/scripts/*.sh database/collectors/*.sh database/scripts/*.sh roles/cawk_perm; do
	case "$f" in
	*.orig | common/cawk_color.* | common/cawk_echo.sh) continue ;;
	# awk fail() writes the lines in a file, shown by cawk_cat; the 3 warnings are written in a file, shown by cawk_echo
	common/check_database.script.sh | checkdiff/track/scripts/explain_diff.sh) continue ;;
	esac
	grep -nE '(^|[^$A-Za-z_(.])echo +"cawk (error|warning):|printf +["'"'"']cawk (error|warning):|print +"cawk (error|warning):' "$f" | grep -vE '^[0-9]+:[[:space:]]*#' | sed "s|^|$f:|"
done)
[ -z "$scan" ] && ok "scan: every message goes through \$(ECHO), cawk_echo or cawk_paint" || nok "scan: a message bypasses the color emitters: $scan"
grep -q 'cawk_cat' common/check_database.script.sh && ok "scan: check_database shows its error file through cawk_cat" || nok "scan: check_database does not use cawk_cat"

# 3b the start / done lines of the recipes and scripts follow one format: ... start|done ----  or  ... start|done: <detail> ----
bad=$(grep -nE '(ECHO(_INFO)?\)|cawk_echo|echo) +"cawk [^"]*[ _](start|started|done|completed)([^A-Za-z_"][^"]*)?"' Makefile support/*.mk support/*.sh common/*.sh system/cawk_check_system checkdiff/scripts/*.sh |
	grep -vE '"cawk (error|warning|validate[ /][a-z_-]+ skipped)' |
	grep -vE '"cawk [^"]* (start|done)( ----|: [^"]* ----)"')
[ -z "$bad" ] && ok "scan: every start / done message follows the format" || nok "scan: start / done message out of format: $bad"

# 4 on a terminal
if ! command -v script > /dev/null 2>&1; then
	echo "cawk color skipped ---- script (util-linux) not found, the terminal cases are not run"
else
	term "gmake clean_logs_repo"
	has "${RED}cawk error: FORCE=yes must be set to run clean_logs_repo ----${ESC}[0m" "$W/tty.out" && ok "terminal: a recipe error is red" || nok "terminal: a recipe error is not red"

	term "sh common/cawk_echo.sh 'cawk warning: w ----'"
	has "${ORANGE}cawk warning: w ----${ESC}[0m" "$W/tty.out" && ok "terminal: a warning is orange" || nok "terminal: a warning is not orange"

	GREEN="${ESC}[32m"
	for m in 'cawk x start ----' 'cawk x audit=a done ----' 'cawk x done: 2 file(s) ----' 'cawk x start: y ----'; do
		term "sh common/cawk_echo.sh '$m'"
		has "${GREEN}${m}${ESC}[0m" "$W/tty.out" && ok "terminal: green: $m" || nok "terminal: not green: $m"
	done
	term "sh common/cawk_echo.sh 'cawk x done ----' > $W/d.out"
	t "terminal, done line in a file: no color code" sh -c "! grep -q '$ESC' '$W/d.out'"
	term "NO_COLOR=1 sh common/cawk_echo.sh 'cawk x done ----'"
	t "terminal, NO_COLOR set: done line plain" sh -c "! grep -q '$ESC' '$W/tty.out'"
	term "TERM=dumb sh common/cawk_echo.sh 'cawk x done ----'"
	t "terminal, TERM=dumb: done line plain" sh -c "! grep -q '$ESC' '$W/tty.out'"
	if command -v busybox > /dev/null 2>&1; then
		term "busybox sh common/cawk_echo.sh 'cawk x done ----'"
		has "${GREEN}cawk x done ----${ESC}[0m" "$W/tty.out" && ok "terminal, busybox sh: a done line is green" || nok "terminal, busybox sh: a done line is not green"
	fi

	term "sh common/cawk_echo.sh 'cawk x skipped ----'"
	[ "$(cat "$W/tty.out")" = "cawk x skipped ----" ] && ok "terminal: any other line is unchanged" || nok "terminal: any other line is changed"

	term "gmake clean_logs_repo > $W/f.out 2>&1"
	t "terminal, output in a file: no color code" sh -c "! grep -q '$ESC' '$W/f.out'"

	term "gmake clean_logs_repo 2>&1 | cat"
	t "terminal, output in a pipe: no color code" sh -c "! grep -q '$ESC' '$W/tty.out'"

	term "gmake clean_logs_repo 2> $W/f.err"
	t "terminal, stderr in a file: no color code in the file" sh -c "! grep -q '$ESC' '$W/f.err'"

	term "NO_COLOR=1 gmake clean_logs_repo"
	t "terminal, NO_COLOR set: no color code" sh -c "! grep -q '$ESC' '$W/tty.out'"

	term "TERM=dumb gmake clean_logs_repo"
	t "terminal, TERM=dumb: no color code" sh -c "! grep -q '$ESC' '$W/tty.out'"

	term "sh support/audit_status.sh"
	hasp "${RED}cawk error: audit= must be set" "$W/tty.out" && ok "terminal: a script (support/audit_status.sh) error is red" || nok "terminal: a script error is not red"

	term "MAKE_TERMOUT=x gawk -i common/cawk_color.gawk.template 'BEGIN { print cawk_paint(\"cawk error: g ----\", 1); print cawk_paint(\"cawk warning: g ----\", 2) }'"
	has "${RED}cawk error: g ----${ESC}[0m" "$W/tty.out" && has "${ORANGE}cawk warning: g ----${ESC}[0m" "$W/tty.out" && ok "terminal: cawk_paint colors a gawk error and warning" || nok "terminal: cawk_paint does not color"

	term "MAKE_TERMOUT=x gawk -i common/cawk_color.gawk.template 'BEGIN { print cawk_paint(\"cawk error: g ----\", 1) }' > $W/g.out"
	t "terminal, gawk stdout in a file: no color code" sh -c "! grep -q '$ESC' '$W/g.out'"

	printf 'cawk error: e1 ----\ncawk warning: w1 ----\nplain\n' > "$W/cat.in"
	term ". common/cawk_color.sh; cawk_cat $W/cat.in"
	has "${RED}cawk error: e1 ----${ESC}[0m" "$W/tty.out" && has "${ORANGE}cawk warning: w1 ----${ESC}[0m" "$W/tty.out" && has 'plain' "$W/tty.out" && ok "terminal: cawk_cat colors the lines read back from a file" || nok "terminal: cawk_cat"

	# cawk err summary / cawk err file lines: red when they count an error, orange when only warnings
	printf 'cawk warning: w1 ----\ncawk warning: w2 ----\n' > "$W/w.err"
	printf 'cawk error: e1 ----\ncawk warning: w1 ----\n' > "$W/ew.err"
	printf 'raw error\n' > "$W/e.err"
	term "sh common/err_summary.sh $W/w.err"
	has "${ORANGE}cawk err summary    : 0 error line(s), 2 warning line(s) in 1 file(s) ----${ESC}[0m" "$W/tty.out" && has "${ORANGE}cawk err file       : $W/w.err (0 error, 2 warning) ----${ESC}[0m" "$W/tty.out" && ok "terminal: err summary and err file with warnings only are orange" || nok "terminal: err summary / err file with warnings only are not orange"
	term "sh common/err_summary.sh $W/w.err $W/ew.err"
	has "${RED}cawk err summary    : 1 error line(s), 3 warning line(s) in 2 file(s) ----${ESC}[0m" "$W/tty.out" && has "${ORANGE}cawk err file       : $W/w.err (0 error, 2 warning) ----${ESC}[0m" "$W/tty.out" && has "${RED}cawk err file       : $W/ew.err (1 error, 1 warning) ----${ESC}[0m" "$W/tty.out" && ok "terminal: err file red with an error and a warning, orange with warnings only, summary red" || nok "terminal: err file / summary levels with errors and warnings"
	term "sh common/err_summary.sh $W/e.err"
	has "${RED}cawk err summary    : 1 error line(s) in 1 file(s) ----${ESC}[0m" "$W/tty.out" && has "${RED}cawk err file       : $W/e.err (1) ----${ESC}[0m" "$W/tty.out" && ok "terminal: err summary and err file with errors only are red" || nok "terminal: err summary / err file with errors only are not red"
	term "sh common/err_summary.sh $W/ew.err > $W/s.out"
	t "terminal, err summary in a file: no color code" sh -c "! grep -q '$ESC' '$W/s.out'"
	term "NO_COLOR=1 sh common/err_summary.sh $W/ew.err"
	t "terminal, NO_COLOR set: no color code in err summary" sh -c "! grep -q '$ESC' '$W/tty.out'"
	term "TERM=dumb sh common/err_summary.sh $W/ew.err"
	t "terminal, TERM=dumb: no color code in err summary" sh -c "! grep -q '$ESC' '$W/tty.out'"

	if command -v busybox > /dev/null 2>&1; then
		term "busybox sh common/cawk_echo.sh 'cawk error: b ----'"
		has "${RED}cawk error: b ----${ESC}[0m" "$W/tty.out" && ok "terminal, busybox sh: a cawk error is red" || nok "terminal, busybox sh: a cawk error is not red"
	else
		echo "cawk color skipped ---- busybox not found, the busybox case is not run"
	fi
fi

echo "cawk validate/color : $pass pass, $fail NOK ----"
[ $fail -eq 0 ] || { echo "cawk error: validate/color failed ----"; exit 1; }
