# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : compilation pattern rules and assessment macros (no variable)
# (see CLAUDE.md, Build System Architecture)


# Variables: none here, every variable of cawk is in support/Makefile.support.vars.mk

# ===============================================================================
# Mark temporary files for automatic cleanup
# ===============================================================================
.INTERMEDIATE: $(REPORT_PATH)/repo/*.swap $(REPORT_PATH)/run/*.swap $(REPORT_PATH)/run_*/*.swap

# ===============================================================================
# PATTERN RULES FOR COMPILATION
# ===============================================================================
# NOTE: Pattern rules (not PHONY targets) generate real compiled files.
# Make automatically detects when .template/.m4/.include sources change.
# These rules must NOT be marked .PHONY (they produce actual file artifacts).
# ===============================================================================

# NOTE: every compilation writes a pid-tagged temporary ($@.new.$$$$ / $@.tmp.$$$$) then renames it
# atomically (mv) onto $@: two concurrent gmake invocations never share a temporary file. $@ itself keeps
# its fixed name: it is read by that name everywhere (e.g. database/censor/censor_regex).
# A compilation that fails (sed, m4, empty file, missing shebang, gawk --lint) shows an error message,
# appends it to $(PHASE_ERR_DIR)/<phase>.err (compile for the tests, script for *.script, checkdiff for
# checkdiff/scripts), removes $@ (a test is never run against a changed source) and exits 0: the procedure
# goes on and ends with the number of error lines and the files holding them (cawk_err_summary).
# The only exception is the censor rule (%: %.m4, phase censor): it exits 1, a report must never be
# written without its censor rules.

# cawk_drop_target: $(1) = target of a failed compilation, removed so a stale test never runs. The only place allowed to
# remove a target (gitcheck_orthogonality refuses a direct rm -f of the target): call it on a failure path only.
define cawk_drop_target
rm -f $(1)
endef

# support/tests.sed (and m4/cawk.m4 for *.gawk.m4) is a prerequisite: a changed placeholder or macro rebuilds the tests
# %SED_ROOT_PATH% (the cawk root, an absolute path) is only for a program that runs from another directory (sync_cawk_conf.gawk): see common/.cawk_root in Makefile.support.sync.mk
%.gawk: %.gawk.template support/tests.sed
	@sed -f support/tests.sed -e 's|%SED_ROOT_PATH%|$(CURDIR)|g' $< > $@.new.$$$$; src=$$?; \
	if [ ! -s $@.new.$$$$ ]; then \
		m="failed to compile $< (empty file)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	elif [ -z "$(filter common/%,$<)" ] && ! { IFS= read -r l < $@.new.$$$$; case "$$l" in "#!"*) true;; *) false;; esac; }; then \
		m="failed to compile $< (missing shebang)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	else \
		$(call cawk_compile_install,$@.new.$$$$,$<,$@,$$src); \
	fi

%.gawk: %.gawk.include common/test_generic_psirt.gawk.template support/tests.sed
	@sed -e 's|CAWK_PSIRT_NAME|$(basename $@).gawk.include|g' -e 's|CAWK_PSIRT_TESTNAME|$(notdir $(basename $@))|g' -e 's|CAWK_PSIRT_OS|os|g' common/test_generic_psirt.gawk.template > $@.swap.$$$$; src=$$?; \
	sed -f support/tests.sed $@.swap.$$$$ > $@.new.$$$$ || src=$$?; \
	if [ ! -s $@.new.$$$$ ]; then \
		m="failed to compile $< (empty file)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$ $@.swap.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	elif ! { IFS= read -r l < $@.new.$$$$; case "$$l" in "#!"*) true;; *) false;; esac; }; then \
		m="failed to compile $< (missing shebang)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$ $@.swap.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	else \
		rm -f $@.swap.$$$$; \
		$(call cawk_compile_install,$@.new.$$$$,$<,$@,$$src); \
	fi

# psirt test written with the macros of m4/cawk_psirt.m4 : the generated include (*.gawk.include.gen, not versioned) is read by the engine at run time
%.gawk: %.gawk.include.m4 common/test_generic_psirt.gawk.template support/tests.sed m4/cawk_psirt.m4
	@m4 -I m4 $< > $(basename $@).gawk.include.m4out.$$$$ && sed -f support/tests.sed $(basename $@).gawk.include.m4out.$$$$ > $(basename $@).gawk.include.gen.new.$$$$ && mv -f $(basename $@).gawk.include.gen.new.$$$$ $(basename $@).gawk.include.gen || { rm -f $(basename $@).gawk.include.gen.new.$$$$ $(basename $@).gawk.include.m4out.$$$$; $(call cawk_drop_target,$@); m="failed to compile $< (m4 or sed error)"; $(call cawk_phase_err_once,compile); exit 0; }; \
	rm -f $(basename $@).gawk.include.m4out.$$$$; \
	if [ ! -s $(basename $@).gawk.include.gen ]; then \
		m="failed to compile $< (empty file in $(basename $@).gawk.include.gen)"; $(call cawk_phase_err_once,compile); \
		rm -f $(basename $@).gawk.include.gen; $(call cawk_drop_target,$@); \
		exit 0; \
	fi; \
	sed -e 's|CAWK_PSIRT_NAME|$(basename $@).gawk.include.gen|g' -e 's|CAWK_PSIRT_TESTNAME|$(notdir $(basename $@))|g' -e 's|CAWK_PSIRT_OS|os|g' common/test_generic_psirt.gawk.template > $@.swap.$$$$; src=$$?; \
	sed -f support/tests.sed $@.swap.$$$$ > $@.new.$$$$ || src=$$?; \
	if [ ! -s $@.new.$$$$ ]; then \
		m="failed to compile $< (empty file)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$ $@.swap.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	elif ! { IFS= read -r l < $@.new.$$$$; case "$$l" in "#!"*) true;; *) false;; esac; }; then \
		m="failed to compile $< (missing shebang)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$ $@.swap.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	else \
		rm -f $@.swap.$$$$; \
		$(call cawk_compile_install,$@.new.$$$$,$<,$@,$$src); \
	fi

%.gawk: %.gawk.m4 support/tests.sed m4/cawk.m4
	@m4 -I m4 $< > $@.m4out.$$$$ && sed -f support/tests.sed $@.m4out.$$$$ > $@.new.$$$$ || { rm -f $@.m4out.$$$$ $@.new.$$$$; $(call cawk_drop_target,$@); m="failed to compile $< (m4 or sed error)"; $(call cawk_phase_err_once,compile); exit 0; }; \
	rm -f $@.m4out.$$$$; \
	if [ ! -s $@.new.$$$$ ]; then \
		m="failed to compile $< (empty file in $@)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	elif [ -z "$(filter common/%,$<)" ] && ! { IFS= read -r l < $@.new.$$$$; case "$$l" in "#!"*) true;; *) false;; esac; }; then \
		m="failed to compile $< (missing shebang in $@)"; $(call cawk_phase_err_once,compile); \
		rm -f $@.new.$$$$; $(call cawk_drop_target,$@); \
		exit 0; \
	else \
		$(call cawk_compile_install,$@.new.$$$$,$<,$@,0); \
	fi

# decided on the content, not on the date: a .script.sh changed with an older date (cp -p, tar, rsync -t, restore)
# is copied too (.cawk_always is phony, so the recipe always runs; cmp -s keeps an up to date copy untouched)
# a copy that fails goes to $(PHASE_ERR_DIR)/script.err (once per run), exit status 0
%.script: %.script.sh .cawk_always
	@cmp -s $< $@ 2>/dev/null && [ -x $@ ] || { cp $< $@.new.$$$$ && chmod 750 $@.new.$$$$ && mv -f $@.new.$$$$ $@; } || { rm -f $@.new.$$$$ 2>/dev/null; $(call cawk_drop_target,$@) 2>/dev/null; m="cannot build $@ from $<"; $(call cawk_phase_err_once,script); }

# always out of date, never a file (the leading dot keeps it out of the completion and of the similar-target hints)
.PHONY: .cawk_always
.cawk_always: ;

