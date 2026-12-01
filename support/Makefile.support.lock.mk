# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2026 by Cedric Llorens
# ------------------------------------------------------------
# role : the db lock critical sections (cawk_lock_acquire / cawk_lock_release / cawk_lock_guard) and
# the locks help page; no variable here (every variable lives in support/Makefile.support.vars.mk)
# (see CLAUDE.md, Build System Architecture)
#
# One lock scope exists: "db". It serializes every write of the central databases (database/db_*.txt and
# the generated database/db_info.txt, db_exception.txt, db_nist_mappings.json). Everything else shared
# between concurrent runs is namespaced per context or per pid (tag), so several audits can be assessed
# in parallel: gmake check_run audit=A & gmake check_run audit=B &.
#
# Usage, on ONE logical recipe line (one shell), so the trap lives in the shell that acquired the lock:
#   @$(call cawk_lock_acquire,db) && trap '$(call cawk_lock_release,db)' EXIT INT TERM HUP && { ...recipe...; }
# A parent target that calls sub-makes while holding the lock exports CAWK_LOCK_HELD=db: the sub-makes
# skip the acquire (no self-deadlock), the parent releases with its trap. Rules: never hold two locks at
# once, never nest sections.

.PHONY: help_locks

# -------------------------------------------------------------------------------------------
# MACRO: cawk_lock_steal — $(1) = lock file, $(2) = the dead pid read from it. Removes the stale lock without
# the removal race (two waiters seeing the same dead pid: the first recreates the lock, the second would
# remove the fresh live one): one stealer at a time (mkdir mutex "<lock>.steal" holding its pid, a mutex of
# a dead stealer is removed), the pid is read again under the mutex and the file is removed only when it
# still is the dead one; nobody can create the lock meanwhile (the file exists) nor remove it (owner dead).
# -------------------------------------------------------------------------------------------
define cawk_lock_steal
sd="$(1).steal"; if mkdir "$$sd" 2>/dev/null; then echo $$$$ > "$$sd/pid"; sp=$$(cat "$(1)" 2>/dev/null); if [ "$${sp%% *}" = "$(2)" ]; then rm -f "$(1)"; fi; rm -rf "$$sd"; else sq=$$(cat "$$sd/pid" 2>/dev/null); if [ -n "$$sq" ] && ! kill -0 "$$sq" 2>/dev/null; then rm -rf "$$sd"; fi; sleep 0.05; fi
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_lock_acquire — $(1) = scope (db). Shell snippet, end of a recipe line, then && ...
# Sets CAWK_LOCK_OWN=yes when this shell created the lock file (only then does the release remove it).
# Waits by default (CAWK_LOCK_WAIT=yes), exit 1 only when CAWK_LOCK_TIMEOUT is reached (0 = never).
# Steals at once a lock whose pid is dead (kill -9).
# -------------------------------------------------------------------------------------------
define cawk_lock_acquire
mkdir -p "$(CAWK_LOCK_DIR)"; CAWK_LOCK_OWN=no; waited=0; \
while :; do \
	if [ "$${CAWK_LOCK_HELD:-}" = "$(1)" ]; then break; fi; \
	if ( set -C; echo "$$$$ $(MAKECMDGOALS) $$(date +%s)" > "$(CAWK_LOCK_DIR)/$(1).lock" ) 2>/dev/null; then CAWK_LOCK_OWN=yes; break; fi; \
	lp=$$(cat "$(CAWK_LOCK_DIR)/$(1).lock" 2>/dev/null); pid=$${lp%% *}; \
	if [ -n "$$pid" ] && ! kill -0 "$$pid" 2>/dev/null; then $(call cawk_lock_steal,$(CAWK_LOCK_DIR)/$(1).lock,$$pid); continue; fi; \
	if [ "$$waited" -eq 0 ]; then $(ECHO) "cawk wait: lock $(1) held by pid $$pid, waiting (CAWK_LOCK_WAIT=$(CAWK_LOCK_WAIT) CAWK_LOCK_TIMEOUT=$(CAWK_LOCK_TIMEOUT) CAWK_LOCK_POLL=$(CAWK_LOCK_POLL)) ----"; fi; \
	if [ "$(CAWK_LOCK_WAIT)" = "no" ]; then $(ECHO) "cawk error: lock $(1) held by pid $$pid (CAWK_LOCK_WAIT=no) ----"; exit 1; fi; \
	if [ "$(CAWK_LOCK_TIMEOUT)" != "0" ] && [ "$$waited" -ge "$(CAWK_LOCK_TIMEOUT)" ]; then $(ECHO) "cawk error: lock $(1) still held by pid $$pid after $(CAWK_LOCK_TIMEOUT)s (CAWK_LOCK_TIMEOUT) ----"; exit 1; fi; \
	sleep "$(CAWK_LOCK_POLL)"; waited=$$((waited + $(CAWK_LOCK_POLL))); \
