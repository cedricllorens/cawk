#!/bin/sh
# color of the cawk messages, only on a terminal (common/cawk_color.sh, plain echo when it is not found)
if [ -f common/cawk_color.sh ]; then . common/cawk_color.sh; else cawk_echo() { echo "$@"; }; fi

# ---------------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
#
# this script is launched when the preaudit_run audit=AUDIT_NAME target is
# called, before the audit. pre audit tasks can be executed like open a
# helpdesk ticket, check a maintenance window, mount a VPN used by the
# collector, warn a team, etc. a non-zero exit stops preaudit_run.
#
# usage: database_preaudit.script <AUDIT_NAME>
# ---------------------------------------------------------------------

# ---------------------------------------------------------------------
# check section
# ---------------------------------------------------------------------
if [ -z "$1" ]; then
	cawk_echo "cawk error: audit= must be set (usage: gmake preaudit_run audit=<name>) ----"
	exit 1
fi

CONFIG_FILE="database/include/scripts_config.sh"
if [ -f "$CONFIG_FILE" ]; then
    . "$CONFIG_FILE"
else
    cawk_echo "cawk error: configuration file not found: $CONFIG_FILE ----"
    exit 1
fi

# ---------------------------------------------------------------------
# to be updated
# ---------------------------------------------------------------------
# if [ "$1" = "cawk" ]; then
#	tasks to be done
#	exit 0
# fi

# ---------------------------------------------------------------------
# to be updated
# ---------------------------------------------------------------------
# if [ "$1" = "cawk1" ]; then
#	tasks to be done
#	exit 0
# fi

exit 0
