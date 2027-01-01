# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : help (gmake help, help SECTION, help all, help topic=WORD) and the unknown target message
# (see CLAUDE.md, Build System Architecture)


# HELP_SECTIONS, HELP_POS and HELP_WIDTH: support/Makefile.support.vars.mk

.PHONY: \
  help version help_all help_logo help_list $(addprefix help_,$(HELP_SECTIONS))

ifneq ($(filter help,$(MAKECMDGOALS)),)
.PHONY: $(HELP_SECTIONS) all
$(HELP_SECTIONS) all: ; @:
endif

# layout of a help page, every line HELP_WIDTH wide (validate/messages): no comma nor quote in the titles ($(call) arguments)
# $(call cawk_help_title,TITLE) : head of a section, three = rules
define cawk_help_title
r=$$(printf '%*s' $(HELP_WIDTH) '' | tr ' ' '='); t='$(1)'; printf '# %.*s\n# == %s %.*s\n# %.*s\n' $$(($(HELP_WIDTH)-2)) "$$r" "$$t" $$(($(HELP_WIDTH)-6-$${#t})) "$$r" $$(($(HELP_WIDTH)-2)) "$$r"
endef

# $(call cawk_help_sub,TITLE) : an empty comment line, then the - rule of a subsection
define cawk_help_sub
r=$$(printf '%*s' $(HELP_WIDTH) '' | tr ' ' '-'); t='$(1)'; printf '#\n# -- %s %.*s\n' "$$t" $$(($(HELP_WIDTH)-6-$${#t})) "$$r"
endef

# $(cawk_help_end) : foot of a section, one = rule and an empty line (help all separates the sections with it)
define cawk_help_end
r=$$(printf '%*s' $(HELP_WIDTH) '' | tr ' ' '='); printf '# %.*s\n\n' $$(($(HELP_WIDTH)-2)) "$$r"
endef

# gmake help [section] : the sections; gmake help topic=WORD : every help line holding WORD (a positional word could be a real target, the topic= form never builds anything)
help:
	@set -- $(HELP_POS); pos=$$#; \
	if [ $$pos -gt 1 ] || { [ $$pos -eq 1 ] && [ -n "$(strip $(topic))" ]; }; then $(ECHO) "cawk error: one help section at a time, got <$(HELP_POS) $(topic)> (usage: $(GMAKE) help [section], sections: $(HELP_SECTIONS)) ----"; exit 1; fi; \
	[ $$pos -eq 1 ] || set -- $(topic); \
	if [ $$# -gt 1 ]; then $(ECHO) "cawk error: one help topic at a time, got <$(topic)> (usage: $(GMAKE) help topic=WORD) ----"; exit 1; fi; \
	if [ $$# -eq 0 ]; then $(GMAKE) --no-print-directory help_list; \
	elif [ "$$1" = "all" ]; then $(GMAKE) --no-print-directory help_all; \
	else \
		case " $(HELP_SECTIONS) " in \
			*" $$1 "*) $(GMAKE) --no-print-directory help_$$1 ;; \
			*) if [ $$pos -eq 1 ]; then \
				$(ECHO) "cawk error: unknown help section <$$1>$$([ "$$1" = check ] && echo " (the section of the check targets is checks)") (usage: $(GMAKE) help [section], sections: $(HELP_SECTIONS) all, search a word with: $(GMAKE) help topic=$$1) ----"; exit 1; \
			fi; \
			found=$$($(GMAKE) --no-print-directory help_all HELP_NOLOGO=yes 2>&1 | grep '^# ' | grep -iF -- "$$1") || true; \
			if [ -z "$$found" ]; then $(ECHO) "cawk error: no help line holds <$$1> (list the sections with: $(GMAKE) help) ----"; exit 1; fi; \
			printf '%s\n' "$$found"; \
			$(ECHO) "cawk help topic=$$1 done ----" ;; \
		esac; \
	fi

# the logo heads every help page (HELP_NOLOGO=yes: help all prints it once)
help_logo:
ifneq ($(HELP_NOLOGO),yes)
	$(ECHO) ""
	$(ECHO) ""
	$(ECHO) ""
	$(ECHO) "  ###    ###   #   #  #   #"
	$(ECHO) " #      #   #  #   #  #  # "
	$(ECHO) " #      #####  # # #  ###  "
	$(ECHO) " #      #   #  ## ##  #  # "
	$(ECHO) "  ###   #   #  #   #  #   #"
	$(ECHO) "  network configuration compliance checker and censor ($(CAWK_RELEASE))"
	$(ECHO) ""
	$(ECHO) ""
	$(ECHO) ""
endif

help_list:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK HELP)
	$(ECHO) "# $(GMAKE) help <section> : print the targets of one section (the section of the check targets is <checks>)"
	$(ECHO) "# $(GMAKE) help all : print every section"
	$(ECHO) "# $(GMAKE) help topic=WORD : print every help line holding WORD (a target, an option, ...)"
	$(call cawk_help_sub,sections)
	$(ECHO) "# info        : contexts (repo, run, run_AUDIT_NAME), target conventions, tips"
	$(ECHO) "# main        : version, help, system check, suppliers"
	$(ECHO) "# cleanup     : clean the tmp files, the reports, the archives, the logs, the backups and the .orig files"
	$(ECHO) "# assessment  : create, delete and list the named audits, status"
	$(ECHO) "# sync        : synchronize the configurations of an audit"
	$(ECHO) "# collect     : optional config collectors (scp, rsync, local)"
	$(ECHO) "# tests       : build, copy, check and run the tests"
	$(ECHO) "# exceptions  : build and copy the exception rules"
	$(ECHO) "# checks      : run the assessments, the controls they run and the cawk self-test (check)"
	$(ECHO) "# view        : view the reports and the errors"
	$(ECHO) "# email       : email notification of an audit"
	$(ECHO) "# preaudit    : pre-audit commands (your script, before the audit)"
	$(ECHO) "# postaudit   : post-audit commands (your script, after the audit)"
	$(ECHO) "# backup      : backup, restore, migrate, update_custom_run"
	$(ECHO) "# database    : the cawk databases (sync, email, preaudit, postaudit, collect, scripts, information, exceptions)"
	$(ECHO) "# catalog     : test catalog and NIST mapping"
	$(ECHO) "# roles       : roles and permissions"
	$(ECHO) "# git         : release workflow"
	$(ECHO) "# censor      : censor the configurations, the logs and the reports"
	$(ECHO) "# vars        : every variable of support/Makefile.support.vars.mk, explained"
	$(ECHO) "# locks       : parallel audits and the db lock (CAWK_LOCK_WAIT, CAWK_LOCK_TIMEOUT, CAWK_LOCK_POLL, ...)"
	$(call cawk_help_sub,tab completion in bash)
	$(ECHO) "# source support/cawk-completion.bash : enable it in the current shell (from the cawk root directory)"
	$(ECHO) "#     - completes the targets, audit=, supplier= and the options (FORCE, HTML, JSON, PSIRT_ONLY, ...)"
	$(ECHO) "#     - ~/.bashrc, to keep it everywhere: export CAWK_HOME=<cawk root>"
	$(ECHO) "#       then source \"\$$CAWK_HOME/support/cawk-completion.bash\""
	$(ECHO) "#     - $(GMAKE) <TAB><TAB> lists the targets, then audit=<TAB> lists the audits"
	$(call cawk_help_sub,quick start (details: DOCUMENTATION.html))
	$(ECHO) "# $(GMAKE) create_audit audit=client1              : create the audit (once)"
	$(ECHO) "# $(GMAKE) sync_run audit=client1                  : bring the configurations of the audit"
	$(ECHO) "# $(GMAKE) clean check_run view_run audit=client1  : assess and read the report"
	$(ECHO) "# $(GMAKE) censor_report_run audit=client1         : censor the report before sharing it"
	$(ECHO) "# $(GMAKE) status audit=client1                    : where the audit stands and the next command to run"
	$(cawk_help_end)

help_all:
	@$(GMAKE) --no-print-directory help_logo
	@for s in $(HELP_SECTIONS); do $(GMAKE) --no-print-directory help_$$s HELP_NOLOGO=yes || exit 1; done

help_info:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK INFO)
	$(call cawk_help_sub,contexts)
	$(ECHO) "# repo : the cawk repository of the shipped tests, test confs and exceptions"
	$(ECHO) "# run : the default working copy of repo, for your own tests and checks"
	$(ECHO) "# run_AUDIT_NAME : the repository of a named audit (one per context or customer)"
	$(call cawk_help_sub,target conventions)
	$(ECHO) "# <target>_repo : acts on the context repo"
	$(ECHO) "# <target>_run : acts on the context run, <target>_run audit=AUDIT_NAME on the named audit AUDIT_NAME"
	$(ECHO) "# <target>_run_audit : acts on every named audit"
	$(ECHO) "# supplier=SUPPLIER : restricts a target to one supplier ($(GMAKE) supplier lists them)"
	$(ECHO) "# FORCE=yes : required by the targets that remove or rewrite user data"
	$(call cawk_help_sub,tips)
	$(ECHO) "# NOTE : several targets can be given in one $(GMAKE) call, e.g. $(GMAKE) clean check_repo view_repo"
	$(ECHO) "# NOTE : $(GMAKE) help topic=WORD prints every help line holding WORD (a target, an option, ...)"
	$(ECHO) "# NOTE : the options change the behavior of cawk, every variable is in support/Makefile.support.vars.mk"
	$(ECHO) "#     - $(GMAKE) help vars explains them, e.g. $(GMAKE) check_run audit=client1 JSON=yes"
	$(ECHO) "# NOTE : tab completion of the targets, audit= and supplier= in bash: see $(GMAKE) help"
	$(ECHO) "# NOTE : after a cawk update, $(GMAKE) update_custom_run FORCE=yes runs your own changes ($(GMAKE) help backup)"
	$(ECHO) "# NOTE : %SED_GAWK_PATH% is the gawk path, replaced by <!/usr/bin/env -S gawk -f> (see support/tests.sed)"
	$(ECHO) "# NOTE : refer to the README file for further information"
	$(cawk_help_end)

help_main:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK MAIN)
	$(ECHO) "# NOTE : the clean, archive and log targets are in $(GMAKE) help cleanup"
	$(call cawk_help_sub,general)
	$(ECHO) "# $(GMAKE) : print the help sections (same as $(GMAKE) help)"
	$(ECHO) "# $(GMAKE) version : print the cawk release"
	$(ECHO) "# $(GMAKE) supplier : list the suppliers supported by cawk"
	$(ECHO) "# $(GMAKE) common : list the functions of the common dir"
	$(call cawk_help_sub,system and package)
	$(ECHO) "# $(GMAKE) system : check that the system can run cawk (full report, always exit 0, a NOK prints a cawk error:)"
	$(ECHO) "# $(GMAKE) check_system : silent system check, prerequisite of check_repo / check_run"
	$(ECHO) "#     - only a cawk error: line on NOK, always exit 0"
	$(ECHO) "# $(GMAKE) check : run the cawk integrity check, the result must be OK after the installation"
	$(ECHO) "#     - only validates a new cawk package version in an isolated environment, never in production"
	$(ECHO) "#     - details in $(GMAKE) help checks"
	$(cawk_help_end)

help_cleanup:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK CLEANUP)
	$(ECHO) "# NOTE : FORCE=yes is required by clean_logs*, clean_orig, clean_force and clean_archive_force"
	$(ECHO) "# NOTE : the censored copies are removed by the clean_censor_* targets ($(GMAKE) help censor)"
	$(call cawk_help_sub,temporary files)
	$(ECHO) "# $(GMAKE) clean : remove the compiled tests and the content of the tmp dir"
	$(ECHO) "# $(GMAKE) clean_tmp : empty the tmp dir (tmp/.gitkeep and tmp/work kept)"
	$(call cawk_help_sub,reports)
	$(ECHO) "# $(GMAKE) clean_report_repo / clean_report_run [audit=AUDIT_NAME] : remove the reports of one context"
	$(ECHO) "# $(GMAKE) clean_report_run_audit : remove the reports of every named audit"
	$(call cawk_help_sub,archives)
	$(ECHO) "# NOTE : clean_archive_* remove only the archives older than ARCHIVE_OLDER_DAYS"
	$(ECHO) "#     - ARCHIVE_OLDER_DAYS >= 30, below it FORCE=yes is required"
	$(ECHO) "# NOTE : check and check_validate are refused while reports/*/archives hold archives (save and clean them first)"
	$(ECHO) "#     - they remove every archive: they only validate a new cawk package version in an isolated"
	$(ECHO) "#       environment, never use them in production"
	$(ECHO) "# $(GMAKE) archive_repo / archive_run [audit=AUDIT_NAME] : archive the .csv/.txt reports into a dated .tar.gz"
	$(ECHO) "#     - called automatically at the end of check_repo / check_run"
	$(ECHO) "# $(GMAKE) archive_run_audit : archive the reports of every named audit"
	$(ECHO) "# $(GMAKE) clean_archive_repo / clean_archive_run [audit=AUDIT_NAME] : remove the archives of one context"
	$(ECHO) "# $(GMAKE) clean_archive_run_audit : remove the archives of every named audit"
	$(ECHO) "# $(GMAKE) clean_archive_force FORCE=yes : remove the old archives of every context ($(GMAKE) help vars)"
	$(ECHO) "#     - clean_archive_older is the deprecated name of clean_archive_force (warning only, removes nothing)"
	$(ECHO) "# $(GMAKE) clean_archive_run audit=AUDIT_NAME ALL_ARCHIVE=yes FORCE=yes : remove every archive of the scope"
	$(call cawk_help_sub,logs)
	$(ECHO) "# $(GMAKE) clean_logs FORCE=yes : remove all the logs, every scope (not run by clean or clean_force)"
	$(ECHO) "# $(GMAKE) clean_logs_repo / clean_logs_run [audit=AUDIT_NAME] FORCE=yes : remove the logs of one context"
	$(ECHO) "# $(GMAKE) clean_logs_run_audit FORCE=yes : remove the logs of every named audit"
	$(call cawk_help_sub,backups and .orig files)
	$(ECHO) "# $(GMAKE) clean_backup : remove all the backups"
	$(ECHO) "# $(GMAKE) clean_orig FORCE=yes : remove all the backup files with the .orig suffix"
	$(ECHO) "# $(GMAKE) clean_orig_info : list the .orig backup files present in the repo"
	$(call cawk_help_sub,everything)
	$(ECHO) "# $(GMAKE) clean_force FORCE=yes : remove reports, backups and censored confs, not the archives"
	$(ECHO) "#     - USE WITH CAUTION"
	$(cawk_help_end)

help_assessment:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK ASSESSMENT)
	$(ECHO) "# NOTE : assess an audit with $(GMAKE) check_run audit=AUDIT_NAME ($(GMAKE) help checks)"
	$(call cawk_help_sub,create and delete)
	$(ECHO) "# $(GMAKE) create_audit audit=AUDIT_NAME : create the audit AUDIT_NAME (all suppliers)"
	$(ECHO) "# $(GMAKE) create_audit audit=AUDIT_NAME supplier=SUPPLIER : add SUPPLIER to the existing audit AUDIT_NAME"
	$(ECHO) "# $(GMAKE) delete_audit audit=AUDIT_NAME FORCE=yes : delete the audit AUDIT_NAME (all suppliers)"
	$(ECHO) "# $(GMAKE) delete_audit audit=AUDIT_NAME supplier=SUPPLIER FORCE=yes : remove SUPPLIER from the audit"
	$(ECHO) "# $(GMAKE) delete_audit_force audit=AUDIT_NAME FORCE=yes : remove a broken audit AUDIT_NAME (leftover of an"
	$(ECHO) "#     interrupted run), even when partial; same guards as delete_audit, removes what exists"
	$(call cawk_help_sub,list and status)
	$(ECHO) "# $(GMAKE) list_audit : list the named audits (audit=AUDIT_NAME)"
	$(ECHO) "# $(GMAKE) status audit=AUDIT_NAME : show where the audit stands and the next command to run"
	$(ECHO) "#     - confs by supplier, tests, last assessment, exceptions, censored files"
	$(ECHO) "# $(GMAKE) status : same for every named audit (one block per audit)"
	$(cawk_help_end)

help_sync:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK SYNC)
	$(ECHO) "# NOTE : only available for named audits (audit=AUDIT_NAME)"
	$(ECHO) "# NOTE : relies on the cawk sync database ($(GMAKE) help database, README)"
	$(ECHO) "# CAUTION : the local confs files of confs/run_AUDIT_NAME are removed during the sync (see README)"
	$(call cawk_help_sub,configurations)
	$(ECHO) "# $(GMAKE) sync_run audit=AUDIT_NAME : build the inventory and sync the confs from a central repository"
	$(ECHO) "#     - to confs/run_AUDIT_NAME, COLLECT=yes runs the collector first ($(GMAKE) help collect)"
	$(ECHO) "#     - every cawk error and warning is also written, with no color, to"
	$(ECHO) "#       logs/run_AUDIT_NAME/sync_run.AUDIT_NAME.err, a cawk err summary ends the sync"
	$(ECHO) "# $(GMAKE) sync_run_audit : same for every named audit"
	$(ECHO) "# $(GMAKE) detect_conf in=PATH_FILE : print the supplier detected for one conf and the evidence"
	$(ECHO) "#     - nothing is synced, no audit needed"
	$(ECHO) "# $(GMAKE) sync_psirt audit=AUDIT_NAME : build the psirt inventory used by the psirt tests"
	$(ECHO) "#     - messages in logs/run_AUDIT_NAME/sync_psirt.AUDIT_NAME.err, a cawk err summary ends the run"
	$(call cawk_help_sub,tests and exceptions)
	$(ECHO) "# $(GMAKE) sync_teststoconfs_run audit=AUDIT_NAME : sync the tests to the confs of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) sync_teststoconfs_run_audit : sync the tests to the confs of every named audit"
	$(ECHO) "# $(GMAKE) sync_exceptionstoconfs_run audit=AUDIT_NAME : sync the exceptions to the confs of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) sync_exceptionstoconfs_run_audit : sync the exceptions to the confs of every named audit"
	$(ECHO) "#     - a cawk error (rename failed) goes to logs/run_AUDIT_NAME/sync_teststoconfs.AUDIT_NAME.err or"
	$(ECHO) "#       sync_exceptionstoconfs.AUDIT_NAME.err, with a cawk err summary"
	$(cawk_help_end)

