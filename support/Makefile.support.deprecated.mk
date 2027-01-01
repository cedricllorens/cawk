# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : deprecated detection: test functions, files moved by a release, truncated supplier names, check_integrity (first prerequisite of check_repo and check_run)
# (see CLAUDE.md, Build System Architecture)


# ===============================================================================
# DEPRECATED FUNCTIONS (regression detection)
# ===============================================================================

# DEPRECATED_FUNCTIONS (support/Makefile.support.vars.mk): extended regex of the deprecated test functions that must not appear in sources.
# Called from check_repo/check_run (not clean) since it is a source quality gate,
# not a cleanup step: check_repo/check_run compile *.gawk from templates, so this
# must run against the *.gawk.template/*.gawk.m4/*.gawk.include sources, before compilation.
# Detection only reports an error and never stops the assessment (no non-zero exit).

.PHONY: check_deprecated_repo check_deprecated_run check_deprecated_files check_deprecated_names check_tests_audit check_censor_core check_special_common check_orig check_integrity

# DEPRECATED_FILES (support/Makefile.support.vars.mk): old:new pairs of the files moved by a release; an old backup restore can put the old file back.
# Action on a detection: remove the pointed element (rm of the old file, the new one is the one in use). cawk removes nothing itself.
# An obsolete system file can silently skew an assessment: the error is always shown; exit 1 only when INTEGRITY_FATAL=yes.
check_deprecated_files:
	@mkdir -p $(PHASE_ERR_DIR) && rm -f $(PHASE_ERR_DIR)/*.err || { $(ECHO) "cawk error: cannot reset $(PHASE_ERR_DIR) ----"; exit 1; }; found=0; for p in $(DEPRECATED_FILES); do old=$${p%%:*}; new=$${p#*:}; if [ -e "$$old" ]; then m="obsolete file $$old detected (now $$new), remove it: rm $$old"; $(call cawk_phase_err,integrity); found=1; fi; done; if [ $$found -ne 0 ]; then if [ "$(INTEGRITY_FATAL)" = yes ]; then exit 1; fi; else $(ECHO_INFO) "cawk integrity check obsolete files done ----"; fi

# first prerequisite of check_repo and check_run (after check_audit): systematic integrity controls before any computation
# the censor rules of the installation (database/censor/censor_regex.m4) must include the core rules shipped by cawk (an old backup restore can bring back a file without the include):
# - no include: the file is saved once as .orig (never overwritten) and replaced by the template common/censor/censor_regex.m4, with a `cawk warning:`
# - a .orig that exists: `cawk warning:` at every run until the user re-adds his rules to the new file and destroys the .orig, so a censor rule of the user can never be dropped without notice
# - no include and a .orig already existing: the shipped rules are not applied and nothing can be replaced, an error, not a warning (reported without stopping, exit 1 only when INTEGRITY_FATAL=yes)
check_censor_core:
	@( err() { m="$$1"; $(call cawk_phase_err,integrity); }; warn() { m="$$1"; $(call cawk_phase_warn,integrity); }; \
	f=$(DATABASE_PATH)/censor/censor_regex.m4; tpl=$(TESTS_COMMON_PATH)/censor/censor_regex.m4; \
	if [ ! -f "$$tpl" ]; then err "$$tpl does not exist"; exit 1; fi; \
	if ! grep -q "^include(.censor_regex_core.m4.)" "$$f" 2>/dev/null; then \
		if [ -f "$$f.orig" ]; then err "$$f has no include of censor_regex_core.m4 and $$f.orig already exists, the shipped censor rules are not applied: review the rules of $$f.orig, copy yours after the include of $$tpl into $$f, then destroy the file and rebuild: rm $$f.orig && gmake clean"; exit 1; fi; \
		if [ -f "$$f" ]; then cp -p "$$f" "$$f.orig" || { err "cannot save $$f.orig"; exit 1; }; fi; \
		cp "$$tpl" "$$f" || { err "cannot copy $$tpl to $$f"; exit 1; }; \
		warn "$$f had no include of censor_regex_core.m4 and was replaced by the template $$tpl, the previous file is kept in $$f.orig: copy your own rules after the include into $$f, then destroy the file and rebuild: rm $$f.orig && gmake clean"; \
	elif [ -f "$$f.orig" ]; then \
		warn "$$f.orig exists (the previous censor rules): copy your own rules after the include into $$f, then destroy the file and rebuild: rm $$f.orig && gmake clean"; \
	fi ); rc=$$?; if [ $$rc -ne 0 ] && [ "$(INTEGRITY_FATAL)" = yes ]; then exit 1; fi


# the special functions of the user (database/common/special_common.gawk.template, user side) are a working copy of the file shipped in common/database (cawk system side), like db_nist800-53.txt, but the user edits it:
# - missing: copied from the shipped one
# - older than the shipped one with the same content (a checkout gives arbitrary dates): refreshed silently
# - older than the shipped one and different (an old backup restored by restore_run*, a new release, a previous shipped version included): saved once as .orig and replaced, with a `cawk warning:` (the previous file, possibly with functions of the user, is in the .orig)
# - older and a .orig already exists: nothing is overwritten (neither the .orig nor the file), `cawk warning:` at every run until the user copies the functions into the file and destroys the .orig
# - newer than the shipped one: never touched (check_special_common still reports a missing function)
# a warning never stops a procedure; only a failed copy is an error (exit 1)
# $(1) = destination file, $(2) = source file; copy through a temporary file of the same directory then mv -f (the destination is never half written)
define cawk_special_install
cp -p "$(2)" "$(1).new.$$$$" && mv -f "$(1).new.$$$$" "$(1)" || { rm -f "$(1).new.$$$$"; m="cannot copy $(2) to $(1)"; $(call cawk_phase_err,integrity); exit 1; }
endef

$(SPECIAL_COMMON): $(SPECIAL_COMMON_SRC)
	@mkdir -p $(dir $@); \
	if [ ! -f "$@" ]; then \
		$(call cawk_special_install,$@,$<); $(ECHO) "cawk $@ created from $< ----"; \
	elif cmp -s "$<" "$@"; then \
		$(call cawk_special_install,$@,$<); \
	else \
		if [ -f "$@.orig" ]; then \
			m="$@ is older than $< and $@.orig already exists, $@ is not replaced (no function of yours is lost): add the functions of $< to $@, then destroy the file and rebuild: rm $@.orig && gmake clean (without it, cawk saves $@ again and replaces it)"; $(call cawk_phase_warn,integrity); \
		else \
			cp -p "$@" "$@.orig" || { m="cannot save $@.orig"; $(call cawk_phase_err,integrity); exit 1; }; \
			$(call cawk_special_install,$@,$<); \
			m="$@ was older than $< and replaced by it, the previous file is kept in $@.orig: copy your own special functions from $@.orig into $@, then destroy the file and rebuild: rm $@.orig && gmake clean"; $(call cawk_phase_warn,integrity); \
		fi; \
	fi

# the special functions called by common/common.gawk.template must be defined in the file of the user (a file newer than the shipped one, or kept because of a .orig, can still miss one)
# one gawk process: the names called in common.gawk.template minus the names defined in the special file; a missing file or a missing function is an error (reported without stopping, exit 1 only when INTEGRITY_FATAL=yes)
# the action: copy the functions of the user into the file of the cawk version in use ($(SPECIAL_COMMON_SRC))
check_special_common: $(SPECIAL_COMMON)
	@( err() { m="$$1"; $(call cawk_phase_err,integrity); }; \
	f=$(DATABASE_PATH)/common/special_common.gawk.template; c=$(TESTS_COMMON_PATH)/common.gawk.template; \
	if [ ! -f "$$c" ]; then err "$$c does not exist"; exit 1; fi; \
	if [ ! -f "$$f" ]; then err "$$f does not exist, copy $(SPECIAL_COMMON_SRC) to it (an old backup restore or a copy can drop it)"; exit 1; fi; \
	missing=$$(gawk 'FILENAME == ARGV[1] { if ($$1 == "function") { split($$0, a, /[ \t(]+/); d[a[2]] = 1 } next } /^[ \t]*#/ || /^function/ { next } { while (match($$0, /[A-Za-z0-9_]+_special\(/)) { n = substr($$0, RSTART, RLENGTH - 1); if (!(n in d) && !(n in r)) { r[n] = 1; printf "%s ", n } $$0 = substr($$0, RSTART + RLENGTH) } }' "$$f" "$$c") || { err "cannot read $$f or $$c"; exit 1; }; \
	if [ -n "$$missing" ]; then err "$$f does not define the special function(s) called by $$c: $$missing(an old backup restored it, or the file is empty), add the missing function(s) from $(SPECIAL_COMMON_SRC)"; exit 1; fi ); rc=$$?; if [ $$rc -ne 0 ] && [ "$(INTEGRITY_FATAL)" = yes ]; then exit 1; fi


# test programs whose supplier is truncated (*.fortinet.gawk* instead of *.fortinet-fortios.gawk*): never compiled nor run, so never reported by an assessment
# only printed on the screen: no exit 1 (not even with INTEGRITY_FATAL=yes), not logged
check_deprecated_names:
	@set --; for p in $(SUPPLIER_PREFIXES); do set -- "$$@" -o -name "*.$$p.gawk*"; done; list=$$(find $(if $(strip $(audit)),$(TESTS_PATH)/run_$(strip $(audit)),$(TESTS_PATH)) \( -type f -o -type l \) \( -false "$$@" \) 2>/dev/null | sort) || { $(ECHO) "cawk error: cannot search $(TESTS_PATH) ----"; exit 1; }; found=0; for f in $$list; do b=$${f##*/}; for p in $(SUPPLIER_PREFIXES); do case "$$b" in *.$$p.gawk*) c=""; for s in $(SUPPLIER_SCOPE); do [ "$${s%%-*}" = "$$p" ] && c="$$c $$s"; done; m="test file $$f has a truncated supplier name ($$p), rename it with one of:$$c (or remove it)"; $(ECHO) "cawk error: $$m ----"; found=1;; esac; done; done; if [ $$found -eq 0 ]; then $(ECHO_INFO) "cawk integrity check test file names$(if $(strip $(audit)), audit=$(strip $(audit)),) done ----"; fi

