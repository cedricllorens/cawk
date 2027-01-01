# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : backup, restore and migrate of the user data (backup_run*, restore_run*, migrate)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  backup_run backup_run_audit migrate restore_run  \
  restore_run_audit restore_refresh

# restore_refresh: the update of what cawk ships, pushed right after a restore (a restore writes back, possibly from an older version, the files of database/ that hold a copy of a shipped reference):
# - $(NIST_REFERENCE) and $(SPECIAL_COMMON): copied from common/database when older (the NIST copy and the special functions of the user saved once as .orig, with a `cawk warning:`)
# - check_censor_core: the include of the core censor rules put back in database/censor/censor_regex.m4 (the previous file kept as .orig)
# - database/censor/censor_regex: generated, rebuilt from the restored m4 and the shipped core (never kept from the backup: a restore gives it an arbitrary date)
# - check_special_common, check_deprecated_files: what no rule repairs is reported (a restored old file)
# the steps run in this order (two sub-makes, so the order holds under `gmake -j`); a warning never fails, a failed copy or a failed m4 is a cawk error (exit 1); no audit= and no clean: it only reads the shipped files
# called by the last recipe line of restore_run and restore_run_audit (migrate runs restore_run_audit); add every new copy of a shipped reference here (CAWK_CODE_RULES.md, golden rule no system function exposed to a backup restore)
restore_refresh:
	@$(call cawk_excl_check)
	@$(GMAKE) --no-print-directory check_censor_core $(NIST_REFERENCE) $(SPECIAL_COMMON); rc=$$?; $(call cawk_restore_collect); if [ $$rc -ne 0 ]; then m="restore_refresh failed to update the shipped references (see the lines above)"; $(call cawk_restore_msg,error); exit 1; fi
	@rm -f $(DATABASE_PATH)/censor/censor_regex; $(GMAKE) --no-print-directory $(DATABASE_PATH)/censor/censor_regex check_special_common check_deprecated_files; rc=$$?; $(call cawk_restore_collect); if [ $$rc -ne 0 ]; then m="restore_refresh failed to rebuild $(DATABASE_PATH)/censor/censor_regex or to check the restored files (see the lines above)"; $(call cawk_restore_msg,error); exit 1; fi
	@$(ECHO) "cawk restore_refresh done ----"

# the flows backup and restore (golden rule "errors and warnings in the .err"): the messages of cawk, errors and warnings together, in
# logs/run_<audit>/backup.<audit>.err and restore.<audit>.err (logs/backup.all.err and restore.all.err without audit=), reset at the start;
# the stderr of tar (and of find, gzip) goes to <flow>_tool.<audit>.err (counted only through the error line saying the tool failed), written
# first in tmp/ with the pid in its name: the archive does not hold it and an extraction cannot overwrite it
backup_run: check_begin_exclusive clean
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
	exit 1
else
	@E=$(LOGS_PATH)/run_$(audit)/backup.$(audit).err; TOOL=$(LOGS_PATH)/run_$(audit)/backup_tool.$(audit).err; T=$(TESTS_TMP)/backup_tool.$(audit).$$$$.err; A=backup/run_audit_$(audit)_$(TODAY); \
	mkdir -p $(LOGS_PATH)/run_$(audit) $(TESTS_TMP) && : > "$$E" && : > "$$T" || { $(ECHO) "cawk error: cannot write $$E ----"; exit 1; }; \
	$(RM) -f $$A.tar.gz $$A.tar; \
	find confs/run_$(audit) -type l -exec rm {} \; 2>/dev/null || true; \
	if find confs/run_$(audit) logs/run_$(audit) tests/run_$(audit) exceptions/run_$(audit) reports/run_$(audit) $(wildcard $(DATA_SET_PATH)/run_$(audit)) -type f -print0 2>>"$$T" | tar cvf $$A.$$$$.tar --null -T - >/dev/null 2>>"$$T" \
		&& gzip $$A.$$$$.tar 2>>"$$T" \
		&& mv -f $$A.$$$$.tar.gz $$A.tar.gz 2>>"$$T"; then rc=0; else rc=1; rm -f $$A.$$$$.tar $$A.$$$$.tar.gz; fi; \
	mv -f "$$T" "$$TOOL" || { m="cannot move $$T to $$TOOL"; $(call cawk_flow_log,error,backup,$(audit)); rc=1; }; \
	if [ $$rc -ne 0 ]; then m="backup for $(audit) failed (see $$TOOL)"; $(call cawk_flow_fail,backup,$(audit),$$TOOL); fi; \
	$(call cawk_flow_end,backup,$(audit)); \
	$(ECHO) "cawk backup_run audit=$(audit) done: $$A.tar.gz ----"
	@$(call cawk_excl_end)
endif

backup_run_audit: check_begin_exclusive clean
	@E=$(LOGS_PATH)/backup.all.err; TOOL=$(LOGS_PATH)/backup_tool.all.err; T=$(TESTS_TMP)/backup_tool.all.$$$$.err; A=backup/run_audit_$(TODAY); \
	mkdir -p $(LOGS_PATH) $(TESTS_TMP) && : > "$$E" && : > "$$T" || { $(ECHO) "cawk error: cannot write $$E ----"; exit 1; }; \
	$(RM) -f $$A.tar.gz $$A.tar; \
	find -H confs -path 'confs/run_*' -type l -delete 2>/dev/null || true; \
	if find -H $(DATABASE_PATH) logs confs tests exceptions reports -type f \( -path '$(DATABASE_PATH)/*' -o -path 'logs/run_*' -o -path 'confs/run_*' -o -path 'tests/run_*' -o -path 'exceptions/run_*' -o -path 'reports/run_*' \) -print0 2>>"$$T" | tar cvf $$A.$$$$.tar --null -T - >/dev/null 2>>"$$T" \
		&& gzip $$A.$$$$.tar 2>>"$$T" \
		&& mv -f $$A.$$$$.tar.gz $$A.tar.gz 2>>"$$T"; then rc=0; else rc=1; rm -f $$A.$$$$.tar $$A.$$$$.tar.gz; fi; \
	mv -f "$$T" "$$TOOL" || { m="cannot move $$T to $$TOOL"; $(call cawk_log_msg,error,"$$E"); rc=1; }; \
	if [ $$rc -ne 0 ]; then m="backup for all audits failed (see $$TOOL)"; $(call cawk_log_fail,"$$E",$$E $$TOOL); fi; \
	$(call cawk_err_summary,$$E)
	$(GMAKE) list_audit
	$(ECHO) "cawk backup_run_audit done: all audits in backup/run_audit_$(TODAY).tar.gz ----"
	@$(call cawk_excl_end)