help_collect:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK COLLECT)
	$(ECHO) "# NOTE : optional config collectors (scp, rsync, local), external scripts of database/collectors"
	$(ECHO) "# NOTE : a collector only fills confs/collect_AUDIT_NAME (see README)"
	$(ECHO) "# NOTE : the sync_paths of the sync database must reference ../collect_AUDIT_NAME/ to sync the collected confs"
	$(ECHO) "# NOTE : the database_collect_* and database_view_collect targets are in $(GMAKE) help database"
	$(ECHO) "# NOTE : every cawk error and warning of collect_run is also written to"
	$(ECHO) "#        logs/run_AUDIT_NAME/collect.AUDIT_NAME.err (the stderr of the collector is apart in"
	$(ECHO) "#        collect_tool.AUDIT_NAME.err, summed up when the collector fails), a cawk err summary ends the run"
	$(call cawk_help_sub,run)
	$(ECHO) "# $(GMAKE) collect_run audit=AUDIT_NAME : run the collector of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) collect_run_audit : run the collectors of every named audit"
	$(ECHO) "# $(GMAKE) sync_run audit=AUDIT_NAME COLLECT=yes : collect, then sync"
	$(call cawk_help_sub,self-test)
	$(ECHO) "# $(GMAKE) check_collect : run the non-regression suite of the collectors (no network)"
	$(cawk_help_end)

