# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : cleanup targets (reports, backups, temporary files, logs, clean_censor_*); the destructive ones require FORCE=yes
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  clean clean_archive_force clean_archive_older clean_archive_repo clean_archive_run  \
  clean_archive_run_audit clean_backup clean_force clean_orig clean_orig_info \
  clean_report_repo clean_report_run clean_report_run_audit clean_tmp clean_tmp_audit clean_tmp_repo clean_tmp_run clean_logs \
  clean_logs_repo clean_logs_run clean_logs_run_audit clean_logs_check_repo clean_logs_check_run \
  clean_censor_repo clean_censor_run clean_censor_run_audit \
  clean_censor_logs_repo clean_censor_logs_run clean_censor_logs_run_audit \
  clean_censor_report_repo clean_censor_report_run clean_censor_report_run_audit


clean: clean_tmp
	find $(TESTS_COMMON_PATH) -type f -name "*.gawk" -delete 2>/dev/null || true
	find $(TESTS_COMMON_PATH) -type f -name "*.script" -delete 2>/dev/null || true
	find $(DATABASE_SH_PATH) -type f -name "*.script" -delete 2>/dev/null || true
	find $(EXCEPTION_PATH) -type f -name "exceptions.*" ! -name "*.m4" ! -name "*.sed" -delete 2>/dev/null || true
	find $(TESTS_PATH)/repo -type f -name "*.gawk" -delete 2>/dev/null || true
	find $(TESTS_PATH)/repo -type f -name "*.swap" -delete 2>/dev/null || true
	find $(TESTS_PATH)/repo -type f -name "*.gawk.include.gen" -delete 2>/dev/null || true
	find $(TESTS_PATH)/run -type f -name "*.gawk" -delete 2>/dev/null || true
	find $(TESTS_PATH)/run -type f -name "*.swap" -delete 2>/dev/null || true
	find $(TESTS_PATH)/run -type f -name "*.gawk.include.gen" -delete 2>/dev/null || true
	find $(TESTS_PATH)/run_* -type f -name "*.gawk" -delete 2>/dev/null || true
	find $(TESTS_PATH)/run_* -type f -name "*.swap" -delete 2>/dev/null || true
	find $(TESTS_PATH)/run_* -type f -name "*.gawk.include.gen" -delete 2>/dev/null || true
	$(RM) -f *.tar *.tar.gz || true
	$(RM) -f checkdiff/scripts/analyze_diff checkdiff/scripts/check_debug checkdiff/scripts/check_parallel_debug checkdiff/scripts/diff_reports checkdiff/scripts/run_check 2>/dev/null || true
	$(RM) -f checkdiff/scripts/*.log checkdiff/scripts/*.txt 2>/dev/null || true
	$(RM) -f checkdiff/checkdiff.baseline checkdiff/checkdiff.check.result 2>/dev/null || true
	$(call cawk_clean_touch_sources,$(TESTS_PATH),$(EXCEPTION_PATH),$(TESTS_COMMON_PATH) $(DATABASE_SH_PATH),$(DATABASE_CIS_INFO),$(DATABASE_EXCEPTION))
	@if find $(TESTS_PATH) -type f -name "*.gawk" -print -quit 2>/dev/null | grep -q .; then \
		$(ECHO) "cawk error: obsolete test has been detected and must be removed ----"; \
		exit 1; \
	fi
	$(ECHO_INFO) "cawk clean done ----"

clean_backup:
	@$(call cawk_excl_check)
	$(RM) -f $(BACKUP_PATH)/*.tar $(BACKUP_PATH)/*.tar.gz 2>/dev/null || true
	$(ECHO) "cawk clean_backup done: $(BACKUP_PATH) ----"

clean_orig:
	@if [ "$(FORCE)" = "yes" ]; then \
		$(ECHO) "FORCE='$(FORCE)'. Proceeding with clean_orig..."; \
		find . -type f -name "*.orig" -delete 2>/dev/null || true; \
		$(ECHO) "cawk clean_orig done: all .orig backup files removed ----"; \
	else \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_orig ----"; \
		exit 1; \
	fi

clean_orig_info:
	find . -type f -name "*.orig" || true
	$(ECHO) "cawk clean_orig_info done ----"

# $(1) = directories of the archives (shell glob list), $(2) = label for the messages
# default: removes the archives older than ARCHIVE_OLDER_DAYS (>= 30, else FORCE=yes required); ALL_ARCHIVE=yes FORCE=yes removes every archive
define cawk_archive_purge
@days="$(strip $(ARCHIVE_OLDER_DAYS))"; n=0; \
	case "$$days" in ''|*[!0-9]*) $(ECHO) "cawk error: ARCHIVE_OLDER_DAYS=$$days is not a number ----"; exit 1;; esac; \
	if [ "$(strip $(ALL_ARCHIVE))" = "yes" ]; then \
		[ "$(FORCE)" = "yes" ] || { $(ECHO) "cawk error: ALL_ARCHIVE=yes needs FORCE=yes to remove every archive of $(2) ----"; exit 1; }; \
		for d in $(1); do [ -d "$$d" ] || continue; c=$$(find "$$d" -maxdepth 1 -type f ! -name '.*' -exec $(RM) -f {} \; -print | wc -l); n=$$((n+c)); done; \
	else \
		if [ "$$days" -lt 30 ] && [ "$(FORCE)" != "yes" ]; then $(ECHO) "cawk error: ARCHIVE_OLDER_DAYS=$$days is below 30 days, set FORCE=yes (or ALL_ARCHIVE=yes FORCE=yes to remove every archive of $(2)) ----"; exit 1; fi; \
		for d in $(1); do [ -d "$$d" ] || continue; c=$$(find "$$d" -maxdepth 1 -type f -name '*.tar.gz' -mtime +$$days -exec $(RM) -f {} \; -print | wc -l); n=$$((n+c)); done; \
	fi; \
	$(ECHO) "cawk $@$(if $(strip $(audit)), audit=$(strip $(audit))) done: $$n file(s) removed from $(2) ----"
endef

clean_report_repo:
	@$(call cawk_run_guard,repo)
	$(RM) -f $(REPORT_PATH)/repo/* 2>/dev/null || true
	$(ECHO_INFO) "cawk clean_report_repo done: $(REPORT_PATH)/repo ----"

clean_archive_repo:
	@$(call cawk_run_guard,repo)
	$(call cawk_archive_purge,$(REPORT_PATH)/repo/archives,$(REPORT_PATH)/repo/archives)

clean_report_run:
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(RM) -f $(REPORT_PATH)/run/* 2>/dev/null || true
	$(ECHO_INFO) "cawk clean_report_run done: $(REPORT_PATH)/run ----"
else
	$(call cawk_run_guard,run_$(audit))
	$(RM) -f $(REPORT_PATH)/run_$(audit)/* 2>/dev/null || true
	$(ECHO_INFO) "cawk clean_report_run audit=$(audit) done: $(REPORT_PATH)/run_$(audit) ----"
endif

clean_archive_run:
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(call cawk_archive_purge,$(REPORT_PATH)/run/archives,$(REPORT_PATH)/run/archives)
else
	$(call cawk_run_guard,run_$(audit))
	$(call cawk_archive_purge,$(REPORT_PATH)/run_$(audit)/archives,$(REPORT_PATH)/run_$(audit)/archives)
endif

clean_report_run_audit:
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) clean_report_run audit=$$dir || exit 1; \
	done

clean_archive_run_audit:
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) clean_archive_run audit=$$dir || exit 1; \
	done

# $(1) = confs directory of the assessment (confs/repo, confs/run or confs/run_<audit>)
# removes the confs.<supplier>.censored directories only (never a confs.<supplier>), the one of supplier= if given, all of them otherwise
define cawk_censor_clean
	@if [ -n "$(strip $(supplier))" ]; then \
		$(RM) -r "$(1)/confs.$(strip $(supplier)).censored"; \
	else \
		find "$(1)" -maxdepth 1 -type d -name "confs.*.censored" -exec $(RM) -r {} + 2>/dev/null || true; \
	fi
endef

clean_censor_repo: check_supplier
	@$(call cawk_run_guard,repo)
	$(call cawk_censor_clean,$(CONFS_PATH)/repo)
	$(ECHO) "cawk clean_censor_repo done: $(CONFS_PATH)/repo ----"

clean_censor_run: check_supplier
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(call cawk_censor_clean,$(CONFS_PATH)/run)
	$(ECHO) "cawk clean_censor_run done: $(CONFS_PATH)/run ----"
else
	@$(call cawk_run_guard,run_$(audit))
	$(call cawk_censor_clean,$(CONFS_PATH)/run_$(audit))
	$(ECHO) "cawk clean_censor_run audit=$(audit) done: $(CONFS_PATH)/run_$(audit) ----"
endif

clean_censor_run_audit: check_supplier
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) clean_censor_run audit=$$dir || exit 1; \
	done

# $(1) = logs/reports directory of the assessment (logs/repo, reports/run, ...)
# removes the $(1).censored directory only (never $(1) itself)
define cawk_censor_clean_dir
	$(RM) -f -r "$(1).censored"
endef

clean_censor_logs_repo: check_supplier
	@$(call cawk_run_guard,repo)
	$(call cawk_censor_clean_dir,$(LOGS_PATH)/repo)
	$(ECHO) "cawk clean_censor_logs_repo done: $(LOGS_PATH)/repo.censored ----"

clean_censor_logs_run: check_supplier
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(call cawk_censor_clean_dir,$(LOGS_PATH)/run)
	$(ECHO) "cawk clean_censor_logs_run done: $(LOGS_PATH)/run.censored ----"
else
	@$(call cawk_run_guard,run_$(audit))
	$(call cawk_censor_clean_dir,$(LOGS_PATH)/run_$(audit))
	$(ECHO) "cawk clean_censor_logs_run audit=$(audit) done: $(LOGS_PATH)/run_$(audit).censored ----"
endif

clean_censor_logs_run_audit: check_supplier
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) clean_censor_logs_run audit=$$dir || exit 1; \
	done

clean_censor_report_repo: check_supplier
	@$(call cawk_run_guard,repo)
	$(call cawk_censor_clean_dir,$(REPORT_PATH)/repo)
	$(ECHO) "cawk clean_censor_report_repo done: $(REPORT_PATH)/repo.censored ----"

clean_censor_report_run: check_supplier
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(call cawk_censor_clean_dir,$(REPORT_PATH)/run)
	$(ECHO) "cawk clean_censor_report_run done: $(REPORT_PATH)/run.censored ----"
else
	@$(call cawk_run_guard,run_$(audit))
	$(call cawk_censor_clean_dir,$(REPORT_PATH)/run_$(audit))
	$(ECHO) "cawk clean_censor_report_run audit=$(audit) done: $(REPORT_PATH)/run_$(audit).censored ----"
endif

clean_censor_report_run_audit: check_supplier
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) clean_censor_report_run audit=$$dir || exit 1; \
	done

clean_tmp:
	@$(call cawk_tree_guard)
	find $(TESTS_TMP) -mindepth 1 -maxdepth 1 ! -name .gitkeep ! -name work -exec rm -rf {} + || { $(ECHO) "cawk error: clean_tmp cannot empty $(TESTS_TMP) ----"; exit 1; }
	$(ECHO_INFO) "cawk clean_tmp done ----"

# clean_tmp_audit : same as clean_tmp but scoped to one audit (audit=<name>): only the pid/context-tagged
# files of that audit are removed (tmp/*.<audit>.*, tmp/check_start.run_<audit>, tmp/logo_html.run_<audit>.b64),
# so a concurrent check_run audit=<other> never loses its generated makefiles in tmp/
#
# The files of a context are matched by their ANCHORED prefix (Makefile.<tag>.*, conf_list_files.<tag>.*,
# conf_list_tests.<tag>.*, catalog_tests.<tag>.txt, catalog_exceptions.<tag>.txt, logo_html.<tag>.b64,
# check_start.<context>: tag = repo, run or the audit name, context = repo, run or run_<audit>), never by a
# word inside the name: an audit named like a supplier or psirt cannot reach the files of another context
# (the names repo and run are reserved by check_supplier)
define cawk_clean_tmp_ctx
find $(TESTS_TMP) -maxdepth 1 -type f \( -name "Makefile.$(1).*" -o -name "conf_list_files.$(1).*" -o -name "conf_list_tests.$(1).*" -o -name "catalog_tests.$(1).txt" -o -name "catalog_exceptions.$(1).txt" -o -name "check_start.$(2)" -o -name "logo_html.$(1).b64" \) -delete 2>/dev/null || true
endef

clean_tmp_audit:
	@$(if $(strip $(audit)),$(call cawk_run_guard,run_$(strip $(audit))),:)
	@if [ -z "$(strip $(audit))" ]; then \
		$(ECHO) "cawk error: audit= must be set to run clean_tmp_audit ----"; exit 1; \
	else \
		$(call cawk_clean_tmp_ctx,$(strip $(audit)),run_$(strip $(audit))); \
		$(ECHO_INFO) "cawk clean_tmp_audit audit=$(strip $(audit)) done ----"; \
	fi

# clean_tmp_repo / clean_tmp_run : the same for the contexts repo and run (check_repo, check_run and sync_run without audit=)
clean_tmp_repo:
	@$(call cawk_run_guard,repo)
	@$(call cawk_clean_tmp_ctx,repo,repo); $(ECHO_INFO) "cawk clean_tmp_repo done ----"

clean_tmp_run:
	@$(call cawk_run_guard,run)
	@$(call cawk_clean_tmp_ctx,run,run); $(ECHO_INFO) "cawk clean_tmp_run done ----"

# clean_logs_repo/clean_logs_run are called by check_repo/check_run at the start of each
# assessment, so a run's logs only ever reflect that run. clean_logs itself (the cross-scope
# variant purging $(LOGS_PATH) as a whole, including the top-level *.all.err files) stays a
# manual-only target — it is not a dependency of clean/clean_force/check_* — since it also
# reaches audits/scopes outside the one currently being checked.
# Logs are scoped under $(LOGS_PATH)/repo, $(LOGS_PATH)/run and $(LOGS_PATH)/run_<audit>
# (plus a few cross-audit *.all.err files staying at the top level), so no -maxdepth here.
clean_logs:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_logs ----"; \
		exit 1; \
	fi
	@$(call cawk_tree_guard)
	find $(LOGS_PATH) -type f -name "*.err" -delete 2>/dev/null || true
	$(ECHO) "cawk clean_logs done: $(LOGS_PATH) ----"

clean_logs_repo:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_logs_repo ----"; \
		exit 1; \
	fi
	@$(call cawk_run_guard,repo)
	$(RM) -f $(LOGS_PATH)/repo/*.err 2>/dev/null || true
	$(ECHO_INFO) "cawk clean_logs_repo done: $(LOGS_PATH)/repo ----"

clean_logs_run:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_logs_run ----"; \
		exit 1; \
	fi
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(RM) -f $(LOGS_PATH)/run/*.err 2>/dev/null || true
	$(ECHO_INFO) "cawk clean_logs_run done: $(LOGS_PATH)/run ----"
else
	$(call cawk_run_guard,run_$(audit))
	$(RM) -f $(LOGS_PATH)/run_$(audit)/*.err 2>/dev/null || true
	$(ECHO_INFO) "cawk clean_logs_run audit=$(audit) done: $(LOGS_PATH)/run_$(audit) ----"
endif

clean_logs_run_audit:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_logs_run_audit ----"; \
		exit 1; \
	fi
	@$(RUN_DIRS_FIND) | while read -r dir; do \
		$(GMAKE) clean_logs_run audit=$$dir || exit 1; \
	done

# clean_logs_check_repo / clean_logs_check_run [audit=]: what check_repo / check_run purge at their start, only the .err an assessment writes
# (check.<tag>.err and the phases moved from logs/phase_err_<context>), never the .err of the flows (FLOW_ERR_NAMES: sync_run, preaudit, collect, email, backup, restore...)
clean_logs_check_repo:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_logs_check_repo ----"; \
		exit 1; \
	fi
	@$(call cawk_run_guard,repo)
	$(call cawk_clean_logs_check,$(LOGS_PATH)/repo)

clean_logs_check_run:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_logs_check_run ----"; \
		exit 1; \
	fi
ifeq ($(strip $(audit)),)
	$(call cawk_lock_guard)
	$(call cawk_clean_logs_check,$(LOGS_PATH)/run)
else
	$(call cawk_run_guard,run_$(audit))
	$(call cawk_clean_logs_check,$(LOGS_PATH)/run_$(audit))
endif

# clean_force : never the archives (clean_archive_* and clean_archive_force only)
clean_force:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_force ----"; \
		exit 1; \
	fi
	@$(call cawk_tree_guard)
	@$(ECHO) "FORCE='$(FORCE)'. Proceeding with clean_force..."
	$(GMAKE) clean clean_report_repo clean_backup clean_report_run clean_report_run_audit clean_censor_repo clean_censor_run clean_censor_run_audit clean_censor_logs_repo clean_censor_logs_run clean_censor_logs_run_audit clean_censor_report_repo clean_censor_report_run clean_censor_report_run_audit
	@$(ECHO) "cawk clean_force done ----"

# clean_archive_force : the archives of every context at once (age rule of cawk_archive_purge), FORCE=yes required
clean_archive_force:
	@if [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run clean_archive_force ----"; \
		exit 1; \
	fi
	@$(call cawk_tree_guard)
	$(call cawk_archive_purge,$(REPORT_PATH)/*/archives,$(REPORT_PATH)/*/archives)

# clean_archive_older : deprecated name of clean_archive_force, only a warning (nothing is removed, exit 0)
clean_archive_older:
	@$(ECHO) "cawk warning: clean_archive_older is deprecated and removes nothing, use $(GMAKE) clean_archive_force FORCE=yes ----"