# censor rules: the only compilation that stops the procedure (exit 1): the error goes to $(PHASE_ERR_DIR)/censor.err
# and the summary is printed before the stop, the end of the procedure is never reached
%: %.m4
	m4 -I m4 -I $(TESTS_COMMON_PATH)/censor $< > $@.tmp.$$$$ && sed '/^$$/d' $@.tmp.$$$$ > $@.new.$$$$ && mv -f $@.new.$$$$ $@ && rm -f $@.tmp.$$$$ || { m="m4 failed for $<"; $(call cawk_phase_err,censor); $(call cawk_err_summary,$(PHASE_ERR_DIR)/*.err); rm -f $@.tmp.$$$$ $@.new.$$$$; false; }

# a copy that fails goes to $(PHASE_ERR_DIR)/checkdiff.err (once per run), exit status 0
checkdiff/scripts/%: checkdiff/scripts/%.sh
	@cp $< $@.new.$$$$ && mv -f $@.new.$$$$ $@ && chmod 755 $@ || { rm -f $@.new.$$$$ 2>/dev/null; $(call cawk_drop_target,$@) 2>/dev/null; m="cannot build $@ from $<"; $(call cawk_phase_err_once,checkdiff); }

# ===============================================================================
# MACROS DATABASE
# ===============================================================================

# -------------------------------------------------------------------------------------------
# MACRO: sort_database_file — Sort flat-file database by first field (audit name)
# -------------------------------------------------------------------------------------------
# $(1) = database file path (db_sync.txt, db_email.txt, db_postaudit.txt)
# -------------------------------------------------------------------------------------------
define sort_database_file
	if [ -s $(1) ]; then sort -k1 $(1) -o $(1); fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_fill_files — feeds the files of a directory, one gawk process each, to a catalog builder (catalog_fill_*, exceptions_fill_*)
# -------------------------------------------------------------------------------------------
# $(1) = directory, $(2) = find test (names), $(3) = builder, $(4) = audit tag, $(5) = phase name of the error (catalog_fill, exceptions_fill)
# the list is built first (sorted, in tmp/) then read: a failure of find or of the builder on ONE file is a cawk error and exit 1 (never the
# status of the last file only), so cawk_db_refresh drops its temporary file and the database keeps its previous content; a recipe line
# -------------------------------------------------------------------------------------------
define cawk_fill_files
l="$(TESTS_TMP)/fill.$$$$.list"; mkdir -p "$(TESTS_TMP)" && find $(1) -type f $(2) -print > "$$l" && sort -o "$$l" "$$l" || { rm -f "$$l"; m="cannot list the files of $(1)"; $(call cawk_phase_err,$(5)); exit 1; }; \
while IFS= read -r file; do $(3) $(4) "$$file" || { rm -f "$$l"; m="$(3) failed on $$file"; $(call cawk_phase_err,$(5)); exit 1; }; done < "$$l"; rm -f "$$l"
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_dir_install — $(1) = source directory, $(2) = destination directory (must not exist)
# -------------------------------------------------------------------------------------------
# cp -r into a ".new.<name>.<pid>" sibling of $(2), then mv (rename: atomic, same directory): the destination appears complete or
# not at all, never truncated. $$ins (shell variable of the caller, "" at the start) lists what this shell installed: on a failure
# the staging copy and every directory already installed are removed, then exit 1. A recipe line, one shell.
# A compile running in $(1) renames or removes its temporary files (*.new.PID, *.swap.PID, *.m4out.PID) under cp: a copy whose only
# errors are these vanished files is complete, and the temporary files it did catch are removed.
# -------------------------------------------------------------------------------------------
define cawk_dir_install
d=$$(dirname "$(2)"); b=$$(basename "$(2)"); t="$$d/.new.$$b.$$$$"; \
if { e=$$(LC_ALL=C cp -r "$(1)" "$$t" 2>&1) || { [ -d "$$t" ] && ! printf '%s\n' "$$e" | grep -qvE "^cp: .*\.(new|swap|m4out)\.[0-9]+'?: No such file or directory$$" || { printf '%s\n' "$$e" >&2; false; }; }; } && find "$$t" -type f \( -name '*.new.[0-9]*' -o -name '*.swap.[0-9]*' -o -name '*.m4out.[0-9]*' \) -exec rm -f {} + && mv "$$t" "$(2)"; then ins="$$ins $(2)"; else rm -rf "$$t"; $(ECHO) "cawk error: cannot create $(2) ----"; for x in $$ins; do rm -rf "$$x"; done; exit 1; fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_db_auditlist — add, update or del one audit in a one-audit-per-line database
# (db_preaudit.txt, db_postaudit.txt): check, write and sort under ONE db lock section, exit 1 on any error
# -------------------------------------------------------------------------------------------
# $(1) = add | update | del, $(2) = preaudit | postaudit (database/db_$(2).txt)
# -------------------------------------------------------------------------------------------
define cawk_db_auditlist
$(call cawk_lock_acquire,db) && export CAWK_LOCK_HELD=db && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { \
	db=$(DATABASE_PATH)/db_$(2).txt; a='$(strip $(audit))'; \
	[ -n "$$a" ] || { $(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) database_$(2)_$(1) audit=<name>, list the audits with: $(GMAKE) list_audit) ----"; exit 1; }; \
	[ -d "$(REPORT_PATH)/run_$$a" ] || { $(ECHO) "cawk error: audit $$a does not exist (create it with: $(GMAKE) create_audit audit=$$a, list the audits with: $(GMAKE) list_audit) ----"; exit 1; }; \
	touch "$$db" || { $(ECHO) "cawk error: cannot write $$db ----"; exit 1; }; \
	if [ "$(1)" = add ] && grep -Fxq -- "$$a" "$$db"; then $(ECHO) "cawk error: audit=$$a already in db_$(2).txt, use: $(GMAKE) database_$(2)_update audit=$$a ----"; exit 1; fi; \
	$(ECHO) "cawk update $$db"; \
	if [ "$(1)" != add ]; then sed -i "/^$$a$$/d" "$$db" || { $(ECHO) "cawk error: cannot update $$db ----"; exit 1; }; fi; \
	if [ "$(1)" != del ]; then $(ECHO) "$$a" >> "$$db" || { $(ECHO) "cawk error: cannot update $$db ----"; exit 1; }; fi; \
	if [ -s "$$db" ]; then sort -k1 "$$db" -o "$$db" || { $(ECHO) "cawk error: cannot sort $$db ----"; exit 1; }; fi; }
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_audit_script_run — run the user script database/scripts/database_$(1).script for audit=,
# only when the audit is in database/db_$(1).txt (first field, exact name): otherwise a cawk warning and
# the script is not run, without failing (not registered = no $(1) for this audit)
# (stdout on the screen, stderr in logs/run_<audit>/$(1).<audit>.err); never called by check, check_* or check_run
# -------------------------------------------------------------------------------------------
# $(1) = preaudit | postaudit
# -------------------------------------------------------------------------------------------
define cawk_audit_script_run
a='$(strip $(audit))'; s=$(DATABASE_SH_PATH)/database_$(1).script; db=$(DATABASE_PATH)/db_$(1).txt; \
	[ -n "$$a" ] || { $(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) $(1)_run audit=<name>, list the audits with: $(GMAKE) list_audit) ----"; exit 1; }; \
	err=$(LOGS_PATH)/run_$$a/$(1).$$a.err; mkdir -p "$(LOGS_PATH)/run_$$a" || { $(ECHO) "cawk error: cannot create $(LOGS_PATH)/run_$$a ----"; exit 1; }; : > "$$err"; \
	[ -f "$$db" ] || { m="$$db is missing (create it empty with: touch $$db, see docs/CAWK_DATABASE_FORMAT.md)"; $(call cawk_flow_fail,$(1),$$a); }; \
	if gawk -v a="$$a" '$$1 == a { f = 1; exit } END { exit !f }' "$$db"; then rc=0; else rc=$$?; fi; \
	[ $$rc -le 1 ] || { m="cannot read $$db"; $(call cawk_flow_fail,$(1),$$a); }; \
	if [ $$rc -eq 0 ]; then \
		[ -x "$$s" ] || { m="$$s does not exist (put back $$s.sh, then run: $(GMAKE) database_target_sh)"; $(call cawk_flow_fail,$(1),$$a); }; \
		$(ECHO) "cawk $$s execution ----"; \
		"$$s" "$$a" 2>> "$$err" || { m="database_$(1).script failed for $$a (see $$err)"; $(call cawk_flow_fail,$(1),$$a); }; \
		$(call cawk_flow_end,$(1),$$a); \
		$(ECHO) "cawk $(1)_run audit=$$a done ----"; \
	else \
		m="$(1)_run $$a skipped, $$a is not in $$db (add it with: $(GMAKE) database_$(1)_add audit=$$a)"; $(call cawk_flow_log,warning,$(1),$$a); \
		$(call cawk_flow_end,$(1),$$a); \
	fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_audit_script_run_all — preaudit_run / postaudit_run of every audit of db_preaudit.txt / db_postaudit.txt
# -------------------------------------------------------------------------------------------
# $(1) = preaudit | postaudit ; one preaudit_run audit= per audit (its own summary), the first failure stops, then the total summary of every audit
# -------------------------------------------------------------------------------------------
define cawk_audit_script_run_all
db=$(DATABASE_PATH)/db_$(1).txt; \
	[ -f "$$db" ] || { $(ECHO) "cawk error: $$db is missing (create it empty with: touch $$db, see docs/CAWK_DATABASE_FORMAT.md) ----"; exit 1; }; \
	n=0; while read -r a; do \
		[ -n "$$a" ] || continue; n=$$((n + 1)); \
		$(GMAKE) --no-print-directory $(1)_run audit="$$a" || exit 1; \
	done < "$$db"; \
	$(call cawk_flow_total,$(1)); \
	$(ECHO) "cawk $(1)_run_audit done: $$n audit(s) of $$db ----"
endef

# ===============================================================================
# MACROS REPORT
# ===============================================================================

# DEADBEEF ----

# -------------------------------------------------------------------------------------------
# MACRO: cawk_deadbeef_scan — Per-device deadbeef+idx scan for one scope/supplier
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';'). Covers only the per-scope scan;
# the final 'assessment.all.deadbeef.idx' generation stays inline (runs once, after the loop).
# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir (repo|run|run_$${audit})
# -------------------------------------------------------------------------------------------
define cawk_deadbeef_scan
	find $(CONFIGURATION_$(1)_$(2)_PATH) $(FIND_CONF_SELECT) -exec ./$(TESTS_COMMON_PATH)/deadbeef_cawk_conf.script $(DEADBEEF_THRESHOLD_DAYS) {} + > $(REPORT_PATH)/$(3)/assessment.$(1).deadbeef.csv 2>$(LOGS_PATH)/$(3)/deadbeef.$(1).err || $(ECHO) "cawk error: deadbeef scan failed for $(1) (see $(LOGS_PATH)/$(3)/deadbeef.$(1).err) ----" ;\
	cat $(REPORT_PATH)/$(3)/assessment.$(1).deadbeef.csv >> $(REPORT_PATH)/$(3)/assessment.all.deadbeef.csv ;\
	find $(CONFIGURATION_$(1)_$(2)_PATH) $(FIND_CONF_SELECT) > $(REPORT_PATH)/$(3)/assessment.$(1).idx 2>/dev/null || true ;\
	awk -v scope=$(1) '{print $$0,scope}' $(REPORT_PATH)/$(3)/assessment.$(1).idx >> $(REPORT_PATH)/$(3)/assessment.all.idx.swap ;
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_deadbeef_scan_guarded — cawk_deadbeef_scan for a named audit, skipped when the supplier is absent
# -------------------------------------------------------------------------------------------
# Same skip condition as the RUN && PSIRT step (no confs, or neither standard nor PSIRT tests), so a
# PSIRT-only supplier still gets its deadbeef/idx lines. Single-line form (foreach-safe: ends with ';').
# $(1) = scope/supplier, $(2) = audit name
# -------------------------------------------------------------------------------------------
define cawk_deadbeef_scan_guarded
	if [ ! -d "$(CONFIGURATION_$(1)_RUN_PATH)" ] || ([ ! -d "$(TESTS_$(1)_RUN_PATH)" ] && [ ! -d "$(TESTS_$(1)_RUN_PSIRT_PATH)" ]); then \
		touch $(REPORT_PATH)/run_$(2)/assessment.all.deadbeef.csv $(REPORT_PATH)/run_$(2)/assessment.all.idx.swap; \
	else \
		$(call cawk_deadbeef_scan,$(1),RUN,run_$(2)) \
	fi;
endef

# BADFORMAT ----

# -------------------------------------------------------------------------------------------
# MACRO: cawk_badformat_scan — Per-device badformat scan (first-level indentation) for one scope/supplier
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';'). Unlike cawk_deadbeef_scan it does not
# append to 'assessment.all.idx.swap' (already filled by the deadbeef scan): a second append would
# double the device count reported by report_timeline.gawk.
# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir (repo|run|run_$${audit})
# -------------------------------------------------------------------------------------------
define cawk_badformat_scan
	find $(CONFIGURATION_$(1)_$(2)_PATH) $(FIND_CONF_SELECT) -exec ./$(TESTS_COMMON_PATH)/badformat_cawk_conf.gawk {} + > $(REPORT_PATH)/$(3)/assessment.$(1).badformat.csv 2>$(LOGS_PATH)/$(3)/badformat.$(1).err || $(ECHO) "cawk error: badformat scan failed for $(1) (see $(LOGS_PATH)/$(3)/badformat.$(1).err) ----" ;\
	cat $(REPORT_PATH)/$(3)/assessment.$(1).badformat.csv >> $(REPORT_PATH)/$(3)/assessment.all.badformat.csv ;
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_badformat_scan_guarded — cawk_badformat_scan for a named audit, skipped when the supplier is absent
# -------------------------------------------------------------------------------------------
# Same skip condition as cawk_deadbeef_scan_guarded. Single-line form (foreach-safe: ends with ';').
# $(1) = scope/supplier, $(2) = audit name
# -------------------------------------------------------------------------------------------
define cawk_badformat_scan_guarded
	if [ ! -d "$(CONFIGURATION_$(1)_RUN_PATH)" ] || ([ ! -d "$(TESTS_$(1)_RUN_PATH)" ] && [ ! -d "$(TESTS_$(1)_RUN_PSIRT_PATH)" ]); then \
		touch $(REPORT_PATH)/run_$(2)/assessment.all.badformat.csv; \
	else \
		$(call cawk_badformat_scan,$(1),RUN,run_$(2)) \
	fi;
endef

# CRLF ----

# -------------------------------------------------------------------------------------------
# MACRO: cawk_crlf_scan — Per-device windows format (CRLF) scan for one scope/supplier
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';'). Like cawk_badformat_scan it does not
# append to 'assessment.all.idx.swap' (already filled by the deadbeef scan).
# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir (repo|run|run_$${audit})
# -------------------------------------------------------------------------------------------
define cawk_crlf_scan
	find $(CONFIGURATION_$(1)_$(2)_PATH) $(FIND_CONF_SELECT) -exec ./$(TESTS_COMMON_PATH)/crlf_cawk_conf.gawk {} + > $(REPORT_PATH)/$(3)/assessment.$(1).crlf.csv 2>$(LOGS_PATH)/$(3)/crlf.$(1).err || $(ECHO) "cawk error: crlf scan failed for $(1) (see $(LOGS_PATH)/$(3)/crlf.$(1).err) ----" ;\
	cat $(REPORT_PATH)/$(3)/assessment.$(1).crlf.csv >> $(REPORT_PATH)/$(3)/assessment.all.crlf.csv ;
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_crlf_scan_guarded — cawk_crlf_scan for a named audit, skipped when the supplier is absent
# -------------------------------------------------------------------------------------------
# Same skip condition as cawk_deadbeef_scan_guarded. Single-line form (foreach-safe: ends with ';').
# $(1) = scope/supplier, $(2) = audit name
# -------------------------------------------------------------------------------------------
define cawk_crlf_scan_guarded
	if [ ! -d "$(CONFIGURATION_$(1)_RUN_PATH)" ] || ([ ! -d "$(TESTS_$(1)_RUN_PATH)" ] && [ ! -d "$(TESTS_$(1)_RUN_PSIRT_PATH)" ]); then \
		touch $(REPORT_PATH)/run_$(2)/assessment.all.crlf.csv; \
	else \
		$(call cawk_crlf_scan,$(1),RUN,run_$(2)) \
	fi;
endef

# RUN && PSIRT ----

# -------------------------------------------------------------------------------------------
# MACRO: cawk_test_execution — Execute tests and collect assessment results
# -------------------------------------------------------------------------------------------
# $(1) = tests_path_std, $(2) = config_path, $(3) = output_csv, $(4) = tests_path_psirt, $(5) = scope/supplier (for log naming), $(6) = log dir (repo|run|run_${audit})
# -------------------------------------------------------------------------------------------
define cawk_test_execution
	> $(LOGS_PATH)/$(6)/test_exec.$(5).err ;\
	$(if $(filter no,$(PSIRT_ONLY)),\
		find $(1) -name '*.gawk' -type f 2>/dev/null | while read -r cawktest; do find $(2) $(FIND_CONF_SELECT) -exec "$$cawktest" {} + >> $(3) 2>>$(LOGS_PATH)/$(6)/test_exec.$(5).err; done ;\
		,\
		touch $(3) ;\
	) \
	$(if $(filter yes,$(STANDARD_ONLY)),:,find $(4) -name '*.gawk' -type f 2>/dev/null | while read -r cawktest; do find $(2) $(FIND_CONF_SELECT) -exec "$$cawktest" {} + >> $(3) 2>>$(LOGS_PATH)/$(6)/test_exec.$(5).err; done) ;\
	if [ -s $(LOGS_PATH)/$(6)/test_exec.$(5).err ]; then $(ECHO) "cawk error: test execution failed for $(5) (see $(LOGS_PATH)/$(6)/test_exec.$(5).err) ----"; fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_test_gen_parallel — Parallel-mode standard-test generation+run for one scope/supplier
# -------------------------------------------------------------------------------------------
# Single-line form (foreach-safe: expansion ends with ';'). The per-scope ECHO is kept inline
# (its wording varies per case), so this macro covers only the gen/run body.
# $(1) = scope/supplier, $(2) = path infix (REPO|RUN), $(3) = report dir (repo|run|run_$${audit}), $(4) = tmp suffix (repo|run|$${audit})
# -------------------------------------------------------------------------------------------
define cawk_test_gen_parallel
	find $(CONFIGURATION_$(1)_$(2)_PATH) $(FIND_CONF_SELECT) > $(TESTS_TMP)/conf_list_files.$(4).$(1) 2>/dev/null || true ;\
	$(if $(filter no,$(PSIRT_ONLY)),\
		find $(TESTS_$(1)_$(2)_PATH) -type f -name '*.gawk' > $(TESTS_TMP)/conf_list_tests.$(4).$(1) 2>/dev/null || true ;\
		$(TESTS_COMMON_PATH)/gen_cawk_makefile.gawk $(TESTS_TMP)/conf_list_files.$(4).$(1) $(MAKE_FILES_PER_TARGET) $(TESTS_TMP)/conf_list_tests.$(4).$(1) > $(TESTS_TMP)/Makefile.$(4).$(1) 2>$(LOGS_PATH)/$(3)/gen_makefile.$(1).err || $(ECHO) "cawk error: parallel makefile generation failed for $(1) (see $(LOGS_PATH)/$(3)/gen_makefile.$(1).err) ----" ;\
		$(GMAKE) --no-print-directory -f $(TESTS_TMP)/Makefile.$(4).$(1) -j $(MAKE_J) --load-average=$(MAKE_LOAD_AVG) all >> $(REPORT_PATH)/$(3)/assessment.$(1).csv.swap 2>$(LOGS_PATH)/$(3)/parallel_gmake.$(1).err || $(ECHO) "cawk error: parallel test execution failed for $(1) (see $(LOGS_PATH)/$(3)/parallel_gmake.$(1).err) ----" ;\
		,\
		touch $(REPORT_PATH)/$(3)/assessment.$(1).csv.swap ;\
	)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_tests_compile_par — compile the tests of a context with a sub-make -j MAKE_J (every %.gawk rule is independent: pid-tagged temporary, atomic mv)
# -------------------------------------------------------------------------------------------
# $(1) = the target listing the compiled files (tests_compile_repo, tests_compile_run). MAKE_J must be a number >= 1 (cawk error otherwise).
# Under a parent gmake -j the sub-make shares its jobserver (no -j given, the recipe line starts with +): no "-jN forced in submake" warning.
# A compile failure stays an error line in compile.err and exit status 0 (cawk_compile_install): the sub-make only fails on a missing rule or prerequisite.
# -------------------------------------------------------------------------------------------
define cawk_tests_compile_par
case "$(strip $(MAKE_J))" in ''|*[!0-9]*|0) $(ECHO) "cawk error: MAKE_J=$(strip $(MAKE_J)) is not a number >= 1 ----"; exit 1;; esac; \
	$(GMAKE) --no-print-directory $(if $(filter -j% --jobserver%,$(MAKEFLAGS)),,-j $(MAKE_J) --load-average=$(MAKE_LOAD_AVG)) $(1)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_exceptions_compile — Compile every *.m4 exception file of a directory into its exceptions.<supplier>
# -------------------------------------------------------------------------------------------
# Avoids piping m4 straight into sed: a fork/pipe refused by the kernel (e.g. EMFILE/ENFILE under
# file-descriptor exhaustion) would then leave nothing in the log (the redirect is set up before m4
# even starts) and no non-zero exit for the recipe to see, so exceptions_run could report "done"
# without ever recompiling. Each stage's own exit status ($$?) is checked explicitly and logged,
# and the compiled file is only replaced (atomic mv from a $$$$-suffixed temp) once both succeeded.
# $(1) = exceptions source dir (exceptions/repo, exceptions/run, exceptions/run_$${audit}), $(2) = error log file
# -------------------------------------------------------------------------------------------
define cawk_exceptions_compile
	find $(1) -maxdepth 1 -type f -name "*.m4" | while read -r exc; do \
		$(call cawk_exception_compile_file,$(2)); \
	done
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_exception_compile_file — Compile the exception source held in the shell variable $$exc (one *.m4) into its exceptions.<supplier>
# -------------------------------------------------------------------------------------------
# Same stages and checks as above (shared by cawk_exceptions_compile and check_test); an error is appended to the log $(1), the
# compiled file is untouched on failure.
# $(1) = error log file
# -------------------------------------------------------------------------------------------
define cawk_exception_compile_file
out="$${exc%.m4}"; \
		tmp_m4="$$out.m4out.$$$$"; \
		tmp_out="$$out.tmp.$$$$"; \
		m4 -I m4 "$$exc" > "$$tmp_m4" 2>>$(1); \
		m4_rc=$$?; \
		if [ "$$m4_rc" -ne 0 ]; then \
			$(ECHO) "cawk error: m4 exit $$m4_rc compiling $$exc ----" >> $(1); \
		else \
			sed '/^$$/d' "$$tmp_m4" > "$$tmp_out"; \
			sed_rc=$$?; \
			if [ "$$sed_rc" -ne 0 ]; then \
				$(ECHO) "cawk error: sed exit $$sed_rc compiling $$exc ----" >> $(1); \
			else \
				mv -f "$$tmp_out" "$$out"; \
				chmod 650 "$$out"; \
			fi; \
		fi; \
		rm -f "$$tmp_m4" "$$tmp_out"
endef

# CONTEXT ALL REPORT ----

# -------------------------------------------------------------------------------------------
# MACRO: cawk_filter_idx — Report one filter (deadbeef|badformat|crlf) and queue its devices for exclusion
# -------------------------------------------------------------------------------------------
# Detected devices are always reported as a cawk error, excluded only when the filter option is yes.
# Single-line form (ends with ';').
# $(1) = filter name (deadbeef|badformat|crlf), $(2) = option variable name (DEADBEEF|BADFORMAT|CRLF), $(3) = report_dir
# $(4) = optional detection threshold, shown apart from the option since detection always runs (e.g. DEADBEEF_THRESHOLD_DAYS=30)
# $(5) = the .err receiving the warning (logs/<context>/check.<tag>.err, with the other messages of the flow, never report_all.err: a non empty report_all.err is a failed report)
# -------------------------------------------------------------------------------------------
define cawk_filter_idx
	filter_what="$(if $(filter deadbeef,$(1)),stale configurations,$(if $(filter badformat,$(1)),first-level indentation violations,windows CRLF line endings))"; \
	if [ "$(strip $($(2)))" = "yes" ]; then filter_state="scan of $$filter_what ($(2)=yes: detected configurations are excluded"; else filter_state="scan of $$filter_what ($(2)=no: detected configurations are kept"; fi; \
	filter_state="$$filter_state$(if $(4),$(cawk_comma) $(4))) "; \
	if [ -s $(3)/assessment.all.$(1).idx ]; then \
		filter_count=$$(wc -l < $(3)/assessment.all.$(1).idx); \
		if [ "$(strip $($(2)))" = "yes" ]; then \
			m="$(1) $$filter_state-> $$filter_count configuration(s) detected and excluded from the audit, see $(3)/assessment.all.$(1).csv"; $(call cawk_log_msg,warning,$(5)); \
			cat $(3)/assessment.all.$(1).idx >> $(3)/assessment.all.filter.idx.swap; \
		else \
			m="$(1) $$filter_state-> $$filter_count configuration(s) detected and kept in the audit, see $(3)/assessment.all.$(1).csv"; $(call cawk_log_msg,warning,$(5)); \
		fi; \
	else \
		$(ECHO_INFO) "cawk $(1) $$filter_state-> none detected ----"; \
	fi;
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_html_gen — Generate the standalone html report from assessment.all.csv (single recipe line)
# -------------------------------------------------------------------------------------------
# $(1) = report_dir, $(2) = audit key (repo|run|$(audit)), $(3) = file receiving the stderr of report_html.gawk
# -------------------------------------------------------------------------------------------
define cawk_html_gen
	base64 -w0 $(LOGO_HTML) > $(TESTS_TMP)/logo_html.$(2).b64.$$$$ 2>/dev/null && mv -f $(TESTS_TMP)/logo_html.$(2).b64.$$$$ $(TESTS_TMP)/logo_html.$(2).b64 || rm -f $(TESTS_TMP)/logo_html.$(2).b64.$$$$; $(TESTS_COMMON_PATH)/report_html.gawk -v HTML_SKELETON=$(TESTS_COMMON_PATH)/report_html.skeleton.html -v CONTEXT=$(2) -v AUDIT=$(2) -v CAWK_RELEASE=$(CAWK_RELEASE) -v LOGO_HTML=$(LOGO_HTML) -v LOGO_B64=$(TESTS_TMP)/logo_html.$(2).b64 $(if $(strip $(audit)),-v "DATA_SET_FILES=$$(ls $(DATA_SET_PATH)/run_$(strip $(audit))/data_set_$(strip $(audit))_*.txt 2>/dev/null | LC_ALL=C sort | tr '\n' ' ')" -v DATA_SET_KEEP=$(DATA_SET_KEEP)) $(DATABASE_CIS_INFO) $(1)/assessment.all$(CSV_EXT) > $(1)/assessment.all.summary.html 2>>$(3)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_secretscan_csv — SECRETSCAN=yes: censor the csv reports of a report dir, then remove the originals
# -------------------------------------------------------------------------------------------
# The originals are only removed when every file was censored. find batches the files itself (ARG_MAX).
# $(1) = report_dir, $(2) = log_dir (report_all.err)
# -------------------------------------------------------------------------------------------
define cawk_secretscan_csv
if [ "$(strip $(SECRETSCAN))" = "yes" ]; then \
		if CENSOR_MODE=censor CENSOR_CSV=yes CENSOR_LEVEL="$(strip $(CENSOR_LEVEL))" find $(1) -maxdepth 1 -type f -name '$(CAWK_SECRETSCAN_GLOB)' ! -name '*.censored.csv' -exec $(TESTS_COMMON_PATH)/censor.gawk {} + 2>>$(2)/report_all.err \
		&& find $(1) -maxdepth 1 -type f -name '$(CAWK_SECRETSCAN_GLOB)' ! -name '*.censored.csv' -exec sh -c 'for f; do c=$${f%.csv}.censored.csv; [ -f "$$c" ] && [ "$$(wc -l < "$$f")" = "$$(wc -l < "$$c")" ] && gawk -F";" "NF != 6 { exit 1 }" "$$c" || { $(ECHO) "cawk error: secretscan: $$c is not consistent with $$f ----" >&2; exit 1; }; done' sh {} + 2>>$(2)/report_all.err; then \
			find $(1) -maxdepth 1 -type f -name '$(CAWK_SECRETSCAN_GLOB)' ! -name '*.censored.csv' -delete; \
			$(ECHO_INFO) "cawk secretscan (SECRETSCAN=yes CENSOR_LEVEL=$(strip $(CENSOR_LEVEL))): censored csv reports written, $$(find $(1) -maxdepth 1 -type f -name 'assessment.*.censored.csv' | wc -l) csv report(s) censored, originals removed ----"; \
		else \
			$(ECHO) "cawk error: secretscan censoring failed, the original csv reports are kept (see $(2)/report_all.err) ----"; \
		fi; \
	else \
		$(ECHO_INFO) "cawk secretscan skipped (SECRETSCAN=no): csv reports are not censored ----"; \
	fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_report_scope_all — Generate final assessment reports and timeline exports
# -------------------------------------------------------------------------------------------
# $(1) = report_dir, $(2) = catalog tmp tag (repo|run|$(audit)) — see cawk_catalog_precompute, which must run once before this macro
# $(3) = log_dir (repo|run|run_${audit}) — where report_all.err is written; stderr of every
# report.gawk/report_timeline.gawk/report_json.gawk/report_sumjson.gawk call below is appended
# to it, so a failure surfaces in cawk_check_errors_scan's end-of-run summary instead of only
# flashing on stdout during the run.
# -------------------------------------------------------------------------------------------
define cawk_report_scope_all
	: > $(3)/report_all.err
	> $(1)/assessment.all.filter.idx.swap; \
	$(call cawk_filter_idx,deadbeef,DEADBEEF,$(1),DEADBEEF_THRESHOLD_DAYS=$(DEADBEEF_THRESHOLD_DAYS),$(3)/check.$(2).err) \
	$(call cawk_filter_idx,badformat,BADFORMAT,$(1),,$(3)/check.$(2).err) \
	$(call cawk_filter_idx,crlf,CRLF,$(1),,$(3)/check.$(2).err) \
	if [ -s $(1)/assessment.all.filter.idx.swap ]; then $(EGREP) -v -f $(1)/assessment.all.filter.idx.swap $(1)/assessment.all.csv.swap > $(1)/assessment.all.csv || true; else mv $(1)/assessment.all.csv.swap $(1)/assessment.all.csv || true; fi
	$(TESTS_COMMON_PATH)/report.gawk $(DATABASE_CIS_INFO) $(1)/assessment.all.deadbeef.csv $(1)/assessment.all.badformat.csv $(1)/assessment.all.crlf.csv $(1)/assessment.all.exception.csv $(1)/assessment.all.csv > $(1)/assessment.all.summary.txt 2>>$(3)/report_all.err
	$(ECHO) "------------------------" >> $(1)/assessment.all.summary.txt
	$(ECHO) "---- tests purposes ----" >> $(1)/assessment.all.summary.txt
	$(ECHO) "------------------------" >> $(1)/assessment.all.summary.txt
	cat $(TESTS_TMP)/catalog_tests.$(2).txt >> $(1)/assessment.all.summary.txt
	$(ECHO) "------------------------------" >> $(1)/assessment.all.summary.txt
	$(ECHO) "---- exceptions purposes ----" >> $(1)/assessment.all.summary.txt
	$(ECHO) "------------------------------" >> $(1)/assessment.all.summary.txt
	cat $(TESTS_TMP)/catalog_exceptions.$(2).txt >> $(1)/assessment.all.summary.txt
	$(if $(strip $(audit)),$(if $(strip $(supplier)),$(ECHO_INFO) "cawk data_set skipped (supplier= set: partial counters; DATA_SET=$(strip $(DATA_SET)) DATA_SET_KEEP=$(strip $(DATA_SET_KEEP))) ----",$(if $(filter yes,$(strip $(DATA_SET))),$(ECHO_INFO) "cawk data_set (DATA_SET=$(strip $(DATA_SET)) DATA_SET_KEEP=$(strip $(DATA_SET_KEEP))): one file per date feeds the html section Evolution of the audit ----" && $(call cawk_data_set,$(strip $(audit)),$(strip $(DATA_SET_KEEP)),$(TODAY),$(3)/check.$(2).err,$(call cawk_eval_err_files,$(3))),$(ECHO_INFO) "cawk data_set skipped (DATA_SET=no; DATA_SET=$(strip $(DATA_SET)) DATA_SET_KEEP=$(strip $(DATA_SET_KEEP))) ----")),$(ECHO_INFO) "cawk data_set skipped (no audit=: only a named audit has a data_set; DATA_SET=$(strip $(DATA_SET)) DATA_SET_KEEP=$(strip $(DATA_SET_KEEP))) ----")
	$(EGREP) "(high|medium|low);error" $(1)/assessment.all.csv > $(1)/assessment.all.security.csv || true
	$(EGREP) ";psirt" $(1)/assessment.all.csv > $(1)/assessment.all.psirt.csv || true
	$(EGREP) "(info;error|;warning)" $(1)/assessment.all.csv > $(1)/assessment.all.audit.csv || true
	$(call cawk_secretscan_csv,$(1),$(3))
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(ECHO_INFO) "cawk timeline done: first date of detection of each error (TIMELINE=yes) ----"; else $(ECHO_INFO) "cawk timeline skipped (TIMELINE=no) ----"; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.security$(CSV_EXT) > $(1)/assessment.all.security.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.psirt$(CSV_EXT) > $(1)/assessment.all.psirt.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.audit$(CSV_EXT) > $(1)/assessment.all.audit.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all$(CSV_EXT) > $(1)/assessment.all.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.exception$(CSV_EXT) > $(1)/assessment.all.exception.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.deadbeef$(CSV_EXT) > $(1)/assessment.all.deadbeef.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.badformat$(CSV_EXT) > $(1)/assessment.all.badformat.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	if [ "$(strip $(TIMELINE))" = "yes" ]; then $(TESTS_COMMON_PATH)/report_timeline.gawk $(1)/assessment.all.idx.swap $(1)/assessment.all.crlf$(CSV_EXT) > $(1)/assessment.all.crlf.timeline$(CSV_EXT) 2>>$(3)/report_all.err || true; fi
	sort -u $(1)/assessment.all.idx.swap > $(1)/assessment.all.idx
	if [ "$(strip $(TMP_ASSESSMENT_FILES))" = "yes" ]; then $(ECHO_INFO) "cawk cleanup done: per-supplier temporary files removed (TMP_ASSESSMENT_FILES=yes) ----"; for s in $(SUPPLIER_SCOPE); do $(RM) -f $(1)/assessment.$$s.* || true; done; $(RM) -f $(1)/assessment.all.*.swap || true; else $(ECHO) "cawk cleanup skipped (TMP_ASSESSMENT_FILES=no): per-supplier temporary files kept ----"; fi
	if [ "$(strip $(JSON))" = "yes" ]; then $(ECHO_INFO) "cawk json done: json reports written (JSON=yes) ----"; $(TESTS_COMMON_PATH)/report_json.gawk $(1)/assessment.all$(CSV_EXT) > $(1)/assessment.all$(JSON_EXT) 2>>$(3)/report_all.err || true; $(TESTS_COMMON_PATH)/report_json.gawk $(1)/assessment.all.security$(CSV_EXT) > $(1)/assessment.all.security$(JSON_EXT) 2>>$(3)/report_all.err || true; $(TESTS_COMMON_PATH)/report_json.gawk $(1)/assessment.all.audit$(CSV_EXT) > $(1)/assessment.all.audit$(JSON_EXT) 2>>$(3)/report_all.err || true; $(TESTS_COMMON_PATH)/report_json.gawk $(1)/assessment.all.psirt$(CSV_EXT) > $(1)/assessment.all.psirt$(JSON_EXT) 2>>$(3)/report_all.err || true; $(TESTS_COMMON_PATH)/report_json.gawk $(1)/assessment.all.exception$(CSV_EXT) > $(1)/assessment.all.exception$(JSON_EXT) 2>>$(3)/report_all.err || true; $(TESTS_COMMON_PATH)/report_sumjson.gawk $(1)/assessment.all.summary.txt > $(1)/assessment.all.summary.json 2>>$(3)/report_all.err || true; else $(ECHO_INFO) "cawk json skipped (JSON=no) ----"; fi
	if [ "$(strip $(HTML))" = "yes" ]; then $(ECHO_INFO) "cawk html done: standalone report assessment.all.summary.html written (HTML=yes) ----"; $(call cawk_html_gen,$(1),$(2),$(3)/report_all.err) || true; else $(ECHO_INFO) "cawk html skipped (HTML=no) ----"; fi
	@if [ -s $(3)/report_all.err ]; then $(ECHO) "cawk error: final report generation failed (see $(3)/report_all.err) ----"; fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_check_errors_scan — Scan every *.err log of the current audit context and print each non-blank line
# -------------------------------------------------------------------------------------------
# The lines are framed by `cawk scan of the .err files of <dir> ----` and `cawk scan of the .err files end ----` (nothing printed when there is no line).
# A message staged by cawk_phase_warn_staged is shown here only, the others (cawk_phase_err, cawk_phase_warn) were already shown when they happened.
# Called at the very end of check_repo/check_run, once per invocation, on the exact log dir of
# the context that just ran: logs/repo for check_repo, logs/run or logs/run_$${audit} for
# check_run depending on whether audit= was given — never a mix of several contexts at once.
# $(1) = log dir of the CURRENT context only (logs/repo, logs/run, or logs/run_$${audit})
# -------------------------------------------------------------------------------------------
define cawk_check_errors_scan
	@errfiles="$$(sh $(COMMON_PATH)/eval_err_files.sh $(1))"; errlines=""; [ -z "$$errfiles" ] || errlines="$$(echo "$$errfiles" | while IFS= read -r f; do cat "$$f"; done 2>/dev/null | grep -v '^[[:space:]]*$$')"; \
	if [ -n "$$errlines" ]; then \
		$(ECHO) "cawk scan of the .err files of $(1) ----"; \
		echo "$$errlines" | while IFS= read -r line; do case "$$line" in "cawk warning:"*|"cawk error:"*) $(ECHO) "$$line";; *) $(ECHO) "cawk error: $$line";; esac; done; \
		$(ECHO) "cawk scan of the .err files end ----"; \
	fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_phase_err — error of a phase run before the logs of the context exist (integrity, compile, script, checkdiff, censor, catalog_dir, exceptions_dir, deprecated)
# -------------------------------------------------------------------------------------------
# $(1) = phase name; the message is read from the shell variable m (set it first: m="..."; $(call cawk_phase_err,phase))
# shows `cawk error: <m> ----` and appends it to $(PHASE_ERR_DIR)/<phase>.err, because clean_logs_* of check_repo/check_run runs after those phases and would delete a log written in logs/<context>
# a phase of a run stopped by an error leaves its file in $(PHASE_ERR_DIR), reset by the next check_integrity
# -------------------------------------------------------------------------------------------
define cawk_phase_err
$(ECHO) "cawk error: $$m ----"; mkdir -p $(PHASE_ERR_DIR) && echo "$$m ----" >> $(PHASE_ERR_DIR)/$(1).err
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_phase_warn — cawk_phase_err for a warning: shown in orange and staged, with its `cawk warning:` prefix, in $(PHASE_ERR_DIR)/<phase>.err
# -------------------------------------------------------------------------------------------
# $(1) = phase name; the message is read from the shell variable m; cawk_phase_log moves it to logs/<context>/<phase>.<context>.err, where a line starting with `cawk warning:` counts as a warning (cawk_err_count)
# -------------------------------------------------------------------------------------------
define cawk_phase_warn
$(ECHO) "cawk warning: $$m ----"; mkdir -p $(PHASE_ERR_DIR) && printf '%s\n' "cawk warning: $$m ----" >> $(PHASE_ERR_DIR)/$(1).err
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_phase_warn_staged — cawk_phase_warn without the immediate display: the warning is shown once, by cawk_check_errors_scan at the end of check_repo / check_run
# -------------------------------------------------------------------------------------------
# $(1) = phase name; the message is read from the shell variable m; only for a target that always ends with cawk_check_errors_scan (a warning staged by any other target would never be shown)
# -------------------------------------------------------------------------------------------
define cawk_phase_warn_staged
mkdir -p $(PHASE_ERR_DIR) && printf '%s\n' "cawk warning: $$m ----" >> $(PHASE_ERR_DIR)/$(1).err
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_phase_err_once — cawk_phase_err, but an identical line already staged in the phase file is neither shown nor counted again
# -------------------------------------------------------------------------------------------
# a target can be rebuilt by two gmake invocations of the same run (check_integrity runs tests_check_nok audit= in a sub-make, then tests_run)
# $(1) = phase (compile, script, checkdiff); the message is read from the shell variable m, as for cawk_phase_err
# -------------------------------------------------------------------------------------------
define cawk_phase_err_once
if grep -Fxq -- "$$m ----" $(PHASE_ERR_DIR)/$(1).err 2>/dev/null; then :; else $(call cawk_phase_err,$(1)); fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_compile_install — last step of every %.gawk rule: check the temporary compiled file, then install it
# -------------------------------------------------------------------------------------------
# $(1) = temporary compiled file, $(2) = source, $(3) = target, $(4) = shell expression of the exit status of the sed stage (0 when none)
# The check is `gawk --lint -o/dev/null` (parse only): a syntax error and, for a test (not a library of common/, which is parsed alone),
# a function called but never defined (a mistyped m4 macro). A file that fails is NOT installed and the previous target is removed:
# the message goes to $(PHASE_ERR_DIR)/compile.err (once per run), exit status 0, and the target stays out of date, so the
# error is shown again at every run while the source stays broken. The name of the temporary file is replaced by the name of the
# target in the message (stable text). common/test_generic_psirt.gawk (placeholder resolved per test) is not checked.
# -------------------------------------------------------------------------------------------
define cawk_compile_install
bad=; [ $(4) -eq 0 ] || bad="sed exit status $(4), partial file"; \
	if [ "$(3)" = "common/test_generic_psirt.gawk" ]; then ce=; crc=0; else ce=$$(gawk --lint -o/dev/null -f $(1) </dev/null 2>&1); crc=$$?; fi; \
	[ -n "$$bad" ] || [ $$crc -eq 0 ] || bad=$$(printf '%s\n' "$$ce" | grep -v 'warning:' | head -n 1 | sed "s|$(1)|$(3)|g"); \
	$(if $(filter common/%,$(2)),:,[ -n "$$bad" ] || bad=$$(printf '%s\n' "$$ce" | grep 'called but never defined' | head -n 1 | sed "s|$(1)|$(3)|g")); \
	if [ -n "$$bad" ] || [ $$crc -ne 0 ]; then \
		m="compile check failed for $(2), $(3) not installed: $${bad:-gawk exit status $$crc}"; $(call cawk_phase_err_once,compile); \
		rm -f $(1); $(call cawk_drop_target,$(3)); \
	else \
		chmod 750 $(1) && mv -f $(1) $(3) || { m="failed to install $(3) from $(2)"; $(call cawk_phase_err_once,compile); rm -f $(1); }; \
	fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_err_summary — end of a procedure: number of error lines and the files holding them (inline shell, no leading @)
# -------------------------------------------------------------------------------------------
# $(1) = the .err files (globs allowed, e.g. $(LOGS_PATH)/repo/*.err); an error line is a non empty line of a .err that does not start with `cawk warning:`, a warning line starts with it
# prints `N error line(s)[, M warning line(s)] in K file(s)` and the files holding them, nothing when there is none, never fails (exit status 0); the lines are counted by common/err_summary.sh
# -------------------------------------------------------------------------------------------
define cawk_err_summary
sh $(COMMON_PATH)/err_summary.sh $(1)
endef

# -------------------------------------------------------------------------------------------
# MACROS: cawk_eval_err_files, cawk_clean_logs_check — the .err an assessment writes in logs/<context>, without the .err of the flows (FLOW_ERR_NAMES, kept)
# -------------------------------------------------------------------------------------------
# $(1) = log dir of the context; cawk_eval_err_files gives the sorted list of those files (shell command substitution), cawk_clean_logs_check removes them
# -------------------------------------------------------------------------------------------
define cawk_eval_err_files
$$(sh $(COMMON_PATH)/eval_err_files.sh $(1))
endef

define cawk_clean_logs_check
sh $(COMMON_PATH)/eval_err_files.sh --delete $(1)
endef

# -------------------------------------------------------------------------------------------
# MACROS: cawk_copy_errfile, cawk_copy_files — the copies of tests_run_copy and exceptions_run_copy (golden rule "errors and warnings in the .err")
# -------------------------------------------------------------------------------------------
# cawk_copy_errfile: $(1) = flow (tests_copy, exceptions_copy); the .err of the context given by audit= (logs/run_<audit>/<flow>.<audit>.err, logs/run/<flow>.run.err without audit=)
# cawk_copy_files: $(1) = source dir, $(2) = name pattern, $(3) = destination dir; every file copied with cp -v (shown as before), a failed copy is a cawk error: in the file of the shell variable E, never silent
# -------------------------------------------------------------------------------------------
define cawk_copy_errfile
$(LOGS_PATH)/$(if $(strip $(audit)),run_$(audit),run)/$(1).$(if $(strip $(audit)),$(audit),run).err
endef

define cawk_copy_files
find $(1) -name "$(2)" | while IFS= read -r f; do r=$$(cp -v "$$f" "$(3)/" 2>&1) && echo "$$r" || { m="cannot copy $$f to $(3)/: $$(echo "$$r" | tail -n 1)"; $(call cawk_log_msg,error,"$$E"); }; done
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_err_count — the number of error lines, warning lines and files of some .err (the counting itself is common/err_summary.sh)
# -------------------------------------------------------------------------------------------
# convention of every .err: a line starting with `cawk warning:` is a warning, any other non empty line is an error (raw or with the error prefix)
# $(1) = the files (globs allowed), sets the shell variables ne (error lines), nw (warning lines) and nf (files holding at least one line), never fails
# -------------------------------------------------------------------------------------------
define cawk_err_count
set -- $$(sh $(COMMON_PATH)/err_summary.sh --count $(1)); ne=$$1; nw=$$2; nf=$$3
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_log_msg — a message of a flow shown AND written to a .err of the logs of its context (golden rule "errors and warnings in the .err")
# -------------------------------------------------------------------------------------------
# $(1) = error | warning, $(2) = the .err file (its directory exists), the message is read from the shell variable m (set it first: m="..."; $(call cawk_log_msg,warning,file))
# shows `cawk <level>: <m> ----` through $(ECHO) (color decided by the destination) and appends the same text, plain, to the file; a write failure is a cawk error shown, never silent
# -------------------------------------------------------------------------------------------
define cawk_log_msg
$(ECHO) "cawk $(1): $$m ----"; printf '%s\n' "cawk $(1): $$m ----" >> $(2) || $(ECHO) "cawk error: cannot write $(2) ----"
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_log_fail — cawk_log_msg error, then the error summary of the context, then exit 1 (a fatal error of a flow whose logs exist)
# -------------------------------------------------------------------------------------------
# $(1) = the .err file receiving the error, $(2) = the .err files of the summary (globs allowed, e.g. $(LOGS_PATH)/run_x/*.err); the message is read from the shell variable m
# -------------------------------------------------------------------------------------------
define cawk_log_fail
$(call cawk_log_msg,error,$(1)); $(call cawk_err_summary,$(2)); exit 1
endef

# -------------------------------------------------------------------------------------------
# MACROS: cawk_flow_log, cawk_flow_end, cawk_flow_fail — the messages and the summary of a flow run on an audit (golden rule "errors and warnings in the .err")
# -------------------------------------------------------------------------------------------
# flow = sync_run, preaudit, postaudit, collect, sync_psirt, sync_teststoconfs, sync_exceptionstoconfs, email ; the file of a flow is logs/run_<audit>/<flow>.<audit>.err,
# errors and warnings together, with the stderr of the script or tool of the flow when it writes there (truncate the file at the start of the flow, then append: 2>>)
# cawk_flow_log: $(1) = error | warning, $(2) = flow, $(3) = audit ; the message is read from the shell variable m ; shown and written to the file
# cawk_flow_end: $(1) = flow, $(2) = audit, $(3) = optional other .err files of the summary ; the summary of the flow, nothing when there is no line
# cawk_flow_fail: $(1) = flow, $(2) = audit, $(3) = optional other .err files ; cawk_flow_log error, the summary, exit 1
# cawk_flow_total: $(1) = flow ; the summary of every audit for the *_audit targets
# -------------------------------------------------------------------------------------------
define cawk_flow_log
$(call cawk_log_msg,$(1),$(LOGS_PATH)/run_$(3)/$(2).$(3).err)
endef

define cawk_flow_end
$(call cawk_err_summary,$(LOGS_PATH)/run_$(2)/$(1).$(2).err $(3))
endef

define cawk_flow_fail
$(call cawk_flow_log,error,$(1),$(2)); $(call cawk_flow_end,$(1),$(2),$(3)); exit 1
endef

define cawk_flow_total
$(call cawk_err_summary,$(LOGS_PATH)/run_*/$(1).*.err)
endef

# sync_run: its summary also reads the stderr of database_sync.script, of sync_cawk_conf.gawk and, with COLLECT=yes, the messages of collect_run
define cawk_sync_log
$(call cawk_flow_log,$(1),sync_run,$(2))
endef

define cawk_sync_end
$(call cawk_flow_end,sync_run,$(1),$(LOGS_PATH)/run_$(1)/sync_cawk_conf.$(1).err $(LOGS_PATH)/run_$(1)/sync.$(1).err $(if $(filter yes,$(strip $(COLLECT))),$(LOGS_PATH)/run_$(1)/collect.$(1).err))
endef

define cawk_sync_fail
$(call cawk_sync_log,error,$(1)); $(call cawk_sync_end,$(1)); exit 1
endef

# -------------------------------------------------------------------------------------------
# MACROS: cawk_restore_msg, cawk_restore_collect — restore_refresh called by restore_run / restore_run_audit (golden rule "errors and warnings in the .err")
# -------------------------------------------------------------------------------------------
# the restore passes the .err of its flow in the environment variable CAWK_RESTORE_ERR (logs/run_<audit>/restore.<audit>.err, logs/restore.all.err); empty = restore_refresh run alone, nothing written
# cawk_restore_msg: $(1) = error | warning, the message is read from the shell variable m; shown, and written to CAWK_RESTORE_ERR when it is set
# cawk_restore_collect: appends the lines staged by the phases of restore_refresh ($(PHASE_ERR_DIR)/*.err: the .orig warnings) to CAWK_RESTORE_ERR then empties the staging (the next step resets it anyway)
# -------------------------------------------------------------------------------------------
define cawk_restore_msg
if [ -n "$$CAWK_RESTORE_ERR" ]; then $(call cawk_log_msg,$(1),"$$CAWK_RESTORE_ERR"); else $(ECHO) "cawk $(1): $$m ----"; fi
endef

define cawk_restore_collect
if [ -n "$$CAWK_RESTORE_ERR" ]; then for f in $(PHASE_ERR_DIR)/*.err; do [ -s "$$f" ] || continue; cat "$$f" >> "$$CAWK_RESTORE_ERR" || $(ECHO) "cawk error: cannot write $$CAWK_RESTORE_ERR ----"; done; rm -f $(PHASE_ERR_DIR)/*.err; fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_data_set — the data_set step of check_run audit= (init then append), its error in check.<tag>.err (golden rule "errors and warnings in the .err")
# -------------------------------------------------------------------------------------------
# $(1) = audit, $(2) = DATA_SET_KEEP, $(3) = date, $(4) = check.<tag>.err of the context, $(5) = the .err of the assessment for the summary
# the output of common/data_set.script.sh is read back: shown as before when it succeeds; on a failure its first error line (or its whole output) becomes the message of cawk_log_fail, shown and written plain, then the summary and exit 1
# -------------------------------------------------------------------------------------------
define cawk_data_set
r=$$($(DATA_SET_SCRIPT) init "$(1)" 2>&1 && $(DATA_SET_SCRIPT) append "$(1)" "$(2)" "$(3)" 2>&1) && echo "$$r" || { m=$$(printf '%s\n' "$$r" | sed -n 's/^cawk error: \(.*\) ----$$/\1/p' | head -n 1); [ -n "$$m" ] || m="data_set failed for $(1): $$(printf '%s' "$$r" | tr '\n' ' ')"; $(call cawk_log_fail,$(4),$(5)); }
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_err_reset_standalone, cawk_err_summary_standalone — a target run alone (tests_repo, tests_run, tests_common, database_target_sh)
# -------------------------------------------------------------------------------------------
# reset: the staging directory of the context is emptied at the start (it would otherwise keep the errors of the previous run)
# summary: the error lines of this run and their files, at the end
# nothing under check_repo / check_run: check_integrity resets the staging and the recap prints the summary
# -------------------------------------------------------------------------------------------
define cawk_err_reset_standalone
$(if $(filter check_repo check_run check check_parallel check_track check_update check_debug,$(MAKECMDGOALS)),:,mkdir -p $(PHASE_ERR_DIR) && rm -f $(PHASE_ERR_DIR)/*.err)
endef

define cawk_err_summary_standalone
$(if $(filter check_repo check_run check check_parallel check_track check_update check_debug,$(MAKECMDGOALS)),:,$(call cawk_err_summary,$(PHASE_ERR_DIR)/*.err))
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_phase_log — moves the errors of the phases into the logs of the context, scanned with the other .err at the end of check_repo/check_run
# -------------------------------------------------------------------------------------------
# $(1) = logs directory of the context (logs/repo, logs/run, logs/run_<audit>), $(2) = name (repo, run, <audit>): $(PHASE_ERR_DIR)/<phase>.err becomes $(1)/<phase>.$(2).err
# the warning of check_audit (missing directories recreated, written to $(PHASE_ERR_DIR)/audit_dirs.warn: check_audit runs again in sub-makes, and no reset of *.err touches that extension) is appended to $(1)/check.$(2).err, then removed
# -------------------------------------------------------------------------------------------
define cawk_phase_log
	@for f in $(PHASE_ERR_DIR)/*.err; do \
		[ -s "$$f" ] || continue; \
		p=$$(basename "$$f" .err); \
		mv "$$f" $(1)/$$p.$(2).err || { m="cannot move $$f to $(1)/$$p.$(2).err"; $(call cawk_log_fail,$(1)/check.$(2).err,$(1)/*.err); }; \
	done; [ ! -s $(PHASE_ERR_DIR)/audit_dirs.warn ] || cat $(PHASE_ERR_DIR)/audit_dirs.warn >> $(1)/check.$(2).err || { m="cannot write $(1)/check.$(2).err"; $(call cawk_log_fail,$(1)/check.$(2).err,$(1)/*.err); }; \
	rm -f $(PHASE_ERR_DIR)/*.err $(PHASE_ERR_DIR)/audit_dirs.warn
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_check_start — time stamp of the start of a check, read back by cawk_check_recap
# -------------------------------------------------------------------------------------------
# $(1) = context dir (repo, run or run_<audit>) ; the stamp is in tmp/, never in reports/ (checkdiff counts reports/*/*.csv)
# -------------------------------------------------------------------------------------------
define cawk_check_start
	@date +%s > $(TESTS_TMP)/check_start.$(1)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_check_recap — the one recap printed at the end of check_repo / check_run
