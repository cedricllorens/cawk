#!/bin/sh
# cawk is subject to a MIT open-source licence
# purpose : echo of the recipes: a cawk error is shown in red and a cawk warning in orange and a cawk start / done line in green when stdout is a terminal
# takes   : the arguments of echo
# gives   : the output of echo, colored only for a cawk error, warning, start or done line on a terminal
. "$(dirname "$0")/cawk_color.sh" || { echo "cawk error: cawk_color.sh not found next to $0 ----"; exit 1; }
cawk_echo "$@"