help_tests:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK TESTS)
	$(call cawk_help_sub,build)
	$(ECHO) "# $(GMAKE) tests_common : build the tests of common"
	$(ECHO) "# $(GMAKE) tests_repo : build the tests of repo"
	$(ECHO) "# $(GMAKE) tests_run [audit=AUDIT_NAME] : build the tests of run (or run_AUDIT_NAME)"
	$(ECHO) "# $(GMAKE) tests_run_audit : build the tests of every named audit"
	$(ECHO) "# $(GMAKE) tests_target_common / tests_target_repo / tests_target_run : build only the compiled files"
	$(ECHO) "#     - of common / repo / run (prerequisites of the other targets)"
	$(call cawk_help_sub,copy)
	$(ECHO) "# $(GMAKE) tests_run_copy audit=AUDIT_NAME : copy the tests from repo to run_AUDIT_NAME (overwrite)"
	$(ECHO) "# $(GMAKE) tests_run_audit_copy : copy the tests from repo to every named audit (overwrite)"
	$(call cawk_help_sub,check)
	$(ECHO) "# $(GMAKE) tests_check : check that the tests are cawk compliant (shows the passes and the cawk error: lines)"
	$(ECHO) "# $(GMAKE) tests_check_nok [audit=AUDIT_NAME] : same, shows only the cawk error: lines"
	$(ECHO) "#     - audit=: only the tests of tests/run_AUDIT_NAME"
	$(ECHO) "#     - also prints the test files with a truncated supplier name (no exit 1)"
	$(call cawk_help_sub,run one test)
	$(ECHO) "# NOTE : the compiled test is removed and rebuilt from its source (kept when no source exists)"
	$(ECHO) "#     - then run on every conf of the supplier of the context"
	$(ECHO) "# NOTE : exceptions.SUPPLIER is rebuilt from its .m4 and applied: covered errors are counted, not shown"
	$(ECHO) "# NOTE : cawk warning and nothing run when the conf directory holds no conf"
	$(ECHO) "# $(GMAKE) check_test audit=AUDIT_NAME supplier=SUPPLIER test=TEST.gawk : on confs/run_AUDIT_NAME/confs.SUPPLIER"
	$(ECHO) "# $(GMAKE) check_test_repo supplier=SUPPLIER test=TEST.gawk : tests/repo on confs/repo/confs.SUPPLIER"
	$(ECHO) "# $(GMAKE) check_test_run supplier=SUPPLIER test=TEST.gawk : tests/run on confs/run/confs.SUPPLIER"
	$(ECHO) "# NOTE : every test on confs taken anywhere (a file, a directory, a regex): $(GMAKE) check_confs ($(GMAKE) help checks)"
	$(ECHO) "# NOTE : every test on confs taken anywhere (a file, a directory, a regex): $(GMAKE) check_confs ($(GMAKE) help checks)"
	$(cawk_help_end)

help_exceptions:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK EXCEPTIONS)
	$(call cawk_help_sub,build)
	$(ECHO) "# $(GMAKE) exceptions_repo / exceptions_run [audit=AUDIT_NAME] : build the exceptions from the .m4 files"
	$(ECHO) "#     - of repo / run / run_AUDIT_NAME, called automatically by check_repo / check_run"
	$(ECHO) "#     - check_test* also rebuilds the exceptions of its context, with one line (see $(GMAKE) help tests)"
	$(ECHO) "# $(GMAKE) exceptions_run_audit : build the exceptions of every named audit"
	$(call cawk_help_sub,copy)
	$(ECHO) "# $(GMAKE) exceptions_run_copy audit=AUDIT_NAME : copy the exceptions from repo to run_AUDIT_NAME"
	$(ECHO) "#     - no overwrite, existing files kept"
	$(ECHO) "# $(GMAKE) exceptions_run_audit_copy : copy the exceptions from repo to every named audit (no overwrite)"
	$(call cawk_help_sub,database of the exceptions)
	$(ECHO) "# NOTE : the format of database/db_exception.txt is in $(GMAKE) help database"
	$(ECHO) "# $(GMAKE) exceptions_build : regenerate database/db_exception.txt from all the .m4 exception files"
	$(ECHO) "# $(GMAKE) exceptions_build_repo / exceptions_build_run [audit=AUDIT_NAME] : add only the exceptions"
	$(ECHO) "#     - of repo / run / run_AUDIT_NAME to database/db_exception.txt"
	$(cawk_help_end)

