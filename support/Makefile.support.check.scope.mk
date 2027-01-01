# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : check_repo and check_run: one cawk_check_body canned recipe for the 12 cases (repo|run|audit x suppliers x sequential|parallel)
# (see CLAUDE.md, Build System Architecture)


# check_repo / check_run.
#
# One body, cawk_check_body, serves the 12 cases (repo|run|audit x all suppliers|supplier= x sequential|parallel) :
# the context is a parameter and the suppliers processed are CHECK_SCOPE.
#
# The phases run for every supplier before the next one starts (scans, execution, local reports) : the local
# reports read the assessment.all.<scan>.csv files filled by the scans of all the suppliers.

.PHONY: check_repo check_run

# -------------------------------------------------------------------------------------------
# MACROS: guard of a supplier of a named audit, same condition as cawk_deadbeef_scan_guarded
# -------------------------------------------------------------------------------------------
# $(1) = scope/supplier
# -------------------------------------------------------------------------------------------
define cawk_chk_if_present
if [ -d "$(CONFIGURATION_$(1)_RUN_PATH)" ] && ([ -d "$(TESTS_$(1)_RUN_PATH)" ] || [ -d "$(TESTS_$(1)_RUN_PSIRT_PATH)" ]); then
endef

# $(1) = scope/supplier, $(2) = report dir (run_<audit>), $(3) = audit name
define cawk_chk_if_absent
if [ ! -d "$(CONFIGURATION_$(1)_RUN_PATH)" ] || ([ ! -d "$(TESTS_$(1)_RUN_PATH)" ] && [ ! -d "$(TESTS_$(1)_RUN_PSIRT_PATH)" ]); then $(ECHO) "cawk $(CONFIGURATION_$(1)_RUN_PATH) or $(TESTS_$(1)_RUN_PATH) do not exist$(cawk_comma) skip the $(3) $(1) assessment ----"; touch $(REPORT_PATH)/$(2)/assessment.all.csv.swap $(REPORT_PATH)/$(2)/assessment.all.exception.csv; else
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_chk_scan_phase — one scan (deadbeef|badformat|crlf) of every supplier, then its idx file
# -------------------------------------------------------------------------------------------
# $(1) = scan name, $(2) = path infix (REPO|RUN), $(3) = report dir (repo|run|run_<audit>), $(4) = audit name, empty out of an audit
# -------------------------------------------------------------------------------------------
define cawk_chk_scan_phase
	$(foreach scope,$(CHECK_SCOPE),$(if $(strip $(4)),$(call cawk_$(1)_scan_guarded,$(scope),$(4)),$(call cawk_$(1)_scan,$(scope),$(2),$(3))) )
	awk 'BEGIN { FS = ";" } { print $$1; }' $(REPORT_PATH)/$(3)/assessment.all.$(1).csv > $(REPORT_PATH)/$(3)/assessment.all.$(1).idx
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_chk_psirt_parallel — parallel-mode PSIRT generation+run for one supplier (skipped by STANDARD_ONLY=yes)
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';').
# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir, $(4) = tmp suffix (repo|run|<audit>)
# -------------------------------------------------------------------------------------------
define cawk_chk_psirt_parallel
$(if $(filter yes,$(STANDARD_ONLY)),:,find $(TESTS_$(1)_$(2)_PSIRT_PATH) -type f -name '*.gawk' > $(TESTS_TMP)/conf_list_tests.$(4).psirt.$(1) 2>/dev/null || true) ;\
	$(if $(filter yes,$(STANDARD_ONLY)),:,$(TESTS_COMMON_PATH)/gen_cawk_makefile.psirt.gawk $(TESTS_TMP)/conf_list_files.$(4).$(1) $(MAKE_FILES_PER_TARGET_PSIRT) $(TESTS_TMP)/conf_list_tests.$(4).psirt.$(1) > $(TESTS_TMP)/Makefile.$(4).psirt.$(1) 2>$(LOGS_PATH)/$(3)/gen_makefile_psirt.$(1).err || { m="parallel PSIRT makefile generation failed for $(1) (see $(LOGS_PATH)/$(3)/gen_makefile_psirt.$(1).err)"; $(call cawk_log_msg,error,$(LOGS_PATH)/$(3)/check.$(4).err); }) ;\
	$(if $(filter yes,$(STANDARD_ONLY)),:,$(GMAKE) --no-print-directory -f $(TESTS_TMP)/Makefile.$(4).psirt.$(1) -j $(MAKE_J) --load-average=$(MAKE_LOAD_AVG) all >> $(REPORT_PATH)/$(3)/assessment.$(1).csv.swap 2>$(LOGS_PATH)/$(3)/parallel_gmake_psirt.$(1).err || { m="parallel PSIRT test execution failed for $(1) (see $(LOGS_PATH)/$(3)/parallel_gmake_psirt.$(1).err)"; $(call cawk_log_msg,error,$(LOGS_PATH)/$(3)/check.$(4).err); }) ;
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_chk_exec_run — standard + PSIRT test execution of one supplier, sequential or parallel (MAKE_PARALLEL)
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';'). Parallel unless MAKE_PARALLEL is no.
# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir, $(4) = tmp suffix (repo|run|<audit>)
# -------------------------------------------------------------------------------------------
define cawk_chk_exec_run
$(ECHO_INFO) "cawk compute $(3) $(1): $$(find $(CONFIGURATION_$(1)_$(2)_PATH) -maxdepth 1 $(FIND_CONF_SELECT) 2>/dev/null | wc -l) conf(s) tested (MAKE_PARALLEL=$(strip $(MAKE_PARALLEL)) PSIRT_ONLY=$(strip $(PSIRT_ONLY)) STANDARD_ONLY=$(strip $(STANDARD_ONLY))) ----" ;\
	$(if $(filter no,$(strip $(MAKE_PARALLEL))),( $(call cawk_test_execution,$(TESTS_$(1)_$(2)_PATH),$(CONFIGURATION_$(1)_$(2)_PATH),$(REPORT_PATH)/$(3)/assessment.$(1).csv.swap,$(TESTS_$(1)_$(2)_PSIRT_PATH),$(1),$(3)) ) &,( $(call cawk_test_gen_parallel,$(1),$(2),$(3),$(4)) $(call cawk_chk_psirt_parallel,$(1),$(2),$(3),$(4)) ) &)
