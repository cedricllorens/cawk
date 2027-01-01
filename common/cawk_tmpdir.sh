#!/bin/sh
# sourced by validate/*/run.sh from the cawk root before mktemp: temporary files go to tmp/work of the project
# (same value as TMPDIR in support/Makefile.support.vars.mk), never to /tmp, which may be mounted noexec
. common/cawk_color.sh
TMPDIR=$(pwd)/tmp/work
mkdir -p "$TMPDIR" || { cawk_echo "cawk error: cannot create $TMPDIR ----"; exit 1; }
export TMPDIR
