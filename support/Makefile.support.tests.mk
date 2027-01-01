# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : test compilation and validation: tests_repo, tests_run, tests_check_nok, check_test, check_test_repo, check_test_run
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  tests_check tests_check_nok tests_common check_test check_test_repo check_test_run check_confs check_confs_args \
  tests_repo tests_run tests_run_audit tests_run_audit_copy  \
  tests_run_copy tests_reset_standalone tests_target_common tests_target_repo tests_target_run \
  tests_compile_repo tests_compile_run


# first prerequisite of the targets that compile when run alone: empties the error staging of the context (see cawk_err_reset_standalone)
tests_reset_standalone:
	@$(call cawk_err_reset_standalone)

tests_target_common: $(TESTS_COMMON_TEMPLATE:.gawk.template=.gawk) $(TESTS_COMMON_SH:.script.sh=.script) $(SPECIAL_COMMON)

tests_check: check_hold.tests_check tests_target_common tests_target_repo tests_target_run
	find -H tests -name '*.gawk' -type f -exec common/check_test.gawk {} \; | awk '/cawk test pass/ {print "\033[32m" $$0 "\033[0m"} !/cawk test pass/ {print "\033[31m" $$0 "\033[0m"}'
	$(ECHO) "cawk tests_check done ----"
	@$(call cawk_flow_release,tests_check)

tests_check_nok: check_audit check_hold.tests_check_nok check_deprecated_names tests_target_common tests_target_repo tests_target_run
	if find -H $(if $(strip $(audit)),$(TESTS_PATH)/run_$(strip $(audit)),tests) -name '*.gawk' -type f -exec common/check_test.gawk {} \; | awk '/cawk test pass/ {print "\033[32m" $$0 "\033[0m"} !/cawk test pass/ {print "\033[31m" $$0 "\033[0m"}' | $(EGREP) "^.{0,12}cawk error:"; then $(ECHO) "cawk error: tests_check failed$(if $(strip $(audit)), (audit=$(strip $(audit))),) ----"; exit 1; fi
	$(ECHO) "cawk $(TESTS_CHECK_LABEL)$(if $(strip $(audit)), audit=$(strip $(audit)),) done ----"
	@$(call cawk_flow_release,tests_check_nok)

# MACRO: cawk_check_test_rebuilt — the one message of a compiled file removed and rebuilt by check_test* (the test, then its exceptions)
# $(1) = compiled file (shell expression); uses $$name, $$supplier and $$t of cawk_check_test_body (name carries audit=X)
define cawk_check_test_rebuilt
$(ECHO) "cawk $$name supplier=$$supplier test=$$t : compiling $(1) (removed, rebuilt from its source) ----"
endef

# MACRO: cawk_check_test_filter — results $$res of one test split by the compiled exceptions $$exc_out (same grep -E -f as cawk_chk_exceptions_split)
# prints the results not covered by an exception, then the number of errors covered; a missing exceptions file (no exceptions source)
# or an empty one filters nothing; an invalid regular expression (grep exit above 1) is a cawk error and exit 1.
define cawk_check_test_filter
if [ -s "$$exc_out" ]; then \
		$(EGREP) -v -f "$$exc_out" "$$res" > "$$res.unc"; rc=$$?; \
		[ $$rc -le 1 ] || { $(ECHO) "cawk error: $$exc_out holds an invalid regular expression (grep exit $$rc), the results of $$t cannot be filtered by the exceptions ----"; exit 1; }; \
		$(EGREP) -f "$$exc_out" "$$res" > "$$res.cov"; rc=$$?; \
		[ $$rc -le 1 ] || { $(ECHO) "cawk error: $$exc_out holds an invalid regular expression (grep exit $$rc), the results of $$t cannot be filtered by the exceptions ----"; exit 1; }; \
		cat "$$res.unc"; \
		nexc=$$({ $(EGREP) ';error' "$$res.cov" || true; } | wc -l); \
		$(ECHO) "cawk $$name supplier=$$supplier test=$$t : $$nexc error(s) covered by an exception ($$exc_out) ----"; \
	else cat "$$res"; fi
endef