endef

# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir, $(4) = audit name, empty out of an audit, $(5) = tmp suffix
define cawk_chk_exec
	$(if $(strip $(4)),$(call cawk_chk_if_absent,$(1),$(3),$(4)) )$(call cawk_chk_exec_run,$(1),$(2),$(3),$(5))$(if $(strip $(4)), fi;)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_chk_exceptions_split — results of one supplier split by its exceptions file
# -------------------------------------------------------------------------------------------
# assessment.<s>.csv.swap -> assessment.<s>.csv (results not covered by an exception) and
# assessment.<s>.exceptions.csv (errors covered by an exception). A missing or unreadable exceptions file, or a
# grep exit status above 1 (invalid regular expression), is a cawk error and exit 1: grep -v -f on such a file
# prints nothing, so the whole supplier would silently vanish from the report. An empty exceptions file (the
# usual case) filters nothing and is not given to grep (the meaning of an empty pattern file differs between greps).
# Only POSIX shell and grep -E -v -f: same result with GNU grep and busybox grep (EGREP overridable).
# Single-line form (foreach-safe: ends without ';'). Every fatal error is also written to logs/<context>/check.<tag>.err (cawk_log_fail: summary, then exit 1).
# $(1) = scope/supplier, $(2) = report dir = exceptions dir (repo|run|run_<audit>)
# -------------------------------------------------------------------------------------------
define cawk_chk_exceptions_split
exc=$(EXCEPTION_PATH)/$(2)/exceptions.$(1); swap=$(REPORT_PATH)/$(2)/assessment.$(1).csv.swap; tmp=$(REPORT_PATH)/$(2)/assessment.$(1).csv.exc.$$$$; \
	if [ ! -f "$$exc" ] || [ ! -r "$$exc" ]; then m="$$exc is missing or not readable, the results of $(1) cannot be filtered by the exceptions (restore $$exc.m4: check_repo and check_run compile it)"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); fi; \
	[ -f "$$swap" ] || : > "$$swap"; \
	if [ -s "$$exc" ]; then \
		$(EGREP) -v -f "$$exc" "$$swap" > "$$tmp"; rc=$$?; \
		if [ $$rc -gt 1 ]; then rm -f "$$tmp"; m="$$exc holds an invalid regular expression (grep exit $$rc), the results of $(1) cannot be filtered by the exceptions"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); fi; \
		sort -u "$$tmp" > $(REPORT_PATH)/$(2)/assessment.$(1).csv || { rm -f "$$tmp"; m="cannot write $(REPORT_PATH)/$(2)/assessment.$(1).csv"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); }; \
		$(EGREP) -f "$$exc" "$$swap" > "$$tmp"; rc=$$?; \
		if [ $$rc -gt 1 ]; then rm -f "$$tmp"; m="$$exc holds an invalid regular expression (grep exit $$rc), the results of $(1) cannot be filtered by the exceptions"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); fi; \
		{ $(EGREP) ';error' "$$tmp" || true; } | sort -u > $(REPORT_PATH)/$(2)/assessment.$(1).exceptions.csv || { rm -f "$$tmp"; m="cannot write $(REPORT_PATH)/$(2)/assessment.$(1).exceptions.csv"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); }; \
	else \
		sort -u "$$swap" > $(REPORT_PATH)/$(2)/assessment.$(1).csv || { m="cannot write $(REPORT_PATH)/$(2)/assessment.$(1).csv"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); }; \
		: > $(REPORT_PATH)/$(2)/assessment.$(1).exceptions.csv; \
	fi; \
	rm -f "$$tmp"
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_chk_local — exceptions filter, local summary report and catalog tails of one supplier
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';'). Run once cawk_catalog_precompute has run.
# $(1) = scope/supplier, $(2) = report dir = exceptions dir (repo|run|run_<audit>), $(3) = catalog tmp tag (repo|run|<audit>)
# -------------------------------------------------------------------------------------------
define cawk_chk_local_body
$(call cawk_chk_exceptions_split,$(1),$(2)) ;\
	cat $(REPORT_PATH)/$(2)/assessment.$(1).csv >> $(REPORT_PATH)/$(2)/assessment.all.csv.swap ;\
	cat $(REPORT_PATH)/$(2)/assessment.$(1).exceptions.csv >> $(REPORT_PATH)/$(2)/assessment.all.exception.csv ;\
	$(TESTS_COMMON_PATH)/report.gawk $(DATABASE_CIS_INFO) $(REPORT_PATH)/$(2)/assessment.all.deadbeef.csv $(REPORT_PATH)/$(2)/assessment.all.badformat.csv $(REPORT_PATH)/$(2)/assessment.all.crlf.csv $(REPORT_PATH)/$(2)/assessment.$(1).exceptions.csv $(REPORT_PATH)/$(2)/assessment.$(1).csv > $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt 2>$(LOGS_PATH)/$(2)/report_local.$(1).err ;\
	if [ -s $(LOGS_PATH)/$(2)/report_local.$(1).err ]; then m="report.gawk failed for $(1) (see $(LOGS_PATH)/$(2)/report_local.$(1).err)"; $(call cawk_log_msg,error,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err); fi ;\
	$(ECHO) "------------------------" >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	$(ECHO) "---- tests purposes ----" >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	$(ECHO) "------------------------" >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	cat $(TESTS_TMP)/catalog_tests.$(3).txt >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	$(ECHO) "------------------------------" >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	$(ECHO) "---- exceptions purposes ----" >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	$(ECHO) "------------------------------" >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;\
	cat $(TESTS_TMP)/catalog_exceptions.$(3).txt >> $(REPORT_PATH)/$(2)/assessment.$(1).summary.txt ;
