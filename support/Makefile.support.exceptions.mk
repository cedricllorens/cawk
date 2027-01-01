# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : exception rule management (exceptions_build*, exceptions sync)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  exceptions_build exceptions_build_repo exceptions_build_run exceptions_fill_all exceptions_fill_repo exceptions_fill_run exceptions_repo  \
  exceptions_run exceptions_run_audit exceptions_run_audit_copy exceptions_run_copy

exceptions_repo: check_hold_repo.exceptions_repo
	$(ECHO_INFO) "cawk exceptions_repo start ----"
	mkdir -p $(LOGS_PATH)/repo
	: > $(LOGS_PATH)/repo/exceptions.repo.err
	$(call cawk_exceptions_compile,$(EXCEPTION_PATH)/repo,$(LOGS_PATH)/repo/exceptions.repo.err)
	@if [ -s $(LOGS_PATH)/repo/exceptions.repo.err ]; then \
		m="exceptions_repo failed (see $(LOGS_PATH)/repo/exceptions.repo.err)"; $(call cawk_log_fail,$(LOGS_PATH)/repo/exceptions.repo.err,$(LOGS_PATH)/repo/exceptions.repo.err); \
	fi
	$(ECHO_INFO) "cawk exceptions_repo done ----"
	@$(call cawk_repo_release,exceptions_repo)

exceptions_run: check_audit check_hold.exceptions_run
	$(ECHO_INFO) "cawk exceptions_run$(if $(strip $(audit)), audit=$(strip $(audit))) start ----"
ifeq ($(strip $(audit)),)
	mkdir -p $(LOGS_PATH)/run
	: > $(LOGS_PATH)/run/exceptions.run.err
	$(call cawk_exceptions_compile,$(EXCEPTION_PATH)/run,$(LOGS_PATH)/run/exceptions.run.err)
	@if [ -s $(LOGS_PATH)/run/exceptions.run.err ]; then \
		m="exceptions_run failed (see $(LOGS_PATH)/run/exceptions.run.err)"; $(call cawk_log_fail,$(LOGS_PATH)/run/exceptions.run.err,$(LOGS_PATH)/run/exceptions.run.err); \
	fi
else
	mkdir -p $(LOGS_PATH)/run_$(audit)
	: > $(LOGS_PATH)/run_$(audit)/exceptions.$(audit).err
	$(call cawk_exceptions_compile,$(EXCEPTION_PATH)/run_$(audit),$(LOGS_PATH)/run_$(audit)/exceptions.$(audit).err)
	@if [ -s $(LOGS_PATH)/run_$(audit)/exceptions.$(audit).err ]; then \
		m="exceptions_run failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/exceptions.$(audit).err)"; $(call cawk_log_fail,$(LOGS_PATH)/run_$(audit)/exceptions.$(audit).err,$(LOGS_PATH)/run_$(audit)/exceptions.$(audit).err); \
	fi
endif
	$(ECHO_INFO) "cawk exceptions_run$(if $(strip $(audit)), audit=$(strip $(audit))) done ----"
	@$(call cawk_flow_release,exceptions_run)

exceptions_run_audit:
	$(EXC_DIRS_FIND) | while read -r audit; do \
		$(GMAKE) exceptions_run audit=$$audit || exit 1; \
	done
	$(ECHO) "cawk exceptions_run_audit done ----"

# db_exception.txt is rewritten ATOMICALLY like db_info.txt (cawk_db_refresh: temporary file renamed under ONE
# db lock section). The exceptions_fill_* targets are internal (no lock): they append to $$CAWK_DB_OUT

exceptions_fill_repo:
	@if [ -d exceptions/repo ]; then \
		$(call cawk_fill_files,exceptions/repo,-name "*.m4",common/catalog_build_exceptions_db.gawk,repo,exceptions_fill) ;\
	else \
		m="exceptions/repo directory does not exist"; $(call cawk_phase_err,exceptions_dir) ;\
	fi

