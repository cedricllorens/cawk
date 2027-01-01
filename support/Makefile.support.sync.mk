# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : config synchronization: sync_run*, sync_teststoconfs_run, sync_exceptionstoconfs_run (supplier detection of every conf)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
	detect_conf sync_exceptionstoconfs_run sync_exceptionstoconfs_run_audit sync_psirt sync_run  \
	sync_run_audit sync_teststoconfs_run sync_teststoconfs_run_audit

# detect_conf in=FILE : supplier detected by the sync for one configuration and the evidence (line or regexes found), nothing is synced
# common/.cawk_root holds the cawk root path baked into common/sync_cawk_conf.gawk (%SED_ROOT_PATH%): rewritten only when the root moves, so the program is then recompiled
.PHONY: cawk_root_stamp
cawk_root_stamp:
	@[ "$$(cat $(COMMON_PATH)/.cawk_root 2>/dev/null)" = "$(CURDIR)" ] || echo "$(CURDIR)" > $(COMMON_PATH)/.cawk_root
$(COMMON_PATH)/.cawk_root: cawk_root_stamp
$(COMMON_PATH)/sync_cawk_conf.gawk: $(COMMON_PATH)/.cawk_root

detect_conf: tests_target_common $(COMMON_PATH)/sync_cawk_conf.gawk
	@if [ -z "$(strip $(in))" ]; then \
		$(ECHO) "cawk error: detect_conf needs in=PATH_FILE (usage: $(GMAKE) detect_conf in=confs/repo/confs.cisco-ios/conf_0) ----"; \
		exit 1; \
	fi
	@if [ ! -f "$(strip $(in))" ]; then \
		$(ECHO) "cawk error: $(strip $(in)) is not a file ----"; \
		exit 1; \
	fi
	@$(COMMON_PATH)/sync_cawk_conf.gawk detect_conf "$(strip $(in))" || { $(ECHO) "cawk error: detect_conf failed for $(strip $(in)) ----"; exit 1; }

sync_run: check_not_exclusive check_hold_audit.sync_run $(if $(strip $(audit)),clean_tmp_audit,clean_tmp_run) tests_target_common database_target_sh
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
	exit 1
else
	mkdir -p $(LOGS_PATH)/run_$(audit)
	: > $(LOGS_PATH)/run_$(audit)/sync_run.$(audit).err; : > $(LOGS_PATH)/run_$(audit)/sync.$(audit).err; : > $(LOGS_PATH)/run_$(audit)/sync_cawk_conf.$(audit).err
	$(if $(filter yes,$(strip $(COLLECT))),$(GMAKE) collect_run audit=$(audit) || { m="collect_run failed for $(audit) - the sync continues with the previously collected configurations"; $(call cawk_sync_log,error,$(audit)); })
	if [ ! -f $(DATABASE_SH_PATH)/database_sync.script ]; then \
		m="$(DATABASE_SH_PATH)/database_sync.script does not exist"; $(call cawk_sync_fail,$(audit)); \
	else \
		$(ECHO) "cawk $(DATABASE_SH_PATH)/database_sync.script execution ----"; \
		$(DATABASE_SH_PATH)/database_sync.script $(audit) 2>$(LOGS_PATH)/run_$(audit)/sync.$(audit).err || { m="database_sync.script failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/sync.$(audit).err)"; $(call cawk_sync_fail,$(audit)); }; \
	fi
	$(ECHO) "cawk cleaning the local configurations before the sync: $(CONFS_PATH)/run_$(audit)"
	$(RM) -f -r $(CONFS_PATH)/run_$(audit) || true
	mkdir -p $(CONFS_PATH)/run_$(audit) || true
	$(ECHO) "cawk syncing the files from$(DATABASE_PATH)/db_sync.txt"
	: > $(LOGS_PATH)/run_$(audit)/sync_cawk_conf.$(audit).err
	$(EGREP) "^$(audit) " $(DATABASE_PATH)/db_sync.txt | while read line; do \
		paths=$$($(ECHO) "$$line" | gawk '{print $$2}'); \
		if [ "$$paths" != "none" ]; then \
			regexinventory=$$($(ECHO) "$$line" | gawk '{print $$3}'); \
			scope=$$($(ECHO) "$$line" | gawk '{if ( $$4 == "") { print "none"; } else { print $$4; }}'); \
			regexos=$$($(ECHO) "$$line" | gawk '{if ( $$5 == "") { print "none"; } else { print $$5; }}'); \
			regexpathexclude=$$($(ECHO) "$$line" | gawk '{if ( $$6 == "") { print "none"; } else { print $$6; }}'); \
			regexinventoryexclude=$$($(ECHO) "$$line" | gawk '{if ( $$7 == "") { print "none"; } else { print $$7; }}'); \
			( cd $(CONFS_PATH)/run_$(audit) && CAWK_SYNC_LOG=$(CURDIR)/$(LOGS_PATH)/run_$(audit)/sync_run.$(audit).err $(CURDIR)/$(COMMON_PATH)/sync_cawk_conf.gawk "$$paths" "$$regexinventory" "$(CURDIR)/$$scope" "$$regexos" "$$regexpathexclude" "$$regexinventoryexclude" ) 2>>$(LOGS_PATH)/run_$(audit)/sync_cawk_conf.$(audit).err ; \
		else \
			m="$(DATABASE_PATH)/db_sync.txt audit $$($(ECHO) "$$line" | gawk '{print $$1}') has no sync path (none), execution skipped"; $(call cawk_sync_log,warning,$(audit)); \
		fi \
	done
	@$(call cawk_err_count,$(LOGS_PATH)/run_$(audit)/sync_cawk_conf.$(audit).err); \
	if [ "$$nw" -gt 0 ] && [ "$$ne" -eq 0 ]; then :; fi; \
	if [ "$$ne" -gt 0 ]; then \
		m="sync_cawk_conf.gawk failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/sync_cawk_conf.$(audit).err)"; $(call cawk_sync_fail,$(audit)); \
	fi
	@$(call cawk_sync_end,$(audit))
	$(ECHO) "cawk sync_run audit=$(audit) done ----"