endef

# $(4) = audit name, empty out of an audit : a supplier absent from the audit is skipped
define cawk_chk_local
	$(if $(strip $(4)),$(call cawk_chk_if_present,$(1)) )$(call cawk_chk_local_body,$(1),$(2),$(3))$(if $(strip $(4)), fi;)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_check_body — the assessment of the suppliers of CHECK_SCOPE in one context
# -------------------------------------------------------------------------------------------
# $(1) = path infix (REPO|RUN), $(2) = report/logs/exceptions dir (repo|run|run_<audit>), $(3) = audit name, empty out of an audit
# $(4) = tmp tag (repo|run|<audit>), $(5) = catalog target, $(6) = exceptions catalog target
# -------------------------------------------------------------------------------------------
define cawk_check_body
	# DEADBEEF ----
	$(call cawk_chk_scan_phase,deadbeef,$(1),$(2),$(3))
	# BADFORMAT ----
	$(call cawk_chk_scan_phase,badformat,$(1),$(2),$(3))
	# CRLF ----
	$(call cawk_chk_scan_phase,crlf,$(1),$(2),$(3))
	# RUN && PSIRT ----
	$(foreach scope,$(CHECK_SCOPE),$(call cawk_chk_exec,$(scope),$(1),$(2),$(3),$(4))) wait
	# CONTEXT LOCAL REPORT ----
	$(call cawk_catalog_precompute,$(5),$(6),$(4),$(2))
	$(foreach scope,$(CHECK_SCOPE),$(call cawk_chk_local,$(scope),$(2),$(4),$(3)))
	# CONTEXT ALL REPORT ----
	$(call cawk_report_scope_all,$(REPORT_PATH)/$(2),$(4),$(LOGS_PATH)/$(2))