help_checks:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK CHECKS)
	$(call cawk_help_sub,assess)
	$(ECHO) "# NOTE : the options added to the $(GMAKE) call change the scope or the behavior ($(GMAKE) help vars)"
	$(ECHO) "#     - PSIRT_ONLY=yes (psirt tests only), STANDARD_ONLY=yes (standard tests only, skip psirt)"
	$(ECHO) "#     - SECRETSCAN=no (uncensored csv reports, yes by default), DEADBEEF=yes, BADFORMAT=yes, CRLF=no, ..."
	$(ECHO) "# $(GMAKE) check_repo [supplier=SUPPLIER] : assess the repo confs with the repo tests"
	$(ECHO) "#     - builds the tests missing or older than their source, support/tests.sed or m4/cawk.m4"
	$(ECHO) "# $(GMAKE) check_run [supplier=SUPPLIER] [audit=AUDIT_NAME] : assess the run (or run_AUDIT_NAME) confs"
	$(ECHO) "#     - with the tests of the same context, builds the tests missing or older than their source"
	$(ECHO) "#     - cawk warning: when db_info.txt (db_exception.txt) is older than a test (exception) source"
	$(ECHO) "# $(GMAKE) check_run audit=AUDIT_NAME DATA_SET=no : same, without the data_set update"
	$(ECHO) "#     - default yes: check_run audit= feeds the data_set and the html evolution section"
	$(ECHO) "# $(GMAKE) check_run_audit : run the assessment of every named audit"
	$(call cawk_help_sub,check some confs taken anywhere)
	$(ECHO) "# NOTE : confs= is mandatory (no default), the confs are read in place, nothing is written in reports/ or database/"
	$(ECHO) "# NOTE : standard tests only (no psirt, no exception, no html), crlf confs set aside (CRLF=no tests them)"
	$(ECHO) "# $(GMAKE) check_confs confs=PATH_FILE_OR_DIR_OR_REGEX : run the tests on the confs, report on the screen"
	$(ECHO) "#     - a file, a directory (recursive), or a regex starting with an existing directory, the search base"
	$(ECHO) "#       e.g. confs='/srv/backup/(paris|lyon)/core-.*' searches /srv/backup ('.' of a directory taken literally)"
	$(ECHO) "#     - the supplier of each file is detected like the sync, a file without supplier is not tested"
	$(ECHO) "#     - tests of tests/repo by default, exit 0 when the tests ran, even with errors found"
	$(ECHO) "# $(GMAKE) check_confs confs=... supplier=SUPPLIER : force the supplier of every file (no detection)"
	$(ECHO) "# $(GMAKE) check_confs confs=... tests=run / audit=AUDIT_NAME : the tests of tests/run / tests/run_AUDIT_NAME"
	$(ECHO) "# $(GMAKE) check_confs confs=... out=FILE.csv : also write the results, censored unless SECRETSCAN=no"
	$(call cawk_help_sub,controls run by the assessment)
	$(ECHO) "# NOTE : the integrity and deprecated controls print a cawk error: without exit 1"
	$(ECHO) "#     - the action is always to remove (or rename) the pointed element"
	$(ECHO) "# $(GMAKE) check_supplier : validate supplier=, audit= and the options (yes/no, numbers)"
	$(ECHO) "#     - prerequisite of the check, view and censor targets"
	$(ECHO) "# $(GMAKE) check_database : check the format of every cawk database, one explicit error per bad line,"
	$(ECHO) "#     - under the db lock (read): serialized with create_audit / delete_audit / database_* in parallel"
	$(ECHO) "# $(GMAKE) check_integrity : first control of check_repo / check_run, then goes on"
	$(ECHO) "#     - obsolete file of DEPRECATED_FILES, censor rule problem"
	$(ECHO) "# $(GMAKE) check_deprecated_repo / check_deprecated_run : tests of repo / run using an obsolete function"
	$(ECHO) "#     - and the obsolete files moved by a release"
	$(ECHO) "# $(GMAKE) check_deprecated_files : obsolete files listed in DEPRECATED_FILES (old:new pairs)"
	$(ECHO) "# $(GMAKE) check_deprecated_names [audit=AUDIT_NAME] : test files whose supplier name is truncated"
	$(ECHO) "#     - *.fortinet.gawk* instead of *.fortinet-fortios.gawk*, run by check_integrity and tests_check_nok"
	$(ECHO) "# $(GMAKE) check_tests_audit audit=AUDIT_NAME : tests_check_nok audit=AUDIT_NAME, run by check_integrity"
	$(call cawk_help_sub,cawk package self-test)
	$(ECHO) "# NOTE : check is refused while reports/*/archives hold archives ($(GMAKE) help cleanup)"
	$(ECHO) "# NOTE : check, check_parallel, check_track* and check_validate only validate a new cawk package"
	$(ECHO) "#     - version in an isolated environment (no configured audits): never run them in production"
	$(ECHO) "# $(GMAKE) check : integrity check of the cawk package"
	$(ECHO) "#     - cleans the reports, the logs and the archives of every context"
	$(ECHO) "# $(GMAKE) check_parallel : same as check with MAKE_PARALLEL=yes"
	$(ECHO) "# $(GMAKE) check_validate : run every non-regression suite of validate/ (the check_validate phase of check)"
	$(ECHO) "# $(GMAKE) check_track : same as check, records each phase in checkdiff/track/trace"
	$(ECHO) "# $(GMAKE) check_track_explain : explain a NOK of check_track (phase, command, exit status, changed lines)"
	$(ECHO) "# $(GMAKE) check_track_update : accept the last trace as the check_track reference (checkdiff/track/ref)"
	$(ECHO) "# $(GMAKE) clean_track FORCE=yes : remove the check_track trace"
	$(ECHO) "# $(GMAKE) check_checkdiff : build the checkdiff scripts (prerequisite of check_debug* and check_analyze)"
	$(ECHO) "# $(GMAKE) check_debug / check_parallel_debug : run the integrity check in debug mode (sequential / parallel)"
	$(ECHO) "# $(GMAKE) check_debug_log : run the integrity check and write checkdiff/checkdiff_log.txt"
	$(ECHO) "# $(GMAKE) check_analyze : analyze the differences of the last debug run into checkdiff/checkdiff_report.txt"
	$(ECHO) "# $(GMAKE) check_update : accept the current result as the new checkdiff reference, checkdiff.old (CAUTION)"
	$(cawk_help_end)

help_view:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK VIEW)
	$(ECHO) "# NOTE : supplier=SUPPLIER restricts the view to one supplier"
	$(ECHO) "# $(GMAKE) view_repo [supplier=SUPPLIER] : view the repo reports (reports/repo)"
	$(ECHO) "# $(GMAKE) view_repo_error [supplier=SUPPLIER] : view the errors of the repo reports"
	$(ECHO) "# $(GMAKE) view_run [supplier=SUPPLIER] [audit=AUDIT_NAME] : view the run reports"
	$(ECHO) "#     - reports/run, or reports/run_AUDIT_NAME with audit="
	$(ECHO) "# $(GMAKE) view_run_error [supplier=SUPPLIER] [audit=AUDIT_NAME] : view the errors of the run reports"
	$(ECHO) "# $(GMAKE) view_err_repo : the cawk error: and cawk warning: lines of logs/repo (summary, then the lines)"
	$(ECHO) "# $(GMAKE) view_err_run [audit=AUDIT_NAME] : same for logs/run, or logs/run_AUDIT_NAME with audit="
	$(ECHO) "#     - read only, never written nor cleaned, exit 0; VERBOSE=no: the summary only"
	$(cawk_help_end)

help_email:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK EMAIL)
	$(ECHO) "# NOTE : only available for named audits (audit=AUDIT_NAME)"
	$(ECHO) "# NOTE : the recipients are in the email database ($(GMAKE) help database)"
	$(ECHO) "# NOTE : every cawk error and warning is also written to logs/run_AUDIT_NAME/email.AUDIT_NAME.err"
	$(ECHO) "#        (reset at each send), a cawk err summary ends the run"
	$(ECHO) "# $(GMAKE) email_send audit=AUDIT_NAME : send an email to the recipients of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) email_send_audit : send an email to the recipients of every named audit"
	$(cawk_help_end)