# audit= only: the tests of the audit checked by tests_check_nok (cawk errors of check_test and truncated supplier names), shown on the screen, never exit 1
# (without audit=, check_deprecated_names covers the tests directory)
check_tests_audit:
ifneq ($(strip $(audit)),)
	@if $(GMAKE) --no-print-directory tests_check_nok audit=$(audit) TESTS_CHECK_LABEL="integrity tests_check"; then :; else $(ECHO) "cawk error: tests of audit $(audit) are not cawk compliant (see the lines above) ----"; fi
endif

# a .orig kept beside a working copy of a shipped reference (NIST, special functions) is a `cawk warning:` at every run until the user destroys it: the user must decide
# (the censor rules do the same in check_censor_core); skipped for a file whose rule already warned in this run (same integrity.err)
check_orig: check_deprecated_files $(NIST_REFERENCE) $(SPECIAL_COMMON)
	@f=$(NIST_REFERENCE); if [ -f "$$f.orig" ] && ! grep -qF "$$f.orig" $(PHASE_ERR_DIR)/integrity.err 2>/dev/null; then \
		m="$$f.orig exists (the previous copy): $$f is the reference shipped by cawk and is not to be edited, compare the two files, then destroy the file and rebuild: rm $$f.orig && gmake clean"; $(call cawk_phase_warn,integrity); fi; \
	f=$(SPECIAL_COMMON); if [ -f "$$f.orig" ] && ! grep -qF "$$f.orig" $(PHASE_ERR_DIR)/integrity.err 2>/dev/null; then \
		m="$$f.orig exists (the previous special functions): copy your own special functions into $$f, then destroy the file and rebuild: rm $$f.orig && gmake clean"; $(call cawk_phase_warn,integrity); fi