endif
	@$(call cawk_flow_release,sync_run)

sync_run_audit:
	while read line; do \
		audit=$$($(ECHO) "$$line" | gawk '{print $$1}'); \
		$(GMAKE) sync_run audit=$$audit || exit 1; \
	done < $(DATABASE_PATH)/db_sync.txt
	$(GMAKE) list_audit
	$(ECHO) "cawk you may launch <$(GMAKE) sync_teststoconfs_run_audit> to reduce the supplier scope of the tests to the supplier scope of the confs ----"
	@$(call cawk_err_summary,$(LOGS_PATH)/run_*/sync_run.*.err $(LOGS_PATH)/run_*/sync_cawk_conf.*.err $(LOGS_PATH)/run_*/sync.*.err)
	$(ECHO) "cawk sync_run_audit done: all audits ----"

sync_psirt: check_not_exclusive check_hold_audit.sync_psirt database_target_sh
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
	exit 1
else
	mkdir -p $(LOGS_PATH)/run_$(audit)
	: > $(LOGS_PATH)/run_$(audit)/sync_psirt.$(audit).err
	if [ ! -f $(DATABASE_SH_PATH)/database_sync_psirt.script ]; then \
		m="$(DATABASE_SH_PATH)/database_sync_psirt.script does not exist"; $(call cawk_flow_fail,sync_psirt,$(audit)); \
	else \
		$(ECHO) "cawk $(DATABASE_SH_PATH)/database_sync_psirt.script execution ----"; \
		$(DATABASE_SH_PATH)/database_sync_psirt.script $(audit) 2>>$(LOGS_PATH)/run_$(audit)/sync_psirt.$(audit).err || { m="database_sync_psirt.script failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/sync_psirt.$(audit).err)"; $(call cawk_flow_fail,sync_psirt,$(audit)); }; \
	fi
	@$(call cawk_flow_end,sync_psirt,$(audit))
	$(ECHO) "cawk sync_psirt done ----"
endif
	@$(call cawk_flow_release,sync_psirt)

sync_teststoconfs_run: check_not_exclusive check_hold_audit.sync_teststoconfs_run
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
	exit 1
else
	$(ECHO) ""
	$(ECHO) "cawk sync_teststoconfs_run: processing audit $(audit) ----"
	if [ ! -d "$(CONFS_PATH)/run_$(audit)" ]; then \
		$(ECHO) "cawk sync_teststoconfs_run: confs/run_$(audit) not found, skip ----"; \
		exit 0; \
	fi; \
	for supplier in $(SUPPLIER_SCOPE); do \
		find "$(TESTS_PATH)/run_$(audit)" -maxdepth 1 -name "zz.sync.save.tests.$${supplier}*" -type d | sort -r | tail -n +4 | xargs -r rm -rf; \
	done; \
	keep=""; \
	for s in $(SUPPLIER_SCOPE); do \
		if [ -d "$(CONFS_PATH)/run_$(audit)/confs.$$s" ]; then \
			keep="$$keep $$s"; \
		fi; \
	done; \
	if [ -z "$$keep" ]; then \
		$(ECHO) "cawk sync_teststoconfs_run: no suppliers found in confs/run_$(audit), skip ----"; \
		exit 0; \
	fi; \
	for t in $(TESTS_PATH)/run_$(audit)/tests.*; do \
		if [ ! -e "$$t" ]; then continue; fi; \
		name=$$(basename $$t); \
		sup=$$(echo $$name | sed -e 's/^tests\.//' -e 's/\.psirt$$//' ); \
		found=no; \
		for ks in $$keep; do \
			if [ "$$ks" = "$$sup" ]; then found=yes; break; fi; \
		done; \
		if [ "$$found" = "no" ]; then \
			if mv "$$t" "$$(dirname "$$t")/zz.sync.save.$$(basename "$$t").$(TODAY)"; then \
				$(ECHO) "cawk sync_teststoconfs_run: renamed $$t to $$(dirname "$$t")/zz.sync.save.$$(basename "$$t").$(TODAY) ----"; \
			else \
				m="sync_teststoconfs_run: cannot rename $$t to $$(dirname "$$t")/zz.sync.save.$$(basename "$$t").$(TODAY), it is kept in place"; $(call cawk_flow_log,error,sync_teststoconfs,$(audit)); \
			fi; \
		else \
			$(ECHO) "cawk sync_teststoconfs_run: keep $$t (supplier=$$sup)"; \
		fi; \
	done; \
	$(call cawk_flow_end,sync_teststoconfs,$(audit)); \
	$(ECHO) "cawk sync_teststoconfs_run audit=$(audit) done ----"