help_preaudit:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK PRE AUDIT)
	$(ECHO) "# NOTE : only available for named audits (audit=AUDIT_NAME), before the audit (collect, sync, check_run)"
	$(ECHO) "# NOTE : runs database/scripts/database_preaudit.script (ticket, maintenance window, VPN...)"
	$(ECHO) "#     - only for an audit of database/db_preaudit.txt, else skipped with a cawk warning: (no failure)"
	$(ECHO) "#     - cawk error: when the script is missing or fails (stderr in logs/run_<audit>/preaudit.<audit>.err)"
	$(ECHO) "#     - every cawk error and warning is also written there, a cawk err summary ends the run"
	$(ECHO) "#     - never run by check, check_repo or check_run (the recap of check_run audit= and status say"
	$(ECHO) "#       whether the audit is registered and the command to run)"
	$(ECHO) "# $(GMAKE) preaudit_run audit=AUDIT_NAME : run the pre audit script for AUDIT_NAME"
	$(ECHO) "# $(GMAKE) preaudit_run_audit : run the pre audit script for every audit of the pre audit database"
	$(cawk_help_end)

help_postaudit:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK POST AUDIT)
	$(ECHO) "# NOTE : only available for named audits (audit=AUDIT_NAME), after the audit (check_run, view, email)"
	$(ECHO) "# NOTE : runs database/scripts/database_postaudit.script (ticket, archive, notification...)"
	$(ECHO) "#     - only for an audit of database/db_postaudit.txt, else skipped with a cawk warning: (no failure)"
	$(ECHO) "#     - cawk error: when the script is missing or fails (stderr in logs/run_<audit>/postaudit.<audit>.err)"
	$(ECHO) "#     - every cawk error and warning is also written there, a cawk err summary ends the run"
	$(ECHO) "#     - never run by check, check_repo or check_run (the recap of check_run audit= and status say"
	$(ECHO) "#       whether the audit is registered and the command to run)"
	$(ECHO) "# $(GMAKE) postaudit_run audit=AUDIT_NAME : run the post audit script for AUDIT_NAME"
	$(ECHO) "# $(GMAKE) postaudit_run_audit : run the post audit script for every audit of the post audit database"
	$(cawk_help_end)

help_backup:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK BACKUP RESTORE AND UPDATE)
	$(call cawk_help_sub,backup and restore)
	$(ECHO) "# NOTE : only available for named audits (audit=AUDIT_NAME)"
	$(ECHO) "# $(GMAKE) backup_run audit=AUDIT_NAME : save all the data of AUDIT_NAME in the backup dir"
	$(ECHO) "# $(GMAKE) restore_run audit=AUDIT_NAME file=BACKUP_PATH_FILE : restore all the data of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) backup_run_audit : save the cawk database and all the data of every named audit"
	$(ECHO) "# $(GMAKE) restore_run_audit file=BACKUP_PATH_FILE : restore the database and all the data"
	$(ECHO) "# $(GMAKE) restore_refresh : update the shipped references (NIST, special functions, censor rules)"
	$(ECHO) "#     - errors and warnings of backup_run and restore_run: logs/run_AUDIT_NAME/backup.AUDIT_NAME.err"
	$(ECHO) "#       and restore.AUDIT_NAME.err (logs/backup.all.err, restore.all.err for the *_audit targets)"
	$(ECHO) "#     - the stderr of tar is in backup_tool.AUDIT_NAME.err and restore_tool.AUDIT_NAME.err"
	$(ECHO) "#     - run at the end of restore_run and restore_run_audit, nothing to run by hand"
	$(call cawk_help_sub,migrate)
	$(ECHO) "# $(GMAKE) migrate file=BACKUP_PATH_FILE : run the targets needed to migrate to a new cawk version (see README)"
	$(call cawk_help_sub,after a cawk update)
	$(ECHO) "# NOTE : a cawk update replaces the system side (common/, support/, m4/) and never rewrites database/"
	$(ECHO) "#     - so your own changes after an update (database/ files, scripts, renames, ...) go in your own script"
	$(ECHO) "# $(GMAKE) update_custom_run FORCE=yes : run your own database/scripts/update_custom.script.sh"
	$(ECHO) "#     - after a cawk update or a migrate, global, no audit="
	$(ECHO) "#     - edit the script (empty by default, create it when missing)"
	$(ECHO) "#     - it is saved by backup_run and never overwritten by an update"
	$(ECHO) "#     - #!/bin/sh (POSIX), run from the cawk root directory, no argument"
	$(ECHO) "#     - fail with cawk error: <message> ---- and exit 1"
	$(ECHO) "#     - missing script: cawk error, errors of the script: logs/update_custom.err"
	$(ECHO) "#     - never run by check, check_repo or check_run (the recap of check_run audit= and status say"
	$(ECHO) "#       whether the audit is registered and the command to run)"
	$(cawk_help_end)

help_database:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK DATABASE)
	$(ECHO) "# NOTE : only available for named audits (audit=AUDIT_NAME)"
	$(ECHO) "# NOTE : database_view and database_view_* never fail on an incomplete line"
	$(ECHO) "#     - a missing field is shown with its default value (default)"
	$(ECHO) "#     - a missing required field is shown (missing, required)"
	$(ECHO) "# NOTE : $(GMAKE) check_database checks the format of every database (docs/CAWK_DATABASE_FORMAT.md)"
	$(ECHO) "# $(GMAKE) database_view : view all the cawk databases"
	$(call cawk_help_sub,sync database)
	$(ECHO) "# $(GMAKE) database_view_sync : view only the cawk sync database"
	$(ECHO) "# $(GMAKE) database_sync_(add,update) audit=AUDIT_NAME dir=SYNC_PATH regexinventory=REGEX_PATTERN/.*"
	$(ECHO) "#       scope=SCOPE_FILE/none regexos=REGEX_PATTERN/.* regexpathexclude=REGEX_PATTERN/none"
	$(ECHO) "#       regexinventoryexclude=REGEX_PATTERN/none"
	$(ECHO) "#     add or update an entry of the cawk sync database, fields separated by spaces:"
	$(ECHO) "#     - field 1 : audit name"
	$(ECHO) "#     - field 2 : sync paths separated by commas (no space), like /conf/ or /conf/cawk/,/conf/cawk_2/"
	$(ECHO) "#     - field 3 : extended regex selecting the lines of the inventory file (field 4), like .* or .*switch.*"
	$(ECHO) "#                 only applied when field 4 is an actual scope file, ignored when scope=none"
	$(ECHO) "#     - field 4 : file listing the devices of the scope, based on the internal inventory"
	$(ECHO) "#     - field 5 : extended regex selecting the os, like (cisco-ios|cisco-xe) or .*"
	$(ECHO) "#     - field 6 : extended regex excluding device paths or device names, like (_home|_earth) or none"
	$(ECHO) "#     - field 7 : extended regex excluding lines of the inventory file (field 4), same restriction as field 3"
	$(ECHO) "# $(GMAKE) database_sync_del audit=AUDIT_NAME : delete an entry of the cawk sync database"
	$(call cawk_help_sub,email database)
	$(ECHO) "# $(GMAKE) database_view_email : view only the cawk email database"
	$(ECHO) "# $(GMAKE) database_email_(add,update) audit=AUDIT_NAME dst=EMAIL_LIST cc=EMAIL_LIST/none"
	$(ECHO) "#     add or update an entry of the cawk email database, fields separated by spaces:"
	$(ECHO) "#     - field 1 : audit name"
	$(ECHO) "#     - field 2 : dst list of emails separated by commas (no space), like email1,email2,email3"
	$(ECHO) "#     - field 3 : cc list of emails separated by commas (no space), like email1,email2,email3 or none"
	$(ECHO) "# $(GMAKE) database_email_del audit=AUDIT_NAME : delete an entry of the cawk email database"
	$(call cawk_help_sub,pre and post audit databases)
	$(ECHO) "# $(GMAKE) database_view_preaudit : view only the cawk pre audit database"
	$(ECHO) "# $(GMAKE) database_preaudit_(add,update,del) audit=AUDIT_NAME"
	$(ECHO) "# $(GMAKE) database_view_postaudit : view only the cawk post audit database"
	$(ECHO) "# $(GMAKE) database_postaudit_(add,update,del) audit=AUDIT_NAME"
	$(ECHO) "#     add, update or delete an entry of the cawk pre or post audit database, fields separated by spaces:"
	$(ECHO) "#     - field 1 : audit name"
	$(call cawk_help_sub,collect database)
	$(ECHO) "# $(GMAKE) database_view_collect : view only the cawk collect database"
	$(ECHO) "# $(GMAKE) database_collect_(add,update) audit=AUDIT_NAME collector=scp|rsync|local args=ARGS/none [sync=yes]"
	$(ECHO) "#     add or update the collector of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) database_collect_del audit=AUDIT_NAME : delete the collector of AUDIT_NAME"
	$(ECHO) "# $(GMAKE) database_collect_sync audit=AUDIT_NAME : reference confs/collect_AUDIT_NAME in the sync database"
	$(call cawk_help_sub,scripts)
	$(ECHO) "# $(GMAKE) database_target_sh : build the database scripts (database/scripts/*.script) from their .script.sh"
	$(call cawk_help_sub,information database (generated))
	$(ECHO) "# NOTE : built by $(GMAKE) catalog_build ($(GMAKE) help catalog), never edit it by hand"
	$(ECHO) "# database/db_info.txt holds the metadata of the tests, one test per line, fields separated by semicolons:"
	$(ECHO) "#     - field 1 : assessment context (repo or audit name)"
	$(ECHO) "#     - field 2 : supplier (vendor/platform)"
	$(ECHO) "#     - field 3 : test name"
	$(ECHO) "#     - field 4 : test purpose"
	$(ECHO) "#     - field 5 : test description"
	$(ECHO) "#     - field 6 : remediation actions"
	$(ECHO) "#     - field 7 : NIST 800-53 reference"
	$(ECHO) "#     - field 8 : risk level (high/medium/low/info)"
	$(ECHO) "#     - field 9 : test authors"
	$(call cawk_help_sub,exception database (generated))
	$(ECHO) "# NOTE : built by $(GMAKE) exceptions_build ($(GMAKE) help exceptions), never edit it by hand"
	$(ECHO) "# database/db_exception.txt holds the exceptions, one per line, fields separated by semicolons:"
	$(ECHO) "#     - field 1 : assessment context (repo or audit name)"
	$(ECHO) "#     - field 2 : supplier (vendor/platform)"
	$(ECHO) "#     - field 3 : exception ID"
	$(ECHO) "#     - field 4 : approver name"
	$(ECHO) "#     - field 5 : date (yyyy-mm-dd)"
	$(ECHO) "#     - field 6 : business context or reason of the exception"
	$(cawk_help_end)

