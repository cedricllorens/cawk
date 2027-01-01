# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : audit lifecycle: create_audit, delete_audit, delete_audit_force, list_audit, status, check_audit (early audit= validation)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  create_audit delete_audit delete_audit_force list_audit check_audit status

# first prerequisite of the audit= targets running a heavy chain: fail before any clean, build or scan
# no audit= is valid (context run, or every audit for status); audit= given empty is refused;
# a named audit must be listed by list_audit (exact name, no regex) BEFORE any mkdir, so no name can create a path
# outside the cawk tree; then every missing directory of cawk_audit_dirs is recreated empty (never its content)
check_audit:
	@$(call cawk_excl_check); \
	if [ "$(origin audit)" = "command line" ] && [ -z "$(strip $(audit))" ]; then \
		$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"; \
		exit 1; \
	fi; \
	if [ -n "$(strip $(audit))" ]; then \
		if ! $(RUN_DIRS_FIND) | grep -F -x -q -- "$(strip $(audit))"; then \
			$(ECHO) "cawk error: audit $(strip $(audit)) does not exist (create it with: $(GMAKE) create_audit audit=$(strip $(audit)), list the audits with: $(GMAKE) list_audit) ----"; \
			exit 1; \
		fi; \
		mkdir -p $(PHASE_ERR_DIR) || { $(ECHO) "cawk error: cannot create $(PHASE_ERR_DIR) ----"; exit 1; }; \
		for d in $(call cawk_audit_dirs,$(strip $(audit))); do \
			[ -d "$$d" ] && continue; \
			if [ -L "$$d" ]; then $(ECHO) "cawk error: audit $(strip $(audit)): $$d is a broken symbolic link (fix or remove it) ----"; exit 1; fi; \
			mkdir -p "$$d" || { $(ECHO) "cawk error: audit $(strip $(audit)): cannot create $$d ----"; exit 1; }; \
			m="audit $(strip $(audit)): missing directory $$d created"; $(call cawk_log_msg,warning,$(PHASE_ERR_DIR)/audit_dirs.warn); \
		done; \
	fi

