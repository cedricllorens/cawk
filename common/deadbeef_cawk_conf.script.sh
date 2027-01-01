#!/bin/sh

# ---------------------------------------------------------------------
# cawk is subject to an MIT open-source license
# Please refer to the MIT license file for further information
#
# This script detects the configurations not modified for at least
# threshold_days days (DEADBEEF_THRESHOLD_DAYS, 30 by default)
# Such a configuration is called a deadbeef configuration
# It is copied as is to common/deadbeef_cawk_conf.script (no sed substitution)
#
# Usage: deadbeef_cawk_conf.script threshold_days conf_file [conf_file ...]
# ---------------------------------------------------------------------

# Check if at least two arguments are passed
[ $# -lt 2 ] && exit 1

# First argument is the threshold in days
THRESHOLD_DAYS=$1
shift  # Remove first argument, leaving only files

# Iterate over each remaining argument (files)
for file in "$@"; do
  # Check if the file exists
  [ ! -e "$file" ] && continue

  # If the file is a symbolic link, get the real target
  if [ -L "$file" ]; then
    real_file=$(readlink -f "$file")
  else
    real_file="$file"
  fi

  # Retrieve the modification date of the real file
  file_mod_date=$(stat -c %Y "$real_file")
  current_date=$(date +%s)

  # Calculate the difference in days
  if [ $(( (current_date - file_mod_date) / 86400 )) -ge $THRESHOLD_DAYS ]; then
    file_date=$(date -d @"$file_mod_date" "+%m/%Y")
    echo "$file;cawk_deadbeef_internal_test;configuration older than $THRESHOLD_DAYS days ($file_date);;info;warning"
  fi
done