# EXCLUSIVE: backup_run, backup_run_audit, restore_run, restore_run_audit and migrate run with no audit running (check_begin_exclusive,
# first prerequisite, before clean: refused while any run marker or db lock of another process lives) and nothing else starts meanwhile
# (assessments, create_audit, delete_audit, database writes are refused until the end, see support/Makefile.support.lock.mk); the last recipe line removes the marker
# restore_run: the .err is reset after the extraction too (the archive may bring back an older restore.<audit>.err), nothing is written before it that the extraction could erase
restore_run: check_begin_exclusive clean
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= and file= must be set (usage: $(GMAKE) restore_run audit=<name> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
else
ifeq ($(strip $(file)),)
	$(ECHO) "cawk error: audit= and file= must be set (usage: $(GMAKE) restore_run audit=<name> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
else
	@E=$(LOGS_PATH)/run_$(audit)/restore.$(audit).err; TOOL=$(LOGS_PATH)/run_$(audit)/restore_tool.$(audit).err; T=$(TESTS_TMP)/restore_tool.$(audit).$$$$.err; \
	mkdir -p $(LOGS_PATH)/run_$(audit) $(TESTS_TMP) && : > "$$E" && : > "$$T" || { $(ECHO) "cawk error: cannot write $$E ----"; exit 1; }; \
	[ -f $(file) ] || { m="file $(file) does not exist"; $(call cawk_flow_fail,restore,$(audit)); }; \
	if tar -xzvf $(file) >/dev/null 2>"$$T"; then rc=0; else rc=1; fi; \
	: > "$$E"; mv -f "$$T" "$$TOOL" || { m="cannot move $$T to $$TOOL"; $(call cawk_flow_log,error,restore,$(audit)); rc=1; }; \
	if [ $$rc -ne 0 ]; then m="restore_run $(audit) failed (see $$TOOL)"; $(call cawk_flow_fail,restore,$(audit),$$TOOL); fi; \
	mkdir -p confs/run_$(audit) 2>/dev/null || true; \
	$(ECHO) "cawk creating the audit confs directory (empty case): confs/run_$(audit)"; \
	CAWK_RESTORE_ERR="$$E" $(GMAKE) --no-print-directory restore_refresh || { $(call cawk_flow_end,restore,$(audit)); exit 1; }; \
	$(call cawk_flow_end,restore,$(audit)); \
	$(ECHO) "cawk restore_run audit=$(audit) done ----"
	@$(call cawk_excl_end)
endif
endif

restore_run_audit: check_begin_exclusive clean
ifeq ($(strip $(file)),)
	$(ECHO) "cawk error: file= must be set (usage: $(GMAKE) <target> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
else
	@E=$(LOGS_PATH)/restore.all.err; TOOL=$(LOGS_PATH)/restore_tool.all.err; T=$(TESTS_TMP)/restore_tool.all.$$$$.err; \
	mkdir -p $(LOGS_PATH) $(TESTS_TMP) && : > "$$E" && : > "$$T" || { $(ECHO) "cawk error: cannot write $$E ----"; exit 1; }; \
	[ -f $(file) ] || { m="file $(file) does not exist"; $(call cawk_log_fail,"$$E",$$E); }; \
	if tar -xzvf $(file) >/dev/null 2>"$$T"; then rc=0; else rc=1; fi; \
	mv -f "$$T" "$$TOOL" || { m="cannot move $$T to $$TOOL"; $(call cawk_log_msg,error,"$$E"); rc=1; }; \
	if [ $$rc -ne 0 ]; then m="restore_run_audit failed (see $$TOOL)"; $(call cawk_log_fail,"$$E",$$E $$TOOL); fi; \
	for dir in $$(find -L tests -name '*run_*' -type d | grep -o 'run_[^/]*'); do \
		mkdir -p confs/$$dir 2>/dev/null || true; \
		$(ECHO) "cawk creating the audit directory (empty case): confs/$$dir"; \
	done; \
	CAWK_RESTORE_ERR="$$E" $(GMAKE) --no-print-directory restore_refresh || { $(call cawk_err_summary,$$E); exit 1; }; \
	$(call cawk_err_summary,$$E); \
	$(ECHO) "cawk restore_run_audit done ----"
	@$(call cawk_excl_end)
endif

migrate: check_begin_exclusive
ifeq ($(strip $(file)),)
	$(ECHO) "cawk error: file= must be set (usage: $(GMAKE) <target> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
endif
	cp $(file) backup/
	$(GMAKE) restore_run_audit file=backup/$(notdir $(file))
	$(GMAKE) tests_run_audit_copy
	$(GMAKE) exceptions_run_audit_copy
	$(GMAKE) catalog_build
	$(GMAKE) exceptions_build
	$(ECHO) "cawk migrate file=$(file) done ----"
	@$(call cawk_excl_end)
