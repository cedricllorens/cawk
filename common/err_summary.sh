#!/bin/sh
# color of the cawk messages, only on a terminal (common/cawk_color.sh, plain echo when it is not found)
if [ -f common/cawk_color.sh ]; then . common/cawk_color.sh; else cawk_echo() { echo "$@"; }; cawk_echo_level() { shift; echo "$@"; }; fi

# ---------------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
#
# cawk system code: the one place where the lines of the .err files are
# counted (golden rule "errors and warnings in the .err")
#
# convention of every .err: a line starting with `cawk warning:` is a
# warning, any other non empty line is an error (raw, or with the
# error prefix)
#
# usage: sh common/err_summary.sh FILE...          the end-of-procedure summary
#        sh common/err_summary.sh --count FILE...  prints "<errors> <warnings> <files>"
# FILE: a .err file, a missing or empty file is ignored; run from the
# cawk root (Makefile macros cawk_err_summary and cawk_err_count)
# gives: the summary lines (nothing when there is no line), always exit 0
# ---------------------------------------------------------------------

mode=summary
if [ "$1" = "--count" ]; then
	mode=count
	shift
fi

# sets fe (error lines) and fw (warning lines) of the file $1
count_file() {
	fw=$(grep -c '^cawk warning:' "$1" 2>/dev/null || true)
	fe=$(grep -vc '^[[:space:]]*$' "$1" 2>/dev/null || true)
	fw=${fw:-0}
	fe=$(( ${fe:-0} - fw ))
}

ne=0
nw=0
nf=0
for f in "$@"; do
	[ -s "$f" ] || continue
	count_file "$f"
	[ $((fe + fw)) -gt 0 ] || continue
	ne=$((ne + fe))
	nw=$((nw + fw))
	nf=$((nf + 1))
done

if [ "$mode" = count ]; then
	echo "$ne $nw $nf"
	exit 0
fi

[ $((ne + nw)) -gt 0 ] || exit 0

# level of a line: red when it counts an error, orange when it counts only warnings
level_of() {
	if [ "$1" -gt 0 ]; then echo error; elif [ "$2" -gt 0 ]; then echo warning; else echo none; fi
}

if [ "$nw" -gt 0 ]; then
	cawk_echo_level "$(level_of "$ne" "$nw")" "cawk err summary    : $ne error line(s), $nw warning line(s) in $nf file(s) ----"
else
	cawk_echo_level "$(level_of "$ne" "$nw")" "cawk err summary    : $ne error line(s) in $nf file(s) ----"
fi
for f in "$@"; do
	[ -s "$f" ] || continue
	count_file "$f"
	[ $((fe + fw)) -gt 0 ] || continue
	if [ "$nw" -gt 0 ]; then
		cawk_echo_level "$(level_of "$fe" "$fw")" "cawk err file       : $f ($fe error, $fw warning) ----"
	else
		cawk_echo_level "$(level_of "$fe" "$fw")" "cawk err file       : $f ($fe) ----"
	fi
done
exit 0