help_catalog:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK CATALOG)
	$(call cawk_help_sub,test catalog)
	$(ECHO) "# $(GMAKE) catalog_repo / catalog_run [audit=AUDIT_NAME] : build the catalog of the tests description"
	$(ECHO) "#     - of repo / run / run_AUDIT_NAME"
	$(ECHO) "# $(GMAKE) catalog_build : rebuild database/db_info.txt and database/db_nist_mappings.json"
	$(ECHO) "#     - for all the assessments (repo and every named audit)"
	$(ECHO) "# $(GMAKE) catalog_build_repo / catalog_build_run / catalog_build_audit audit=AUDIT_NAME : refresh only"
	$(ECHO) "#     - the lines of repo / run / AUDIT_NAME in database/db_info.txt"
	$(ECHO) "# $(GMAKE) catalog_nist_mappings : regenerate database/db_nist_mappings.json from database/db_info.txt"
	$(call cawk_help_sub,exception catalog)
	$(ECHO) "# $(GMAKE) catalog_exceptions_repo / catalog_exceptions_run [audit=AUDIT_NAME] : build the catalog"
	$(ECHO) "#     - of the exceptions description of repo / run / run_AUDIT_NAME"
	$(call cawk_help_sub,nist coverage)
	$(ECHO) "# $(GMAKE) nist_coverage_official : count the NIST 800-53 controls of the official benchmark"
	$(ECHO) "#     - database/db_nist800-53.txt"
	$(ECHO) "# $(GMAKE) nist_coverage_repo : show the NIST 800-53 coverage of the repo tests by supplier"
	$(ECHO) "# $(GMAKE) nist_coverage_run [audit=AUDIT_NAME] : show the NIST 800-53 coverage of the run tests by supplier"
	$(cawk_help_end)

help_roles:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK ROLES)
	$(ECHO) "# $(GMAKE) roles_list : list the members of the cawk_admin group"
	$(ECHO) "# $(GMAKE) roles_perm : apply the cawk permissions (runs roles/cawk_perm with sudo)"
	$(cawk_help_end)

help_git:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK GIT)
	$(ECHO) "# NOTE : release workflow, every git* target except check_git / gitcheck_orthogonality needs FORCE=yes"
	$(call cawk_help_sub,workflows)
	$(ECHO) "# MODE 1, direct to master : gitinstallcicd -> gitcommit -> gitpush -> gitpushtag"
	$(ECHO) "# MODE 2, via a branch and a pull request :"
	$(ECHO) "#     gitnewbranch -> gitcommit -> gitpushbranch -> gitpr -> gitprmerge -> gitmasterupdate -> gitpushtag"
	$(call cawk_help_sub,checks)
	$(ECHO) "# $(GMAKE) check_git : release gate after a clean_force"
	$(ECHO) "#     - databases, tests, system, directories, extensions, .orig files, orthogonality"
	$(ECHO) "#     - only validates a new cawk package version in an isolated environment, never in production"
	$(ECHO) "# $(GMAKE) gitcheck_orthogonality : check the consistency between the tests, confs and exceptions of the suppliers"
	$(ECHO) "# $(GMAKE) git_branch_master_check / git_branch_not_master_check : fail unless the branch is / is not master"
	$(call cawk_help_sub,release steps)
	$(ECHO) "# $(GMAKE) gitinstallcicd FORCE=yes : copy cicd/*.yml into .github/workflows"
	$(ECHO) "# $(GMAKE) gitcommit FORCE=yes : clean_orig, git add and commit with the message *<CAWK_RELEASE> ref ChangeLog"
	$(ECHO) "#     - CO_AUTHOR= adds a trailer"
	$(ECHO) "# $(GMAKE) gitnewbranch FORCE=yes : create the branch <CAWK_RELEASE>-beta from master"
	$(ECHO) "# $(GMAKE) gitpush FORCE=yes : push master to origin (refused while a .orig file exists)"
	$(ECHO) "# $(GMAKE) gitpushbranch FORCE=yes : push the <CAWK_RELEASE>-beta branch to origin (refused while a .orig exists)"
	$(ECHO) "# $(GMAKE) gitpr FORCE=yes : open the pull request of the current branch (gh)"
	$(ECHO) "# $(GMAKE) gitprmerge FORCE=yes : merge the pull request and delete the branch (gh)"
	$(ECHO) "# $(GMAKE) gitmasterupdate FORCE=yes : checkout and pull master"
	$(ECHO) "# $(GMAKE) gitpushtag FORCE=yes : tag <CAWK_RELEASE> and push the tag"
	$(cawk_help_end)

