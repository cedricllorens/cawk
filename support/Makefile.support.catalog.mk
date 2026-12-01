# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2026 by Cedric Llorens
# ------------------------------------------------------------
# role : test catalog (database/db_info.txt) and NIST 800-53 mapping and coverage targets
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  catalog_build catalog_build_audit catalog_build_repo catalog_fill_all catalog_fill_repo catalog_fill_run catalog_build_run catalog_exceptions_repo  \
  catalog_exceptions_run catalog_nist_mappings catalog_repo catalog_run  \
  nist_coverage_official nist_coverage_repo nist_coverage_run

# db_info.txt is rewritten ATOMICALLY: every public target below builds the new content in a temporary
# file (cawk_db_refresh) under ONE db lock section (one shell line) then renames it over database/db_info.txt,
# so a concurrent assessment reading the catalog never sees an empty or partial file. The catalog_fill_*
# targets are internal (no lock): they append to $$CAWK_DB_OUT (the temporary file)

catalog_fill_repo:
	@if [ -d tests/repo ]; then \
		find tests/repo -type f \( -name "*.m4" -o -name "*.template" -o -name "*.include" \) | sort | while read file; do common/catalog_build_db.gawk repo "$$file"; done ;\
	else \
		m="tests/repo directory does not exist"; $(call cawk_phase_err,catalog_dir) ;\
	fi

catalog_fill_run:
ifeq ($(strip $(audit)),)
	@if [ -d tests/run ]; then \
		find tests/run -type f \( -name "*.m4" -o -name "*.template" -o -name "*.include" \) | sort | while read file; do common/catalog_build_db.gawk run "$$file"; done ;\
	else \
		m="tests/run directory does not exist"; $(call cawk_phase_err,catalog_dir) ;\
	fi
else
	@if [ -d tests/run_$(audit) ]; then \
		find tests/run_$(audit) -type f \( -name "*.m4" -o -name "*.template" -o -name "*.include" \) | sort | while read file; do common/catalog_build_db.gawk $(audit) "$$file"; done ;\
	else \
		m="tests/run_$(audit) directory does not exist"; $(call cawk_phase_err,catalog_dir) ;\
	fi
endif

catalog_fill_all:
	@$(GMAKE) catalog_fill_repo && $(GMAKE) catalog_fill_run audit= && { \
	for audit in $$($(RUN_DIRS_FIND)); do $(GMAKE) catalog_fill_run audit=$$audit || exit 1; done; }

catalog_build_repo: tests_target_common $(NIST_REFERENCE)
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_info.txt,repo,$(GMAKE) catalog_fill_repo); }
	$(ECHO) "cawk catalog_build_repo done ----"

catalog_build_run: tests_target_common $(NIST_REFERENCE)
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_info.txt,$(if $(strip $(audit)),$(strip $(audit)),run),$(GMAKE) catalog_fill_run audit=$(audit)); }
	$(ECHO) "cawk catalog_build_run$(if $(strip $(audit)), $(audit)) done ----"

# the whole file is rebuilt in one section, then the NIST mappings (db_nist_mappings.json, renamed too)
catalog_build: tests_target_common $(NIST_REFERENCE)
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_info.txt,,$(GMAKE) catalog_fill_all) && $(GMAKE) catalog_nist_mappings; }
	$(ECHO) "cawk catalog_build done ----"

# db_info.txt is read by every report: built by catalog_build when missing (rechecked under the lock: a concurrent assessment may have built it)
$(DATABASE_CIS_INFO):
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { [ -s $@ ] || $(GMAKE) catalog_build; }

# Refresh only the lines of audit=AUDIT_NAME in db_info.txt (create_audit/delete_audit), the other contexts are untouched
catalog_build_audit: tests_target_common $(NIST_REFERENCE)
	@if [ -z "$(audit)" ]; then $(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"; exit 1; fi
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(call cawk_db_refresh,$(DATABASE_PATH)/db_info.txt,$(audit),if [ -d tests/run_$(audit) ]; then $(GMAKE) catalog_fill_run audit=$(audit); fi) && $(GMAKE) catalog_nist_mappings; }
	$(ECHO) "cawk catalog_build_audit $(audit) done ----"

catalog_nist_mappings: $(DATABASE_CIS_INFO)
	@$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { $(TESTS_COMMON_PATH)/catalog_nist_mappings.gawk $(DATABASE_PATH)/db_info.txt > $(DATABASE_PATH)/db_nist_mappings.json.new.$$$$ && mv -f $(DATABASE_PATH)/db_nist_mappings.json.new.$$$$ $(DATABASE_PATH)/db_nist_mappings.json || { rm -f $(DATABASE_PATH)/db_nist_mappings.json.new.$$$$; exit 1; }; }
	$(ECHO) "cawk catalog_nist_mappings done - generated $(DATABASE_PATH)/db_nist_mappings.json"


catalog_repo: tests_target_common $(DATABASE_CIS_INFO)
	@for supplier in $(shell find confs/repo -maxdepth 1 -type d -name "confs.*" ! -name "*.censored" | sed 's|.*/confs\.||' | sort | xargs); do \
		$(ECHO) ""; \
		common/catalog_info.gawk repo $$supplier; \
	done
	$(ECHO) "cawk catalog_repo done ----"