# -------------------------------------------------------------------------------------------
# duration, suppliers, tests x confs actually executed (PSIRT_ONLY / STANDARD_ONLY honoured),
# results by status and by risk (one gawk pass over assessment.all.csv), execution errors (non empty lines of every .err under logs/<context>, subdirectories included),
# the directory holding those .err (cawk err path) and the report path.
# $(1) = path infix (REPO|RUN), $(2) = context dir (repo|run|run_<audit>), $(3) = audit name, empty out of an audit,
# $(4) = label (check_repo|check_run)
# -------------------------------------------------------------------------------------------
define cawk_check_recap
	@csv="$(REPORT_PATH)/$(2)/assessment.all$(CSV_EXT)"; \
	if [ ! -f "$$csv" ]; then m="$(4) recap: $$csv not found"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); fi; \
	end=$$(date +%s); start=$$(cat $(TESTS_TMP)/check_start.$(2) 2>/dev/null || echo $$end); rm -f $(TESTS_TMP)/check_start.$(2); \
	nt=0; nc=0; nr=0; ns=0; \
	$(foreach scope,$(CHECK_SCOPE),if [ -d "$(CONFIGURATION_$(scope)_$(1)_PATH)" ]$(if $(strip $(3)), && { [ -d "$(TESTS_$(scope)_$(1)_PATH)" ] || [ -d "$(TESTS_$(scope)_$(1)_PSIRT_PATH)" ]; }); then \
		t=$$( { $(if $(filter yes,$(strip $(PSIRT_ONLY))),:;,find "$(TESTS_$(scope)_$(1)_PATH)" -type f -name '*.gawk' 2>/dev/null;) $(if $(filter yes,$(strip $(STANDARD_ONLY))),:;,find "$(TESTS_$(scope)_$(1)_PSIRT_PATH)" -type f -name '*.gawk' 2>/dev/null;) } | wc -l ); \
		c=$$(find "$(CONFIGURATION_$(scope)_$(1)_PATH)" -maxdepth 1 $(FIND_CONF_SELECT) 2>/dev/null | wc -l); \
		nt=$$((nt+t)); nc=$$((nc+c)); nr=$$((nr+t*c)); ns=$$((ns+1)); \
	fi; ) \
	$(call cawk_err_count,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); errs=$$ne; warns=$$nw; \
	$(ECHO) "cawk recap $(4) ----"; \
	$(ECHO) "cawk duration      : $$((end-start)) s (MAKE_PARALLEL=$(strip $(MAKE_PARALLEL)))"; \
	$(ECHO) "cawk locks         : CAWK_LOCK_WAIT=$(strip $(CAWK_LOCK_WAIT)) CAWK_LOCK_TIMEOUT=$(strip $(CAWK_LOCK_TIMEOUT)) CAWK_LOCK_POLL=$(strip $(CAWK_LOCK_POLL)) CAWK_LOCK_DIR=$(CAWK_LOCK_DIR) ----"; \
	$(ECHO) "cawk suppliers     : $$ns"; \
	$(ECHO) "cawk tests x confs : $$nt tests, $$nc confs, $$nr executions"; \
	LC_ALL=C gawk -F';' '{ s = $$NF; r = $$(NF-1); st[s]++; if (s != "pass") { n = split(r, a, "|"); for (i = 1; i <= n; i++) rk[a[i]]++ } } \
		END { printf "cawk results       : error %d | warning %d | psirt %d | pass %d\n", st["error"], st["warning"], st["psirt"], st["pass"]; \
		printf "cawk by risk       : high %d | medium %d | low %d | info %d\n", rk["high"], rk["medium"], rk["low"], rk["info"] }' "$$csv" || { m="$(4) recap: gawk failed on $$csv"; $(call cawk_log_fail,$(LOGS_PATH)/$(2)/check.$(patsubst run_%,%,$(2)).err,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); }; \
	$(ECHO) "cawk execution err : $$errs"; \
	[ "$${warns:-0}" -eq 0 ] || $(ECHO) "cawk execution warn: $$warns"; \
	$(ECHO) "cawk err path      : $(LOGS_PATH)/$(2)"; \
	$(call cawk_err_summary,$(call cawk_eval_err_files,$(LOGS_PATH)/$(2))); \
	$(ECHO) "cawk report        : $$csv"; \
	$(if $(filter yes,$(strip $(HTML))),if [ -f "$(REPORT_PATH)/$(2)/assessment.all.summary.html" ]; then $(ECHO) "cawk html report   : $(REPORT_PATH)/$(2)/assessment.all.summary.html (HTML=yes)"; fi;,:;) \
	$(if $(strip $(3)),if [ -d "$(DATA_SET_PATH)/run_$(3)" ]; then $(ECHO) "cawk data_set      : $$(ls $(DATA_SET_PATH)/run_$(3)/data_set_$(3)_*.txt 2>/dev/null | wc -l) date(s) in $(DATA_SET_PATH)/run_$(3) (DATA_SET=$(strip $(DATA_SET)) DATA_SET_KEEP=$(strip $(DATA_SET_KEEP)))"; fi;,:;) \
	$(if $(strip $(3)),$(call cawk_audit_script_state,preaudit,$(strip $(3)),cawk preaudit      :) $(call cawk_audit_script_state,postaudit,$(strip $(3)),cawk postaudit     :),:)
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_audit_script_state — one line: is the audit registered for its pre- or post-audit script
# (check_run never runs them: the line says which command to run); never fails, writes nothing
# -------------------------------------------------------------------------------------------
# $(1) = preaudit | postaudit, $(2) = audit name, $(3) = label of the line
# -------------------------------------------------------------------------------------------
define cawk_audit_script_state
{ db=$(DATABASE_PATH)/db_$(1).txt; s=$(DATABASE_SH_PATH)/database_$(1).script; \
	if [ ! -f "$$db" ]; then $(ECHO) "cawk warning: $$db is missing, $(1)_run cannot run (create it empty with: touch $$db) ----"; \
	elif ! gawk -v a='$(2)' '$$1 == a { f = 1; exit } END { exit !f }' "$$db" 2>/dev/null; then $(ECHO) "$(3) $(2) not in $$db, no $(1) script (add it with: $(GMAKE) database_$(1)_add audit=$(2))"; \
	elif [ ! -f "$$s.sh" ] && [ ! -x "$$s" ]; then $(ECHO) "cawk warning: $(2) is in $$db but $$s.sh is missing, $(1)_run audit=$(2) will fail ----"; \
	else $(ECHO) "$(3) $(2) in $$db, not run by check_run (run it with: $(GMAKE) $(1)_run audit=$(2))"; fi; };
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_catalog_stale — cawk warning when a source of the context is newer than the catalog built from it
# (db_info.txt and db_exception.txt are only rebuilt by hand, under the db lock: the reports would show old metadata)
# -------------------------------------------------------------------------------------------
# $(1) = tests dir of the context, $(2) = exceptions dir of the context ; never fails, a warning is staged without display (cawk_phase_warn_staged) in $(PHASE_ERR_DIR)/check.err, shown by cawk_check_errors_scan (moved to logs/<context>/check.<tag>.err by cawk_phase_log)
# -------------------------------------------------------------------------------------------
define cawk_catalog_stale
	@if [ -f $(DATABASE_CIS_INFO) ] && [ -d "$(1)" ]; then \
		n=$$(find -H "$(1)" -type f \( -name '*.gawk.template' -o -name '*.gawk.m4' -o -name '*.gawk.include' -o -name '*.gawk.include.m4' \) -newer $(DATABASE_CIS_INFO) 2>/dev/null | wc -l); \
		[ "$$n" -eq 0 ] || { m="$(DATABASE_CIS_INFO) is older than $$n test source(s) of $(1), the test catalog may hold old metadata (rebuild it with: $(GMAKE) catalog_build)"; $(call cawk_phase_warn_staged,check); }; \
	fi; \
	if [ -f $(DATABASE_EXCEPTION) ] && [ -d "$(2)" ]; then \
		n=$$(find -H "$(2)" -type f -name '*.m4' -newer $(DATABASE_EXCEPTION) 2>/dev/null | wc -l); \
		[ "$$n" -eq 0 ] || { m="$(DATABASE_EXCEPTION) is older than $$n exception source(s) of $(2), the exceptions catalog may hold old rules (rebuild it with: $(GMAKE) exceptions_build)"; $(call cawk_phase_warn_staged,check); }; \
	fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_clean_touch_sources — touch the sources so the next build recompiles them, without making a fresh catalog look stale