help_censor:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK CENSOR)
	$(ECHO) "# NOTE : <context> is repo, run or run_AUDIT_NAME (audit=AUDIT_NAME), supplier=SUPPLIER restricts to one supplier"
	$(ECHO) "# NOTE : the censored copies are never read by the assessments, share them instead of the originals"
	$(ECHO) "# NOTE : CENSOR_LEVEL=internal|external sets the level of the censor rules ($(GMAKE) help vars)"
	$(call cawk_help_sub,configurations)
	$(ECHO) "# $(GMAKE) censor_repo / censor_run [audit=AUDIT_NAME] : censor confs/<context>/confs.<supplier>"
	$(ECHO) "#     - into confs/<context>/confs.<supplier>.censored"
	$(ECHO) "# $(GMAKE) censor_run_audit : same for every named audit"
	$(ECHO) "# $(GMAKE) clean_censor_repo / clean_censor_run [audit=AUDIT_NAME] : remove confs/<context>/confs.<supplier>.censored"
	$(ECHO) "# $(GMAKE) clean_censor_run_audit : same for every named audit"
	$(call cawk_help_sub,one file or one directory)
	$(ECHO) "# $(GMAKE) censor_file in=PATH_FILE out=PATH_FILE_OUT : censor one file into one file"
	$(ECHO) "# $(GMAKE) censor_stdout in=PATH_FILE_OR_DIR : censor one file, or the files of a directory, to the standard output"
	$(ECHO) "#     - directory: first level, sorted, one header per file on the standard error"
	$(ECHO) "# $(GMAKE) censor_check in=PATH_FILE_OR_DIR : fail when a secret known by the regexes is still there"
	$(call cawk_help_sub,logs)
	$(ECHO) "# $(GMAKE) censor_logs_repo / censor_logs_run [audit=AUDIT_NAME] : censor logs/<context> into logs/<context>.censored"
	$(ECHO) "# $(GMAKE) censor_logs_run_audit : same for every named audit"
	$(ECHO) "# $(GMAKE) clean_censor_logs_repo / clean_censor_logs_run [audit=AUDIT_NAME] : remove logs/<context>.censored"
	$(ECHO) "# $(GMAKE) clean_censor_logs_run_audit : same for every named audit"
	$(call cawk_help_sub,reports)
	$(ECHO) "# NOTE : the reports hold conf lines, censor them before sharing"
	$(ECHO) "# $(GMAKE) censor_report_repo / censor_report_run [audit=AUDIT_NAME] : censor reports/<context>"
	$(ECHO) "#     - into reports/<context>.censored"
	$(ECHO) "# $(GMAKE) censor_report_run_audit : same for every named audit"
	$(ECHO) "# $(GMAKE) clean_censor_report_repo / clean_censor_report_run [audit=AUDIT_NAME] : remove reports/<context>.censored"
	$(ECHO) "# $(GMAKE) clean_censor_report_run_audit : same for every named audit"
	$(cawk_help_end)


version:
	@$(ECHO) "cawk version: $(CAWK_RELEASE)"
	@$(ECHO) "cawk version done ----"