# create_audit: ONE single db lock section for the whole creation (existence check, copies, db_*.txt lines,
# catalog_build_audit, exceptions_build) and the run marker run_<audit> for its whole duration, like delete_audit: a
# lock-respecting reader (exceptions_build, catalog_build, check_database) never sees a half-created audit, two
# create_audit of the same name cannot both pass the existence check (the second cp -r would nest repo/ inside the
# first copy), and delete_audit, check_run and the *_run_audit loops of the same audit are refused meanwhile.
# Every directory is copied into a ".new." staging sibling then renamed (cawk_dir_install): a reader that ignores the
# lock sees an audit complete or absent, never a truncated one, and an interrupted run leaves no broken audit.
# tests/run_<audit> is renamed last: it defines the audit (list_audit); the directories of cawk_audit_dirs exist before it
create_audit:
	@case "$(audit)" in repo|run) $(ECHO) "cawk error: audit name <$(audit)> is reserved (it is the tag of the contexts repo and run), choose another name ----"; exit 1;; esac
	@if [ -z "$(audit)" ]; then \
		$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"; \
		exit 1; \
	fi; \
	$(call cawk_run_begin,run_$(strip $(audit)),create_audit)
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db); $(call cawk_run_end,run_$(strip $(audit)),create_audit); rm -rf $(TESTS_PATH)/.new.run_$(audit).$$$$ $(EXCEPTION_PATH)/.new.run_$(audit).$$$$ $(CONFS_PATH)/.new.run_$(audit).$$$$ $(TESTS_PATH)/run_$(audit)/.new.*.$$$$ $(CONFS_PATH)/run_$(audit)/.new.*.$$$$ $(EXCEPTION_PATH)/run_$(audit)/.new.*.$$$$' EXIT INT TERM HUP && { ins=""; \
	if [ -z "$(supplier)" ]; then \
		for d in $(TESTS_PATH)/run_$(audit) $(EXCEPTION_PATH)/run_$(audit) $(CONFS_PATH)/run_$(audit) $(REPORT_PATH)/run_$(audit); do \
			if [ -e "$$d" ] || [ -L "$$d" ]; then $(ECHO) "cawk error: audit=$(audit) already exists ($$d is present) ----"; exit 1; fi; \
		done; \
		$(call cawk_dir_install,$(EXCEPTION_PATH)/repo,$(EXCEPTION_PATH)/run_$(audit)); \
		$(call cawk_dir_install,$(CONFS_PATH)/repo,$(CONFS_PATH)/run_$(audit)); \
		mkdir -p $(call cawk_audit_dirs,$(audit)) || { $(ECHO) "cawk error: cannot create the directories of audit $(audit) ----"; for x in $$ins; do $(RM) -r "$$x"; done; exit 1; }; \
		$(call cawk_dir_install,$(TESTS_PATH)/repo,$(TESTS_PATH)/run_$(audit)); \
	else \
		if [ ! -d "$(TESTS_PATH)/run_$(audit)" ]; then \
			$(ECHO) "cawk error: audit $(audit) does not exist (create it with: $(GMAKE) create_audit audit=$(audit), list the audits with: $(GMAKE) list_audit) ----"; \
			exit 1; \
		else \
			[ -d "$(TESTS_PATH)/repo/tests.$(supplier)" ] && [ ! -d "$(TESTS_PATH)/run_$(audit)/tests.$(supplier)" ] && { $(call cawk_dir_install,$(TESTS_PATH)/repo/tests.$(supplier),$(TESTS_PATH)/run_$(audit)/tests.$(supplier)); } || true; \
			[ -d "$(TESTS_PATH)/repo/tests.$(supplier).psirt" ] && [ ! -d "$(TESTS_PATH)/run_$(audit)/tests.$(supplier).psirt" ] && { $(call cawk_dir_install,$(TESTS_PATH)/repo/tests.$(supplier).psirt,$(TESTS_PATH)/run_$(audit)/tests.$(supplier).psirt); } || true; \
			[ -d "$(CONFS_PATH)/repo/confs.$(supplier)" ] && [ ! -d "$(CONFS_PATH)/run_$(audit)/confs.$(supplier)" ] && { $(call cawk_dir_install,$(CONFS_PATH)/repo/confs.$(supplier),$(CONFS_PATH)/run_$(audit)/confs.$(supplier)); } || true; \
			[ -f "$(EXCEPTION_PATH)/repo/exceptions.$(supplier).m4" ] && [ ! -f "$(EXCEPTION_PATH)/run_$(audit)/exceptions.$(supplier).m4" ] && cp "$(EXCEPTION_PATH)/repo/exceptions.$(supplier).m4" "$(EXCEPTION_PATH)/run_$(audit)/" || true; \
		fi; \
	fi; \
	if [ -z "$(supplier)" ]; then \
		$(EGREP) -q "^$(audit)$$" $(DATABASE_PATH)/db_preaudit.txt 2>/dev/null || $(GMAKE) database_preaudit_add audit=$(audit) || exit 1; \
		$(EGREP) -q "^$(audit)$$" $(DATABASE_PATH)/db_postaudit.txt 2>/dev/null || $(GMAKE) database_postaudit_add audit=$(audit) || exit 1; \
		$(EGREP) -q "^$(audit) " $(DATABASE_PATH)/db_email.txt 2>/dev/null || $(GMAKE) database_email_add audit=$(audit) dst=none cc=none || exit 1; \
		$(EGREP) -q "^$(audit) " $(DATABASE_PATH)/db_collect.txt 2>/dev/null || $(GMAKE) database_collect_add audit=$(audit) collector=none args=none || exit 1; \
		$(EGREP) -q "^$(audit) " $(DATABASE_PATH)/db_sync.txt 2>/dev/null || { mkdir -p $(DATABASE_PATH)/sync_scopes && { [ -f $(DATABASE_PATH)/sync_scopes/$(audit)_inventory_sync_scope.txt ] || : > $(DATABASE_PATH)/sync_scopes/$(audit)_inventory_sync_scope.txt; } && $(GMAKE) database_sync_add audit=$(audit) dir=none regexinventory=.* scope=$(DATABASE_PATH)/sync_scopes/$(audit)_inventory_sync_scope.txt regexos=.* regexpathexclude=none regexinventoryexclude=none; } || exit 1; \
		$(DATA_SET_SCRIPT) init "$(audit)" || exit 1; \
	fi; \
	$(GMAKE) catalog_build_audit audit=$(audit) && $(GMAKE) exceptions_build; }
	@$(call cawk_run_end,run_$(strip $(audit)),create_audit)
	$(ECHO) "cawk create_audit audit=$(audit) done ----"

