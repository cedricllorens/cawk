#!/bin/sh
# cawk is subject to a MIT open-source licence
# purpose : the one place of the color of the messages of the shell scripts and recipes, sourced (. common/cawk_color.sh), run from the cawk root directory
# rule    : color only when stdout is a terminal (a redirection to a file, a pipe or $(...) is never colored), NO_COLOR set or TERM=dumb: never
#           a line `cawk ... start|done ----` or `cawk ... start|done: <detail> ----` is green
# usage   : cawk_echo "cawk error: <message> ----" ; cawk_echo "cawk warning: <message> ----" >&2 ; any other text is echoed unchanged

# takes   : nothing (tests the stdout of the caller, so a redirection of the call is followed)
# gives   : exit status 0 when a color may be written
cawk_color_ok() {
	[ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-}" != dumb ]
}

# takes   : the arguments of echo
# gives   : echo of the arguments, in red for a line starting with cawk error:, in orange for cawk warning:, in green for a start / done line, when cawk_color_ok
cawk_echo() {
	case "$1" in
	cawk\ error:*) cawk_c='[31m' ;;
	cawk\ warning:*) cawk_c='[38;5;208m' ;;
	cawk\ *\ start\ ----|cawk\ *\ done\ ----|cawk\ *\ start:\ *\ ----|cawk\ *\ done:\ *\ ----) cawk_c='[32m' ;;
	*) echo "$@"; return ;;
	esac
	if cawk_color_ok; then
		cawk_esc=$(printf '\033')
		echo "${cawk_esc}${cawk_c}$*${cawk_esc}[0m"
	else
		echo "$@"
	fi
}

# takes   : a level (error, warning, anything else = none) then the arguments of echo
# gives   : echo of the arguments, in red (error) or orange (warning) when cawk_color_ok, for a line that does not start with cawk error:/cawk warning:
cawk_echo_level() {
	cawk_lvl=$1
	shift
	case "$cawk_lvl" in
	error) cawk_c='[31m' ;;
	warning) cawk_c='[38;5;208m' ;;
	*) echo "$@"; return ;;
	esac
	if cawk_color_ok; then
		cawk_esc=$(printf '\033')
		echo "${cawk_esc}${cawk_c}$*${cawk_esc}[0m"
	else
		echo "$@"
	fi
}

# takes   : files (or stdin), lines starting with cawk error: or cawk warning: read back from a file
# gives   : cat of them, those lines colored when cawk_color_ok (the file itself stays plain)
cawk_cat() {
	if cawk_color_ok; then
		cawk_esc=$(printf '\033')
		sed -e "s/^cawk error:.*/${cawk_esc}[31m&${cawk_esc}[0m/" -e "s/^cawk warning:.*/${cawk_esc}[38;5;208m&${cawk_esc}[0m/" "$@"
	else
		cat "$@"
	fi
}