catalog_run: tests_target_common $(DATABASE_CIS_INFO)
ifeq ($(strip $(audit)),)
	@for supplier in $(shell find confs/run -maxdepth 1 -type d -name "confs.*" ! -name "*.censored" | sed 's|.*/confs\.||' | sort | xargs); do \
		common/catalog_info.gawk run $$supplier; \
	done
	$(ECHO) "cawk catalog_run done ----"
else
	@for supplier in $(shell find confs/run_$(audit) -maxdepth 1 -type d -name "confs.*" ! -name "*.censored" | sed 's|.*/confs\.||' | sort | xargs); do \
		common/catalog_info.gawk $(audit) $$supplier; \
	done
	$(ECHO) "cawk catalog_run $(audit) done ----"
endif

# working copy of the shipped NIST reference: created when missing, replaced when older than common/database (an old backup restore, a new release), .orig kept once
$(NIST_REFERENCE): $(NIST_REFERENCE_SRC)
	@if [ -f "$@" ] && [ ! -f "$@.orig" ]; then cp -p "$@" "$@.orig" || { $(ECHO) "cawk error: cannot save $@.orig ----"; exit 1; }; fi
	@cp -p "$<" "$@.new.$$$$" && mv -f "$@.new.$$$$" "$@" || { rm -f "$@.new.$$$$"; $(ECHO) "cawk error: cannot copy $< to $@ ----"; exit 1; }
	@$(ECHO) "cawk $@ updated from $< (missing or older) ----"

nist_coverage_official: $(NIST_REFERENCE) $(DATABASE_CIS_INFO)
	@$(ECHO) "NIST 800-53 Coverage Analysis (Official)"
	@$(ECHO) "=========================================="
	@total=$$(wc -l < $(DATABASE_PATH)/db_nist800-53.txt); total=$$(($$total - 1)); \
	$(ECHO) "Total NIST 800-53 controls in official benchmark: $$total"; \
	covered=$$(cut -d';' -f7 $(DATABASE_PATH)/db_info.txt | grep -v "to be defined" | grep -v "nist800-53_ref" | cut -d'|' -f1 | sort -u | wc -l); \
	$(ECHO) "NIST 800-53 controls covered by tests: $$covered"; \
	if [ $$total -gt 0 ]; then \
		percent=$$(($$covered * 100 / $$total)); \
		$(ECHO) "Coverage percentage: $$percent%"; \
	fi

nist_coverage_repo: nist_coverage_official
	@$(ECHO) ""
	@$(ECHO) "NIST 800-53 Coverage by Supplier (repo):"
	@$(ECHO) "========================================"
	@for supplier in $(SUPPLIER_SCOPE); do \
		covered=$$(awk -F';' -v s="$$supplier" '$$1=="repo" && $$2==s' $(DATABASE_PATH)/db_info.txt | cut -d';' -f7 | grep -v "to be defined" | sort -u | wc -l); \
		if [ $$covered -gt 0 ]; then \
			$(ECHO) "$$supplier: $$covered controls"; \
		fi \
	done

nist_coverage_run: nist_coverage_official
ifeq ($(strip $(audit)),)
	@$(ECHO) ""
	@$(ECHO) "NIST 800-53 Coverage by Supplier (run):"
	@$(ECHO) "========================================"
	@for supplier in $(SUPPLIER_SCOPE); do \
		covered=$$(awk -F';' -v s="$$supplier" '$$1=="run" && $$2==s' $(DATABASE_PATH)/db_info.txt | cut -d';' -f7 | grep -v "to be defined" | sort -u | wc -l); \
		if [ $$covered -gt 0 ]; then \
			$(ECHO) "$$supplier: $$covered controls"; \
		fi \
	done
else
	@$(ECHO) ""
	@$(ECHO) "NIST 800-53 Coverage by Supplier (run_$(audit)):"
	@$(ECHO) "================================================"
	@for supplier in $(SUPPLIER_SCOPE); do \
		covered=$$(awk -F';' -v s="$$supplier" -v a="$(audit)" '$$1==a && $$2==s' $(DATABASE_PATH)/db_info.txt | cut -d';' -f7 | grep -v "to be defined" | sort -u | wc -l); \
		if [ $$covered -gt 0 ]; then \
			$(ECHO) "$$supplier: $$covered controls"; \
		fi \
	done
endif

catalog_exceptions_repo: tests_target_common $(DATABASE_EXCEPTION)
	@first=1; for supplier in $(shell find confs/repo -maxdepth 1 -type d -name "confs.*" ! -name "*.censored" | sed 's|.*/confs\.||' | sort | xargs); do \
		if [ $$first -eq 0 ]; then $(ECHO) ""; fi; \
		common/catalog_exceptions_info.gawk repo $$supplier; \
		first=0; \
	done
	$(ECHO) "cawk catalog_exceptions_repo done ----"

catalog_exceptions_run: tests_target_common $(DATABASE_EXCEPTION)
ifeq ($(strip $(audit)),)
	@for supplier in $(shell find confs/run -maxdepth 1 -type d -name "confs.*" ! -name "*.censored" | sed 's|.*/confs\.||' | sort | xargs); do \
		common/catalog_exceptions_info.gawk run $$supplier; \
	done
	$(ECHO) "cawk catalog_exceptions_run done ----"
else
	@for supplier in $(shell find confs/run_$(audit) -maxdepth 1 -type d -name "confs.*" ! -name "*.censored" | sed 's|.*/confs\.||' | sort | xargs); do \
		common/catalog_exceptions_info.gawk $(audit) $$supplier; \
	done
	$(ECHO) "cawk catalog_exceptions_run $(audit) done ----"
endif