done; :
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_lock_release — $(1) = scope (db). Removes the lock file only when this shell owns it
# (CAWK_LOCK_OWN=yes); safe in a trap and at the end of a recipe line.
# -------------------------------------------------------------------------------------------
define cawk_lock_release
if [ "$${CAWK_LOCK_OWN:-no}" = "yes" ]; then rm -f "$(CAWK_LOCK_DIR)/$(1).lock"; fi; :
endef

# -------------------------------------------------------------------------------------------
# MACRO: cawk_lock_guard — for the targets that touch every audit at once (clean_report_run,
# clean_logs_run, clean_archive_run, clean_censor_* without audit=): refuse to run while another
# cawk process holds a lock (a concurrent assessment would be wiped). Never fires when this
# invocation holds the lock itself (CAWK_LOCK_HELD set).
# -------------------------------------------------------------------------------------------
define cawk_lock_guard
$(call cawk_run_guard,run)
endef

# -------------------------------------------------------------------------------------------
# RUN MARKERS — one file CAWK_LOCK_DIR/run.<tag> per assessment in progress (tag = repo, run or
# run_<audit>), holding "owner goals date". It lives for the whole assessment (unlike the db lock, a
# millisecond critical section) and its owner is the pid of the top gmake (CAWK_RUN_OWNER, exported by
# vars.mk, inherited by every sub-make), alive as long as the assessment runs: a marker whose owner is
# dead is stale and ignored. It refuses a second assessment of the same context and the cleaning or the
# deletion of a context being assessed. Written at the start of check_repo / check_run, removed at the end.
# -------------------------------------------------------------------------------------------

# MACRO: cawk_run_begin — $(1) = tag. exit 1 when another living gmake assesses the same context
define cawk_run_begin
mkdir -p "$(CAWK_LOCK_DIR)"; mk="$(CAWK_LOCK_DIR)/run.$(1)"; n=0; \
while :; do \
	if ( set -C; echo "$$CAWK_RUN_OWNER $(MAKECMDGOALS) $$(date +%s)" > "$$mk" ) 2>/dev/null; then break; fi; \
	lp=$$(cat "$$mk" 2>/dev/null); pid=$${lp%% *}; \
	if [ -z "$$pid" ] && [ "$$n" -lt 5 ]; then n=$$((n + 1)); sleep 1; continue; fi; \
	if [ -z "$$pid" ] || [ "$$pid" = "$$CAWK_RUN_OWNER" ] || ! kill -0 "$$pid" 2>/dev/null; then $(call cawk_lock_steal,$$mk,$$pid); continue; fi; \
	$(ECHO) "cawk error: $(1) is already being assessed by pid $$pid, wait for its end (marker $$mk) ----"; exit 1; \
done; :
endef

# MACRO: cawk_run_end — $(1) = tag. Removes the marker only when this assessment owns it
define cawk_run_end
mk="$(CAWK_LOCK_DIR)/run.$(1)"; lp=$$(cat "$$mk" 2>/dev/null); if [ "$${lp%% *}" = "$$CAWK_RUN_OWNER" ]; then rm -f "$$mk"; fi; :
endef

# MACRO: cawk_run_guard — $(1) = tag. exit 1 while another living gmake assesses the context $(1)
# (the sub-makes of the assessment itself share its owner and pass)
define cawk_run_guard
mk="$(CAWK_LOCK_DIR)/run.$(1)"; lp=$$(cat "$$mk" 2>/dev/null); pid=$${lp%% *}; \
if [ -n "$$pid" ] && [ "$$pid" != "$$CAWK_RUN_OWNER" ] && kill -0 "$$pid" 2>/dev/null; then \
	$(ECHO) "cawk error: $(1) is being assessed by pid $$pid, <$(MAKECMDGOALS)> is refused until its end ----"; exit 1; \
fi; :
endef

.PHONY: check_begin_repo check_begin_run
check_begin_repo:
	@$(call cawk_run_begin,repo)
