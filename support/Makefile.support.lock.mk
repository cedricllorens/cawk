# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : the db lock critical sections (cawk_lock_acquire / cawk_lock_release / cawk_lock_guard) and
# the locks help page; no variable here (every variable lives in support/Makefile.support.vars.mk)
# (see CLAUDE.md, Build System Architecture)
#
# One lock scope exists: "db". It serializes every write of the central databases (database/db_*.txt and
# the generated database/db_info.txt, db_exception.txt, db_nist_mappings.json), and check_database takes it
# in read (it cross-references the databases against the filesystem: tests/run_<audit>, scope files), so a
# concurrent run never reads a half-created or half-deleted audit. Everything else shared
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
mkdir -p "$(CAWK_LOCK_DIR)"; $(call cawk_excl_check); CAWK_LOCK_OWN=no; waited=0; \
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
# MACRO: cawk_lock_guard — guard of the context run for the targets working on it without audit=
# (clean_report_run, clean_logs_run, clean_archive_run, clean_censor_*_run): refused while another gmake holds
# the marker run.run or runs an exclusive operation (cawk_run_guard,run). The targets removing the files of every
# context use cawk_tree_guard.
# -------------------------------------------------------------------------------------------
define cawk_lock_guard
$(call cawk_run_guard,run)
endef

# -------------------------------------------------------------------------------------------
# RUN MARKERS — one file CAWK_LOCK_DIR/run.<tag> per context in use (tag = repo, run or run_<audit>), holding
# "owner target date". It lives for the whole treatment of its context (unlike the db lock, a millisecond critical
# section): an assessment, but also every flow that writes, reads or removes the files of the context (sync,
# collect, tests, exceptions, email, pre/post-audit, archive, censor, delete_audit). Its owner is the pid of the
# top gmake (CAWK_RUN_OWNER, exported by vars.mk, inherited by every sub-make): a marker whose owner is dead is
# stale and ignored. The second field names the target that took it: a prerequisite or a sub-make of the same
# gmake passes without touching it, and only that target removes it.
# -------------------------------------------------------------------------------------------

