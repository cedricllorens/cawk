# gitcheck_rm_target.awk — flag the recipe lines whose rm -f removes the target itself (rm -f $@).
# Allowed: rm -f of pid-tagged temporary files ($@.new.$$$$, $@.tmp.$$$$, ...) removed on failure only.
# The only exception for the target: the macro cawk_drop_target (support/Makefile.support.mk), failure path of a compile rule.
# Usage: gawk -f support/gitcheck_rm_target.awk support/Makefile.support*.mk
{
	# skip comments; strip the $(...) make calls so that $(basename $@) is not mistaken for $@
	if ($0 ~ /^[ \t]*#/) next
	l = $0
	gsub(/\$\([^)]*\)/, "", l)
	if (l !~ /rm -f /) next
	# inspect every rm -f argument list of the line (up to the next ; & |)
	n = split(l, seg, /rm -f /)
	for (i = 2; i <= n; i++) {
		s = seg[i]
		sub(/[;&|].*/, "", s)
		m = split(s, tok, /[ \t]+/)
		for (j = 1; j <= m; j++)
			if (tok[j] == "$@") { print FILENAME ":" FNR ": " $0; next }
	}
}