exceptions_fill_run:
ifeq ($(strip $(audit)),)
	@if [ -d exceptions/run ]; then \
		$(call cawk_fill_files,exceptions/run,-name "*.m4",common/catalog_build_exceptions_db.gawk,run,exceptions_fill) ;\
	else \
		m="exceptions/run directory does not exist"; $(call cawk_phase_err,exceptions_dir) ;\
	fi
else
	@if [ -d exceptions/run_$(audit) ]; then \
		$(call cawk_fill_files,exceptions/run_$(audit),-name "*.m4",common/catalog_build_exceptions_db.gawk,$(audit),exceptions_fill) ;\
	else \
		m="exceptions/run_$(audit) directory does not exist"; $(call cawk_phase_err,exceptions_dir) ;\
	fi
endif

exceptions_fill_all:
	@$(GMAKE) exceptions_fill_repo && $(GMAKE) exceptions_fill_run audit= && { \
	for audit in $$($(EXC_DIRS_FIND)); do $(GMAKE) exceptions_fill_run audit=$$audit || exit 1; done; }

exceptions_build_repo: tests_target_common
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_exception.txt,repo,$(GMAKE) exceptions_fill_repo); }
	$(ECHO) "cawk exceptions_build_repo done ----"

exceptions_build_run: tests_target_common
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_exception.txt,$(if $(strip $(audit)),$(strip $(audit)),run),$(GMAKE) exceptions_fill_run audit=$(audit)); }
	$(ECHO) "cawk exceptions_build_run$(if $(strip $(audit)), audit=$(audit)) done ----"

# db_exception.txt is read by the exceptions catalog: built by exceptions_build when missing (rechecked under the lock)
$(DATABASE_EXCEPTION):
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { [ -s $@ ] || $(GMAKE) exceptions_build; }

exceptions_build: tests_target_common
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_exception.txt,,$(GMAKE) exceptions_fill_all); }
	$(ECHO) "cawk exceptions_build done ----"

# -----
# NO OVERWRITE : if exceptions exist at target, exceptions are not copied
# -----
exceptions_run_copy: check_not_exclusive check_hold.exceptions_run_copy
	@RUN_TARGET="$(EXCEPTION_PATH)/run"; \
	if [ -n "$(audit)" ]; then RUN_TARGET="$(EXCEPTION_PATH)/run_$(audit)"; fi; \
	E="$(call cawk_copy_errfile,exceptions_copy)"; \
	mkdir -p "$$(dirname "$$E")" && : > "$$E" || { $(ECHO) "cawk error: cannot write $$E ----"; exit 1; }; \
	$(ECHO) "cawk exceptions_run_copy to=$$RUN_TARGET start ----"; \
	mkdir -p $$RUN_TARGET || { m="cannot create $$RUN_TARGET"; $(call cawk_log_msg,error,"$$E"); }; \
	for file in $(EXCEPTION_PATH)/repo/*.m4; do \
		[ -f "$$file" ] || continue; \
		if [ ! -f "$$RUN_TARGET/$$(basename $$file)" ]; then \
			r=$$(cp -v $$file $$RUN_TARGET/ 2>&1) && echo "$$r" || { m="cannot copy $$file to $$RUN_TARGET/: $$(echo "$$r" | tail -n 1)"; $(call cawk_log_msg,error,"$$E"); }; \
		else \
			$(ECHO) "cawk skip $$(basename $$file) already exists in $$RUN_TARGET ----"; \
		fi; \
	done; \
	$(call cawk_err_summary,"$$E"); \
	$(ECHO) "cawk exceptions_run_copy to=$$RUN_TARGET done ----"
	@$(call cawk_flow_release,exceptions_run_copy)

exceptions_run_audit_copy:
	find -L $(REPORT_PATH) -maxdepth 1 -name 'run_*' -type d 2>/dev/null | sed 's|^$(REPORT_PATH)/run_||' | sort -u | while read -r dir; do \
		$(GMAKE) exceptions_run_copy audit=$$dir || exit 1; \
	done
	$(ECHO) "cawk exceptions_run_audit_copy done ----"