check_begin_run:
	@$(call cawk_run_begin,run$(if $(strip $(audit)),_$(strip $(audit))))

# -------------------------------------------------------------------------------------------
# MACRO: cawk_db_refresh — $(1) = database file, $(2) = value of the first column to replace (empty: rebuild
# the whole file), $(3) = the command filling the file (it appends to $$CAWK_DB_OUT). The new content is
# built in a temporary file of the same directory then renamed (atomic): a reader sees the old file or the
# new one, never an empty or partial one. To be used inside a db lock section (one line, one shell).
# -------------------------------------------------------------------------------------------
define cawk_db_refresh
t="$(1).new.$$$$"; { if [ -n "$(2)" ] && [ -f "$(1)" ]; then awk -F';' -v a="$(2)" '$$1 != a' "$(1)"; fi; } > "$$t" || { rm -f "$$t"; exit 1; }; \
export CAWK_DB_OUT="$$t"; \
if { $(3); }; then mv -f "$$t" "$(1)" || { rm -f "$$t"; exit 1; }; else rm -f "$$t"; exit 1; fi
endef

# -------------------------------------------------------------------------------------------
# help page of the locks (section "locks" of gmake help)
# -------------------------------------------------------------------------------------------
help_locks:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK LOCKS)
	$(ECHO) "# NOTE : the names repo and run are reserved (tags of the contexts repo and run), refused as audit names"
	$(call cawk_help_sub,principle)
	$(ECHO) "# Several audits can be assessed in parallel: $(GMAKE) check_run audit=A & $(GMAKE) check_run audit=B &"
	$(ECHO) "# Everything is namespaced per audit or per pid (tag), except the central databases, written under the db lock"
	$(ECHO) "#     - only the writes of database/db_*.txt, db_info.txt, db_exception.txt and db_nist_mappings.json take it"
	$(ECHO) "#     - a critical section, never a whole-run lock: database_*_add/update/del, database_collect_*,"
	$(ECHO) "#       create_audit, delete_audit, catalog_build*, exceptions_build"
	$(ECHO) "#     - lock file: CAWK_LOCK_DIR/db.lock (pid, goals, date), gitignored"
	$(ECHO) "# db_info.txt and db_exception.txt are rebuilt in a temporary file renamed over the real one (atomic)"
	$(ECHO) "#     - an assessment never sees an empty or partial file and never writes them (check_run only reads)"
	$(call cawk_help_sub,options)
	$(ECHO) "# CAWK_LOCK_WAIT (yes) : yes waits for the db lock (default), no fails at once"
	$(ECHO) "#     - the only exit 1 is at CAWK_LOCK_TIMEOUT"
	$(ECHO) "# CAWK_LOCK_TIMEOUT (3600) : seconds to wait before failing, 0 waits forever (never exit 1)"
	$(ECHO) "#     - a lock whose pid is dead is stolen at once"
	$(ECHO) "# CAWK_LOCK_POLL (1) : seconds between two polls while waiting"
	$(ECHO) "# CAWK_LOCK_DIR (<cawk root>/.cawk-lock) : lock directory, never in tmp/ (wiped by clean_tmp)"
	$(ECHO) "# CAWK_CONTEXT : context of the invocation (repo, run, run_<audit>)"
	$(ECHO) "#     - suffix of the phase-error staging dir logs/phase_err_<context>"
	$(call cawk_help_sub,run markers)
	$(ECHO) "# CAWK_LOCK_DIR/run.<context> (context = repo, run, run_<audit>) lives for the whole assessment"
	$(ECHO) "#     - owner = pid of the top gmake (CAWK_RUN_OWNER, set by vars.mk, never by hand)"
	$(ECHO) "#     - refused while its owner lives: a second check_run of the same audit, delete_audit audit=<name>,"
	$(ECHO) "#       the cleaning of a context being assessed (clean_report_run, clean_logs_run, clean_archive_run)"
	$(ECHO) "#     - a marker whose owner is dead is ignored, other audits are never blocked"
	$(call cawk_help_sub,non-regression)
	$(ECHO) "# NOTE : tested by validate/lock (unit), validate/parallel-audits (PARALLEL_AUDITS=yes, 4 audits),"
	$(ECHO) "#     - validate/audits-10 (AUDITS_10=yes, 10 audits) and validate/stress-50-audits (STRESS=yes)"
	$(cawk_help_end)
