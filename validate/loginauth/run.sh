#!/bin/sh
# non-regression of the loginauth tests (lineaux_loginauth_set, linevty_loginauth_set of cisco-ios, cisco-xe, cisco-cedge), line_loginauth_set of cisco-xr:
# a line aux / vty without <login authentication> is accepted only with aaa new-model, a local username with a secret or
# password, and an aaa authentication login default list using local or local-case without none; <login local> or an
# explicit <login authentication> on the line is accepted too. One fixture per case in validate/loginauth/fixtures/<supplier>/,
# the verdict is given by the file name prefix (pass_ or error_), run through gmake check_confs (nothing written outside mktemp -d)
[ -f Makefile ] && [ -d support ] || { echo "cawk error: run this script from the cawk root ----"; exit 1; }
fail=0
nok() { echo "cawk error: validate/loginauth: $1 ----"; fail=1; }
. common/cawk_tmpdir.sh
X=$(mktemp -d) || { echo "cawk error: validate/loginauth: mktemp -d failed ----"; exit 1; }
trap 'rm -rf "$X"' EXIT
FIX=validate/loginauth/fixtures

for sup in cisco-ios cisco-xe cisco-cedge cisco-xr; do
	[ -d "$FIX/$sup" ] || { nok "missing fixtures directory $FIX/$sup"; continue; }
	case $sup in
		cisco-cedge) tests="linevty_loginauth_set.$sup.gawk" ;;
		cisco-xr) tests="line_loginauth_set.$sup.gawk" ;;
		*) tests="lineaux_loginauth_set.$sup.gawk linevty_loginauth_set.$sup.gawk" ;;
	esac
	nfix=$(find "$FIX/$sup" -maxdepth 1 -type f | wc -l)
	[ "$nfix" -gt 0 ] || { nok "no fixture in $FIX/$sup"; continue; }
	out=$(gmake --no-print-directory check_confs confs="$FIX/$sup" supplier=$sup SECRETSCAN=no out="$X/$sup.csv" 2>&1) \
		|| { nok "check_confs failed for $sup: $out"; continue; }
	# one line per case and test: <case> <test> <status>, error_line of the pass row is 0
	awk -F';' '$2 ~ /^line(aux|vty)?_loginauth_set\./ { n = split($1, p, "/"); print p[n], $2, $NF }' "$X/$sup.csv" \
		| LC_ALL=C sort -u > "$X/$sup.got"
	for t in $tests; do
		for f in "$FIX/$sup"/*; do
			c=$(basename "$f")
			case $c in
				pass_*) want=pass ;;
				error_*) want=error ;;
				*) nok "$sup/$c: file name must start with pass_ or error_"; continue ;;
			esac
			n=$(grep -c "^$c $t " "$X/$sup.got")
			[ "$n" -ge 1 ] || { nok "$sup/$c: no result for $t"; continue; }
			grep "^$c $t " "$X/$sup.got" | grep -qv " $want\$" && nok "$sup/$c: $t expected only $want, got: $(grep "^$c $t " "$X/$sup.got" | tr '\n' ' ')"
		done
	done
done

[ "$fail" = 0 ] && echo "cawk validate/loginauth done ----"
exit $fail
