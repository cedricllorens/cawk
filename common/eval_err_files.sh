#!/bin/sh
# color of the cawk messages, only on a terminal (common/cawk_color.sh, plain echo when it is not found)
if [ -f common/cawk_color.sh ]; then . common/cawk_color.sh; else cawk_echo() { echo "$@"; }; fi

# ---------------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
#
# cawk system code: the .err an assessment (check_repo, check_run) writes
# in logs/<context>, without the .err of the flows (<flow>.<audit>.err,
# flow names in FLOW_ERR_NAMES, exported by the Makefile): those are
# neither counted nor purged by an assessment, every flow resets its own
#
# usage: sh common/eval_err_files.sh DIR            prints the files, sorted, one per line
#        sh common/eval_err_files.sh --delete DIR   removes them (DIR only, not its subdirectories)
# DIR: the logs directory of a context (logs/repo, logs/run, logs/run_<audit>); a missing DIR gives nothing
# gives: exit 0, or exit 1 with a cawk error when DIR is missing from the arguments
# ---------------------------------------------------------------------

mode=list
if [ "$1" = "--delete" ]; then
	mode=delete
	shift
fi

if [ -z "$1" ]; then
	cawk_echo "cawk error: eval_err_files.sh needs the logs directory of a context ----"
	exit 1
fi
dir=$1
[ -d "$dir" ] || exit 0

# the .err of a flow: <flow>.<anything>.err
is_flow() {
	for n in $FLOW_ERR_NAMES; do
		case "$1" in
		"$n".*) return 0 ;;
		esac
	done
	return 1
}

if [ "$mode" = delete ]; then
	find "$dir" -maxdepth 1 -type f -name '*.err' | while IFS= read -r f; do
		is_flow "${f##*/}" || rm -f "$f"
	done
	exit 0
fi

find "$dir" -type f -name '*.err' | sort | while IFS= read -r f; do
	is_flow "${f##*/}" || echo "$f"
done
exit 0