endif
	$(ECHO) "cawk sync_teststoconfs_run done ----"
	@$(call cawk_flow_release,sync_teststoconfs_run)

sync_teststoconfs_run_audit:
	@$(RUN_DIRS_FIND) | while read -r audit; do \
		$(GMAKE) sync_teststoconfs_run audit=$$audit || exit 1; \
	done; \
	$(call cawk_flow_total,sync_teststoconfs); \
	$(ECHO) "cawk sync_teststoconfs_run_audit done ----"

sync_exceptionstoconfs_run: check_not_exclusive check_hold_audit.sync_exceptionstoconfs_run
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
	exit 1
else
	$(ECHO) ""
	$(ECHO) "cawk sync_exceptionstoconfs_run: processing audit $(audit) ----"
	if [ ! -d "$(CONFS_PATH)/run_$(audit)" ]; then \
		$(ECHO) "cawk sync_exceptionstoconfs_run: confs/run_$(audit) not found, skip ----"; \
		exit 0; \
	fi; \
	for supplier in $(SUPPLIER_SCOPE); do \
		find "$(EXCEPTION_PATH)/run_$(audit)" -maxdepth 1 -name "zz.sync.save.exceptions.$${supplier}*" -type f | sort -r | tail -n +4 | xargs -r rm -f; \
	done; \
	keep=""; \
	for s in $(SUPPLIER_SCOPE); do \
		if [ -d "$(CONFS_PATH)/run_$(audit)/confs.$$s" ]; then \
			keep="$$keep $$s"; \
		fi; \
	done; \
	if [ -z "$$keep" ]; then \
		$(ECHO) "cawk sync_exceptionstoconfs_run: no suppliers found in confs/run_$(audit), skip ----"; \
		exit 0; \
	fi; \
	for e in $(EXCEPTION_PATH)/run_$(audit)/exceptions.*; do \
		if [ ! -e "$$e" ]; then continue; fi; \
		name=$$(basename $$e); \
		sup=$$(echo $$name | sed -e 's/^exceptions\.//' -e 's/\.m4$$//' ); \
		found=no; \
		for ks in $$keep; do \
			if [ "$$ks" = "$$sup" ]; then found=yes; break; fi; \
		done; \
		if [ "$$found" = "no" ]; then \
			if mv "$$e" "$$(dirname "$$e")/zz.sync.save.$$(basename "$$e").$(TODAY)"; then \
				$(ECHO) "cawk sync_exceptionstoconfs_run: renamed $$e to $$(dirname "$$e")/zz.sync.save.$$(basename "$$e").$(TODAY) ----"; \
			else \
				m="sync_exceptionstoconfs_run: cannot rename $$e to $$(dirname "$$e")/zz.sync.save.$$(basename "$$e").$(TODAY), it is kept in place"; $(call cawk_flow_log,error,sync_exceptionstoconfs,$(audit)); \
			fi; \
		else \
			$(ECHO) "cawk sync_exceptionstoconfs_run: keep $$e (supplier=$$sup)"; \
		fi; \
	done; \
	$(call cawk_flow_end,sync_exceptionstoconfs,$(audit)); \
	$(ECHO) "cawk sync_exceptionstoconfs_run audit=$(audit) done ----"
endif
	$(ECHO) "cawk sync_exceptionstoconfs_run done ----"
	@$(call cawk_flow_release,sync_exceptionstoconfs_run)

sync_exceptionstoconfs_run_audit:
	@$(RUN_DIRS_FIND) | while read -r audit; do \
		$(GMAKE) sync_exceptionstoconfs_run audit=$$audit || exit 1; \
	done; \
	$(call cawk_flow_total,sync_exceptionstoconfs); \
	$(ECHO) "cawk sync_exceptionstoconfs_run_audit done ----"