check_integrity: check_deprecated_files $(if $(strip $(audit)),check_tests_audit,check_deprecated_names) check_censor_core check_special_common check_orig $(NIST_REFERENCE) $(SPECIAL_COMMON)

check_deprecated_repo: check_deprecated_files
	@mkdir -p $(LOGS_PATH)/repo
	@if find $(TESTS_PATH)/repo -type f \( -name "*.gawk.template" -o -name "*.gawk.m4" -o -name "*.gawk.include" \) -exec grep -lE "$(DEPRECATED_FUNCTIONS)" {} + 2>$(LOGS_PATH)/repo/deprecated.repo.err | grep -q .; then \
		m="obsolete test function detected (DEPRECATED_FUNCTIONS=$(DEPRECATED_FUNCTIONS)), remove the calls from the test sources listed by: grep -rlE '$(DEPRECATED_FUNCTIONS)' $(TESTS_PATH)"; $(call cawk_phase_err,deprecated); \
	else \
		$(ECHO_INFO) "cawk check_deprecated_repo done: no obsolete test function under $(TESTS_PATH)/repo ----"; \
	fi

check_deprecated_run: check_deprecated_files
ifeq ($(strip $(audit)),)
	@mkdir -p $(LOGS_PATH)/run
	@if find $(TESTS_PATH)/run -type f \( -name "*.gawk.template" -o -name "*.gawk.m4" -o -name "*.gawk.include" \) -exec grep -lE "$(DEPRECATED_FUNCTIONS)" {} + 2>$(LOGS_PATH)/run/deprecated.run.err | grep -q .; then \
		m="obsolete test function detected (DEPRECATED_FUNCTIONS=$(DEPRECATED_FUNCTIONS)), remove the calls from the test sources listed by: grep -rlE '$(DEPRECATED_FUNCTIONS)' $(TESTS_PATH)"; $(call cawk_phase_err,deprecated); \
	else \
		$(ECHO_INFO) "cawk check_deprecated_run done: no obsolete test function under $(TESTS_PATH)/run ----"; \
	fi
else
	@mkdir -p $(LOGS_PATH)/run_$(audit)
	@if find $(TESTS_PATH)/run_$(audit) -type f \( -name "*.gawk.template" -o -name "*.gawk.m4" -o -name "*.gawk.include" \) -exec grep -lE "$(DEPRECATED_FUNCTIONS)" {} + 2>$(LOGS_PATH)/run_$(audit)/deprecated.$(audit).err | grep -q .; then \
		m="obsolete test function detected (DEPRECATED_FUNCTIONS=$(DEPRECATED_FUNCTIONS)), remove the calls from the test sources listed by: grep -rlE '$(DEPRECATED_FUNCTIONS)' $(TESTS_PATH)"; $(call cawk_phase_err,deprecated); \
	else \
		$(ECHO_INFO) "cawk check_deprecated_run audit=$(audit) done: no obsolete test function under $(TESTS_PATH)/run_$(audit) ----"; \
	fi
endif