# delete_audit: one single db lock section for the whole removal (directories, scope files, db_*.txt lines,
# catalog_build_audit, exceptions_build): a lock-respecting reader (check_database) never sees a half-deleted
# audit (directory gone, db line still present); the sub-makes skip their own acquire (CAWK_LOCK_HELD=db)
delete_audit:
	@if [ "$(FORCE)" = "yes" ] && [ -n "$(audit)" ]; then $(call cawk_run_guard,run_$(audit)); $(call cawk_run_begin,run_$(strip $(audit)),delete_audit); fi
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { if [ -z "$(audit)" ]; then \
		$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"; \
		exit 1; \
	elif [ "$(FORCE)" != "yes" ]; then \
		$(ECHO) "cawk error: FORCE=yes must be set to run delete_audit ----"; \
		exit 1; \
	elif [ ! -d "$(TESTS_PATH)/run_$(audit)" ] && [ ! -d "$(REPORT_PATH)/run_$(audit)" ]; then \
		$(ECHO) "cawk error: audit $(audit) does not exist (create it with: $(GMAKE) create_audit audit=$(audit), list the audits with: $(GMAKE) list_audit) ----"; exit 1; \
	elif [ -z "$(supplier)" ]; then \
		$(RM) -f -r $(TESTS_PATH)/run_$(audit); \
		$(RM) -f -r $(call cawk_audit_dirs,$(audit)); \
		$(RM) -f -r $(REPORT_PATH)/run_$(audit).censored; \
		$(RM) -f -r $(LOGS_PATH)/run_$(audit).censored; \
		$(RM) -f -r $(CONFS_PATH)/collect_$(audit); \
		$(RM) -f $(DATABASE_PATH)/sync_scopes/collect_$(audit).txt $(DATABASE_PATH)/sync_scopes/$(audit)_inventory_sync_scope.txt; \
		$(EGREP) "^$(audit) " $(DATABASE_PATH)/db_collect.txt > /dev/null 2>&1 && sed -i "/^$(audit) /d" $(DATABASE_PATH)/db_collect.txt || true; \
		$(EGREP) "^$(audit) " $(DATABASE_PATH)/db_sync.txt > /dev/null && sed -i "/^$(audit) /d" $(DATABASE_PATH)/db_sync.txt || true; \
		$(EGREP) "^$(audit)$$" $(DATABASE_PATH)/db_preaudit.txt > /dev/null 2>&1 && sed -i "/^$(audit)$$/d" $(DATABASE_PATH)/db_preaudit.txt || true; \
		$(EGREP) "^$(audit)$$" $(DATABASE_PATH)/db_postaudit.txt > /dev/null && sed -i "/^$(audit)$$/d" $(DATABASE_PATH)/db_postaudit.txt || true; \
		$(EGREP) "^$(audit) " $(DATABASE_PATH)/db_email.txt > /dev/null && sed -i "/^$(audit) /d" $(DATABASE_PATH)/db_email.txt || true; \
	else \
		$(RM) -f -r "$(TESTS_PATH)/run_$(audit)/tests.$(supplier)"; \
		$(RM) -f -r "$(TESTS_PATH)/run_$(audit)/tests.$(supplier).psirt"; \
		$(RM) -f -r "$(CONFS_PATH)/run_$(audit)/confs.$(supplier)"; \
		$(RM) -f "$(EXCEPTION_PATH)/run_$(audit)/exceptions.$(supplier).m4"; \
	fi; \
	$(GMAKE) catalog_build_audit audit=$(audit) && $(GMAKE) exceptions_build; }

	@if [ -z "$(supplier)" ]; then $(GMAKE) clean_tmp_audit audit=$(audit); fi
	@if [ -z "$(supplier)" ]; then $(RM) -r $(LOGS_PATH)/phase_err_run_$(strip $(audit)); fi
	$(ECHO) "cawk delete_audit audit=$(audit) done ----"
	@$(call cawk_run_end,run_$(strip $(audit)),delete_audit)

# delete_audit_force : delete_audit without the existence check, for a broken audit: clean never removes the
# run_<audit> directories, so an interrupted run can leave a partial audit that blocks create_audit with
# "already exists" while delete_audit refuses it ("does not exist"). Same guards as delete_audit: FORCE=yes,
# audit name charset, reserved names repo and run, run marker (never removes a context being assessed);
# removes what exists, with a cawk warning: when the audit is incomplete or absent; one single db lock
# section like delete_audit, so a lock-respecting reader never sees a half-deleted audit
delete_audit_force:
	@a='$(strip $(audit))'; if [ "$(FORCE)" = "yes" ] && printf '%s' "$$a" | grep -Eq '^[A-Za-z0-9_-]+$$' && [ "$$a" != repo ] && [ "$$a" != run ]; then $(call cawk_run_guard,run_$$a); $(call cawk_run_begin,run_$$a,delete_audit_force); fi
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { a='$(strip $(audit))'; \
		if [ -z "$$a" ]; then \
			$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) delete_audit_force audit=<name> FORCE=yes) ----"; \
			exit 1; \
		elif [ -n "$(strip $(supplier))" ]; then \
			$(ECHO) "cawk error: delete_audit_force removes the whole audit, no supplier= (use $(GMAKE) delete_audit audit=$$a supplier=SUPPLIER FORCE=yes) ----"; \
			exit 1; \
		elif [ "$(FORCE)" != "yes" ]; then \
			$(ECHO) "cawk error: FORCE=yes must be set to run delete_audit_force ----"; \
			exit 1; \
		elif ! printf '%s' "$$a" | grep -Eq '^[A-Za-z0-9_-]+$$'; then \
			$(ECHO) "cawk error: audit must only contain letters, digits, '_' and '-' ----"; \
			exit 1; \
		elif [ "$$a" = repo ] || [ "$$a" = run ]; then \
			$(ECHO) "cawk error: audit name <$$a> is reserved (it is the tag of the contexts repo and run), choose another name ----"; \
			exit 1; \
		else \
			n=0; miss=0; \
			for d in $(TESTS_PATH)/run_$$a $(EXCEPTION_PATH)/run_$$a $(CONFS_PATH)/run_$$a $(REPORT_PATH)/run_$$a; do \
				if [ -e "$$d" ] || [ -L "$$d" ]; then $(RM) -f -r "$$d"; n=$$((n+1)); else miss=1; fi; \
			done; \
			for d in $(call cawk_audit_dirs,$$a) $(REPORT_PATH)/run_$$a.censored $(LOGS_PATH)/run_$$a.censored $(CONFS_PATH)/collect_$$a; do \
				if [ -e "$$d" ] || [ -L "$$d" ]; then $(RM) -f -r "$$d"; n=$$((n+1)); fi; \
			done; \
			for f in $(DATABASE_PATH)/sync_scopes/collect_$$a.txt $(DATABASE_PATH)/sync_scopes/$${a}_inventory_sync_scope.txt; do \
				[ -e "$$f" ] && { rm -f "$$f"; n=$$((n+1)); }; \
			done; \
			$(EGREP) "^$$a " $(DATABASE_PATH)/db_collect.txt > /dev/null 2>&1 && { sed -i "/^$$a /d" $(DATABASE_PATH)/db_collect.txt; n=$$((n+1)); }; \
			$(EGREP) "^$$a " $(DATABASE_PATH)/db_sync.txt > /dev/null && { sed -i "/^$$a /d" $(DATABASE_PATH)/db_sync.txt; n=$$((n+1)); }; \
			$(EGREP) "^$$a$$" $(DATABASE_PATH)/db_preaudit.txt > /dev/null 2>&1 && { sed -i "/^$$a$$/d" $(DATABASE_PATH)/db_preaudit.txt; n=$$((n+1)); }; \
			$(EGREP) "^$$a$$" $(DATABASE_PATH)/db_postaudit.txt > /dev/null 2>&1 && { sed -i "/^$$a$$/d" $(DATABASE_PATH)/db_postaudit.txt; n=$$((n+1)); }; \
			$(EGREP) "^$$a " $(DATABASE_PATH)/db_email.txt > /dev/null && { sed -i "/^$$a /d" $(DATABASE_PATH)/db_email.txt; n=$$((n+1)); }; \
			if [ $$n -eq 0 ]; then \
				$(ECHO) "cawk warning: audit $$a does not exist, nothing to remove ----"; \
			elif [ $$miss -eq 1 ]; then \
				$(ECHO) "cawk warning: audit $$a is incomplete (broken audit), removed what existed ($$n path(s)) ----"; \
			fi; \
		fi; \
		$(GMAKE) catalog_build_audit audit=$(audit) && $(GMAKE) exceptions_build; }
	@$(GMAKE) clean_tmp_audit audit=$(audit)
	@$(RM) -r $(LOGS_PATH)/phase_err_run_$(strip $(audit))
	$(ECHO) "cawk delete_audit_force audit=$(audit) done ----"
	@$(call cawk_run_end,run_$(strip $(audit)),delete_audit_force)


list_audit:
	$(RUN_DIRS_FIND)
	$(ECHO) "cawk list_audit done ----"

# status : where an audit stands (confs, tests, last assessment, exceptions, censored files) and the next command; without audit= one block per audit
status: check_audit
	@if [ -n "$(strip $(audit))" ]; then sh support/audit_status.sh "$(strip $(audit))"; exit $$?; fi; \
	n=0; bad=0; for d in $(TESTS_PATH)/run_*; do \
		[ -d "$$d" ] || continue; a=$${d#$(TESTS_PATH)/run_}; \
		[ $$n -eq 0 ] || echo; n=$$((n + 1)); \
		$(GMAKE) --no-print-directory check_audit audit="$$a" && sh support/audit_status.sh "$$a" || bad=1; \
	done; \
	if [ $$n -eq 0 ]; then $(ECHO) "cawk status: no audit yet (create one with: $(GMAKE) create_audit audit=<name>) ----"; fi; \
	[ $$bad -eq 0 ] || { $(ECHO) "cawk error: at least one audit is incomplete (see above) ----"; exit 1; }
