#!/bin/sh
# color of the cawk messages, only on a terminal (common/cawk_color.sh, plain echo when it is not found)
if [ -f common/cawk_color.sh ]; then . common/cawk_color.sh; else cawk_echo() { echo "$@"; }; cawk_echo_level() { shift; echo "$@"; }; fi

# ---------------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
#
# cawk system code: gmake view_err_repo / view_err_run, the cawk error:
# and cawk warning: lines of the .err of a context, read back (nothing is
# written nor cleaned), counted by common/err_summary.sh
#
# usage: sh common/view_err.sh NAME VERBOSE FILE...
# NAME: label of the context (repo, run, run_<audit>)
# VERBOSE: yes = the lines of every file after the summary, no = the summary only
# FILE: a .err file, a missing or empty file is ignored; run from the cawk root
# gives: the summary of err_summary.sh then the lines, or one line saying there is none; always exit 0
# ---------------------------------------------------------------------

name=$1
verbose=$2
shift 2

# the stderr of a third-party tool (<flow>_tool.<name>.err: tar, scp, rsync) is not a cawk message: the flow .err says when the tool failed and names that file
for f in "$@"; do
	case "${f##*/}" in
	*_tool.*) ;;
	*) set -- "$@" "$f" ;;
	esac
	shift
done

# sets ne, nw: the error and warning lines of all the files
set -- $(sh common/err_summary.sh --count "$@") "$@"
ne=$1
nw=$2
shift 3

if [ $((ne + nw)) -eq 0 ]; then
	echo "cawk view_err_$name: no error line, no warning line ----"
	exit 0
fi

sh common/err_summary.sh "$@"
[ "$verbose" = yes ] || exit 0

for f in "$@"; do
	[ -s "$f" ] || continue
	grep -q '[^[:space:]]' "$f" || continue
	echo "---- $f"
	while IFS= read -r l; do
		[ -n "$(printf '%s' "$l" | tr -d '[:space:]')" ] || continue
		case "$l" in
		"cawk warning:"*) cawk_echo_level warning "$l" ;;
		*) cawk_echo_level error "$l" ;;
		esac
	done < "$f"
done
exit 0
