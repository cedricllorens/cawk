# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2026 by Cedric Llorens
# ------------------------------------------------------------
# role : backup, restore and migrate of the user data (backup_run*, restore_run*, migrate)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  backup_run backup_run_audit migrate restore_run  \
  restore_run_audit

backup_run: clean
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
	exit 1
else
	$(RM) -f backup/run_audit_$(audit)_$(TODAY).tar.gz backup/run_audit_$(audit)_$(TODAY).tar
	find confs/run_$(audit) -type l -exec rm {} \; 2>/dev/null || true
	mkdir -p $(LOGS_PATH)/run_$(audit)
	find confs/run_$(audit) logs/run_$(audit) tests/run_$(audit) exceptions/run_$(audit) reports/run_$(audit) $(wildcard $(DATA_SET_PATH)/run_$(audit)) -type f -print0 | tar cvf backup/run_audit_$(audit)_$(TODAY).$$$$.tar --null -T - >/dev/null 2>$(LOGS_PATH)/run_$(audit)/backup.$(audit).err \
		&& gzip backup/run_audit_$(audit)_$(TODAY).$$$$.tar \
		&& mv -f backup/run_audit_$(audit)_$(TODAY).$$$$.tar.gz backup/run_audit_$(audit)_$(TODAY).tar.gz \
		|| { $(ECHO) "cawk error: backup for $(audit) failed (see $(LOGS_PATH)/run_$(audit)/backup.$(audit).err) ----"; rm -f backup/run_audit_$(audit)_$(TODAY).$$$$.tar backup/run_audit_$(audit)_$(TODAY).$$$$.tar.gz; exit 1; }
	$(ECHO) "cawk backup_run $(audit) done in backup/run_audit_$(audit)_$(TODAY).tar.gz ----"
endif

backup_run_audit: clean
	$(RM) -f backup/run_audit_$(TODAY).tar.gz backup/run_audit_$(TODAY).tar
	find -H confs -path 'confs/run_*' -type l -delete 2>/dev/null || true
	find -H $(DATABASE_PATH) logs confs tests exceptions reports -type f \( -path '$(DATABASE_PATH)/*' -o -path 'logs/run_*' -o -path 'confs/run_*' -o -path 'tests/run_*' -o -path 'exceptions/run_*' -o -path 'reports/run_*' \) -print0 | tar cvf backup/run_audit_$(TODAY).$$$$.tar --null -T - >/dev/null 2>$(LOGS_PATH)/backup.all.err \
		&& gzip backup/run_audit_$(TODAY).$$$$.tar \
		&& mv -f backup/run_audit_$(TODAY).$$$$.tar.gz backup/run_audit_$(TODAY).tar.gz \
		|| { $(ECHO) "cawk error: backup for all audits failed (see $(LOGS_PATH)/backup.all.err) ----"; rm -f backup/run_audit_$(TODAY).$$$$.tar backup/run_audit_$(TODAY).$$$$.tar.gz; exit 1; }
	$(GMAKE) list_audit
	$(ECHO) "cawk backup_run_audit all audits done in backup/run_audit_$(TODAY).tar.gz ----"

restore_run: clean
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= and file= must be set (usage: $(GMAKE) restore_run audit=<name> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
else
ifeq ($(strip $(file)),)
	$(ECHO) "cawk error: audit= and file= must be set (usage: $(GMAKE) restore_run audit=<name> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
else
	mkdir -p $(LOGS_PATH)/run_$(audit)
	if [ -f $(file) ]; then \
		if tar -xzvf $(file) >/dev/null 2>$(LOGS_PATH)/run_$(audit)/restore.$(audit).err; then \
			$(ECHO) "cawk restore_run $(audit) done ----"; \
		else \
			$(ECHO) "cawk error: restore_run $(audit) failed (see $(LOGS_PATH)/run_$(audit)/restore.$(audit).err) ----"; exit 1; \
		fi; \
	else \
		$(ECHO) "cawk error: file $(file) does not exist ----"; exit 1; \
	fi
	mkdir -p confs/run_$(audit) 2>/dev/null || true
	$(ECHO) "cawk creating the audit confs directory (empty case): confs/run_$(audit)"
endif
endif

restore_run_audit: clean
ifeq ($(strip $(file)),)
	$(ECHO) "cawk error: file= must be set (usage: $(GMAKE) <target> file=backup/<file>.tar.gz, list the backups with: ls backup) ----"
	exit 1
else
	if [ -f $(file) ]; then \
		if tar -xzvf $(file) >/dev/null 2>$(LOGS_PATH)/restore.all.err; then \
			$(ECHO) "cawk restore_run_audit done ----"; \
		else \
			$(ECHO) "cawk error: restore_run_audit failed (see $(LOGS_PATH)/restore.all.err) ----"; exit 1; \
		fi; \
	else \
		$(ECHO) "cawk error: file $(file) does not exist ----"; exit 1; \
	fi
endif
	@for dir in $$(find -L tests -name '*run_*' -type d | grep -o 'run_[^/]*'); do \
		mkdir -p confs/$$dir 2>/dev/null || true; \
		$(ECHO) "cawk creating the audit directory (empty case): confs/$$dir"; \
	done

migrate:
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
	$(ECHO) "cawk migrate $(file) done ----"