# one line per variable of support/Makefile.support.vars.mk (validate/vars checks that none is missing here)
help_vars:
	@$(GMAKE) --no-print-directory help_logo
	$(call cawk_help_title,CAWK VARIABLES (support/Makefile.support.vars.mk))
	$(ECHO) "# NOTE : every cawk variable is defined in support/Makefile.support.vars.mk and nowhere else"
	$(ECHO) "#     - a new variable is added there and described here"
	$(ECHO) "# NOTE : the options (default shown) are overridden per call: $(GMAKE) check_run audit=client1 JSON=yes"
	$(ECHO) "# NOTE : an unknown NAME=value on the command line (PSIRT_ONY=yes) is a cawk error"
	$(ECHO) "#     - it stops gmake before any target and shows the closest known names"
	$(ECHO) "# CMDLINE_PARAMS : the words accepted on the command line besides the variables of this file"
	$(ECHO) "#     - audit, supplier, topic, in, out, args, collector, dir, file, sync, test, confs, tests, FORCE, ..."
	$(call cawk_help_sub,execution options)
	$(ECHO) "# VERBOSE (yes) : yes prints the line of every phase of a check"
	$(ECHO) "#     - no prints only the final recap, the warnings and the errors"
	$(ECHO) "# MAKE_PARALLEL (no) : yes spawns several make jobs to run the tests"
	$(ECHO) "# MAKE_J (nproc / 2, min 1; else 2) : jobs of MAKE_PARALLEL=yes and of the tests compilation (1 = sequential)"
	$(ECHO) "# MAKE_LOAD_AVG (nproc, else 3) : load-average ceiling of those jobs"
	$(ECHO) "# MAKE_FILES_PER_TARGET (100), MAKE_FILES_PER_TARGET_PSIRT (1) : confs per parallel job, standard and psirt tests"
	$(ECHO) "# MAKE_FILES_PER_TARGET_MAX (2000) : ceiling of the two above (ARG_MAX), checked by check_supplier"
	$(call cawk_help_sub,concurrency (parallel audits and locks))
	$(ECHO) "# CAWK_CONTEXT (repo, run or run_<audit>) : context of the current gmake"
	$(ECHO) "#     - suffix of the phase error staging directory (logs/phase_err_<context>)"
	$(ECHO) "# CAWK_LOCK_DIR (<cawk root>/.cawk-lock) : directory of the lock files, gitignored"
	$(ECHO) "#     - one <scope>.lock per critical section, holding pid goals date"
	$(ECHO) "# CAWK_LOCK_WAIT (yes) : yes waits for the db lock held by another audit, no fails at once with cawk error"
	$(ECHO) "# CAWK_LOCK_TIMEOUT (3600) : seconds waited for the db lock before the cawk error exit 1"
	$(ECHO) "#     - 0 waits forever (never exit 1)"
	$(ECHO) "# CAWK_LOCK_POLL (1) : seconds between two polls of the db lock while waiting"
	$(ECHO) "# CAWK_RUN_OWNER (pid of the top gmake, exported) : owner of the run markers (.cawk-lock/run.<context>)"
	$(ECHO) "#     - shared by the sub-makes of an assessment, never set by hand"
	$(call cawk_help_sub,assessment and reporting options)
	$(ECHO) "# PSIRT_ONLY (no) : yes runs the psirt tests only"
	$(ECHO) "# STANDARD_ONLY (no) : yes runs the standard tests only, rejected with PSIRT_ONLY=yes"
	$(ECHO) "# JSON (no) : yes writes the json reports next to the text reports"
	$(ECHO) "# HTML (yes) : yes writes the standalone html report assessment.all.summary.html"
	$(ECHO) "# HYPERCUBE_INCONSISTENCY (yes) : yes reports the inconsistent rules of the acl_configconsistency tests"
	$(ECHO) "# HYPERCUBE_REDUNDANCY (no) : yes reports the redundant rules of the acl_configconsistency tests"
	$(ECHO) "# TIMELINE (yes) : yes writes the timeline csv reports"
	$(ECHO) "# DATA_SET (yes) : yes writes the file of the day in the data_set of an audit"
	$(ECHO) "#     - check_run audit= only, not with supplier="
	$(ECHO) "# DATA_SET_KEEP (180) : number of dates (files) kept per audit in the data_set, a number >= 1"
	$(ECHO) "# DEADBEEF (no), DEADBEEF_THRESHOLD_DAYS (30) : yes excludes the configurations not modified for more than N days"
	$(ECHO) "# BADFORMAT (no) : yes excludes the badformat configurations (first-level indentation violations)"
	$(ECHO) "# CRLF (yes) : yes excludes the crlf configurations (windows format)"
	$(ECHO) "# SECRETSCAN (yes) : yes censors the final csv reports (CENSOR_LEVEL) and removes the originals"
	$(ECHO) "#     - no leaves them as they are"
	$(ECHO) "# CENSOR_LEVEL (internal) : internal or external, the level of the censor macros applied by the censor_* targets"
	$(ECHO) "# TMP_ASSESSMENT_FILES (yes) : yes removes the intermediate assessment files after reporting"
	$(ECHO) "# CATALOG_BUILD (no) : DEPRECATED and ignored (a warning is printed)"
	$(ECHO) "#     - check_repo/check_run no longer rebuild the catalog, rebuild it with catalog_build,"
	$(ECHO) "#       catalog_build_repo or catalog_build_run, which run under the db lock"
	$(ECHO) "# COLLECT (no) : yes runs collect_run first in sync_run audit="
	$(ECHO) "# EMAIL_ZIPFILE_LARGE (no) : yes adds the audit, psirt and exception csv to the email export zip"
	$(ECHO) "# ARCHIVE_OLDER_DAYS (120) : the clean_archive_* targets remove the archives older than N days"
	$(ECHO) "#     - N >= 30, below it FORCE=yes is required"
	$(ECHO) "# ALL_ARCHIVE (no) : yes (with FORCE=yes) makes clean_archive_* remove every archive"
	$(ECHO) "# LOGO_HTML (docs/logo/cawk-icon.svg) : logo embedded in the html report"
	$(ECHO) "# CHECK_TRACK (no) : yes records each phase of check in checkdiff/track/trace (set by check_track)"
	$(call cawk_help_sub,tools and release)
	$(ECHO) "# CAWK_RELEASE : cawk version printed by version and the logo"
	$(ECHO) "# RM (rm), GMAKE (gmake), ECHO (echo), EGREP (grep -E) : commands used by the recipes"
	$(ECHO) "# MAKEFLAGS : silent, no builtin rules"
	$(ECHO) "# cawk_comma : a comma, for the make functions"
	$(ECHO) "# cawk_squote : a single quote, to pass a raw command-line value (a regex of check_confs) to the shell"
	$(ECHO) "# TODAY : date of the day (YYYY-MM-DD)"
	$(call cawk_help_sub,directories)
	$(ECHO) "# CONFS_PATH, COMMON_PATH, BACKUP_PATH, DATABASE_PATH, LOGS_PATH, REPORT_PATH, EXCEPTION_PATH : top-level dirs"
	$(ECHO) "# DATABASE_CIS_INFO : the generated db_info.txt"
	$(ECHO) "# DATABASE_EXCEPTION : the generated db_exception.txt"
	$(ECHO) "# DATABASE_SH_PATH, DATABASE_SH : database scripts directory and *.script.sh list"
	$(ECHO) "# UPDATE_CUSTOM_SCRIPT : your own script run by update_custom_run"
	$(ECHO) "#     - database/scripts/update_custom.script, built from update_custom.script.sh"
	$(ECHO) "# COLLECTORS_PATH : optional config collectors"
	$(ECHO) "# DATA_SET_PATH, DATA_SET_SCRIPT : data_set directory (run_<audit> inside) and the script that writes a date"
	$(ECHO) "# TESTS_PATH, TESTS_COMMON_PATH, TESTS_COMMON_TEMPLATE, TESTS_COMMON_SH, TESTS_SYSTEM, TESTS_TMP :"
	$(ECHO) "#     - tests and common sources, system and tmp directories"
	$(ECHO) "# TMPDIR : temporary files of every recipe, script and tool (tmp/work of the project, never /tmp)"
	$(ECHO) "# TRACK_PATH, TRACK_SCRIPTS : check_track trace directory and its scripts"
	$(ECHO) "# SHELL (internal) : set by check_track to the trace wrapper of TRACK_SCRIPTS, accepted on the command line"
	$(ECHO) "#     - never set it by hand"
	$(ECHO) "# RUN_DIRS, RUN_DIRS_FIND, EXC_DIRS_FIND : named audits found under tests/ and exceptions/"
	$(ECHO) "# cawk_audit_dirs : directories of a named audit (confs, exceptions, reports, archives, logs, data_set)"
	$(ECHO) "#     - created by create_audit, recreated by check_audit, removed by delete_audit"
	$(call cawk_help_sub,suppliers and generated test lists)
	$(ECHO) "# SUPPLIER_SCOPE, CHECK_SCOPE : suppliers handled, restricted by supplier="
	$(ECHO) "#     - data centers : arista-eos cisco-nxos"
	$(ECHO) "#     - operator/ISP : cisco-ios cisco-xr cisco-xe cisco-cedge cisco-viptela cisco-sdnios juniper-junos"
	$(ECHO) "#                      huawei-vrp nokia-sros 6wind-linux ekinops-oneos"
	$(ECHO) "#     - security     : fortinet-fortios paloalto-panos checkpoint-fwcli packetfilter-fwcli iptables-fwcli"
	$(ECHO) "# SUPPLIER_M4_REPO_FILES, SUPPLIER_TEMPLATE_REPO_FILES, SUPPLIER_M4_RUN_FILES, SUPPLIER_TEMPLATE_RUN_FILES :"
	$(ECHO) "#     - compiled standard tests"
	$(ECHO) "# SUPPLIER_M4_REPO_PSIRT_FILES, SUPPLIER_INCLUDEM4_REPO_PSIRT_FILES, SUPPLIER_TEMPLATE_REPO_PSIRT_FILES,"
	$(ECHO) "#   SUPPLIER_INCLUDE_REPO_PSIRT_FILES : compiled psirt tests (repo)"
	$(ECHO) "# SUPPLIER_M4_RUN_PSIRT_FILES, SUPPLIER_INCLUDEM4_RUN_PSIRT_FILES, SUPPLIER_TEMPLATE_RUN_PSIRT_FILES,"
	$(ECHO) "#   SUPPLIER_INCLUDE_RUN_PSIRT_FILES : compiled psirt tests (run)"
	$(call cawk_help_sub,helpers)
	$(ECHO) "# CAWK_IN_CHECK, CHECK_QUIET, ECHO_INFO : quiet info lines inside check when VERBOSE=no"
	$(ECHO) "# FIND_CONF_SELECT : find filter selecting the configuration files and symbolic links (-type f -o -type l)"
	$(ECHO) "# VIEW_FILTER : filter of view_* by supplier="
	$(ECHO) "# CSV_EXT, JSON_EXT : report extensions (.censored.* with SECRETSCAN=yes)"
	$(ECHO) "# CAWK_SECRETSCAN_GLOB : csv reports censored by SECRETSCAN=yes"
	$(ECHO) "# EMAIL_CSV_TIMELINE, EMAIL_ZIP_LARGE_NAMES : csv names added to the email zip"
	$(ECHO) "# ARCHIVE_CSV_NAME : csv names archived (timeline or not)"
	$(ECHO) "# DEPRECATED_FUNCTIONS : regex of the deprecated test functions"
	$(ECHO) "# NIST_REFERENCE_SRC, NIST_REFERENCE : NIST 800-53 reference shipped in common/database"
	$(ECHO) "#     - and its working copy in database/ (replaced when older)"
	$(ECHO) "# VALIDATE_PARALLEL : suites of validate/ run at the same time by check_validate (MAKE_J > 1)"
	$(ECHO) "#     - the others run in turn; VALIDATE_PAR_EXISTING keeps the ones that exist"
	$(ECHO) "# SPECIAL_COMMON_SRC, SPECIAL_COMMON : special functions shipped in common/database"
	$(ECHO) "#     - and the working copy of the user in database/common (older: saved in .orig, replaced)"
	$(ECHO) "# FLOW_ERR_NAMES : the flows writing their own .err in logs/<context> (sync_run, preaudit, collect, email, ...):"
	$(ECHO) "#     check_repo and check_run neither purge nor count them (common/eval_err_files.sh)"
	$(ECHO) "# PHASE_ERR_DIR (logs/phase_err_<CAWK_CONTEXT>) : per-context staging of the errors of the integrity,"
	$(ECHO) "#     compile, script, checkdiff, censor, catalog_dir, exceptions_dir and deprecated phases"
	$(ECHO) "#     - moved by check_repo/check_run to logs/<context>/<phase>.<name>.err (scanned with the other .err logs)"
	$(ECHO) "#     - the end of check_repo/check_run and of tests_repo/tests_run lists the error lines and their files"
	$(ECHO) "# TESTS_CHECK_LABEL : label of the final message of tests_check_nok"
	$(ECHO) "#     - default tests_check, integrity tests_check when run by check_integrity of an audit"
	$(ECHO) "# INTEGRITY_FATAL : no (default) = integrity errors (check_integrity, censor_*) shown as cawk error:"
	$(ECHO) "#     and the target goes on; yes = exit 1"
	$(ECHO) "# SUPPLIER_PREFIXES : supplier names without their -xxx suffix, searched in the test file names"
	$(ECHO) "#     - by check_deprecated_names"
	$(ECHO) "# DEPRECATED_FILES : old:new pairs of the files moved by a release, the old file must be removed"
	$(ECHO) "# HELP_SECTIONS, HELP_POS, HELP_WIDTH : help sections, the word given to help and the width of a help line"
	$(cawk_help_end)

# unknown target: suggest the known targets containing the word or a few typos away (a prerequisite file that exists never reaches this rule)
.DEFAULT:
	@similar=$$($(GMAKE) --no-print-directory -pRrq : 2>/dev/null | gawk -v t="$@" -f support/similar_target.awk) || { $(ECHO) "cawk error: unknown target <$@>, similar targets lookup failed (list the sections with: $(GMAKE) help) ----"; exit 1; }; \
	$(ECHO) "cawk error: unknown target <$@>$${similar:+, similar targets: $$similar} (list the sections with: $(GMAKE) help, search a word with: $(GMAKE) help topic=WORD) ----"; \
	exit 1