# -------------------------------------------------------------------------------------------
# A catalog up to date before the touch (no test / exception source newer than it, the test of cawk_catalog_stale) is touched
# after the sources: the content did not change, so cawk_catalog_stale must not warn. A catalog already stale keeps its date
# (the warning stays true), a missing catalog is not created. Everything runs on one recipe line (the state is in shell variables).
# $(1) = tests path (repo, run, run_*), $(2) = exceptions path, $(3) = other directories to touch, $(4) = tests catalog, $(5) = exceptions catalog
# -------------------------------------------------------------------------------------------
define cawk_clean_touch_sources
	fresh_info=no; fresh_exc=no; \
	if [ -f $(4) ] && [ "$$(find -H $(1) -type f \( -name '*.gawk.template' -o -name '*.gawk.m4' -o -name '*.gawk.include' -o -name '*.gawk.include.m4' \) -newer $(4) 2>/dev/null | wc -l)" -eq 0 ]; then fresh_info=yes; fi; \
	if [ -f $(5) ] && [ "$$(find -H $(2) -type f -name '*.m4' -newer $(5) 2>/dev/null | wc -l)" -eq 0 ]; then fresh_exc=yes; fi; \
	find $(3) $(2) $(1)/repo $(1)/run -type f ! -path "$(NIST_REFERENCE_SRC)" ! -path "$(SPECIAL_COMMON_SRC)" -exec touch {} + || true; \
	find $(1)/run_* -type f -exec touch {} + 2>/dev/null || true; \
	[ "$$fresh_info" = no ] || touch $(4); \
	[ "$$fresh_exc" = no ] || touch $(5)