# check_test, check_test_repo, check_test_run : run one compiled test on every conf of one supplier of one context
# (audit is a command line variable: exported to the recipe environment, read as $$audit in the shell, never expanded in a command line)
# the caller sets the shell variables: name (target and audit= of the messages), usage, ctx (repo, run or run_<audit>),
# build (target rebuilding every test of the context), fill (action filling an empty conf directory), cargs (arguments of the compile sub-make)
define cawk_check_test_body
supplier='$(strip $(supplier))'; t='$(strip $(test))'; \
	[ -n "$$supplier" ] || { $(ECHO) "cawk error: supplier= must be set (usage: $$usage) ----"; exit 1; }; \
	[ -n "$$t" ] || { $(ECHO) "cawk error: test= must be set (usage: $$usage) ----"; exit 1; }; \
	case "$$t" in *.gawk) ;; *) $(ECHO) "cawk error: test=$$t must be the compiled test file name, ending with .gawk ----"; exit 1;; esac; \
	printf '%s' "$$t" | grep -Eq '^[A-Za-z0-9._-]+\.gawk$$' || { $(ECHO) "cawk error: test=$$t must only hold letters, digits, '.', '_' and '-' ----"; exit 1; }; \
	case "$$t" in *."$$supplier".gawk) ;; *) $(ECHO) "cawk error: test=$$t does not end with .$$supplier.gawk: the compiled test file name carries its supplier (<category>_<check>_<status>.$$supplier.gawk) and the test is read in $(TESTS_PATH)/$$ctx/tests.$$supplier/ ----"; exit 1;; esac; \
	conf_dir="$(CONFS_PATH)/$$ctx/confs.$$supplier"; \
	test_file="$(TESTS_PATH)/$$ctx/tests.$$supplier/$$t"; \
	if [ ! -d "$$conf_dir" ]; then $(ECHO) "cawk error: $$conf_dir does not exist ----"; exit 1; fi; \
	if [ ! -f "$$test_file" ] && [ ! -f "$$test_file.template" ] && [ ! -f "$$test_file.m4" ] && [ ! -f "$$test_file.include" ] && [ ! -f "$$test_file.include.m4" ]; then \
		$(ECHO) "cawk error: no compiled test and no compilable source for $$t in $$test_file (build all the tests with: $(GMAKE) $$build) ----"; exit 1; \
	fi; \
	nb=$$(find "$$conf_dir" $(FIND_CONF_SELECT) | wc -l); \
	if [ "$$nb" -eq 0 ]; then $(ECHO) "cawk warning: $$name supplier=$$supplier test=$$t : $$conf_dir holds no conf, nothing tested ($$fill) ----"; exit 0; fi; \
	$(call cawk_run_guard,$$ctx); $(call cawk_run_begin,$$ctx,check_test); trap '$(call cawk_run_end,$$ctx,check_test)' EXIT INT TERM HUP; \
	if [ -f "$$test_file.template" ] || [ -f "$$test_file.m4" ] || [ -f "$$test_file.include" ] || [ -f "$$test_file.include.m4" ]; then \
		$(call cawk_check_test_rebuilt,$$test_file); \
		rm -f "$$test_file"; \
		$(GMAKE) --no-print-directory "$$test_file" $$cargs || { $(ECHO) "cawk error: failed to compile $$test_file ----"; exit 1; }; \
		[ -x "$$test_file" ] || { $(ECHO) "cawk warning: $$name supplier=$$supplier test=$$t : $$test_file not installed (compile check failed), nothing tested ----"; $(call cawk_err_summary,$(LOGS_PATH)/phase_err_$$ctx/*.err); exit 0; }; \
	fi; \
	exc="$(EXCEPTION_PATH)/$$ctx/exceptions.$$supplier.m4"; exc_out="$${exc%.m4}"; \
	if [ -f "$$exc" ]; then \
		$(call cawk_check_test_rebuilt,$$exc_out); \
		cerr="$(TESTS_TMP)/check_test_exc.$$$$.err"; mkdir -p "$(TESTS_TMP)"; : > "$$cerr"; \
		rm -f "$$exc_out"; \
		$(call cawk_exception_compile_file,"$$cerr"); \
		if [ ! -f "$$exc_out" ] || [ -s "$$cerr" ]; then cat "$$cerr"; rm -f "$$cerr"; $(ECHO) "cawk error: failed to compile $$exc_out from $$exc ----"; exit 1; fi; \
		rm -f "$$cerr"; \
	fi; \
	res="$(TESTS_TMP)/check_test.$$$$.csv"; trap 'rm -f "$$res" "$$res.unc" "$$res.cov"; $(call cawk_run_end,$$ctx,check_test)' EXIT INT TERM HUP; \
	$(ECHO) "cawk $$name supplier=$$supplier test=$$t : $$nb conf(s) ----"; \
	find "$$conf_dir" $(FIND_CONF_SELECT) -exec "$$test_file" {} + > "$$res" || { cat "$$res"; $(ECHO) "cawk error: $$name supplier=$$supplier test=$$t failed: $$test_file did not exit 0 on $$conf_dir (see the messages above) ----"; exit 1; }; \
	$(call cawk_check_test_filter); \
	$(ECHO) "cawk $$name supplier=$$supplier test=$$t done ----"
endef

# check_test audit=AUDIT_NAME supplier=SUPPLIER test=TEST.gawk : named audit only (audit= mandatory)
check_test: check_audit check_supplier tests_reset_standalone tests_target_common
	@usage="$(GMAKE) check_test audit=<name> supplier=<supplier> test=<test>.gawk"; \
	[ -n "$$audit" ] || { $(ECHO) "cawk error: audit= must be set (usage: $$usage) ----"; exit 1; }; \
	name="check_test audit=$$audit"; ctx="run_$$audit"; build="tests_run audit=$$audit"; fill="fill it with: $(GMAKE) sync_run audit=$$audit"; cargs="audit=$$audit"; \
	$(cawk_check_test_body)

# check_test_repo / check_test_run supplier=SUPPLIER test=TEST.gawk : contexts repo (tests/repo on confs/repo) and run (tests/run on confs/run)
# only supplier= and test=: the context comes from the target, the recipe never reads audit (neither do the compile rules of %.gawk)
check_test_repo: check_supplier tests_reset_standalone tests_target_common
	@usage="$(GMAKE) check_test_repo supplier=<supplier> test=<test>.gawk"; \
	name="check_test_repo"; ctx="repo"; build="tests_repo"; fill="add a demo conf in $(CONFS_PATH)/repo/confs.<supplier>/"; cargs="CAWK_CONTEXT=repo"; \
	$(cawk_check_test_body)

check_test_run: check_supplier tests_reset_standalone tests_target_common
	@usage="$(GMAKE) check_test_run supplier=<supplier> test=<test>.gawk"; \
	name="check_test_run"; ctx="run"; build="tests_run"; fill="fill it with: $(GMAKE) sync_run"; cargs=""; \
	$(cawk_check_test_body)

# -------------------------------------------------------------------------------------------
# check_confs confs=PATH_FILE_OR_DIR_OR_REGEX [supplier=SUPPLIER] [tests=run|audit=AUDIT_NAME] [out=FILE.csv]
# -------------------------------------------------------------------------------------------
# The standard tests of tests/repo (tests/run with tests=run, tests/run_<audit> with audit=) on confs taken anywhere:
# a file, a directory, or a regex starting with an existing directory (the search base). The confs are read in place,
# every intermediate file lives in tmp/check_confs.<pid>/ (removed on exit by a trap), nothing is written in database/,
# reports/, confs/ nor backup/ (no db lock, no run marker: several check_confs and check_run can run together).
# Steps: 1 files found (*.censored excluded), 2 supplier of each file (sync_cawk_conf.gawk detect_list, the rules of the
# sync), 3 crlf (CRLF=yes) and badformat (BADFORMAT=yes) confs set aside, 4 one list per supplier, 5 tests compiled by make when
# missing or older than their source, support/tests.sed or m4/cawk.m4, 6 each test run once on all the confs of its supplier (xargs, ARG_MAX safe),
# 7 results merged, 8 report (common/check_confs_report.gawk), 9 out= written, censored when SECRETSCAN=yes.
# CAWK_SYSNAME is emptied for the tests: the report reads the standard 6-field csv of print_err.
# -------------------------------------------------------------------------------------------

# $(call cawk_raw_sq,NAME) : the raw command-line value of NAME (no make expansion: a regex may hold $), as a single-quoted shell word
define cawk_raw_sq
'$(subst $(cawk_squote),$(cawk_squote)\$(cawk_squote)$(cawk_squote),$(value $(1)))'
endef

# parameters of check_confs, checked before any other prerequisite: confs= first and mandatory, no default
check_confs_args:
	@c=$(call cawk_raw_sq,confs); o=$(call cawk_raw_sq,out); t='$(strip $(tests))'; \
	usage="$(GMAKE) check_confs confs=PATH_FILE_OR_DIR_OR_REGEX [supplier=SUPPLIER] [tests=run|audit=<name>] [out=FILE.csv]"; \
	if [ -z "$$(printf '%s' "$$c" | tr -d ' \t')" ]; then $(ECHO) "cawk error: confs= must be set (usage: $$usage) ----"; exit 1; fi; \
	case "$$t" in ""|run) ;; *) $(ECHO) "cawk error: tests=$$t must be run (default repo, audit=<name> for a named audit) ----"; exit 1;; esac; \
	if [ -n "$$t" ] && [ -n "$(strip $(audit))" ]; then $(ECHO) "cawk error: tests=run and audit= exclude each other ----"; exit 1; fi; \
	if [ "$(strip $(PSIRT_ONLY))" = "yes" ]; then $(ECHO) "cawk error: check_confs runs the standard tests only, PSIRT_ONLY=yes is refused ----"; exit 1; fi; \
	if [ -n "$$o" ]; then \
		od=$$(dirname -- "$$o"); \
		if [ -d "$$o" ] || [ ! -d "$$od" ] || [ ! -w "$$od" ]; then $(ECHO) "cawk error: cannot write out=$$o (an existing writable directory must hold the file) ----"; exit 1; fi; \
	fi

check_confs: check_confs_args check_audit check_supplier tests_target_common $(if $(and $(strip $(out)),$(filter yes,$(strip $(SECRETSCAN)))),check_censor_core $(DATABASE_PATH)/censor/censor_regex)
	@c=$(call cawk_raw_sq,confs); o=$(call cawk_raw_sq,out); sup='$(strip $(supplier))'; \
	if [ -n "$(strip $(audit))" ]; then ctx="run_$(strip $(audit))"; cargs="audit=$(strip $(audit))"; elif [ "$(strip $(tests))" = "run" ]; then ctx="run"; cargs=""; else ctx="repo"; cargs="CAWK_CONTEXT=repo"; fi; \
	rm -f "$(LOGS_PATH)/phase_err_$$ctx"/*.err; \
	d="$(TESTS_TMP)/check_confs.$$$$"; \
	trap 'rm -rf "$$d"' EXIT; trap 'exit 1' HUP INT TERM; \
	mkdir -p "$$d/by_supplier" "$$d/tests" "$$d/results" || { $(ECHO) "cawk error: check_confs cannot create $$d ----"; exit 1; }; \
	: > "$$d/skipped.tsv"; : > "$$d/tests.tsv"; \
	if [ -f "$$c" ]; then \
		kind="file"; base="$$c"; printf '%s\n' "$$c" > "$$d/found.list"; \
	elif [ -d "$$c" ]; then \
		kind="directory"; base="$$c"; \
		if [ ! -r "$$c" ] || [ ! -x "$$c" ]; then $(ECHO) "cawk error: $$c is not readable ----"; exit 1; fi; \
		find -H "$$c" $(FIND_CONF_SELECT) ! -name '*.censored' ! -path '*.censored/*' > "$$d/found.list" 2>"$$d/find.err" || { $(ECHO) "cawk error: check_confs cannot list $$c ($$(head -1 "$$d/find.err")) ----"; exit 1; }; \
	else \
		kind="regex"; r=$${c#^}; \
		case "$$r" in /*) base="/"; rest=$${r#/};; *) base=""; rest=$$r;; esac; \
		while :; do \
			case "$$rest" in */*) comp=$${rest%%/*}; rest=$${rest#*/};; *) break;; esac; \
			[ -n "$$comp" ] || continue; \
			lit=$$(printf '%s\n' "$$comp" | sed 's/\\\././g'); \
			case "$$lit" in *[][*\(\)\|^$$+?{}\\]*) break;; esac; \
			if [ -n "$$base" ]; then cand="$${base%/}/$$lit"; else cand="$$lit"; fi; \
			[ -d "$$cand" ] || break; \
			base=$$cand; \
		done; \
		if [ -z "$$base" ]; then $(ECHO) "cawk error: confs=$$c is no file nor directory, and as a regex it must start with an existing directory (e.g. confs='/srv/backup/routers/.*core.*') ----"; exit 1; fi; \
		pat="^($$r)"; printf '' | grep -E -- "$$pat" > /dev/null 2>&1; \
		if [ $$? -eq 2 ]; then $(ECHO) "cawk error: confs=$$c is not a valid regex (grep -E) ----"; exit 1; fi; \
		if [ ! -r "$$base" ] || [ ! -x "$$base" ]; then $(ECHO) "cawk error: $$base is not readable ----"; exit 1; fi; \
		find -H "$$base" $(FIND_CONF_SELECT) ! -name '*.censored' ! -path '*.censored/*' > "$$d/all.list" 2>"$$d/find.err" || { $(ECHO) "cawk error: check_confs cannot list $$base ($$(head -1 "$$d/find.err")) ----"; exit 1; }; \
		grep -E -- "$$pat" "$$d/all.list" > "$$d/found.list"; \
		if [ $$? -eq 2 ]; then $(ECHO) "cawk error: confs=$$c is not a valid regex (grep -E) ----"; exit 1; fi; \
	fi; \
	LC_ALL=C sort -u -o "$$d/found.list" "$$d/found.list" || { $(ECHO) "cawk error: check_confs cannot sort the file list ----"; exit 1; }; \
	if [ ! -s "$$d/found.list" ]; then $(ECHO) "cawk error: no conf matches confs=$$c under $$base (files and symbolic links, *.censored excluded) ----"; exit 1; fi; \
	gawk -v sk="$$d/skipped.tsv" -v ok="$$d/confs.list" '/[;\t]/ { n = $$0; gsub(/\t/, " ", n); print n "\tunsupported character (; or tab) in the file name" >> sk; next } { print > ok }' "$$d/found.list" || { $(ECHO) "cawk error: check_confs cannot filter the file list ----"; exit 1; }; \
	[ -f "$$d/confs.list" ] || : > "$$d/confs.list"; \
	./$(TESTS_COMMON_PATH)/sync_cawk_conf.gawk detect_list "$$d/confs.list" > "$$d/detect_all.tsv" || { $(ECHO) "cawk error: check_confs supplier detection failed ----"; exit 1; }; \
	gawk -F'\t' -v sup="$$sup" -v sk="$$d/skipped.tsv" -v ok="$$d/detect.tsv" ' \
		$$1 == "unreadable" { print $$2 "\tcannot be read" >> sk; next } \
		sup != "" { print sup "\t" $$2 "\tforced by supplier= (detected " $$1 ")" > ok; next } \
		$$1 == "unknown" { print $$2 "\tno supplier detected (force one with supplier=)" >> sk; next } \
		{ print > ok }' "$$d/detect_all.tsv" || { $(ECHO) "cawk error: check_confs cannot sort the detection ----"; exit 1; }; \
	[ -f "$$d/detect.tsv" ] || : > "$$d/detect.tsv"; \
	: > "$$d/scan.csv"; \
	if [ -s "$$d/detect.tsv" ] && [ "$(strip $(CRLF))" = "yes" ]; then cut -f2 "$$d/detect.tsv" | tr '\n' '\0' | xargs -0 ./$(TESTS_COMMON_PATH)/crlf_cawk_conf.gawk >> "$$d/scan.csv" 2>"$$d/scan.err" || { $(ECHO) "cawk error: check_confs crlf scan failed ($$(head -1 "$$d/scan.err")) ----"; exit 1; }; fi; \
	if [ -s "$$d/detect.tsv" ] && [ "$(strip $(BADFORMAT))" = "yes" ]; then cut -f2 "$$d/detect.tsv" | tr '\n' '\0' | xargs -0 ./$(TESTS_COMMON_PATH)/badformat_cawk_conf.gawk >> "$$d/scan.csv" 2>"$$d/scan.err" || { $(ECHO) "cawk error: check_confs badformat scan failed ($$(head -1 "$$d/scan.err")) ----"; exit 1; }; fi; \
	if [ -s "$$d/scan.csv" ]; then \
		gawk -F'\t' -v sk="$$d/skipped.tsv" ' \
			FILENAME != ARGV[2] { split($$0, f, ";"); why[f[1]] = (f[2] ~ /crlf/) ? "crlf (windows format, CRLF=no tests it)" : "badformat (first-level indentation, BADFORMAT=no tests it)"; next } \
			$$2 in why { print $$2 "\t" why[$$2] >> sk; next } { print }' "$$d/scan.csv" "$$d/detect.tsv" > "$$d/detect.kept" && mv -f "$$d/detect.kept" "$$d/detect.tsv" || { $(ECHO) "cawk error: check_confs cannot set the crlf and badformat confs aside ----"; exit 1; }; \
	fi; \
	gawk -F'\t' -v dir="$$d/by_supplier" '{ print $$2 > (dir "/" $$1 ".list") }' "$$d/detect.tsv" || { $(ECHO) "cawk error: check_confs cannot split the confs by supplier ----"; exit 1; }; \
	for l in "$$d"/by_supplier/*.list; do \
		[ -f "$$l" ] || continue; \
		s=$${l##*/}; s=$${s%.list}; tdir="$(TESTS_PATH)/$$ctx/tests.$$s"; \
		if [ -d "$$tdir" ]; then \
			find "$$tdir" -maxdepth 1 -type f \( -name '*.gawk.template' -o -name '*.gawk.m4' \) | sed -e 's/\.template$$//' -e 's/\.m4$$//' | LC_ALL=C sort -u > "$$d/tests/$$s.tests"; \
		else : > "$$d/tests/$$s.tests"; fi; \
		if [ ! -s "$$d/tests/$$s.tests" ]; then \
			gawk -v w="no standard test in $$tdir" '{ print $$0 "\t" w }' "$$l" >> "$$d/skipped.tsv" || { $(ECHO) "cawk error: check_confs cannot set the $$s confs aside ----"; exit 1; }; \
			rm -f "$$l"; continue; \
		fi; \
		printf '%s\n' "$$s" >> "$$d/tested.txt"; \
		if ! tr '\n' '\0' < "$$d/tests/$$s.tests" | xargs -0 $(GMAKE) --no-print-directory -q $$cargs > /dev/null 2>&1; then \
			$(ECHO) "cawk check_confs : $$s : compiling the tests of $$tdir missing or older than their source ----"; \
			tr '\n' '\0' < "$$d/tests/$$s.tests" | xargs -0 $(GMAKE) --no-print-directory $$cargs > "$$d/tests/$$s.build.log" 2>&1 || { cat "$$d/tests/$$s.build.log"; $(ECHO) "cawk error: check_confs : compiling the tests of $$tdir failed ----"; exit 1; }; \
		fi; \
		while IFS= read -r t; do \
			if [ ! -x "$$t" ]; then $(ECHO) "cawk warning: check_confs : $$t not installed (compile check failed), not run ----"; continue; fi; \
			printf '%s\t%s\n' "$$s" "$${t##*/}" >> "$$d/tests.tsv"; \
			tr '\n' '\0' < "$$l" | CAWK_SYSNAME= xargs -0 "$$t" >> "$$d/results/$$s.csv" 2>>"$$d/results/$$s.err" || { cat "$$d/results/$$s.err"; $(ECHO) "cawk error: check_confs : $$t did not exit 0 on the $$s confs (see the messages above) ----"; exit 1; }; \
		done < "$$d/tests/$$s.tests"; \
	done; \
	[ -f "$$d/tested.txt" ] || : > "$$d/tested.txt"; \
	gawk -F'\t' 'FILENAME == ARGV[1] { ok[$$1] = 1; next } $$1 in ok' "$$d/tested.txt" "$$d/detect.tsv" > "$$d/detect.tested" && mv -f "$$d/detect.tested" "$$d/detect.tsv" || { $(ECHO) "cawk error: check_confs cannot list the tested confs ----"; exit 1; }; \
	if [ ! -s "$$d/detect.tsv" ]; then \
		CHECK_CONFS_SPEC="$$c" CHECK_CONFS_KIND="$$kind" CHECK_CONFS_BASE="$$base" CHECK_CONFS_TESTS="$(TESTS_PATH)/$$ctx" ./$(TESTS_COMMON_PATH)/check_confs_report.gawk "$$d/detect.tsv" "$$d/skipped.tsv" "$$d/tests.tsv" /dev/null; \
		$(ECHO) "cawk error: no conf left to test (see the warnings above) ----"; exit 1; \
	fi; \
	cat "$$d"/results/*.csv > "$$d/results.csv" 2>/dev/null || : > "$$d/results.csv"; \
	CHECK_CONFS_SPEC="$$c" CHECK_CONFS_KIND="$$kind" CHECK_CONFS_BASE="$$base" CHECK_CONFS_TESTS="$(TESTS_PATH)/$$ctx" ./$(TESTS_COMMON_PATH)/check_confs_report.gawk "$$d/detect.tsv" "$$d/skipped.tsv" "$$d/tests.tsv" "$$d/results.csv" || exit 1; \
	if [ -n "$$o" ]; then \
		if [ "$(strip $(SECRETSCAN))" = "yes" ]; then \
			CENSOR_MODE=censor CENSOR_CSV=yes CENSOR_LEVEL="$(strip $(CENSOR_LEVEL))" ./$(TESTS_COMMON_PATH)/censor.gawk "$$d/results.csv" 2>"$$d/censor.err" \
			&& [ -f "$$d/results.censored.csv" ] && [ "$$(wc -l < "$$d/results.csv")" = "$$(wc -l < "$$d/results.censored.csv")" ] \
			|| { $(ECHO) "cawk error: check_confs : censoring the results failed, out=$$o not written ($$(head -1 "$$d/censor.err")) ----"; exit 1; }; \
			cp -- "$$d/results.censored.csv" "$$o" || { $(ECHO) "cawk error: cannot write out=$$o ----"; exit 1; }; \
			$(ECHO) "cawk check_confs : results written to $$o (censored, CENSOR_LEVEL=$(strip $(CENSOR_LEVEL))) ----"; \
		else \
			cp -- "$$d/results.csv" "$$o" || { $(ECHO) "cawk error: cannot write out=$$o ----"; exit 1; }; \
			$(ECHO) "cawk check_confs : results written to $$o (not censored, SECRETSCAN=no) ----"; \
		fi; \
	fi; \
	$(call cawk_err_summary,$(LOGS_PATH)/phase_err_$$ctx/*.err); \
	$(ECHO) "cawk check_confs done ----"

# tests_target_repo / tests_target_run : every test of the context compiled by a sub-make -j MAKE_J (cawk_tests_compile_par) on tests_compile_repo / tests_compile_run
tests_target_repo: tests_target_common
	+@$(call cawk_tests_compile_par,tests_compile_repo)

tests_target_run: tests_target_common
	+@$(call cawk_tests_compile_par,tests_compile_run)

tests_compile_repo: \
		$(SUPPLIER_M4_REPO_FILES) \
		$(SUPPLIER_M4_REPO_PSIRT_FILES) \
		$(SUPPLIER_TEMPLATE_REPO_FILES) \
		$(SUPPLIER_TEMPLATE_REPO_PSIRT_FILES) \
		$(SUPPLIER_INCLUDE_REPO_PSIRT_FILES) \
		$(SUPPLIER_INCLUDEM4_REPO_PSIRT_FILES)

tests_compile_run: \
		$(SUPPLIER_M4_RUN_FILES) \
		$(SUPPLIER_M4_RUN_PSIRT_FILES) \
		$(SUPPLIER_TEMPLATE_RUN_FILES) \
		$(SUPPLIER_TEMPLATE_RUN_PSIRT_FILES) \
		$(SUPPLIER_INCLUDE_RUN_PSIRT_FILES) \
		$(SUPPLIER_INCLUDEM4_RUN_PSIRT_FILES)

tests_common: tests_reset_standalone tests_target_common
	@$(call cawk_err_summary_standalone)
	$(ECHO) "cawk tests_common done ----"

tests_repo: check_hold_repo.tests_repo tests_reset_standalone tests_target_repo
	@$(call cawk_err_summary_standalone)
	$(ECHO_INFO) "cawk tests_repo done ----"
	@$(call cawk_repo_release,tests_repo)

# -----
# OVERWRITE : if tests exist at target, tests are copied
# -----
tests_run_copy: check_not_exclusive check_hold.tests_run_copy
	@RUN_TARGET="$(TESTS_PATH)/run"; \
	if [ -n "$(audit)" ]; then RUN_TARGET="$(TESTS_PATH)/run_$(audit)"; fi; \
	E="$(call cawk_copy_errfile,tests_copy)"; \
	mkdir -p "$$(dirname "$$E")" && : > "$$E" || { $(ECHO) "cawk error: cannot write $$E ----"; exit 1; }; \
	for supplier in $(SUPPLIER_SCOPE); do \
		if [ ! -d "$(TESTS_PATH)/repo/tests.$$supplier" ]; then \
			m="$(TESTS_PATH)/repo/tests.$$supplier does not exist"; $(call cawk_log_msg,error,"$$E"); \
		elif [ -d "$(TESTS_PATH)/repo/tests.$$supplier" ]; then \
			$(ECHO) "cawk tests_run_copy supplier=$$supplier to=$$RUN_TARGET start ----"; \
			mkdir -p $$RUN_TARGET/tests.$$supplier || { m="cannot create $$RUN_TARGET/tests.$$supplier"; $(call cawk_log_msg,error,"$$E"); }; \
			$(call cawk_copy_files,$(TESTS_PATH)/repo/tests.$$supplier,*.template,$$RUN_TARGET/tests.$$supplier); \
			$(call cawk_copy_files,$(TESTS_PATH)/repo/tests.$$supplier,*.m4,$$RUN_TARGET/tests.$$supplier); \
			$(ECHO) "cawk tests_run_copy supplier=$$supplier to=$$RUN_TARGET done ----"; \
		fi; \
		if [ ! -d "$(TESTS_PATH)/repo/tests.$$supplier.psirt" ]; then \
			m="$(TESTS_PATH)/repo/tests.$$supplier.psirt does not exist"; $(call cawk_log_msg,error,"$$E"); \
		elif [ -d "$(TESTS_PATH)/repo/tests.$$supplier.psirt" ]; then \
			$(ECHO) "cawk tests_run_copy supplier=$$supplier.psirt to=$$RUN_TARGET start ----"; \
			mkdir -p $$RUN_TARGET/tests.$$supplier.psirt || { m="cannot create $$RUN_TARGET/tests.$$supplier.psirt"; $(call cawk_log_msg,error,"$$E"); }; \
			$(call cawk_copy_files,$(TESTS_PATH)/repo/tests.$$supplier.psirt,*.template,$$RUN_TARGET/tests.$$supplier.psirt); \
			$(call cawk_copy_files,$(TESTS_PATH)/repo/tests.$$supplier.psirt,*.m4,$$RUN_TARGET/tests.$$supplier.psirt); \
			$(call cawk_copy_files,$(TESTS_PATH)/repo/tests.$$supplier.psirt,*.include,$$RUN_TARGET/tests.$$supplier.psirt); \
			$(ECHO) "cawk tests_run_copy supplier=$$supplier.psirt to=$$RUN_TARGET done ----"; \
		fi; \
	done; \
	$(call cawk_err_summary,"$$E"); \
	$(ECHO) "cawk tests_run_copy done ----"
	@$(call cawk_flow_release,tests_run_copy)

tests_run_audit_copy:
	$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) tests_run_copy audit=$$dir || exit 1; \
	done
	$(ECHO) "cawk tests_run_audit_copy done ----"

tests_run: check_audit check_hold.tests_run tests_reset_standalone tests_target_run
	@$(call cawk_err_summary_standalone)
	$(ECHO_INFO) "cawk tests_run audit=${audit} done ----"
	@$(call cawk_flow_release,tests_run)

tests_run_audit:
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) tests_run audit=$$dir || exit 1; \
	done
	$(ECHO) "cawk tests_run_audit done ----"


