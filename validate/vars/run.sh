#!/bin/sh
# non-regression of the variables: every cawk variable lives in support/Makefile.support.vars.mk and nowhere else,
# is explained by `gmake help vars`, and every option (?=) is described in docs/CAWK_OPTIONS.md
[ -f Makefile ] && [ -d support ] || { echo "cawk error: run this script from the cawk root ----"; exit 1; }
VARS=support/Makefile.support.vars.mk
fail=0
nok() { echo "cawk error: validate/vars: $1 ----"; fail=1; }
[ -f $VARS ] || { nok "$VARS not found"; exit 1; }

# top-level assignments of a makefile (outside define ... endef): "NAME op" one per line
assigns() {
	gawk '
		/^define[ \t]/ { d++; next }
		/^endef/ { if (d > 0) d--; next }
		d > 0 { next }
		/^(export|override)[ \t]+/ { sub(/^(export|override)[ \t]+/, "") }
		/^[A-Za-z_][A-Za-z0-9_]*[ \t]*(::|:|\?|\+)?=/ { n = $0; sub(/[ \t]*(::|:|\?|\+)?=.*/, "", n); op = $0; sub(/^[A-Za-z_][A-Za-z0-9_]*[ \t]*/, "", op); sub(/=.*/, "=", op); print n, op }
	' "$1"
}

# 1 vars.mk is the first include of the Makefile
first=$(sed -n 's/^include //p' Makefile | head -n 1)
[ "$first" = "$VARS" ] || nok "the first include of Makefile is <$first>, expected $VARS"

# 2 no variable assigned elsewhere
for f in Makefile support/Makefile.support*.mk; do
	[ "$f" = "$VARS" ] && continue
	bad=$(assigns "$f" | tr '\n' ',')
	[ -z "$bad" ] || nok "$f assigns variable(s) outside $VARS: $bad"
done

# 3 every variable of vars.mk is explained by gmake help vars (the generated per-supplier ones are in a define, explained as families)
helpvars=$(gmake help vars HELP_NOLOGO=yes 2>&1) || nok "gmake help vars failed"
names=$(assigns $VARS | gawk '{ print $1 }' | sort -u)
[ -n "$names" ] || nok "no variable found in $VARS"
for v in $names; do
	echo "$helpvars" | grep -qE "(^# |[ ,(])$v([ ,)]|\$)" || nok "$v is not explained in gmake help vars (help_vars of support/Makefile.support.help.mk)"
done

# 4 every option (?=) is described in docs/CAWK_OPTIONS.md (RM and GMAKE are commands, not options)
for v in $(assigns $VARS | gawk '$2 == "?=" { print $1 }' | grep -vxE 'RM|GMAKE'); do
	grep -q "\`$v\`" docs/CAWK_OPTIONS.md || nok "option $v is not described in docs/CAWK_OPTIONS.md"
done

# 4b default of every yes/no option: vars.mk, help vars and docs/CAWK_OPTIONS.md say the same
helpvars=$(gmake help vars 2>/dev/null)
for v in $(sed -nE 's/^(export )?([A-Z][A-Z0-9_]*) *\?= *(yes|no)([ \t].*)?$/\2/p' $VARS); do
	d=$(sed -nE "s/^(export )?$v *\?= *(yes|no)([ \t].*)?$/\2/p" $VARS)
	h=$(printf '%s\n' "$helpvars" | sed -nE "s/^# $v \((yes|no)\).*/\1/p" | head -1)
	[ -z "$h" ] || [ "$h" = "$d" ] || nok "$v default is $d in vars.mk but $h in help vars"
	o=$(sed -nE "s/^\| \`$v\` \| [^|]*\| \`(yes|no)\` \|.*/\1/p" docs/CAWK_OPTIONS.md | head -1)
	[ -z "$o" ] || [ "$o" = "$d" ] || nok "$v default is $d in vars.mk but $o in docs/CAWK_OPTIONS.md"
done

# 5 FIND_CONF_SELECT selects regular files and symbolic links
sel=$(sed -n 's/^FIND_CONF_SELECT[ \t]*=[ \t]*//p' $VARS)
case $sel in *"-type f"*"-type l"*) ;; *) nok "FIND_CONF_SELECT is <$sel>, expected files and symbolic links (-type f -o -type l)" ;; esac

# 6 no find on the configurations with -type f alone or ! -type d (backup, git and the dereferenced touch of check are the exceptions)
bad=$(grep -nE 'find .*(CONFIGURATION_|confs)' Makefile support/Makefile.support*.mk support/*.sh | grep -vE 'Makefile.support.(backup|git).mk|find -L (confs|"\$confs") -type f' | grep -E -- '-type f|! -type d' | grep -vF -- '-type l')
[ -z "$bad" ] || nok "find on configurations without symbolic links (use \$(FIND_CONF_SELECT)): $bad"

# 7 the temporary files stay in the project: a suite that calls mktemp sources common/cawk_tmpdir.sh first, no script writes under /tmp
for f in validate/*/run.sh; do
	gawk '/^[ \t]*#/ { next } /^\. common\/cawk_tmpdir\.sh$/ { s = 1 } /\$\(mktemp/ && !s { bad = 1 } END { exit bad }' "$f" || nok "$f calls mktemp before . common/cawk_tmpdir.sh"
done
bad=$(grep -nE 'mktemp[^)]* /tmp|TMPDIR=/tmp|>>? *"?/tmp/' Makefile support/*.mk common/*.sh common/*.template database/collectors/*.sh validate/*/run.sh | grep -v '^validate/vars/')
[ -z "$bad" ] || nok "temporary file under /tmp (use TMPDIR, tmp/work of the project): $bad"

# 8 a suite run in parallel takes no shared context: check_test_repo / check_test_run (check_test_$ctx), check_repo, tests_repo, exceptions_repo hold repo or run and rebuild their files
for s in $(sed -n 's/^VALIDATE_PARALLEL[ \t]*=[ \t]*//p' $VARS); do
	bad=$(grep -nE '^[^#]*gmake[^#]* (check_test_(repo|run|\$ctx)|check_repo|tests_repo|exceptions_repo)( |$)' "validate/$s/run.sh")
	[ -z "$bad" ] || nok "validate/$s is in VALIDATE_PARALLEL but uses a shared context (repo or run), take it out of the list: $bad"
done

[ $fail -eq 0 ] && echo "cawk validate/vars done ----"
exit $fail