endef

# CATALOG TAIL (shared across suppliers) ----

# -------------------------------------------------------------------------------------------
# MACRO: cawk_catalog_precompute — Generate the per-supplier summary catalog tails once
# -------------------------------------------------------------------------------------------
# The "tests purposes" / "exceptions purposes" catalog tail is identical for every supplier of
# a scope. Computing it once into a tmp file (instead of one recursive $(GMAKE) per supplier)
# removes 2*N redundant sub-make invocations per assessment. Consumers cat the tmp files.
# $(1) = catalog target, $(2) = exceptions catalog target, $(3) = tmp context tag, $(4) = log dir (repo|run|run_${audit})
# -------------------------------------------------------------------------------------------
define cawk_catalog_precompute
	$(GMAKE) $(1) > $(TESTS_TMP)/catalog_tests.$(3).txt 2>$(LOGS_PATH)/$(4)/catalog_precompute.$(3).err || $(ECHO) "cawk error: catalog precompute failed for $(3) (see $(LOGS_PATH)/$(4)/catalog_precompute.$(3).err) ----"
	$(GMAKE) $(2) > $(TESTS_TMP)/catalog_exceptions.$(3).txt 2>>$(LOGS_PATH)/$(4)/catalog_precompute.$(3).err || $(ECHO) "cawk error: catalog exceptions precompute failed for $(3) (see $(LOGS_PATH)/$(4)/catalog_precompute.$(3).err) ----"
endef