# MACRO: cawk_run_begin — $(1) = tag, $(2) = target that takes the marker, $(3) = .err of this target (empty:
# screen only). exit 1 when another living gmake holds the context
define cawk_run_begin
mkdir -p "$(CAWK_LOCK_DIR)"; mk="$(CAWK_LOCK_DIR)/run.$(1)"; new=no; n=0; \
while :; do \
	if ( set -C; echo "$$CAWK_RUN_OWNER $(or $(2),-) $$(date +%s)" > "$$mk" ) 2>/dev/null; then new=yes; break; fi; \
	lp=$$(cat "$$mk" 2>/dev/null); pid=$${lp%% *}; tk=$${lp#* }; tk=$${tk%% *}; \
	if [ -z "$$pid" ] && [ "$$n" -lt 5 ]; then n=$$((n + 1)); sleep 1; continue; fi; \
	if [ "$$pid" = "$$CAWK_RUN_OWNER" ]; then break; fi; \
	if [ -z "$$pid" ] || ! kill -0 "$$pid" 2>/dev/null; then $(call cawk_lock_steal,$$mk,$$pid); continue; fi; \
	m="$(1) is already being assessed by pid $$pid (held by $$tk), wait for its end (marker $$mk)"; $(call cawk_run_refuse,$(or $(2),-),$(3)); \
done; \
xl=$$(cat "$(CAWK_LOCK_DIR)/exclusive" 2>/dev/null); xp=$${xl%% *}; \
if [ -n "$$xp" ] && [ "$$xp" != "$$CAWK_RUN_OWNER" ] && kill -0 "$$xp" 2>/dev/null; then \
	[ "$$new" = no ] || rm -f "$$mk"; $(ECHO) "cawk error: an exclusive operation (backup, restore, migrate) is running by pid $$xp, <$(MAKECMDGOALS)> is refused until its end ----"; exit 1; \
fi; :
endef

# MACRO: cawk_run_refuse — $(1) = refused target, $(2) = its .err; message in $$m, holder in $$tk; exit 1.
# The .err is written only when the holder is another target: the same target running owns this file. Without .err
# the logging macros are not expanded (lock.mk alone is enough, as in the mini makefiles of validate/)
define cawk_run_refuse
$(if $(2),if [ "$$tk" != "$(1)" ]; then mkdir -p "$$(dirname "$(2)")"; $(call cawk_log_msg,error,"$(2)"); $(call cawk_err_summary,"$(2)"); else $(ECHO) "cawk error: $$m ----"; fi,$(ECHO) "cawk error: $$m ----"); exit 1
endef

# MACRO: cawk_run_end — $(1) = tag, $(2) = target. Removes the marker only when this gmake and this target took it
define cawk_run_end
mk="$(CAWK_LOCK_DIR)/run.$(1)"; lp=$$(cat "$$mk" 2>/dev/null); tk=$${lp#* }; tk=$${tk%% *}; if [ "$${lp%% *}" = "$$CAWK_RUN_OWNER" ] && [ "$$tk" = "$(or $(2),-)" ]; then rm -f "$$mk"; fi; :
endef

# MACRO: cawk_run_guard — $(1) = tag. exit 1 while another living gmake holds the context $(1)
# (the sub-makes of the treatment itself share its owner and pass)
define cawk_run_guard
$(call cawk_excl_check); mk="$(CAWK_LOCK_DIR)/run.$(1)"; lp=$$(cat "$$mk" 2>/dev/null); pid=$${lp%% *}; tk=$${lp#* }; tk=$${tk%% *}; \
if [ -n "$$pid" ] && [ "$$pid" != "$$CAWK_RUN_OWNER" ] && kill -0 "$$pid" 2>/dev/null; then \
	$(ECHO) "cawk error: $(1) is being assessed by pid $$pid (held by $$tk), <$(MAKECMDGOALS)> is refused until its end ----"; exit 1; \
fi; :
endef

# MACRO: cawk_tree_guard — exit 1 while another living gmake holds any context or runs an exclusive operation
# (for the targets that remove the files of every context)
define cawk_tree_guard
$(call cawk_excl_check); for mk in "$(CAWK_LOCK_DIR)"/run.*; do \
	[ -f "$$mk" ] || continue; lp=$$(cat "$$mk" 2>/dev/null); pid=$${lp%% *}; \
	if [ -n "$$pid" ] && [ "$$pid" != "$$CAWK_RUN_OWNER" ] && kill -0 "$$pid" 2>/dev/null; then \
		$(ECHO) "cawk error: $${mk##*/run.} is held by pid $$pid, <$(MAKECMDGOALS)> removes files of every context and is refused until its end (marker $$mk) ----"; exit 1; \
	fi; \
done; :
endef

# -------------------------------------------------------------------------------------------
# FLOWS — every target working on one context takes its marker before its first prerequisite that touches the
# context (check_hold.<target>, check_hold_audit.<target> when audit= is mandatory, check_hold_repo.<target>) and
# releases it in its last recipe line. A failed flow leaves a marker whose owner dies with gmake
# -------------------------------------------------------------------------------------------

# MACRO: cawk_ctx_tag — tag of the context of audit= (run, or run_<audit>)
define cawk_ctx_tag
run$(if $(strip $(audit)),_$(strip $(audit)))
endef

# MACRO: cawk_flow_errname — $(1) = target: name of its .err when it is a flow of an audit (golden rule of the .err), else empty
define cawk_flow_errname
$(strip $(filter sync_run sync_psirt,$(1)) $(if $(filter email_send,$(1)),email) $(patsubst %_run_copy,%_copy,$(filter tests_run_copy exceptions_run_copy,$(1))) $(patsubst %_run,%,$(filter preaudit_run postaudit_run collect_run sync_teststoconfs_run sync_exceptionstoconfs_run,$(1))))
endef

# MACRO: cawk_flow_hold — $(1) = target, $(2) = tag. Nothing when the context does not exist: the target reports it
define cawk_flow_hold
c="$(2)"; if [ "$${c##*/}" = "$$c" ] && [ -d "$(TESTS_PATH)/$$c" ]; then $(call cawk_run_begin,$(2),$(1),$(if $(call cawk_flow_errname,$(1)),$(LOGS_PATH)/$(2)/$(call cawk_flow_errname,$(1)).$(patsubst run_%,%,$(2)).err)); fi
endef

# MACRO: cawk_flow_release / cawk_repo_release — $(1) = target, context of audit= / context repo
define cawk_flow_release
$(call cawk_run_end,$(cawk_ctx_tag),$(1))
endef

define cawk_repo_release
$(call cawk_run_end,repo,$(1))
endef

.PHONY: check_hold.tests_run_copy check_hold.exceptions_run_copy check_hold.tests_run check_hold.tests_check check_hold.tests_check_nok check_hold.exceptions_run check_hold.archive_run check_hold.censor_run check_hold.censor_logs_run check_hold.censor_report_run
check_hold.tests_run_copy check_hold.exceptions_run_copy check_hold.tests_run check_hold.tests_check check_hold.tests_check_nok check_hold.exceptions_run check_hold.archive_run check_hold.censor_run check_hold.censor_logs_run check_hold.censor_report_run: check_hold.%:
	@$(call cawk_flow_hold,$*,$(cawk_ctx_tag))

.PHONY: check_hold_audit.sync_run check_hold_audit.sync_psirt check_hold_audit.sync_teststoconfs_run check_hold_audit.sync_exceptionstoconfs_run check_hold_audit.collect_run check_hold_audit.email_send check_hold_audit.preaudit_run check_hold_audit.postaudit_run
check_hold_audit.sync_run check_hold_audit.sync_psirt check_hold_audit.sync_teststoconfs_run check_hold_audit.sync_exceptionstoconfs_run check_hold_audit.collect_run check_hold_audit.email_send check_hold_audit.preaudit_run check_hold_audit.postaudit_run: check_hold_audit.%:
	$(if $(strip $(audit)),@$(call cawk_flow_hold,$*,$(cawk_ctx_tag)))

.PHONY: check_hold_repo.tests_repo check_hold_repo.exceptions_repo check_hold_repo.archive_repo check_hold_repo.censor_repo check_hold_repo.censor_logs_repo check_hold_repo.censor_report_repo
check_hold_repo.tests_repo check_hold_repo.exceptions_repo check_hold_repo.archive_repo check_hold_repo.censor_repo check_hold_repo.censor_logs_repo check_hold_repo.censor_report_repo: check_hold_repo.%:
	@$(call cawk_flow_hold,$*,repo)

# -------------------------------------------------------------------------------------------
# EXCLUSIVE OPERATIONS — backup_run*, restore_run*, migrate run alone: no assessment, no other write of the
# central databases, no audit creation or deletion while they run, and none can start meanwhile.
# One marker CAWK_LOCK_DIR/exclusive ("owner goals date", owner = CAWK_RUN_OWNER, a dead owner is stale).
# Mutual exclusion without a mutex: the exclusive operation creates its marker THEN scans the run markers and
# the db lock; an assessment creates its run marker THEN looks at the exclusive marker; one of the two always
# sees the other (both may see each other: both refuse, nothing runs half). A sub-make of the same gmake
# (migrate -> restore_run_audit) shares the owner and passes; only the gmake that wrote the marker removes it
# (same goals).
# -------------------------------------------------------------------------------------------

# MACRO: cawk_excl_check — exit 1 while an exclusive operation of another living gmake runs (no marker written)
define cawk_excl_check
xl=$$(cat "$(CAWK_LOCK_DIR)/exclusive" 2>/dev/null); xp=$${xl%% *}; \
if [ -n "$$xp" ] && [ "$$xp" != "$$CAWK_RUN_OWNER" ] && kill -0 "$$xp" 2>/dev/null; then \
	$(ECHO) "cawk error: an exclusive operation (backup, restore, migrate) is running by pid $$xp, <$(MAKECMDGOALS)> is refused until its end ----"; exit 1; \
fi
endef

# MACRO: cawk_excl_begin — takes the marker, then exit 1 (marker removed) when an assessment (any run marker) or a
# db lock of another living process exists
define cawk_excl_begin
mkdir -p "$(CAWK_LOCK_DIR)"; xm="$(CAWK_LOCK_DIR)/exclusive"; xown=no; n=0; \
while :; do \
	if ( set -C; echo "$$CAWK_RUN_OWNER $(MAKECMDGOALS) $$(date +%s)" > "$$xm" ) 2>/dev/null; then xown=yes; break; fi; \
	lp=$$(cat "$$xm" 2>/dev/null); pid=$${lp%% *}; \
	if [ -z "$$pid" ] && [ "$$n" -lt 5 ]; then n=$$((n + 1)); sleep 1; continue; fi; \
	if [ "$$pid" = "$$CAWK_RUN_OWNER" ]; then break; fi; \
	if [ -z "$$pid" ] || ! kill -0 "$$pid" 2>/dev/null; then $(call cawk_lock_steal,$$xm,$$pid); continue; fi; \
	$(ECHO) "cawk error: an exclusive operation is already running by pid $$pid, <$(MAKECMDGOALS)> is refused until its end (marker $$xm) ----"; exit 1; \
done; \
if [ "$$xown" = yes ]; then \
	for m in "$(CAWK_LOCK_DIR)"/run.* "$(CAWK_LOCK_DIR)/db.lock"; do \
		[ -f "$$m" ] || continue; lp=$$(cat "$$m" 2>/dev/null); pid=$${lp%% *}; \
		if [ -n "$$pid" ] && [ "$$pid" != "$$CAWK_RUN_OWNER" ] && kill -0 "$$pid" 2>/dev/null; then \
			rm -f "$$xm"; $(ECHO) "cawk error: <$(MAKECMDGOALS)> needs the cawk tree alone, $${m##*/} is held by pid $$pid (an audit or a database write is running), wait for its end ----"; exit 1; \
		fi; \
	done; \
fi; :
endef

# MACRO: cawk_excl_end — removes the marker when this gmake wrote it (same owner and same goals)
define cawk_excl_end
xm="$(CAWK_LOCK_DIR)/exclusive"; lp=$$(cat "$$xm" 2>/dev/null); xg=$${lp#* }; xg=$${xg% *}; if [ "$${lp%% *}" = "$$CAWK_RUN_OWNER" ] && [ "$$xg" = "$(MAKECMDGOALS)" ]; then rm -f "$$xm"; fi; :
endef

.PHONY: check_begin_exclusive check_not_exclusive
check_begin_exclusive:
	@$(call cawk_excl_begin)

# first prerequisite of the flows that write in the tree of an audit (sync_run, collect_run, tests_run_copy, ...): refused while backup / restore / migrate runs
check_not_exclusive:
	@$(call cawk_excl_check)

.PHONY: check_begin_repo check_begin_run
check_begin_repo:
	@$(call cawk_run_begin,repo,check_repo,$(LOGS_PATH)/repo/check.repo.err)
check_begin_run:
	@$(call cawk_run_begin,$(cawk_ctx_tag),check_run,$(LOGS_PATH)/$(cawk_ctx_tag)/check.$(if $(strip $(audit)),$(strip $(audit)),run).err)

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
	$(ECHO) "#     - the writes of database/db_*.txt, db_info.txt, db_exception.txt and db_nist_mappings.json take it:"
	$(ECHO) "#       a critical section, never a whole-run lock: database_*_add/update/del, database_collect_*,"
	$(ECHO) "#       create_audit, delete_audit, delete_audit_force, catalog_build*, exceptions_build"
	$(ECHO) "#     - check_database takes it in read (it also checks tests/run_<audit> and the scope files)"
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
	$(call cawk_help_sub,context markers)
	$(ECHO) "# CAWK_LOCK_DIR/run.<context> (context = repo, run, run_<audit>) is held for a whole treatment of the context"
	$(ECHO) "#     - content: pid of the top gmake (CAWK_RUN_OWNER, set by vars.mk, never by hand), target, date"
	$(ECHO) "#     - taken by check_repo, check_run, create_audit, delete_audit*, sync_*, collect_run, tests_*,"
	$(ECHO) "#       exceptions_*, check_test*, email_send, preaudit_run, postaudit_run, archive_*, censor_* of a context"
	$(ECHO) "#     - a second one of the same context is refused at once, other audits are never blocked"
	$(ECHO) "#     - a prerequisite or a sub-make of the same gmake passes, only the target that took it removes it"
	$(ECHO) "#     - a marker whose owner is dead is ignored"
	$(ECHO) "#     - the refusal of a flow is also written in its .err, except when the same target holds the context"
	$(ECHO) "# cleans of one context: refused while it is held"
	$(ECHO) "# clean, clean_tmp, clean_force, clean_archive_force, clean_logs: refused while ANY context is held"
	$(call cawk_help_sub,exclusive operations)
	$(ECHO) "# backup_run, backup_run_audit, restore_run, restore_run_audit and migrate run alone"
	$(ECHO) "#     - refused while any audit is assessed (a run marker) or a db lock is held by another process"
	$(ECHO) "#     - meanwhile check_run, create_audit, delete_audit, sync_run, collect_run and every db write are refused"
	$(ECHO) "#     - marker CAWK_LOCK_DIR/exclusive (owner = top gmake, a dead owner is ignored)"
	$(ECHO) "# update_custom_run runs alone too; clean_backup and restore_refresh are refused meanwhile"
	$(ECHO) "# create_audit takes the db lock and the marker run.run_<audit> for the whole creation"
	$(ECHO) "#     - directories copied in a .new. sibling then renamed: an audit is complete or absent"
	$(call cawk_help_sub,non-regression)
	$(ECHO) "# NOTE : tested by validate/lock (unit), validate/flow-locks, validate/exclusive, validate/create-audit-race,"
	$(ECHO) "#     - validate/parallel-audits (PARALLEL_AUDITS=yes, 4 audits), validate/audits-10 (AUDITS_10=yes, 10 audits)"
	$(ECHO) "#     - and validate/stress-50-audits (STRESS=yes)"
	$(cawk_help_end)