endef

check_repo: check_begin_repo check_integrity check_supplier check_system clean_report_repo $(if $(filter yes,$(SECRETSCAN)),$(DATABASE_PATH)/censor/censor_regex) clean_tmp_repo $(DATABASE_CIS_INFO) exceptions_repo check_deprecated_repo tests_repo
	$(call cawk_check_start,repo)
	$(call cawk_catalog_stale,$(TESTS_PATH)/repo,$(EXCEPTION_PATH)/repo)
	$(GMAKE) clean_logs_check_repo FORCE=yes
	mkdir -p $(LOGS_PATH)/repo
	$(call cawk_phase_log,$(LOGS_PATH)/repo,repo)
ifneq ($(strip $(audit)),)
	$(ECHO) "cawk error: the use of <audit=<name>> is only allowed with the check_run target ----"
	exit 1
else
	$(call cawk_check_body,REPO,repo,,repo,catalog_repo,catalog_exceptions_repo)
endif
	$(GMAKE) archive_repo
	$(call cawk_check_errors_scan,$(LOGS_PATH)/repo)
	$(call cawk_check_recap,REPO,repo,,check_repo)
	@$(call cawk_run_end,repo,check_repo)
	$(ECHO) "cawk check_repo done ----"

check_run: check_audit check_begin_run check_integrity check_supplier check_system $(if $(strip $(audit)),clean_tmp_audit,clean_tmp_run) $(if $(filter yes,$(SECRETSCAN)),$(DATABASE_PATH)/censor/censor_regex) $(DATABASE_CIS_INFO) exceptions_run check_deprecated_run tests_run
	$(call cawk_check_start,run$(if $(strip $(audit)),_$(audit)))
	$(call cawk_catalog_stale,$(TESTS_PATH)/run$(if $(strip $(audit)),_$(strip $(audit))),$(EXCEPTION_PATH)/run$(if $(strip $(audit)),_$(strip $(audit))))
ifeq ($(strip $(audit)),)
	$(GMAKE) clean_report_run
	$(GMAKE) clean_logs_check_run FORCE=yes
	mkdir -p $(LOGS_PATH)/run
	$(call cawk_phase_log,$(LOGS_PATH)/run,run)
	$(call cawk_check_body,RUN,run,,run,catalog_run,catalog_exceptions_run)
	$(GMAKE) archive_run
	$(call cawk_check_errors_scan,$(LOGS_PATH)/run)
	$(call cawk_check_recap,RUN,run,,check_run)
else
	$(GMAKE) clean_report_run audit=$(audit)
	$(GMAKE) clean_logs_check_run FORCE=yes audit=$(audit)
	mkdir -p $(LOGS_PATH)/run_$(audit)
	$(call cawk_phase_log,$(LOGS_PATH)/run_$(audit),$(audit))
	$(call cawk_check_body,RUN,run_$(audit),$(audit),$(audit),catalog_run audit=$(audit),catalog_exceptions_run audit=$(audit))
	$(GMAKE) archive_run audit=$(audit)
	$(call cawk_check_errors_scan,$(LOGS_PATH)/run_$(audit))
	$(call cawk_check_recap,RUN,run_$(audit),$(audit),check_run)
endif
	@$(call cawk_run_end,$(cawk_ctx_tag),check_run)
	$(ECHO) "cawk check_run done ----"
