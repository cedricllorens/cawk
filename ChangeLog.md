<p align="left"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo/cawk-lockup-dark.png">
  <img src="docs/logo/cawk-lockup-light.png" width="300" alt="cawk">
</picture></p>

# cawk Changelog

> **cawk is subject to an MIT open-source license**
> Please refer to the LICENSE file for further information
> **cawk is Copyright (C) 2024-2027 by Cedric Llorens**

## [v5.3.0] - January 2027

### Summary

- Add `DOCUMENTATION.html`, a pedagogical documentation of cawk, and revise `README.md` entirely
- Fix `check_validate` failing at random: `check_test_target` and `check_confs` taken out of `VALIDATE_PARALLEL` (shared context `repo`), check added to `validate/vars`
- Fix references to removed documents in `docker/Dockerfile` and `.github/ISSUE_TEMPLATE/bug_report.md`
- Add `DOCUMENTATION.html` to `docker/Dockerfile`
- Add persistent and non-persistent data and the version update of the Docker container in `DOCUMENTATION.html`
- Fix `validate/audits-10` failing on lock markers left by earlier failed commands
- Pre-audit script (`preaudit_run`) and `view_err_run` / `view_err_repo`
- Colored messages; errors and warnings of the audit flows kept in the `.err` files
- Context markers and exclusive operations; system files protected from a backup restore
- New tests for `cisco-xr`, `cisco-nxos`, `arista-eos`; fixed login authentication tests
- Renamed: `clean_archive_force` (`FORCE=yes`), `check_git`, start / done messages

### Makefile

- Fix `delete_audit` and `delete_audit_force` leaving `logs/phase_err_run_<audit>` in `Makefile.support.audit.mk`
- Fix `clean_tmp` leaving files in `tmp/` (`*.err`, `*.out`, directories) in `Makefile.support.clean.mk`, `check_validate` output moved to `tmp/work` in `Makefile.support.check.mk`, help, case in `validate/flow-locks`
- Fix temporary files written in `/tmp` (suites failing on a `noexec` `/tmp`): `TMPDIR` is `tmp/work` of the project by default, in `Makefile.support.vars.mk`, `validate/*/run.sh` (new `common/cawk_tmpdir.sh`) and `clean_tmp` (keeps `tmp/work`), check added to `validate/vars`, rule in CAWK_CODE_RULES.md
- Fix `validate/special-common` counting as a `cawk` message the gmake line naming a path under the cawk root
- Fix `validate/backup-restore` busybox cases splitting `SHELL=busybox sh` in two arguments
- Fix `exceptions_run` to check `audit=` first (`check_audit`) and print one `start` and one `done` line with `audit=`, add the same `start` line to `exceptions_repo`, and give `check_test*` one message `compiling <file> (removed, rebuilt from its source)` for the test and for its exceptions (`cawk_check_test_rebuilt`), in `Makefile.support.exceptions.mk`, `Makefile.support.tests.mk`, help, CLAUDE.md and `validate/check_test_target`
- Fix `check_test`, `check_test_repo` and `check_test_run` to remove and rebuild the compiled test and its compiled exceptions from their sources, apply the exceptions to the results and refuse while the context is assessed, in `Makefile.support.tests.mk` (new macro `cawk_exception_compile_file` in `Makefile.support.mk`), help, README, docs and `validate/check_test_target`
- Add the deprecated target `clean_archive_older` showing only a `cawk warning:` pointing to `clean_archive_force`, in `Makefile.support.clean.mk`, `help_cleanup` and `validate/archive-guard`
- Rename the target `clean_archive_older` into `clean_archive_force`, now requiring `FORCE=yes`, in `Makefile.support.clean.mk`, `Makefile.support.check.mk`, `help_cleanup`, CLAUDE.md, docs and `validate/archive-guard`
- Fix `clean_force` removing archives: only the `clean_archive_*` targets remove them, `check` calls `clean_archive_force`, in `Makefile.support.clean.mk`, `Makefile.support.check.mk`, help, docs and `validate/archive-guard`
- Add the green color of the `cawk ... start|done` lines on a terminal in `common/cawk_color.sh`, add the cases and the format scan in `validate/color`
- Rename the start / done messages to `cawk <target> [audit=X] start|done[: <detail>] ----` in the Makefiles, scripts of `common/`, `system/` and `checkdiff/scripts/` (text of the `check_debug` and `check_parallel_debug` logs changed)
- Fix `create_audit` failing while a test of `tests/repo` is being compiled (vanished compile temporary files) in the macro `cawk_dir_install` of `Makefile.support.mk`, add the cases in `validate/create-audit-race`
- Add the context markers of the flows in `Makefile.support.lock.mk` (`check_hold.*`, `cawk_flow_release`): sync, collect, tests, exceptions, `check_test*`, `email_send`, pre/post-audit, archive, censor and `delete_audit*` are refused while their context is in use, and the marker now holds the target that took it
- Fix `clean`, `clean_tmp`, `clean_force`, `clean_archive_force`, `clean_logs` and the cleans of one context removing files of a context in use, and `clean_backup`, `restore_refresh`, `update_custom_run` running beside another operation
- Fix `sync_psirt` and `catalog_nist_mappings` failing after `gmake clean` (missing prerequisites)
- Add the suite `validate/flow-locks` and the refused flow case in `validate/err-warning`
- Fix `validate/report-filename` failing on a fresh tree (`common/common.gawk` built before `common/report.gawk`)
- Fix `validate/audit-dirs` failing when run in parallel with `validate/sync-scope`, which now runs in turn (`VALIDATE_PARALLEL`)
- Fix `validate/lock` failing when run in parallel with `validate/sync-scope` (the `check_database` case no longer depends on the content of the shared databases)
- Fix `check_validate` running `exceptions-guard` in parallel (it removes an exceptions file that `exceptions_build` of the other suites reads): removed from `VALIDATE_PARALLEL` in `Makefile.support.vars.mk`
- Rename the target `gitcheck` into `check_git` (`support/Makefile.support.git.mk`, `help_git`, `system/cawk_check_system`, CLAUDE.md, README.md, docs)
- Fix `gitcheck_orthogonality` refusing the removal of the target of a failed compilation: add the macro `cawk_drop_target` in `Makefile.support.mk`, the only exception of `support/gitcheck_rm_target.awk`, fix the truncated error message and the false positive on `%SED_ROOT_PATH%` (substituted by the `%.gawk` rule) in `Makefile.support.git.mk`
- Add the exclusive operations in `Makefile.support.lock.mk` (`check_begin_exclusive`, `check_not_exclusive`, macros `cawk_excl_begin`, `cawk_excl_end`, `cawk_excl_check`, marker `.cawk-lock/exclusive`): `backup_run`, `backup_run_audit`, `restore_run`, `restore_run_audit` and `migrate` are refused while an audit is assessed or a db lock is held, and `check_run`, `create_audit`, `delete_audit`, `sync_run`, `collect_run`, `email_send` and every db write are refused while they run
- Fix `create_audit` (`Makefile.support.audit.mk`) to run under one db lock section with the run marker `run.run_<audit>`, the existence check inside the lock, and every directory copied in a `.new.` sibling renamed at the end (macro `cawk_dir_install`, `tests/run_<audit>` last): a partial audit is never visible, two creations of the same name no longer nest `repo/`
- Fix `catalog_fill_*` and `exceptions_fill_*` (`Makefile.support.catalog.mk`, `Makefile.support.exceptions.mk`, macro `cawk_fill_files`) to stop with a `cawk error:` on a failed `find` or builder, so `cawk_db_refresh` keeps the previous database instead of writing a partial one
- Add the parallel run of the suites of `VALIDATE_PARALLEL` by `check_validate` bounded by `MAKE_J` (`check_validate_suite.%`, macro `cawk_validate_suite`, `MAKE_J=1` unchanged) in `Makefile.support.check.mk`, and `VALIDATE_PARALLEL`, `VALIDATE_PAR_EXISTING` in `Makefile.support.vars.mk` and `help vars`
- Add `restore_refresh` (`Makefile.support.backup.mk`), the last step of `restore_run` and `restore_run_audit`: updates `$(NIST_REFERENCE)`, `$(SPECIAL_COMMON)`, the include of the censor core, rebuilds `database/censor/censor_regex`, then runs `check_special_common` and `check_deprecated_files`
- Rename the shipped special functions reference to `common/database/common/special_common.gawk.template` (`SPECIAL_COMMON_SRC` in `Makefile.support.vars.mk`)
- Add `check_special_common` to `check_integrity`: a `database/common/special_common.gawk.template` missing, empty or without a `<name>_special` function called by `common/common.gawk.template` (old backup restored) shows `cawk error:` without exit 1 (`INTEGRITY_FATAL`) in `Makefile.support.deprecated.mk`
- Add the rule `$(SPECIAL_COMMON)` (created when missing, older saved once as `.orig` then replaced with a `cawk warning:`, nothing overwritten while the `.orig` exists, a previous shipped version too, a newer file never touched) and the macro `cawk_special_install` in `Makefile.support.deprecated.mk`, prerequisite of `tests_target_common`, `check_special_common` and `check_integrity`
- Add `rm <file>.orig && gmake clean` as the action at the end of the `cawk warning:` of `$(SPECIAL_COMMON)` and of the `cawk error:` of `check_censor_core` in `support/Makefile.support.deprecated.mk`
- Fix `$(NIST_REFERENCE)` (`Makefile.support.catalog.mk`) to save the working copy of `db_nist800-53.txt` once as `.orig` with a `cawk warning:` before replacing it, like `$(SPECIAL_COMMON)`
- Add `check_orig` in `Makefile.support.deprecated.mk` (prerequisite of `check_integrity`): a `cawk warning:` at every run while the `.orig` of `db_nist800-53.txt` or `special_common.gawk.template` exists
- Fix `check_censor_core` (`Makefile.support.deprecated.mk`) to warn (`cawk warning:`) at the replacement of the censor file and at every run while its `.orig` exists, the error is kept for a file without include while a `.orig` exists
- Fix `$(SPECIAL_COMMON)` (`Makefile.support.deprecated.mk`) to save every different older copy as `.orig` with a `cawk warning:`, a previous shipped version included, and remove `SPECIAL_COMMON_KNOWN` from `Makefile.support.vars.mk` and `help vars`
- Fix `check_repo`, `check_run` and `check_run audit=` (`Makefile.support.check.scope.mk`) to purge only the `.err` of the assessment (`clean_logs_check_repo`, `clean_logs_check_run` in `Makefile.support.clean.mk`) and to count only those in the recap and the end summary, the `.err` of the flows are kept until their own next run
- Fix `tests_run_copy` (`Makefile.support.tests.mk`) and `exceptions_run_copy` (`Makefile.support.exceptions.mk`) to write their `cawk error:` in `logs/run_<audit>/tests_copy.<audit>.err` and `exceptions_copy.<audit>.err`, no longer swallow a failed `cp`, and print the error summary; add the macros `cawk_copy_errfile` and `cawk_copy_files` in `Makefile.support.mk`
- Fix the data_set step of `check_run audit=` (`Makefile.support.mk`, macro `cawk_data_set`) to write its `cawk error:` in `check.<audit>.err` with the error summary before the exit, and `common/data_set.script.sh` to exit 1 when the data_set file cannot be written (the run went on and printed `done`)
- Fix `exceptions_repo` and `exceptions_run` (`Makefile.support.exceptions.mk`) to write their `failed (see ...)` line in `exceptions.<context>.err` and print the error summary
- Fix the `report.gawk failed` and `parallel PSIRT ... failed` lines of `check_repo` and `check_run` (`Makefile.support.check.scope.mk`) to be written in `check.<tag>.err`
- Fix `backup_run`, `backup_run_audit`, `restore_run`, `restore_run_audit` (`Makefile.support.backup.mk`) to write their messages in `logs/run_<audit>/backup.<audit>.err` and `restore.<audit>.err` (`logs/backup.all.err`, `logs/restore.all.err`), print the error summary, and move the stderr of `tar` to `backup_tool.<audit>.err` and `restore_tool.<audit>.err`
- Fix `restore_refresh` (`Makefile.support.backup.mk`) to copy the warnings of its steps into the `.err` of the restore; add the macros `cawk_restore_msg` and `cawk_restore_collect` in `Makefile.support.mk`
- Fix `view_err_run` (`Makefile.support.view.mk`) to read `logs/backup.all.err` and `logs/restore.all.err` and `common/view_err.sh` to ignore the `*_tool` files
- Add `FLOW_ERR_NAMES` in `Makefile.support.vars.mk` and `help vars`, and `common/eval_err_files.sh`
- Add `view_err_repo` and `view_err_run` (`audit=` optional) in `support/Makefile.support.view.mk`: summary then lines of `logs/<context>/*.err` and `logs/phase_err_<context>/*.err`, read only, `VERBOSE=no` the summary only
- Add `common/view_err.sh` (run by `view_err_repo` and `view_err_run`, counting by `common/err_summary.sh`)
- Add `SPECIAL_COMMON_SRC` and `SPECIAL_COMMON` in `Makefile.support.vars.mk` and `help vars`
- Fix the `touch` of `cawk_clean_touch_sources` (`Makefile.support.mk`) to leave `SPECIAL_COMMON_SRC` alone like `NIST_REFERENCE_SRC`
- Add the parallel compilation of the tests (`tests_compile_repo`, `tests_compile_run`, macro `cawk_tests_compile_par`) bounded by `MAKE_J` in `Makefile.support.tests.mk` and `Makefile.support.mk`
- Fix the default of `MAKE_J` (half the CPU count, rounded down, at least 1) in `Makefile.support.vars.mk`, `help vars`, `docs/CAWK_OPTIONS.md` and `README.md`
- Fix the false `cawk warning:` of `cawk_catalog_stale` after `clean` / `clean_force` (the `touch` of the sources made the catalogs look older): the new macro `cawk_clean_touch_sources` keeps a catalog up to date after the touch, a stale one stays stale, in `Makefile.support.mk` and `Makefile.support.clean.mk`
- Fix the stale catalog warning of `cawk_catalog_stale` shown twice by `check_repo` and `check_run`: staged without display by the new `cawk_phase_warn_staged`, shown once by `cawk_check_errors_scan` in `Makefile.support.mk`
- Add the frame `cawk scan of the .err files of <dir> ----` / `cawk scan of the .err files end ----` around the lines of `cawk_check_errors_scan` in `Makefile.support.mk`
- Fix `sync_run` stopping at the `@include` of `cawk_color.gawk.template` (not found from `confs/run_<audit>`), `%SED_ROOT_PATH%` in `Makefile.support.mk`, `common/.cawk_root` stamp in `Makefile.support.sync.mk`
- Fix `check_validate` to exit 1 at the first failing suite and print the last lines of its output in `Makefile.support.check.mk`
- Add the color of the `cawk error:` (red) and `cawk warning:` (orange) lines on a terminal only, never in a file, a pipe or `$(...)`, no variable (`NO_COLOR`, `TERM=dumb` honored) in `Makefile.support.vars.mk`
- Add the color of the `cawk err summary` and `cawk err file` lines on a terminal only (red when they count an error, orange when they count only warnings) with `cawk_echo_level` in `common/cawk_color.sh` and `common/err_summary.sh`
- Add `common/cawk_echo.sh` and `common/cawk_color.sh` (`cawk_echo`, `cawk_cat`), run by `ECHO` when gmake runs on a terminal
- Add `common/cawk_color.gawk.template` (`cawk_paint`), included by `censor`, `report_html`, `sync_cawk_conf`, `gen_cawk_makefile`, `check_confs_report` and `check_test`
- Fix the messages written with a raw `echo` in `Makefile.support.supplier.mk` and `Makefile.support.mk` (`$(ECHO)`), and the db views in `Makefile.support.database.mk` (`cawk_paint`)
- Add `cawk_echo`, `cawk_cat` and `cawk_paint` to `check_database`, `data_set`, `audit_status`, `cawk_check_system`, `explain_diff`, `analyze_diff`, `diff_reports`, the collectors, `database_*.script.sh` and `roles/cawk_perm`
- Fix a `%.gawk` compile failure hidden by the final `chmod` (a stale `.gawk` kept silently): the failure is now an error line in `compile.err`, the target is removed, exit status 0, in `Makefile.support.mk`
- Add the post-compile check `gawk --lint -o/dev/null` (syntax error, function called but never defined) to the `%.gawk` rules in `Makefile.support.mk`
- Fix the `sed ... || true` of the `%.gawk` rules ignoring a partial `sed` output in `Makefile.support.mk`
- Add the phases `script`, `checkdiff` and `censor` (`script.err`, `checkdiff.err`, `censor.err`) for the `%.script`, `checkdiff/scripts/%` and `%: %.m4` rules, exit status 0 except the censor rule in `Makefile.support.mk`
- Add the macros `cawk_phase_err_once`, `cawk_compile_install`, `cawk_err_summary`, `cawk_err_reset_standalone` and `cawk_err_summary_standalone` in `Makefile.support.mk`
- Add the end-of-procedure summary of the error lines and of their files (`cawk err summary`, `cawk err file`) to `cawk_check_recap`, `tests_repo`, `tests_run`, `tests_common`, `database_target_sh` and `check_test*`, `check_confs`
- Add the line `cawk err path` (directory of the `.err` files of the context) and the count of `cawk execution err` over every `.err` of `logs/<context>`, subdirectories included, in `cawk_check_recap`, `cawk_check_errors_scan` in `Makefile.support.mk`
- Add `tests_reset_standalone` (staging of the errors emptied when a compiling target runs alone) in `Makefile.support.tests.mk`
- Fix the staging context of `tests_repo` and `check_test_repo` run alone (they wrote in `phase_err_run`) in `Makefile.support.vars.mk`
- Fix `check_test` and `check_confs` running a test that was not installed after a compile check failure (`cawk warning:` and nothing tested) in `Makefile.support.tests.mk`
- Fix the `.gawk.include.m4` compile rule ignoring an m4 or sed failure while a previous `.gawk.include.gen` exists in `Makefile.support.mk`
- Fix the results of a supplier silently dropped when its `exceptions.<supplier>` is missing or holds an invalid regex (`cawk error:` and exit 1, empty file filters nothing) in `Makefile.support.check.scope.mk`
- Add the `cawk_chk_exceptions_split` macro in `Makefile.support.check.scope.mk`
- Fix `report.gawk` reading the kind of file from its directory (audit named `crlf`, `exception`, `deadbeef`, `badformat` or `db_info` gave an empty summary) in `common/report.gawk.template`
- Rename the usage and fix the header of `common/deadbeef_cawk_conf.script.sh`
- Remove the unused `cawk_report_scope_local` macro from `Makefile.support.mk`
- Fix `check_audit` refusing an empty `audit=` and an audit not listed by `list_audit` in `Makefile.support.audit.mk`
- Add `cawk_audit_dirs`, the one list of the directories of a named audit, in `Makefile.support.vars.mk`
- Add the recreation of the missing directories of an audit to `check_audit` in `Makefile.support.audit.mk`
- Fix `create_audit` and `delete_audit` using `cawk_audit_dirs` and `tests/run_<audit>` as the audit key in `Makefile.support.audit.mk`
- Add the repair of every audit to `status` without `audit=` in `Makefile.support.audit.mk`
- Add `preaudit_run`, `preaudit_run_audit` in `Makefile.support.preaudit.mk`
- Add `database_preaudit_(add,update,del)`, `database_view_preaudit` and `db_preaudit.txt` in `database_view` in `Makefile.support.database.mk`
- Add the `cawk_db_auditlist`, `cawk_audit_script_run` and `cawk_audit_script_run_all` macros in `Makefile.support.mk`
- Fix `postaudit_run` removing the compiled tests of every context (`clean` prerequisite) in `Makefile.support.postaudit.mk`
- Fix `postaudit_run` and `postaudit_run_audit` running for an unknown audit (`check_audit`) in `Makefile.support.postaudit.mk`
- Fix `database_postaudit_update` and `database_postaudit_del` exiting 0 on an error in `Makefile.support.database.mk`
- Add the `db_preaudit.txt` entry to `create_audit` and `delete_audit` in `Makefile.support.audit.mk`
- Add the `db_preaudit.txt` phase to `check` in `Makefile.support.check.mk`
- Add the `preaudit` help section and fix the `postaudit` help (missing script is an error) in `Makefile.support.help.mk`
- Add the `db_<pre|post>audit.txt` membership check to `preaudit_run` and `postaudit_run` (`cawk warning:` and script skipped for an audit not listed) in `Makefile.support.mk`
- Fix the `.gawk` of a `.gawk.template` or `.gawk.m4` not rebuilt after a change of `support/tests.sed` or `m4/cawk.m4` in `Makefile.support.mk`
- Fix `check_test`, `check_test_repo` and `check_test_run` running a stale `.gawk` older than its source in `Makefile.support.tests.mk`
- Fix `check_confs` ignoring `support/tests.sed` and `m4/cawk.m4` when it compiles the tests in `Makefile.support.tests.mk`
- Fix a `*.script` not copied again from a changed `*.script.sh` with an older date in `Makefile.support.mk`
- Add the `cawk warning:` on `db_info.txt` or `db_exception.txt` older than a source of the context to `check_repo` and `check_run` in `Makefile.support.check.scope.mk`
- Add the `preaudit` and `postaudit` lines to the recap of `check_run audit=` in `Makefile.support.mk`
- Add the `preaudit` and `postaudit` lines to `status` in `support/audit_status.sh`
- Add the rebuild and the preaudit / postaudit lines to the `tests`, `assessment`, `preaudit` and `postaudit` help in `Makefile.support.help.mk`
- Fix the generated parallel makefile using `sort | uniq` instead of `sort -u` in `common/gen_cawk_makefile.gawk.template` and `common/gen_cawk_makefile.psirt.gawk.template`
- Add the golden rule "errors and warnings in the .err": a line starting with `cawk warning:` is a warning, any other non empty line an error, counted apart by `common/err_summary.sh` (`cawk_err_summary`, `cawk_err_count`) in `Makefile.support.mk`
- Add the macros `cawk_log_msg`, `cawk_log_fail`, `cawk_phase_warn`, `cawk_sync_log`, `cawk_sync_fail` and `cawk_sync_end` in `Makefile.support.mk`
- Add `common/err_summary.sh` (summary and `--count` of the `.err` files)
- Add the warning part to the `cawk err summary` line (`N error line(s), M warning line(s) in K file(s)`, `cawk err file` with `(E error, W warning)`) in `Makefile.support.mk`
- Add the line `cawk execution warn` to the recap of `check_repo` and `check_run`, `cawk execution err` counts the errors only, in `Makefile.support.mk`
- Fix `cawk_check_errors_scan` showing a warning line as `cawk error: cawk warning:` in `Makefile.support.mk`
- Add `logs/<context>/check.<tag>.err` to `check_repo`, `check_run` and `check_run audit=`: stale catalog, deprecated `CATALOG_BUILD`, directory recreated by `check_audit`, files detected by the deadbeef, badformat and crlf filters, fatal errors of the exceptions filter, of the recap and of the archive in `Makefile.support.mk`, `Makefile.support.check.scope.mk`, `Makefile.support.supplier.mk`, `Makefile.support.audit.mk` and `Makefile.support.archive.mk`
- Add `logs/run_<audit>/sync_run.<audit>.err` to `sync_run` (every `cawk error:` and `cawk warning:` of the target, reset at each run), the `cawk err summary` before `done` and before every `exit 1`, and a total at the end of `sync_run_audit`, in `Makefile.support.sync.mk`
- Fix `sync_run` stopping on a warning written to `sync_cawk_conf.<audit>.err`: only the error lines stop it, in `Makefile.support.sync.mk`
- Add `logs/run_<audit>/<flow>.<audit>.err` to `preaudit_run`, `postaudit_run`, `collect_run`, `sync_psirt`, `sync_teststoconfs_run`, `sync_exceptionstoconfs_run` and `email_send` (every `cawk error:` and `cawk warning:` of the flow with the stderr of its script, reset at each run) and the `cawk err summary` before `done` and before every `exit 1`, in `Makefile.support.mk`, `Makefile.support.collect.mk`, `Makefile.support.sync.mk` and `Makefile.support.email.mk`
- Add the macros `cawk_flow_log`, `cawk_flow_end`, `cawk_flow_fail` and `cawk_flow_total` in `Makefile.support.mk`, `sync_run` uses them through `cawk_sync_*`
- Add the total summary of every audit to `preaudit_run_audit`, `postaudit_run_audit`, `collect_run_audit`, `sync_teststoconfs_run_audit`, `sync_exceptionstoconfs_run_audit` and `email_send_audit`
- Add `collect_tool.<audit>.err` (stderr of the collector, summed up only when the collector fails) and keep `collect.<audit>.err` for the messages of `collect_run`
- Fix `sync_teststoconfs_run` and `sync_exceptionstoconfs_run` printing `renamed` after a failed `mv` hidden by `|| true`: the failure is a `cawk error:` in the log, in `Makefile.support.sync.mk`
- Fix `preaudit_run` and `postaudit_run` writing no log for a skipped audit: the `cawk warning:` is written to `preaudit.<audit>.err` / `postaudit.<audit>.err`
- Fix `email.<audit>.err` growing at each `email_send`: the file is reset at the start of the send
- Add `delete_audit_force` (`Makefile.support.audit.mk`): same guards as `delete_audit` (`FORCE=yes`, audit name charset, reserved names `repo` and `run`, run marker of a context being assessed) but no existence check, for a broken audit left by an interrupted run (`clean` never removes the `run_<audit>` directories, so a partial audit blocks `create_audit` with "already exists" while `delete_audit` refuses it); removes what exists under the `db` lock with a `cawk warning:` when the audit is incomplete or absent, tested by `validate/audit-dirs`
- Take the `db` lock in read around `check_database` (`Makefile.support.check.mk`): the check cross-references the databases against the filesystem (`tests/run_<audit>` of the audit fields, scope files of `db_sync.txt`), which `create_audit`/`delete_audit`/`database_*` change under the same lock — without it, a suite running in parallel (`check_validate` with `MAKE_J` > 1) could read a half-deleted audit and fail on `... is not an audit context` / `scope file ... does not exist`
- Merge the `db` lock sections of `delete_audit` and `delete_audit_force` into one (`Makefile.support.audit.mk`): directories, scope files, `db_*.txt` lines, `catalog_build_audit` and `exceptions_build` now change in one critical section (the sub-makes skip their own acquire, `CAWK_LOCK_HELD=db`), so a lock-respecting reader never sees an intermediate state; tested by `validate/lock` and `validate/audit-dirs`

### Tests
- Add `validate/backup-restore` (backup and restore flows: `.err`, `*_tool` files, `.orig` warning of `restore_refresh`, `view_err_run`) and its README, listed in `validate/README.md` and `CLAUDE.md`
- Add to `validate/err-warning` the cases of `view_err_repo` and `view_err_run` (summary, lines, `VERBOSE=no`, read only, unknown audit, `busybox sh`)

- Add the suites `validate/exclusive` and `validate/create-audit-race` (the first in `VALIDATE_PARALLEL`)
- Add the `restore_refresh` cases to `validate/special-common` (old tree in a temporary `DATABASE_PATH`, `restore_run*` calling it, `SHELL=busybox sh`)
- Add the suite `validate/special-common` (rule `$(SPECIAL_COMMON)`: created, `.orig`, warning, previous shipped version saved as `.orig`, newer file, `SHELL=busybox sh`) and the special_common cases of `validate/integrity`
- Add the cases of the parallel compilation of `tests_run` (`MAKE_J`, broken sources, `gmake -j`, busybox sh) to `validate/rebuild`
- Add the cases of `cawk_clean_touch_sources` (fresh, stale and missing catalogs, `/bin/sh` and busybox sh) to `validate/generated-db`
- Add the suite `validate/color`
- Fix `validate/sync-detect` running the sync gawk from a temporary directory without `common/` (symbolic link in the working directory)
- Add the suites `validate/compile-fail`, `validate/exceptions-guard` and `validate/report-filename`
- Rewrite `validate/compile-fail/run.sh`: exit status 0, one line in the `.err` of the phase (also at the second run), target removed, contexts repo, run and audit, `%.script`, `checkdiff/scripts/%`, partial `sed`, gawk syntax error, mistyped m4 macro, censor rule still stopping
- Add the error summary cases of a broken test to `validate/recap/run.sh`
- Fix the not compliant case of `validate/integrity/run.sh` (a compile error no longer stops the run, the case uses a test that compiles and is not compliant)
- Add the empty `audit=`, regex and prefix cases of `check_audit` to `validate/messages/run.sh`
- Add the suite `validate/audit-dirs`
- Add the suite `validate/audit-scripts`
- Fix the `database_view` format count in `validate/collect/run.sh`
- Add `db_preaudit.txt` to the compared databases of `validate/audits-10/run.sh`
- Add the suite `validate/rebuild`
- Add the preaudit and postaudit lines of the recap and of `status` to `validate/recap/run.sh`
- Fix the rebuild count of `validate/generated-db/run.sh` counting the `cawk warning:` lines
- Fix line aux and vty exemption (`aaa new-model`, `username` with a secret, `aaa authentication login default` local without none, `login local`) in `lineaux_loginauth_set.cisco-ios`, `lineaux_loginauth_set.cisco-xe`, `linevty_loginauth_set.cisco-ios`, `linevty_loginauth_set.cisco-xe`, `linevty_loginauth_set.cisco-cedge`
- Add `line_loginauth_set.cisco-xr`
- Add `global_controlplaneacl_set.arista-eos`, `aaa_lockout_set.arista-eos`
- Add `global_loginblockfor_set.cisco-nxos`, `lineconsole_exectimeout00_notset.cisco-nxos`, `feature_lldp_notset.cisco-nxos`, `int_bpduguarddisable_notset.cisco-nxos`
- Add the control-plane ACL and lockout cases to `confs.arista-eos/conf_0` and `conf_noheader`
- Add the login block-for, console exec-timeout and bpduguard cases to `confs.cisco-nxos/conf_7k_legacy`, `conf_9k_106` and `conf_insecure`
- Add the suite `validate/loginauth`
- Add `sync_log` to `sync_cawk_conf.gawk.template` (`empty directory` and `soft link not built` also written to `CAWK_SYNC_LOG`)
- Add the suite `validate/err-warning` (summary and `--count` with sh and busybox sh, `sync_log`, `sync_run`, `check_run audit=`, fatal error with summary)
- Fix `validate/recap` for the stale catalog warning counted apart from the error line in the summary
- Add to `validate/err-warning` the flows `preaudit_run`, `postaudit_run`, `collect_run`, `sync_psirt`, `email_send` and `sync_teststoconfs_run`
- Fix `validate/audit-scripts` for the warning written to the log of a skipped audit

### Docs

- Add the pages "What cawk checks" and "Check your machine" to `DOCUMENTATION.html`
- Add the details of backup, restore and migrate to the page "Back up and update" of `DOCUMENTATION.html` and to `README.md`
- Add the crontab line, the missing commands and messages, and the JSON and timeline formats to `DOCUMENTATION.html`
- Add "What cawk checks" and `check_confs` to `README.md`
- Fix the copyright years and the recap of the page "Run the tests" of `DOCUMENTATION.html`
- Fix the diagrams "How cawk works", "Every day", "Email and scripts" and the folder tree, add phone versions, in `DOCUMENTATION.html` and `docs/images/readme/every-day-*.svg`
- Add `DOCUMENTATION.html` to the rule "Docs" of `docs/CAWK_CODE_RULES.md`
- Fix the order of `postaudit_run` before `email_send` in the "Run it every day" and "Email and scripts" diagrams and scripts of `README.md`, `DOCUMENTATION.html` and `docs/images/readme/every-day-*.svg`
- Add the collect and align steps and `db_info.txt` to the "Run it every day" diagrams and script of `README.md`
- Add the diagrams of "Report files", "Email and scripts" and "Run it every day" (`docs/images/readme/every-day-*.svg`), and the files and folders read in "Every day", "How cawk works" and "Add your files", to `DOCUMENTATION.html` and `README.md`
- Add the `db_*.txt` settings files to the diagram of the page "Every day" of `DOCUMENTATION.html`
- Fix the demo number of high errors and add the vulnerability tests to "Tests per supplier" in `DOCUMENTATION.html`
- Add the report files with `SECRETSCAN=yes` and `SECRETSCAN=no` to the page "Report files" of `DOCUMENTATION.html`
- Add the pre-audit and post-audit scripts and their databases to `README.md`, `DOCUMENTATION.html`, `CLAUDE.md`, `docs/CAWK_DATABASE_FORMAT.md` and `docs/CAWK_TROUBLESHOOTING.md`
- Add the demo configurations written by AI with each test to `README.md`, `DOCUMENTATION.html`, `AGENTS.md`, `docs/CAWK_WRITING_TESTS.md` and `docs/images/readme/ai-test-*.svg`
- Add `DOCUMENTATION.html`, a step by step documentation of cawk for new users, in the root directory
- Fix `README.md` by rewriting it entirely: shorter presentation of cawk, details moved to `DOCUMENTATION.html`
- Rename and move the AI section of `README.md` to the top with an animation (`docs/images/readme/ai-test-*.svg`), copyright 2024-2027
- Add the old logos `docs/logo/logo-cawk*` to `DEPRECATED_FILES` in `Makefile.support.vars.mk`
- Fix the dead logo of `LICENSE` and remove the unreferenced images of `docs/images` and `docs/logo`
- Add the 5.3.0 changes to `DOCUMENTATION.html` and `gmake view_err_run` to `README.md`
- Rename the logo to `docs/logo/cawk-lockup-*.png` in the headers of `ChangeLog.md` and `docs/`, `LOGO_HTML` to `docs/logo/cawk-icon.svg`
- Fix the links to `QUICK.md` and `docs/README.md` in the help, `CLAUDE.md` and `docs/`
- Add the rule "Deprecated target" (warning, new target named, nothing done, exit 0) to `docs/CAWK_CODE_RULES.md`
- Change the copyright year to 2024-2027 in the headers of `Makefile`, `support/`, `checkdiff/track/scripts/`, `validate/censor` and the documents (not `LICENSE`)
- Add `VALIDATE_PARALLEL` and the rule for a parallel suite to `docs/CAWK_CODE_RULES.md`, `CLAUDE.md`, `docs/CAWK_OPTIONS.md` and `validate/README.md`
- Add `restore_refresh` and the hierarchy `common/database/<path>` = reference of `database/<path>` to `docs/CAWK_CODE_RULES.md`, `CLAUDE.md` and `README.md` (migrate)
- Add the golden rule `no system function exposed to a backup restore` and the rule `Special functions` to `docs/CAWK_CODE_RULES.md`, the `special function` word to `docs/CAWK_GLOSSARY.md`, the two special_common lines to `docs/CAWK_TROUBLESHOOTING.md` and the `CAWK_SYSNAME` section of `README.md`
- Add the color of the messages (automatic, no variable) to `README.md`, `CLAUDE.md`, `docs/CAWK_GLOSSARY.md`, `docs/CAWK_TROUBLESHOOTING.md`, `validate/README.md`
- Add the golden rule colors (red `cawk error:`, orange `cawk warning:`, terminal only, through the emitters `$(ECHO)`, `cawk_echo`, `cawk_paint`, `validate/color`) to `docs/CAWK_CODE_RULES.md`, the rule Messages points to it
- Add the rule Modular, for processing by AI (every code addition is split in single-purpose units) to `docs/CAWK_CODE_RULES.md`
- Add the golden rule GNU/Linux and Alpine (Alpine target = packages of `docker/Dockerfile`) to `docs/CAWK_CODE_RULES.md`
- Add the golden rule iso-identical (no change of file name or format, byte-identical files before and after a technical change) to `docs/CAWK_CODE_RULES.md`
- Add the three `cawk error:` messages of the exceptions filter and of the compile rules to `docs/CAWK_TROUBLESHOOTING.md`
- Add the rule Audit directories to `docs/CAWK_CODE_RULES.md`
- Add the preaudit commands, workflow step and database to `README.md`, `CLAUDE.md`, `docs/CAWK_DATABASE_FORMAT.md`, `docs/CAWK_GLOSSARY.md`, `docs/CAWK_TROUBLESHOOTING.md`
- Add the [pre] and [post] steps to the big picture diagram and the file tree of `README.md`
- Add the optional pre and post-audit scripts to `QUICK.md` and a line to `docs/README.md`
- Add the rebuild of the tests and scripts, the catalog warning and the preaudit / postaudit recap lines to `README.md`, `CLAUDE.md`, `docs/CAWK_TROUBLESHOOTING.md`, `validate/README.md`
- Fix the dead `audits/` links of `docs/README.md` (section removed)
- Rename the `Test Metadata Tags Reference` section of `README.md` to section 11 of `docs/CAWK_WRITING_TESTS.md`
- Fix the `cawk Makefile` file table and the `Contributing to cawk` section of `README.md` duplicating `CLAUDE.md` and `CONTRIBUTING.md` (replaced by a link)
- Fix the references line of `AGENTS.md` duplicated from `CLAUDE.md`
- Add the golden rule "errors and warnings in the .err" to `CAWK_CODE_RULES.md`, the glossary entry `error summary`, the macros and `validate/err-warning` to `CLAUDE.md`, `validate/README.md`, `README.md` and `docs/CAWK_TROUBLESHOOTING.md`
- Add the isolated-validation rule of `gmake check`, `gmake check_validate` and `gmake check_git` (they only validate a new cawk package version in an isolated environment, never in production) to `support/Makefile.support.help.mk`, `support/Makefile.support.check.mk`, `support/Makefile.support.git.mk`, `CLAUDE.md`, `README.md`, `docs/CAWK_GLOSSARY.md`, `docs/CAWK_CODE_RULES.md`, `docs/CAWK_OPTIONS.md`, `docs/CAWK_TROUBLESHOOTING.md`, `docs/CAWK_WRITING_TESTS.md`, `validate/README.md`, `checkdiff/README.md`, `CONTRIBUTING.md`

### Database

- Add `database/db_preaudit.txt` and the user script `database/scripts/database_preaudit.script.sh`
- Add `db_preaudit.txt` to `check_database` in `common/check_database.script.sh`
- Fix the comment of `database/scripts/database_postaudit.script.sh`


## [v5.2.0] - December 2026

### Summary

- Two data center suppliers: `arista-eos` (21 tests) and `cisco-nxos` (26 tests), with psirt templates and reference confs; 18 suppliers grouped in three domains (data centers, operator / ISP, security)
- `check_confs confs=`: every standard test on confs taken anywhere (file, directory or regex), supplier detected like the sync, report on the screen or csv with `out=`
- `check_test`, `check_test_repo`, `check_test_run`: one test run on every conf of one supplier
- `detect_conf in=`: supplier detected for one conf and its evidence; stronger sync detection (two regexes, CRLF confs, `set` and XML formats, same conf name in two paths)
- Parallel audits: `db` lock, atomic rebuild of the central databases, run markers refusing a second assessment, a delete or a clean of an audit in progress, `tmp/` cleaned per context
- `SECRETSCAN=yes` by default: the final csv reports are censored; `censor_stdout in=<dir>`
- `gmake system` and the silent `check_system` prerequisite of `check_repo` / `check_run`
- `check`, `check_parallel` and `check_track` no longer need `FORCE=yes`; `check_parallel` added to the CI
- Help reorganized (framed sections, `cleanup` and `locks` sections, `HELP_WIDTH`)
- New `validate/` suites (`sync-detect`, `check_confs`, `check_test`, `secretscan`, `lock`, `audits-10`...) each with a `README.md`
- New docs: index `docs/README.md`, test writing tutorial, glossary, troubleshooting, development platforms

### Makefile

- Add the pinning of the versioned make targets to `check` (`cawk error:` when `database/db_nist800-53.txt` differs from `common/database/`, `touch` of the NIST copy and of `database/censor/censor_regex.m4`) in `Makefile.support.check.mk`
- Add `check_confs confs=PATH_FILE_OR_DIR_OR_REGEX [supplier=] [tests=run|audit=] [out=]` (every standard test on confs taken anywhere, `confs=` mandatory) and `check_confs_args` in `Makefile.support.tests.mk`, `confs` and `tests` in `CMDLINE_PARAMS` and `cawk_squote` in `Makefile.support.vars.mk`, the `help checks`, `help tests` and `help vars` lines in `Makefile.support.help.mk`
- Add the `confs=` and `tests=` completion in `support/cawk-completion.bash`
- Add the help layout (section framed by `=` rules, `-- title` subsections, `#     - ` continuation lines, every line at most `HELP_WIDTH` wide) with the macros `cawk_help_title`, `cawk_help_sub`, `cawk_help_end` in `Makefile.support.help.mk` and `Makefile.support.lock.mk`
- Add the help section `cleanup` (clean, archive, logs, backups, `.orig`, moved from `main`) and `HELP_WIDTH` in `Makefile.support.vars.mk` and `Makefile.support.help.mk`
- Fix the help groupings: `catalog_build` and `exceptions_build` moved from `database` to `catalog` and `exceptions`, `DATA_SET=no` moved to `checks`, `check_track*`, `check_database` and `FORCE=yes` of `delete_audit` added, in `Makefile.support.help.mk`
- Add the help line width and section title checks to `validate/messages/run.sh`
- Fix the `HYPERCUBE_REDUNDANCY` default (`no`) in `help_vars` of `Makefile.support.help.mk` and in `docs/CAWK_OPTIONS.md`
- Fix `check_supplier` numeric validation (`MAKE_FILES_PER_TARGET`, `MAKE_FILES_PER_TARGET_PSIRT`, `MAKE_FILES_PER_TARGET_MAX`, `CAWK_LOCK_POLL`, `CAWK_LOCK_TIMEOUT`) and yes/no validation (`VERBOSE`, `COLLECT`, `ALL_ARCHIVE`, `CAWK_LOCK_WAIT`) in `Makefile.support.supplier.mk`
- Fix `support/cawk-completion.bash` ignoring the `export` options (`HYPERCUBE_INCONSISTENCY`, `HYPERCUBE_REDUNDANCY`)
- Add `SHELL` (internal, `check_track`) to `help_vars` in `Makefile.support.help.mk`
- Add a `cawk warning:` in `check_archive_guard` (first step of `check` and `check_parallel`) when named audits exist, `check` only validating a package version without configured audits, in `Makefile.support.check.mk`
- Remove the FORCE=yes requirement of `check`, `check_parallel` and `check_track` in `Makefile.support.check.mk`, `Makefile.support.check.track.mk` and `Makefile.support.help.mk`
- Add `detect_conf in=FILE` (supplier detected for one conf and its evidence) in `Makefile.support.sync.mk` and `Makefile.support.help.mk`
- Add the three domains (data centers, operator / ISP, security) to the `SUPPLIER_SCOPE` line of `help_vars` in `Makefile.support.help.mk`
- Add a per-suite progress line `cawk validate <suite> done (n/total) ----` to `check_validate` in `Makefile.support.check.mk`
- Add a `# role :` header to every `support/Makefile.support*.mk`
- Add `audit=` (only tests/run_<audit>) and the print of the truncated supplier names to `tests_check_nok` and `check_tests_audit` (run by `check_integrity` of an audit, no exit 1) in `Makefile.support.tests.mk` and `Makefile.support.deprecated.mk`
- Add `check_test audit=AUDIT_NAME supplier=SUPPLIER test=TEST.gawk` (audit= mandatory, no default run context: compiles the test when missing, then runs it on every conf of `confs/run_AUDIT_NAME/confs.SUPPLIER` with `find -type f -o -type l -exec ... {} +`) in `Makefile.support.tests.mk`, `test` in `CMDLINE_PARAMS` of `Makefile.support.vars.mk`, the `help tests` line in `Makefile.support.help.mk`, `test=` completion in `support/cawk-completion.bash`, a `test=` rejected when its name does not end with `.SUPPLIER.gawk`, `validate/check_test_target` and `validate/completion`; documented in `CLAUDE.md`, `docs/CAWK_WRITING_TESTS.md` and `docs/CAWK_TROUBLESHOOTING.md`
- Fix `check_test` ignoring the exit status of the test (now `cawk error:` and exit 1) in `Makefile.support.tests.mk` and `validate/check_test_target`
- Add a `cawk warning:` to `check_test` when the conf directory is empty (nothing run, no compile, exit 0) in `Makefile.support.tests.mk`, `Makefile.support.help.mk` and `validate/check_test_target`
- Add `check_test_repo` and `check_test_run` (only `supplier=` and `test=`, the context set by the target, one canned recipe `cawk_check_test_body` shared with `check_test`) in `Makefile.support.tests.mk`, the `help tests` lines in `Makefile.support.help.mk`, `test=` completion of the context (`tests/run` for `check_test_run`, compilable sources included) in `support/cawk-completion.bash`, `validate/check_test_target` and `validate/completion`; documented in `CLAUDE.md`, `README.md`, `docs/CAWK_WRITING_TESTS.md` and `docs/CAWK_TROUBLESHOOTING.md`
- Add `check_deprecated_names` (test files named `*.<supplier prefix>.gawk*`, printed only, no exit 1, run by `check_integrity`) and `SUPPLIER_PREFIXES` in `Makefile.support.deprecated.mk` and `Makefile.support.vars.mk`
- Fix `FIND_CONF_SELECT` selecting files and symbolic links only (`-type f -o -type l`) in `Makefile.support.vars.mk` and every conf search of `Makefile.support*.mk` and `audit_status.sh`
- Fix `check` touching the targets of the symbolic links of `confs` (`find -L`) in `Makefile.support.check.mk`
- Add `clean_orig` before `git add` in `gitcommit` and a `.orig` refusal in `gitpush` and `gitpushbranch` in `Makefile.support.git.mk`
- Add `SECRETSCAN=yes` by default (the final csv reports are censored, `SECRETSCAN=no` leaves them as they are) in `Makefile.support.vars.mk`, `Makefile.support.help.mk`, `docs/CAWK_OPTIONS.md` and `README.md`
- Add the consistency check (same number of lines, 6 columns) of the censored csv before the originals are removed in `Makefile.support.mk`
- Fix the double steal of a stale db lock (a slow stealer removing the live lock of another) with a `<lock>.steal` mutex and a second read of the pid in `cawk_lock_steal` in `Makefile.support.lock.mk`
- Fix the timing of `validate/lock/run.sh` (holders released by a file, events polled instead of fixed sleeps)
- Fix the csv censorship of `SECRETSCAN=yes` (a line with fewer than 6 columns rejected, `;` CR LF removed from the censored `error_line`, 6 columns self-check) in `common/censor.gawk.template`
- Fix `tmp/check_start.<context>` left after `check` (removed by `cawk_check_recap` once read) in `Makefile.support.mk`
- Fix `check_validate` running every suite without `FORCE`, `MAKEFLAGS`, `MFLAGS` and `MAKELEVEL` in `Makefile.support.check.mk`
- Add `support/Makefile.support.lock.mk` (included by `Makefile` right after `cmdline.mk`): the `db` lock critical sections (`cawk_lock_acquire` / `cawk_lock_release` / `cawk_lock_guard`, POSIX `set -C` noclobber, wait by default, a dead-pid lock stolen at once, `CAWK_LOCK_HELD` exported so sub-makes do not re-acquire) serializing only the writes of the central databases (`database/db_*.txt` and the generated `db_info.txt`, `db_exception.txt`, `db_nist_mappings.json`) in `database_sync_*`, `database_postaudit_*`, `database_email_*`, `database_collect_*`, `delete_audit`, `catalog_build*`, `exceptions_build`; new variables `CAWK_LOCK_DIR` (`$(CURDIR)/.cawk-lock`, gitignored), `CAWK_LOCK_WAIT` (yes), `CAWK_LOCK_TIMEOUT` (3600, 0 = never exit 1), `CAWK_LOCK_POLL` (5) and `CAWK_CONTEXT` in `vars.mk`, a `locks` section of `gmake help` (`help_locks`), a `cawk locks :` line in the recap of `check_repo` / `check_run` and `clean_tmp_audit` deleting only the files of one audit
- Parallel audits (Niveau 2): every shared file is namespaced per context or per pid (tag) — the pattern rules write `$@.new.$$$$` / `.tmp.$$$$` / `.swap.$$$$` / `.m4out.$$$$` and `mv -f` onto `$@`, never `rm -f $@`; the phase errors are staged per context (`logs/phase_err_<context>`); the backup tars are pid-tagged; the all-audits clean targets are guarded (`cawk_lock_guard`) while another run holds a lock
- Deprecate `CATALOG_BUILD` (a `cawk warning:` in `check_supplier`, no longer a prerequisite of `check_repo` / `check_run`): the catalog is rebuilt manually with `catalog_build` / `catalog_build_repo` / `catalog_build_run` / `catalog_build_audit`, under the db lock
- Add the suites `validate/lock` (unit tests of the lock macros), `validate/parallel-audits` (4 audits in parallel give the same csv as the sequential baseline with a forced rebuild window, `PARALLEL_AUDITS=yes` to run) and `validate/stress-50-audits` (50 audits in parallel, 50/50 exit 0, `STRESS=yes` to run); extend `gitcheck_orthogonality` (lock include, `.cawk-lock/` gitignored, lock usage of the shared-state .mk files, no `rm -f $@` via `support/gitcheck_rm_target.awk`)
- Fix `catalog_build*` and `exceptions_build*` rebuilding `db_info.txt` and `db_exception.txt` in place (a concurrent assessment read an empty or partial file): one lock section building a temporary file renamed over the real one (`cawk_db_refresh`, `catalog_fill_*`, `exceptions_fill_*`) in `Makefile.support.catalog.mk`, `Makefile.support.exceptions.mk` and `Makefile.support.lock.mk`
- Fix `check_repo`, `check_run` and `sync_run` wiping the whole `tmp/` of the audits in progress: `clean_tmp_repo`, `clean_tmp_run` and `clean_tmp_audit` remove only the files of their context, by anchored prefix, in `Makefile.support.clean.mk`
- Fix the logo file `tmp/logo_html.<tag>.b64` never removed by `clean_tmp_audit` and the `tmp/` files of a deleted audit left by `delete_audit` in `Makefile.support.clean.mk` and `Makefile.support.audit.mk`
- Fix the race of the steal of a dead-pid lock (two waiters could both own the lock) with `cawk_lock_steal` in `Makefile.support.lock.mk`
- Fix `cawk_lock_guard` firing on a transient db lock and ignoring an audit in progress: run markers `.cawk-lock/run.<context>` (`cawk_run_begin`, `cawk_run_end`, `cawk_run_guard`, `check_begin_repo`, `check_begin_run`, `CAWK_RUN_OWNER`) in `Makefile.support.lock.mk`, `Makefile.support.vars.mk` and `Makefile.support.check.scope.mk`
- Add the refusal of a second `check_run` of an audit being assessed, of `delete_audit` and of `clean_report_run`, `clean_logs_run`, `clean_archive_run` on it in `Makefile.support.audit.mk` and `Makefile.support.clean.mk`
- Add the reserved audit names `repo` and `run` (tags of the contexts) to `check_supplier` and `create_audit` in `Makefile.support.supplier.mk` and `Makefile.support.audit.mk`
- Fix the default of `CAWK_LOCK_POLL` from 5 to 1 in `Makefile.support.vars.mk`, `Makefile.support.help.mk` and `docs/CAWK_OPTIONS.md`
- Remove the lock around the plain `echo ... done` recipe lines of `Makefile.support.database.mk`, `Makefile.support.collect.mk` and `Makefile.support.audit.mk`
- Fix `check_validate` passing `CAWK_RUN_OWNER` and `CAWK_LOCK_HELD` to the suites in `Makefile.support.check.mk`
- Add a `quiet` mode to `system/cawk_check_system` (no output except a `cawk error:` line on NOK, always exit 0), the `check_system` target in `Makefile.support.supplier.mk` and `check_system` as a prerequisite of `check_repo` and `check_run` in `Makefile.support.check.scope.mk`; a NOK now prints a `cawk error:` line in the full report of `gmake system` too
- Add `in=<dir>` to `censor_stdout` (first-level files and symbolic links, `LC_ALL=C` order, one header per file on the standard error, empty directory rejected) in `Makefile.support.censor.mk`, `Makefile.support.help.mk` and `CENSOR_HEADER` with several input files on `/dev/stdout` in `common/censor.gawk.template`

### Tests

- Add the `detect_list` mode (one supplier per file of a list, same `check_config_type` as the sync) in `common/sync_cawk_conf.gawk.template`
- Add `common/check_confs_report.gawk.template` (report of `check_confs`)
- Add `validate/check_confs` and the `confs=` / `tests=` cases of `validate/completion`
- Add the default consistency check (vars.mk, `help vars`, `docs/CAWK_OPTIONS.md`) to `validate/vars`, the `export` option completion to `validate/completion` and the numeric and yes/no option errors to `validate/messages`
- Add `validate/audits-10` (10 audits in parallel: width, depth and thickness, `AUDITS_10=yes` to run, about 6 minutes)
- Add the same conf name in two source paths case to `validate/sync-scope`
- Add to `validate/lock` the run markers, the guard, 20 concurrent critical sections from a stale lock and the atomic `cawk_db_refresh` read by a loop

### Database

- Add `CAWK_DB_OUT` (output file of the catalog scripts, default `database/db_info.txt` and `database/db_exception.txt`) to `common/catalog_build_db.gawk.template` and `common/catalog_build_exceptions_db.gawk.template`

### Supplier

- Add the confirmation of the weak signatures of `huawei-vrp` (`sysname` and `#`), `juniper-junos` (`system {` and a top level block) and `packetfilter-fwcli` (two `pass`/`block` rules), decided after the loop, a conf found for several suppliers is unknown, in `common/sync_cawk_conf.gawk.template`
- Fix the supplier detection of a windows CRLF conf (the `\r` is removed before the regexes ending with `$`) and the search of the sources of the sync (files and symbolic links) in `common/sync_cawk_conf.gawk.template`
- Add the evidence of the detection and the diagnostic mode `detect_conf` in `common/sync_cawk_conf.gawk.template`
- Fix the sync failing on two confs of the same name in different paths (the existing soft link is replaced, the last one wins, a failed link gives a `cawk error:` without exit 1) in `common/sync_cawk_conf.gawk.template`
- Fix the `cisco-xr` header regex (`IOS XR Config(uration)?`) and add the confirmation of `nokia-sros` without banner (`configure` and a first level block) in `common/sync_cawk_conf.gawk.template`
- Add the `sdwan` marker to the `cisco-cedge` reference confs and the xe, cedge, xr and nokia confs to `validate/sync-detect/expected.txt` in `confs/repo/confs.cisco-cedge`
- Fix the `cisco-xe` markers (`platform qfp|console|hardware` instead of any `platform`, `diagnostic bootup level` no longer decides, a classic IOS 6500/7600 stays `cisco-ios`) in `common/sync_cawk_conf.gawk.template`
- Fix the B regex of `huawei-vrp` (`user-interface`, `interface Vlanif` or `return` instead of `#`, an H3C conf is no longer huawei) in `common/sync_cawk_conf.gawk.template`
- Add the `set` format of `juniper-junos` and `paloalto-panos` and the XML of `paloalto-panos` to the detection in `common/sync_cawk_conf.gawk.template`
- Fix the anchoring of `iptables-fwcli` (a commented `iptables -A INPUT` is ignored) and `ekinops-oneos` (`bind <x> acl <y>`) in `common/sync_cawk_conf.gawk.template`
- Fix the detection of `cisco-xe` (`boot system flash:|bootflash:packages.conf`), `iptables-fwcli` (iptables-save `-A INPUT`), `checkpoint-fwcli` (`mgmt_cli add access-rule`) and `6wind-linux` (blocks nested under `vrf main`) in `common/sync_cawk_conf.gawk.template`
- Add the supplier `arista-eos` (data centers): detection, 21 tests, psirt templates, exceptions file and 4 reference confs in `tests/repo/tests.arista-eos`, `tests/repo/tests.arista-eos.psirt`, `confs/repo/confs.arista-eos`
- Add the supplier `cisco-nxos` (data centers): detection, 26 tests, psirt templates, exceptions file and 6 reference confs (7.x, 9.3, 10.2, 10.4, 10.6) in `tests/repo/tests.cisco-nxos`, `tests/repo/tests.cisco-nxos.psirt`, `confs/repo/confs.cisco-nxos`
- Add the detection of `arista-eos` and `cisco-nxos` by two regexes (A identity and B structure, both found, a conf true for both is unknown) decided before the cisco family (an EOS `platform` line is not a cisco-xe marker, an NX-OS conf holds `line vty`) in `common/sync_cawk_conf.gawk.template`
- Add `arista-eos` and `cisco-nxos` to `SUPPLIER_SCOPE` in `support/Makefile.support.vars.mk`

### Tests

- Add the named-audit warning case of `check` to `validate/archive-guard`
- Add `ssh_weakkex_notset` and `ssh_weakmacs_notset` (nx-os 10.4 and later, `ssh kexalgos` and `ssh macs`) in `tests/repo/tests.cisco-nxos` and their `error` cases in `confs/repo/confs.cisco-nxos/conf_insecure`
- Add 13 `*_notset` tests (error only when the insecure statement is present) in `tests/repo/tests.cisco-nxos`: `global_vstack_notset`, `global_http_notset`, `global_bootp_notset`, `aaa_userpassword5_notset`, `ssh_weakciphers_notset`, `snmp_v3noauthnopriv_notset`, `int_ipredirects_notset`, `int_ipv6redirects_notset`, `int_directedbroadcast_notset`, `int_ipunreachables_notset`, `int_proxyarp_notset`, `int_cdpenable_notset`, `linevty_transporttelnet_notset`
- Add 14 `*_notset` tests (error only when the insecure statement is present) in `tests/repo/tests.arista-eos`: `global_cdp_notset`, `aaa_usersecretweak_notset`, `snmp_v3noauthnopriv_notset`, `int_cdpenable_notset`, `int_ipredirects_notset`, `int_ipv6redirects_notset`, `int_directedbroadcast_notset`, `int_ipunreachables_notset`, `int_proxyarp_notset`, `int_accessvlan1_notset`, `int_trunknativevlan1_notset`, `mgmt_sshweakmac_notset`, `mgmt_sshweakkex_notset`, `mgmt_consoleidletimeout0_notset`
- Add the `conf_insecure` demo confs in `confs/repo/confs.cisco-nxos` and `confs/repo/confs.arista-eos` and their lines in `validate/sync-detect/expected.txt`
- Add `validate/sync-detect` (supplier detection of the sync, `expected.txt`, 21 fixtures `fixtures/` with `fixtures.txt` for the ios/xe collisions, the one-regex-only cases, the CRLF confs and the boot, iptables-save, mgmt_cli and 6wind forms, `README.md`)
- Add the CRLF fixtures of `validate/sync-detect/fixtures` (`*_crlf -text`) to `.gitattributes`
- Add 6 EOS and NX-OS secret lines to `validate/censor/cases.tsv`
- Add a `README.md` to every directory of `validate/` and `validate/README.md` (index and rules of a suite)
- Fix the messages of `check_test.gawk.template` starting with `cawk error:` (was `cawk test error:`), searched by `tests_check_nok`
- Add to `check_test.gawk.template` the controls of the gawk shebang, the common.gawk include, the unsubstituted `%SED_*%` placeholders, the `@nist800-53_ref` format (3 fields separated by `|`, valid control id) and of the print_err risk_level against `@risk_level`
- Add `validate/check_test` (one valid test and one mutation per rule of `check_test.gawk`)
- Add the truncated supplier name and audit tests cases to `validate/integrity` and `tests_check_nok audit=` to `validate/messages`
- Add the symbolic link case to `validate/recap` and the `FIND_CONF_SELECT` checks to `validate/vars`
- Fix `tmp/cawk_targets.cache` left by `validate/completion` (removed at the end of the suite)
- Add `validate/secretscan` (csv format kept by `SECRETSCAN=yes` at both `CENSOR_LEVEL`)
- Add the `censor_stdout in=<file|dir>` cases (file, sorted directory with a link and a subdirectory, headers on the standard error, empty directory, missing path) and `CENSOR_HEADER` to `validate/censor`

### Docs

- Add the cawk logo header to every `docs/*.md`
- Add the development platforms (TRIGKEY Mini PC 2023-2026, GMKtec Mini PC 2026-?) in `README.md`
- Add `check_confs` in `README.md`, `CLAUDE.md`, `validate/README.md` and its errors in `docs/CAWK_TROUBLESHOOTING.md`
- Add the `cleanup` and `locks` help sections to the section lists of `README.md`, `CLAUDE.md` and `docs/README.md`
- Add the golden rule "what GitHub receives must run `gmake check`, `gmake check_parallel` and every suite of `validate/`" in `docs/CAWK_CODE_RULES.md`
- Add the `*_notset` vs `*_set` golden rule (a `notset` test errors only on an explicit insecure statement, `set` only for global obligations) to `docs/CAWK_CODE_RULES.md` and `docs/CAWK_WRITING_TESTS.md`
- Add the rule "never run `gmake check` / `gmake check_parallel` in an agent session, validate with `gmake check_repo` only" to `docs/CAWK_CODE_RULES.md`
- Add the three domains (data centers, operator / ISP, security) to the supplier lists of `README.md` and `CLAUDE.md`, the entry `domain` to `docs/CAWK_GLOSSARY.md`, a data center row to `docs/README.md`, the data center naming to `docs/CAWK_WRITING_TESTS.md` and the `regexos=` example to `QUICK.md`
- Add the rule "`tmp/` stays in the distribution" to `docs/CAWK_CODE_RULES.md` and `tmp/` to the directory layout of `CLAUDE.md`
- Add `docs/README.md` (index of the docs, "I want to..." table), `docs/CAWK_WRITING_TESTS.md` (tutorial: pipeline, anatomy of a test, m4 block, PSIRT, mistakes), `docs/CAWK_GLOSSARY.md` and `docs/CAWK_TROUBLESHOOTING.md`
- Add the contents and the links to the docs index, glossary, troubleshooting and tutorial to `README.md`, `QUICK.md`, `CONTRIBUTING.md`, `CLAUDE.md` and `AGENTS.md`
- Add the rules "Docs index" and the `validate/` README to `docs/CAWK_CODE_RULES.md`
- Add the rule "Searching configurations" to `docs/CAWK_CODE_RULES.md`
- Add the rule "No `.orig` in a release" to `docs/CAWK_CODE_RULES.md`
- Add the section "Validation, `.gitignore` and CI Coherence" to `docs/CAWK_CODE_RULES.md`
- Add `gmake system` after the installation to `README.md`, `QUICK.md`, `docs/README.md`, `docs/CAWK_TROUBLESHOOTING.md` and `CLAUDE.md`, and the `check_system` prerequisite of `check_repo`/`check_run` to the help of `Makefile.support.help.mk`

### CI/CD

- Add a `gmake check_parallel` step in `cicd/test.yml` and `.github/workflows/test.yml`

### Build

- Add `*.orig` to `.gitignore`
- Add `tmp/*` with the exception `!tmp/.gitkeep` to `.gitignore`

## [v5.1.2] - November 2026

- Fix issue with CICD <gmake check>
- Fix `.gitignore` excluding the `validate/hypercube-ipv6/*/rules.gawk` case files (missing from the repository, `check_validate` failed in CI)

## [v5.1.1] - November 2026

- Fix issue with CICD <gmake check>

## [v5.1.0] - November 2026

> **v5.1.0 adds IPv6 to the ACL consistency assessment (rules cube and the ten suppliers), rule order and shadowing analysis with report reduction in the hypercube engine, a Makefile overhaul (central `Makefile.support.vars.mk`, `gmake help` sections, `help vars`, `topic=`, typo suggestions, `status` target, bash completion, `check_validate`/`check_database` phases, final recap), per-date data_set files driving the new "Evolution of the audit" HTML section with `check_database` format validation, and mandatory metadata tags on the tests.**

### Tests

- Add `validate/generated-db` (`db_info.txt` and `db_exception.txt` rebuilt when missing by every target reading them, also with `CATALOG_BUILD=no`)
- Add `validate/nist-reference` (copy rule of `db_nist800-53.txt` as prerequisite of every target reading it, missing, modified and older copy replaced)
- Add `validate/summary-html` (counters of `summary.txt` against the html `stats`, recs and exceptions)
- Add `validate/update_custom` (FORCE=yes, no `audit=`, missing script, script OK, script failing, help)
- Add `validate/archive-guard` (age rule, `ALL_ARCHIVE`, `check_archive_guard`)
- Add the `HYPERCUBE_INCONSISTENCY` and `HYPERCUBE_REDUNDANCY` filters (read through `ENVIRON`, defaults `yes` and `yes`, also when run without gmake) to `common/common_hypercube-lib.gawk.template`
- Add `source_rule` and `rule_order` to the rules of `cawk_add_hypercube_rules()` in `common/common_hypercube-lib.gawk`
- Add rule containment test and order based classification (shadowed rule, partial overlap, exception not reported) to `cawk_hypercube_rules_assessment()` in `common/common_hypercube-lib.gawk`
- Add `cawk_order` and `cawk_show_generalization` variables to the rules cube
- Add the algorithm description to the header of `cawk_hypercube_rules_assessment()` and to the README
- Add `source_rule` and `rule_order` (Checkpoint `position`) arguments to the `acl_configconsistency_set` tests of the ten suppliers, `cawk_order = "none"` for `packetfilter-fwcli`
- Add 8 order cases (21 to 28) to `validate/hypercube-ipv6`
- Add report reduction (one line per dead rule with `(+K other rules)`, one line per pair of rules with `(xN cubes)`) to `cawk_hypercube_rules_assessment()` in `common/common_hypercube-lib.gawk`
- Add 2 report reduction cases (29, 30) to `validate/hypercube-ipv6`
- Fix silent build failure of `common/common_hypercube-lib.gawk` in `validate/hypercube-ipv6/run.sh` (explicit `cawk error:` and exit 1)
- Add English comments on the cube functions in `common/common_hypercube-lib.gawk`
- Rename the `-EXP-N-INCONSISTENT` scenarios turned into exceptions to `-EXCEPTION-EXP-PASS` in the `conf_acl_consistency`, `conf_acl_consistency_ipv6` and juniper `conf_acl_consistency_big` demo configurations of the ten suppliers
- Add one `-SHADOWED-EXP-1-INCONSISTENT` scenario (general rule above a specific one) to the `conf_acl_consistency` demo configuration of the ten suppliers
- Add ipv6 support (`inet6` rules, icmpv6 keywords, `addr/len` prefixes) to `acl_configconsistency_set` of `packetfilter-fwcli`, `iptables-fwcli` (`ip6tables`), `juniper-junos` (`family inet6`), `cisco-ios`, `cisco-xe`, `cisco-cedge`, `cisco-xr` (`ipv6 access-list`), `huawei-vrp` (`acl ipv6`), `checkpoint-fwcli` and `ekinops-oneos`
- Fix iptables rules family (`inet` instead of `all`) and `::/0` as any address in `acl_configconsistency_set.iptables-fwcli`
- Add `conf_acl_consistency_ipv6` demo configurations (`-exp-` scenarios) for the ten `acl_configconsistency_set` suppliers in `confs/repo`
- Rename `CAWK-INET6-NOT-ASSESSED` filter to `CAWK-INET6-EXP-1-INCONSISTENT` in `confs/repo/confs.juniper-junos/conf_acl_consistency` (inet6 filters are now assessed)
- Add mandatory metadata tags (`@test_name`, `@supplier`, `@purpose`, `@description`, `@risk_level`, `@actions`, `@nist800-53_ref`, `@authors`) to the test compliance check of `common/check_test.gawk` (psirt tests excluded, compiled without their own tags)
- Add `@risk_level` value validation (pipe-separated list of `high`, `medium`, `low`, `info`) to the test compliance check of `common/check_test.gawk`
- Add ipv6 address support (128-bit binary bounds, exact comparison, `any` as the full address space, an unparsable address not assessed) to the rules cube of `common/common_hypercube-lib.gawk`
- Add `validate/hypercube-ipv6/run.sh` and 14 non-regression cases of the rules cube (ipv4 verdicts unchanged, ipv6 pairs, `record` mode)
- Fix ipv4 ranges overlapping ipv6 `::/96` in the rules cube (family bit before the 128 address bits) in `common/common_hypercube-lib.gawk`
- Fix invalid addresses (non dotted-quad ipv4, prefix longer than the family, dotted netmask on ipv6) giving a verdict instead of not being assessed in `common/common_hypercube-lib.gawk`
- Fix prefix ranges built bit by bit (substr of 128-bit constants) and helper variables leaking as globals in `common/common_hypercube-lib.gawk`
- Add 6 non-regression cases (ipv4 vs `::/96`, ipv6 dotted netmask, invalid ipv4, prefix too long, ipv4 netmask, `any` across families) to `validate/hypercube-ipv6`
- Fix the trailing comma of `{ a, b }` set elements kept in the addresses of `acl_configconsistency_set.packetfilter-fwcli`
- Fix `ntp_ip_set` of the 9 suppliers (`cisco-ios`, `cisco-xe`, `cisco-cedge`, `cisco-xr`, `cisco-viptela`, `ekinops-oneos`, `huawei-vrp`, `juniper-junos`, `nokia-sros`): the ntp server must hold a complete ipv4 or ipv6 address instead of any digits

### Makefile

- Add `$(DATABASE_CIS_INFO)` rule (runs `catalog_build` when `database/db_info.txt` is missing) as prerequisite of `check_repo` and `check_run` when `CATALOG_BUILD=no` in `support/Makefile.support.catalog.mk` and `support/Makefile.support.check.scope.mk`
- Add `$(DATABASE_CIS_INFO)` as prerequisite of `catalog_nist_mappings`, `catalog_repo`, `catalog_run` and `nist_coverage_official` in `support/Makefile.support.catalog.mk`
- Add `$(DATABASE_EXCEPTION)` rule (runs `exceptions_build` when `database/db_exception.txt` is missing) in `support/Makefile.support.exceptions.mk` and as prerequisite of `catalog_exceptions_repo` and `catalog_exceptions_run` in `support/Makefile.support.catalog.mk`
- Add `DATABASE_EXCEPTION` to `support/Makefile.support.vars.mk` and `support/Makefile.support.help.mk`
- Fix `catalog_build_repo` and `catalog_build_run` appending duplicate lines to `database/db_info.txt` when run alone (now purge their own context first) in `support/Makefile.support.catalog.mk`
- Add `$(NIST_REFERENCE)` prerequisite to `catalog_build`, `catalog_build_repo`, `catalog_build_run` and `catalog_build_audit` in `support/Makefile.support.catalog.mk`
- Add `$(NIST_REFERENCE)` prerequisite to `check_database` in `support/Makefile.support.check.mk`
- Fix `check_archive_guard` to follow the `reports` symlink (`find -H`) in `support/Makefile.support.check.mk`
- Add `update_custom_run` (FORCE=yes, no `audit=`, runs `database/scripts/update_custom.script.sh`) in `support/Makefile.support.custom.mk`, `UPDATE_CUSTOM_SCRIPT` in `support/Makefile.support.vars.mk` and its help in the `backup` section of `support/Makefile.support.help.mk`
- Add the `gmake status` dashboard of every audit when `audit=` is not set (`status` in `support/Makefile.support.audit.mk`, help lines in `support/Makefile.support.help.mk`)
- Add the yes/no options read from `vars.mk`, `CENSOR_LEVEL=`, `collector=`, `topic=` and the option names to `support/cawk-completion.bash`
- Add `support/Makefile.support.cmdline.mk` (unknown `NAME=value` on the command line: `cawk error: unknown option <X>, did you mean: ...`, stop before any target) and `CMDLINE_PARAMS` in `support/Makefile.support.vars.mk`
- Remove the `PSIRT` rename guard of `check_supplier` (covered by the unknown option error) in `support/Makefile.support.supplier.mk`
- Add `CMDLINE_PARAMS` and the unknown option note to `help_vars` in `support/Makefile.support.help.mk`
- Add the "validates the package, not for production" notice to the `check_archive_guard` error message `support/Makefile.support.check.mk`
- Add the "validates the package, not for production" notice to the `check` lines of `README.md` and `help_checks` `support/Makefile.support.help.mk`
- Add `cawk_archive_purge` macro to `support/Makefile.support.clean.mk`: `clean_archive_*`, `clean_archive_older` and `clean_force` remove only the archives older than `ARCHIVE_OLDER_DAYS` (>= 30, else `FORCE=yes`, non numeric refused)
- Add `ALL_ARCHIVE=yes` (with `FORCE=yes`) to remove every archive and `check_archive_guard` prerequisite of `check` refusing to run, without bypass, when `reports/*/archives` hold archives
- Add `PHASE_ERR_DIR`, `cawk_phase_err` and `cawk_phase_log`: the errors of the integrity, compile, catalog_dir, exceptions_dir, tests_copy and deprecated phases are also written to `logs/<context>/<phase>.<name>.err` by `check_repo` and `check_run`
- Add integrity log cases to `validate/integrity`
- Add `ALL_ARCHIVE=yes` to the `clean_force` calls of `check` in `support/Makefile.support.check.mk`
- Rename `database/scripts/data_set.script.sh` and `database/scripts/check_database.script.sh` to `common/` (not saved nor restored by `backup_run*`/`restore_run*`) in `support/Makefile.support.vars.mk` and `support/Makefile.support.check.mk`
- Add `common/censor/censor_regex_core.m4` (censor rules shipped by cawk, never saved nor restored) included by `database/censor/censor_regex.m4`, now reserved to the rules of the installation, with `-I common/censor` in the `%: %.m4` rule
- Add the statement database/ is the user side and common/ the cawk system side in `README.md`, `CLAUDE.md`, `docs/CAWK_DATABASE_FORMAT.md` and `docs/CAWK_CODE_RULES.md`
- Add `check_censor_core` as first control of the `censor_*` targets in `support/Makefile.support.censor.mk`
- Add `common/censor/censor_regex.m4` (template of the installation file) and `check_censor_core` in `support/Makefile.support.deprecated.mk` (save as `.orig`, replace a file without the core include by the template, exit 1 while a `.orig` without include exists), with its cases in `validate/integrity/run.sh`
- Rename `database/db_nist800-53.txt` to `common/database/db_nist800-53.txt` (shipped), copied to `database/` when missing or older by `NIST_REFERENCE` in `support/Makefile.support.catalog.mk`, prerequisite of `check_integrity`
- Add `NIST_REFERENCE_SRC` and `NIST_REFERENCE` in `support/Makefile.support.vars.mk`
- Fix `clean` touching the shipped NIST reference in `support/Makefile.support.clean.mk`
- Add the NIST copy cases to `validate/integrity/run.sh`
- Add the rule shipped reference copied into `database/` in `docs/CAWK_CODE_RULES.md`
- Fix `check_integrity` and the `censor_*` targets showing `cawk error:` without exit 1 (`INTEGRITY_FATAL`) in `support/Makefile.support.deprecated.mk`, `support/Makefile.support.vars.mk`, `validate/integrity/run.sh`
- Add `check_integrity` (obsolete files, exit 1) as first prerequisite of `check_repo` and `check_run` in `support/Makefile.support.deprecated.mk` and `support/Makefile.support.check.scope.mk`
- Add `validate/integrity/run.sh` (non-regression of `check_integrity`)
- Add `DEPRECATED_FILES` (old:new pairs) and `check_deprecated_files` reporting the obsolete files and the action (remove the pointed element) in `support/Makefile.support.deprecated.mk`, `check_deprecated_repo` and `check_deprecated_run` depend on it
- Add the rule `Deprecated` (update `DEPRECATED_FILES` / `DEPRECATED_FUNCTIONS` at every move) in `docs/CAWK_CODE_RULES.md`
- Add the rule user data versus cawk system code in `docs/CAWK_CODE_RULES.md`
- Rename the step traces of `check_repo` and `check_run` to `cawk <step> <done|skipped> (OPTION=value): <what it does> ----` in `support/Makefile.support.mk` and `support/Makefile.support.check.scope.mk`
- Add the number of configurations per supplier to the `cawk compute` trace and the html report path and the data_set dates to the final recap of `check_repo` and `check_run`
- Add the deletion of the `run_*` files (not directories) of `database/data_set/` in `database/scripts/data_set.script.sh` (`init`, `append`)
- Add the `cawk data_set skipped (<reason>) ----` and `cawk data_set enabled (...) ----` traces of `check_run` showing `DATA_SET` and `DATA_SET_KEEP` in `support/Makefile.support.mk`
- Fix `DATA_SET_KEEP` default (180) in `support/Makefile.support.vars.mk`
- Fix the html report of `check_run audit=` ignoring the data_set file of the day (files listed by the shell in `cawk_html_gen`, not by `$(wildcard)`)
- Rename `database/data_set/data_set_<audit>.txt` to one file per date `database/data_set/run_<audit>/data_set_<audit>_YYYY-MM-DD.txt` in `create_audit`, `delete_audit`, `backup_run audit=`, `check_run audit=`, `status` and the html report (`DATA_SET_FILES`)
- Add `HYPERCUBE_INCONSISTENCY` (default `yes`) and `HYPERCUBE_REDUNDANCY` (default `yes`) options to `support/Makefile.support.vars.mk`, `check_supplier`, `help_vars` and `docs/CAWK_OPTIONS.md`
- Add `support/Makefile.support.vars.mk` grouping every variable of `support/Makefile.support.mk` and of the other support files (`ARCHIVE_CSV_NAME`, `CHECK_SCOPE`, `TRACK_PATH`, `TRACK_SCRIPTS`, `DEPRECATED_FUNCTIONS`, `EMAIL_CSV_TIMELINE`, `EMAIL_ZIP_LARGE_NAMES`, `VIEW_FILTER`, `HELP_SECTIONS`, `HELP_POS`, `CAWK_SECRETSCAN_GLOB`, `cawk_comma`), included first by `Makefile` and `Makefile.docker`
- Add `help_vars` section (`gmake help vars`) explaining every variable to `support/Makefile.support.help.mk`
- Add `validate/vars` non-regression suite (variables only in `Makefile.support.vars.mk`, explained by `gmake help vars`, options described in `docs/CAWK_OPTIONS.md`)
- Fix `Makefile.support.mk` references to `Makefile.support.vars.mk` in `support/Makefile.support.git.mk`, `system/cawk_check_system`, `validate/messages/run.sh` and `.claude/commands/check-docker.md`
- Add `DATA_SET` (default `yes`, skipped with `supplier=`) and `DATA_SET_KEEP` options to `support/Makefile.support.mk`, validated by `check_supplier`, `check_run audit=` adds the line of the day in `cawk_report_scope_all`
- Add `FORCE=yes` requirement to `delete_audit` in `support/Makefile.support.audit.mk`, `FORCE=yes` added to its calls in `check` and `validate/collect/run.sh`
- Add the bash completion usage (`source support/cawk-completion.bash`) to `help_list` in `support/Makefile.support.help.mk`
- Add the `~/.bashrc` install lines (`CAWK_HOME`) of the bash completion to `support/cawk-completion.bash`, `help_list` in `support/Makefile.support.help.mk`, the README, `QUICK.md` and `CLAUDE.md`
- Add `VERBOSE` option (default `yes`) and `ECHO_INFO` to `support/Makefile.support.mk`, informative phase lines of `check_repo` and `check_run` hidden by `VERBOSE=no`
- Add `cawk_check_recap` final recap (duration, suppliers, tests x confs, results by status and risk, execution errors, report path) to `check_repo` and `check_run`
- Add `validate/recap` non-regression suite
- Rename the `system` help line to the toolchain check wording in the help Makefile
- Add `check_validate` target running every `validate/*/run.sh` to the check Makefiles
- Add `check_validate` (validate suites, one checkdiff counter) to the `check` phases and the help line
- Add `EMAIL_ZIPFILE_LARGE` option (default `no`: export zip without the audit, psirt and exception csv) to the email and support Makefiles, validated as yes/no by the supplier Makefile
- Add `check_audit` target (audit=NAME must have a `reports/run_NAME` dir) as first prerequisite of `check_run`, `tests_run`, `view_run`, `view_run_error`, `censor_run`, `censor_logs_run` and `censor_report_run` in `support/Makefile.support.audit.mk`, an unknown audit fails before any clean, build or scan
- Fix late audit existence test of `check_run` in `support/Makefile.support.check.scope.mk` (replaced by `check_audit`)
- Rename `cawk error <message>` to `cawk error: <message>` in every `support/Makefile.support.*.mk` message
- Rename `audit=AUDIT_NAME must be set` to `audit= must be set (usage: gmake <target> audit=<name>, list the audits with: gmake list_audit)` and `audit=X do not exist` to `audit X does not exist (create it with: gmake create_audit audit=X, ...)` in every `support/Makefile.support.*.mk`
- Add `.DEFAULT` rule (explicit `cawk error: unknown target` message with the similar targets) to `support/Makefile.support.help.mk`
- Add help sections to `support/Makefile.support.help.mk`: `gmake help` lists the sections (`info main assessment sync collect tests exceptions checks view email postaudit backup database catalog roles git censor`), `gmake help <section>` prints one, `gmake help all` prints every section, `topic=` alternative
- Add the logo to every help page (`help_logo` target, printed once by `gmake help all`) in `support/Makefile.support.help.mk`
- Add `validate/messages` non-regression suite (error format, early audit validation, help sections, unknown target)
- Add typo suggestions (Levenshtein distance <= 2, 5 targets at most) to the `.DEFAULT` unknown target message through `support/similar_target.awk`
- Add `gmake help topic=WORD` (every help line holding WORD, explicit error when none) to `support/Makefile.support.help.mk`, a bare `gmake help <target>` never builds the target
- Add the quick start (create_audit, sync_run, check_run, censor_report_run, status) to `gmake help` in `support/Makefile.support.help.mk`
- Add `status` target and `support/audit_status.sh` (confs by supplier, collect, tests, last assessment, exceptions, censored files, next command) to `support/Makefile.support.audit.mk`
- Add `support/cawk-completion.bash` (bash completion of the targets, `audit=`, `supplier=` and the common options) and `validate/completion` non-regression suite
- Add usage hints to the `censor_file`, `censor_stdout`, `censor_check`, `restore_run`, `restore_run_audit`, `migrate` and missing directory messages in `support/Makefile.support.censor.mk`, `support/Makefile.support.backup.mk`
- Add `validate/messages` cases for the typo suggestion, `help topic=`, `status` and the usage hints
- Fix `database_view` and `database_view_*` failing on a line with missing fields: default values shown with `(default)` / `(missing, required)`, extra fields a warning, `- - - -` separator before each entry and a summary line in `support/Makefile.support.database.mk`
- Add the `database_view_*` incomplete line case to `validate/messages/run.sh` and the default values rule to `docs/CAWK_DATABASE_FORMAT.md`
- Fix the English and uniformize every help section (`NOTE :` lines, `field N :` lists, "every named audit", no double echo on the `LOGO_HTML` line of `help_vars`) in `support/Makefile.support.help.mk`
- Fix the English of messages in `support/Makefile.support.audit.mk`, `support/Makefile.support.backup.mk`, `support/Makefile.support.database.mk`, `support/Makefile.support.email.mk`, `support/Makefile.support.exceptions.mk`, `support/Makefile.support.postaudit.mk`, `support/Makefile.support.sync.mk`
- Rename the `database_collect_*`, `database_view_collect` and `database_target_sh` help lines to the `help_database` section of `support/Makefile.support.help.mk` (collect and tests sections point to it)
- Fix `validate/messages/run.sh` to enforce the whole `cawk error: <message> ----` rule (colon, ` ----` suffix, no placeholder) on every source file, ANSI codes stripped before the check

### Database

- Rename the data_set of an audit to `database/data_set/run_<audit>/data_set_<audit>_YYYY-MM-DD.txt` (one file per date, rotation by files) in `database/scripts/data_set.script.sh` and `database/scripts/check_database.script.sh` (directory, file name and date checks)
- Add `database/scripts/data_set.script.sh` (init, append with same-date replacement and DATA_SET_KEEP rotation)
- Add `database/data_set/data_set_<audit>.txt` created by `create_audit`, removed by `delete_audit`, saved by `backup_run audit=` and shown by `status`
- Add the data_set format check to `database/scripts/check_database.script.sh`
- Add `validate/data_set` non-regression suite
- Add default sync scope `database/sync_scopes/<audit>_inventory_sync_scope.txt` created empty by `create_audit` (removed by `delete_audit`, created empty by `database_sync_add`/`update` for a new scope path) in `support/Makefile.support.audit.mk` and `support/Makefile.support.database.mk`
- Add empty scope file = no scope and explicit `scope file not found` error to `common/sync_cawk_conf.gawk`
- Add `validate/sync-scope` non-regression suite
- Fix `check_database` rejecting the audit name context (`<audit>`) of `db_info.txt` and `db_exception.txt` as soon as a named audit exists in `database/scripts/check_database.script.sh`
- Add block display (one value per line for `sync_paths` and `args`) to `database_view_sync`, `database_view_collect`, `database_view_postaudit` in the database Makefile
- Fix `database_view` assertions for the block display in `validate/collect/run.sh`
- Add block display (one address per line, aligned fields) to `database_view_email` and `database_view` in the database Makefile
- Add `check_database` format check of every flat-file database (one explicit error per bad line) to `database/scripts/`
- Add `check_database` target and `check` phase (one checkdiff counter) to the check Makefiles

### Build

- Add the "Evolution of the audit" section (compliance score, Pass / Errors, High/Medium/Low/Info errors, Errors/Devices per date, not affected by the filters) to `common/report_html.skeleton.html`, fed by `DATA_SET_FILE` in `common/report_html.gawk.template` and `cawk_html_gen`
- Add `database/data_set/` to `.gitignore`
- Fix "Evolution of the audit" charts in `common/report_html.skeleton.html` (stacked-area High/Medium/Low/Info errors replace Verdicts per date, Pass / Errors stacked areas replace High errors, Errors/Devices (high, medium and low) replaces Devices, wider left margin and smaller font for the scales and values)
- Fix thousands separator of the numbers (no comma, `1234` instead of `1,234`) in `num()` of `common/report_html.skeleton.html`
- Fix default filters of the html report: info risk and PSIRT not affected unchecked at opening and after Reset in `freshState()` of `common/report_html.skeleton.html`
- Fix the "Evolution of the audit" stacked chart (info removed, high/medium/low colors `--critical`, `--average`, `--good` like the compliance bands) in `common/report_html.skeleton.html`
- Fix the html report totals to follow `assessment.all.summary.txt` (status `clear` set by `report_html.gawk`, `stats` of `number_of_*` embedded, "Checks" = results + exceptions) in `common/report_html.gawk.template` and `common/report_html.skeleton.html`
- Rename `data_set_<audit>.txt` format to `date;key=value;...` holding every counter of the summary (pass/error/warning/psirt per risk, nist coverages), the html evolution (Compliance first block and curve = `security_compliance`, Errors/Devices) computing the indicators from them, in `database/scripts/data_set.script.sh`, `database/scripts/check_database.script.sh`, `common/report_html.gawk.template`, `common/report_html.skeleton.html` and `docs/CAWK_DATABASE_FORMAT.md`
- Fix "Evolution of the audit" labels in `common/report_html.skeleton.html` (PSIRT block "PSIRT vulnerable" with the small font of the report, Errors/Devices renamed Errors/device)
- Add the number of dates stored and allowed (`DATA_SET_KEEP`) to the "Evolution of the audit" note in `common/report_html.skeleton.html`, `common/report_html.gawk.template` and `support/Makefile.support.mk`
- Add tool versions, GNU check, OK/NOK verdict and system/cawk information to `system/cawk_check_system` (informational only)
- Rename the shebang of the 7 bash scripts to `#!/bin/sh` and make them POSIX (`BASH_SOURCE[0]` → `$0`, `local` removed, `exec > >(tee …)` replaced by `main | tee -a …`) in `checkdiff/scripts/*.sh`, `docker/dockerfile_cawk_run.sh` and `zzz.gitcommit.sh`
- Add a `#!/bin/sh` shebang check on every `.sh` to `validate/messages/run.sh`

### Docs

- Add the `$(NIST_REFERENCE)` prerequisite rule for every target reading the copy to `docs/CAWK_CODE_RULES.md` and `validate/nist-reference` to `CLAUDE.md`
- Add the per-audit data rule (`run_<audit>/` directory, one dated file per date) to `docs/CAWK_CODE_RULES.md` and update `CLAUDE.md`, `README.md`, `docs/CAWK_DATABASE_FORMAT.md`, `docs/CAWK_OPTIONS.md`
- Add the variables rule to `docs/CAWK_CODE_RULES.md`, `vars` section and `Makefile.support.vars.mk` to `CLAUDE.md`, `README.md` and `docs/CAWK_OPTIONS.md`
- Fix `DATA_SET_KEEP` default (180) in `docs/CAWK_OPTIONS.md`
- Add the data_set to `CLAUDE.md`, `docs/CAWK_OPTIONS.md` and `docs/CAWK_DATABASE_FORMAT.md`
- Fix scope examples (relative path) in `docs/CAWK_DATABASE_FORMAT.md` and the README
- Add `QUICK.md` (compact audit workflow: create, collector, sync, run, read, share) and its reference in the README
- Add `VERBOSE` to `docs/CAWK_OPTIONS.md` and the README
- Add `check_database` to the cawk reference, README and database format documentation
- Add the validation suite rule (a new `validate/<name>/run.sh` is run by `gmake check`) to the coding rules
- Add `EMAIL_ZIPFILE_LARGE` to the global options documentation, the help and the README
- Add the quick start, `help topic=WORD`, `status` and the bash completion to the README and `QUICK.md`
- Fix the `cawk error: <message> ----` format (missing ` ----` suffix, missing colon, internal `AUDIT_NAME` placeholder) in `support/Makefile.support.mk`, `support/Makefile.support.clean.mk`, `support/Makefile.support.git.mk`, `support/Makefile.support.check.scope.mk`, `database/scripts/database_sync.script.sh`, `database/scripts/database_postaudit.script.sh`, `database/scripts/database_sync_psirt.script.sh`, `common/censor.gawk.template`, `common/sync_cawk_conf.gawk.template`, `common/gen_cawk_makefile.gawk.template`, `m4/cawk_psirt.m4`, `m4/cawk_censor.m4`, `Makefile.cawk.version` and `roles/cawk_perm`
- Add the `badformat/` and `crlf/` fixtures and the `collect`/`psirt` suites to the `validate/` layout and the `Makefile.support.supplier.mk`/`Makefile.support.role.mk` rows to the architecture table of `CLAUDE.md`, and `%SED_CENSOR_REGEX_PATH%` to `docs/CAWK_SED_PLACEHOLDERS.md`
- Group the v5.1.0 section by `###` area and replace the forbidden `### Added`/`### Changed` headers of v3.9.0 in `ChangeLog.md`
- Spell out the POSIX shell rule (no `BASH_SOURCE`/`local`/process substitution/`[[ ]]`/arrays, `#!/bin/sh` enforced by `validate/messages/run.sh`, recipes included) in `docs/CAWK_CODE_RULES.md`
- Add that only the html report provides the evolution of the audit (not `assessment.all.summary.txt` nor `.json`) to `CLAUDE.md`, `README.md`, `docs/CAWK_OPTIONS.md` and `docs/CAWK_DATABASE_FORMAT.md`

---

## [v5.0.1] - october 2026 

- Fix `.gitattributes` to keep the CRLF line endings of `validate/crlf/conf_crlf` (`-text`)
- Fix `check` to touch `validate/test-sync/source` files, avoiding spurious `configuration older than 30 days` hits in the synced audit

---

## [v5.0.0] - october 2026 

> **v5.0.0 is a major release: it introduces three new concepts, the config collector (`scp`/`rsync`), the standalone HTML report (`HTML=yes`) and the configuration censor (`censor_*`).**

### Tests

- Fix `acl_configconsistency_set` of every supplier: report inconsistent/redundant rules as `info;warning` instead of `info;error`, in `cawk_add_hypercube_rules()`
- Fix `CVEyyy_xxx_psirt`/`CVEyyy_xxxm4_psirt` of every supplier: append `FAKE` to the first line and block start patterns so the templates never match a real configuration
- Fix `int_ipv6redirects_notset.cisco-ios`/`cisco-xe`/`cisco-xr`: flag the explicit `ipv6 redirects` command instead of the absence of `no ipv6 redirects`
- Fix `routing_defref_set.cisco-ios`/`cisco-xe`/`cisco-xr`/`cisco-cedge`: accept the plural `prefix-lists` form in the `match ip address prefix-list` pattern, the generic `prefix(-list)` pattern and the `$i == "prefix-list"` field check
- Fix `routing_defref_set.cisco-ios`/`cisco-xe`/`cisco-xr`/`cisco-cedge`/`cisco-sdnios`: loop over all `$5`-`$NF` prefix-list names in `match ip address prefix-list(s)` instead of only `$5`
- Fix `acl_defref_set.cisco-ios`/`cisco-xe`/`cisco-cedge`/`cisco-sdnios`: exclude the plural `prefix-lists` form from the `match ip address` ACL reference check, matching `prefix-list`
- Add `routing_defref_set.cisco-sdnios`, ported from `cisco-ios`
- Add `int_ipv6redirects_notset.cisco-cedge`, ported from `cisco-ios`
- Fix `ntp_ip_set.cisco-xr`: accept the one-line `ntp server [vrf VRF] IP` form besides the `ntp` block form
- Fix `int_lldp_notset.fortinet-fortios`: only `set lldp* (enable|status)` is an error, `set lldp* disable` is no longer a false positive
- Fix `global_lldp_notset.fortinet-fortios`: only `set lldp* (enable|status)` is an error, `set lldp disable` is no longer a false positive
- Fix `int_directbroadcast_notset.huawei-vrp`: anchor `direct-broadcast` with `^ ` in the interface block patterns
- Fix `ssh_setup_set.fortinet-fortios`: `set admin-ssh-v1 enable` is an error, any other enabled `admin-ssh-*` is a pass
- Fix `ntp_accessgroup_set.cisco-xr`: accept the one-line `ntp access-group ...` form besides the `ntp` block form, fix the error message (`<ntp access-group>`)
- Change `test_generic_psirt.gawk.template` risk levels, all kept in the `psirt` status: `high` vulnerable, `low` OS matched but not exposed, `info` not vulnerable, `medium` skipped (no information); the 15 psirt `.include` declare `@risk_level : high | medium | low | info`
- Fix `global_vardefref_set.packetfilter-fwcli`: report the first reference line of an undefined variable (`line_nb` was a space-separated list such as `35 36`)
- Add `acl_configconsistency_set.juniper-junos` (10th supplier, `repo` only): `firewall family inet filter` terms, terms with `except`, prefix-list, tcp flags or no final action are not assessed
- Fix `test_generic_psirt.gawk.template`: a vulnerable (`high`/`psirt`) result reports the first matched line (`line_nb` was the last line of the configuration)
- Add `CVEyyy_xxx_psirt.cisco-ios` psirt template, copied from `CVEyyy_xxx_psirt.cisco-cedge` and adapted to `cisco-ios`
- Add `conf_acl_consistency` (11 errors, 7 pass) and `conf_acl_consistency_big` (~1600 lines, 55 errors, 35 pass) demo confs for `juniper-junos`
- Add `validate/collect/run.sh` and 100 non-regression cases of the collectors and of their link with the sync (`gmake check_collect`, no network)
- Remove dead code (`device_config_file`, `block_matched_lines`, `config_psirt_block_patterns_matched`) from `test_generic_psirt.gawk.template`
- Fix `test_generic_psirt.gawk.template` silently disabling a psirt test on a gapped `LINE`/`BLOCK` index, an undeclared or invalid `LOGIC` or an invalid regex (now one `error` line per configuration)
- Fix `test_generic_psirt.gawk.template` inventory lookup (regex and shell on the file name): exact match, lazy load keeping only the configurations of the run, no `grep`/`test -f` per file
- Fix `test_generic_psirt.gawk.template` block parsing (start line counted as an inner line, `break` on the first matching pattern), inventory entries with fewer than 3 fields (double message) and chassis containing spaces
- Cache the `LOGIC` evaluation of `test_generic_psirt.gawk.template` per distinct expression (one `awk` process instead of one per configuration)
- Add `validate/psirt/run.sh` and 11 non-regression cases of the psirt engine
- Add `OS_CMP` version comparisons (`eq`, `lt`, `le`, `gt`, `ge`, `between`, optional `platform` regex) to `test_generic_psirt.gawk.template`, with `version_cmp()` and `check_psirt_config()` validation
- Add `validate/psirt/12_os_cmp`, `13_os_cmp_bad_operator` and `14_os_cmp_bad_range` non-regression cases of `OS_CMP`
- Add `CVEyyy_xxxm4_psirt.<supplier>.gawk.include.m4` demo for the 15 psirt suppliers, same results as `CVEyyy_xxx_psirt` (cisco, juniper, fortios, panos, sros, 6wind, ekinops, iptables use `psirt_os_between`)
- Add `m4/cawk_psirt.m4`: `psirt_begin`/`psirt_end`, `psirt_device`, `psirt_os`, `psirt_os_(eq,lt,le,gt,ge,between)`, `psirt_line`, `psirt_block`, `psirt_block_line`, `psirt_logic` with automatic indexes and named lines/blocks
- Add `validate/censor/run.sh` and 79 cases (`cases.tsv`) checking every section of `censor_regex.m4` at `CENSOR_LEVEL=internal` and `external`
- Extend `validate/censor/run.sh` with the `CENSOR_OUT_FILE`, standard output, multi-file `CENSOR_OUT_DIR` and `CENSOR_MODE=check` modes of `censor.gawk`
- Fix the 5 `int_*_notset.fortinet-fortios` tests reporting line `0` instead of the matching line
- Fix `crypto_isakmpkeyenc_set` (`cisco-ios`/`cisco-xe`/`cisco-xr`/`cisco-cedge`) reporting the isakmp key in clear: only `crypto isakmp key` is printed
- Fix `protocols_bgpgroupauth_set`/`protocols_bgpneighborauth_set.juniper-junos` reporting the authentication-key in clear: only the keyword followed by `...` is printed
- Fix `aaa_config_set.cisco-sdnios` checking `aaa new-model`, absent from this OS
- Fix `linevty_aclin_set.cisco-sdnios` requiring the `in` keyword after `access-class`
- Fix the `pass` message of `global_lldp_notset`/`global_sourcerouting_notset.fortinet-fortios` wrongly mentioning a mgnt interface
- Fix `global_lldp_notset.paloalto-panos` prefixing errors with an unset `interface`
- Add `CENSOR_CSV=yes` to `common/censor.gawk` (censors the error_line column of a csv report into `X.censored.csv`)

### Makefile

- Fix deadbeef/badformat/crlf filter messages (scan always performed, option only excludes the detected configs from the audit) in `cawk_filter_idx` of `support/Makefile.support.mk`
- Remove the redundant `no execution errors found` message from `cawk_check_errors_scan` in `support/Makefile.support.mk`
- Add `check_track`, `check_track_explain`, `check_track_update` and `clean_track` in `support/Makefile.support.check.track.mk`
- Fix `clean_tmp`: delete the `*.b64` files of `tmp/` (the `logo_html.b64` of the HTML report survived `gmake clean`)
- Add the `check_track` / `check_track_explain` commands to call in the `check` NOK message
- Add `clean_track FORCE=yes` at the start of `check`, skipped by `check_track` (`CHECK_TRACK=yes`, declared in `support/Makefile.support.mk`)
- Add `checkdiff/track/scripts` (`trace_shell.sh`, `env_snapshot.sh`, `explain_diff.sh`) and the `checkdiff/track/ref` reference
- Add the exit status of each phase and the last recipe line run (`last.txt`) to the trace of `trace_shell.sh`, and the snapshot of every counted phase (`cat`, `find`, `grep`, `wc -c <`), not only the `reports/*/*.csv` phases
- Add the changed phases with their command and exit status, the stopped-run diagnosis, the stale and outdated reference warnings and the `cawk-crypto-image` check to `explain_diff.sh`
- Add a `check_track` self-test: fail when the trace does not hold one line per counter of `checkdiff.new`
- Fix `email_send` zip failure branch (`exit 1` outside the `||` group, `mutt` never invoked)
- Fix `%.gawk.m4` and `%.gawk.include.m4` compilation rules: a failing `m4` removes the target (no more `|| true`)
- Fix `tests_check_nok` exit code: fails when a `cawk error:` is found
- Fix `archive_repo`/`archive_run` exit 1 when `tar` fails, `delete_audit` exit 1 when the audit does not exist
- Fix messages: `tests_run_copy <supplier>` space, `email_send done`, `database_email_add done`, `cawk error:` prefix in `check` and `git_branch_*_check`
- Fix `check`: remove the `delete_audit` calls on audits that do not exist
- Fix `check_supplier`: reject PSIRT_ONLY, STANDARD_ONLY, MAKE_PARALLEL, JSON, HTML, TIMELINE, CATALOG_BUILD, DEADBEEF, BADFORMAT, CRLF, TMP_ASSESSMENT_FILES not yes/no and MAKE_J, MAKE_LOAD_AVG, DEADBEEF_THRESHOLD_DAYS not a number
- Fix `%: %.m4` rule: a failing m4 stops the build and removes the target instead of leaving an empty file
- Fix `%.script: %.script.sh` rule: a failing cp is no longer masked
- Fix `catalog_exceptions_run`: read `exceptions/run` instead of `exceptions/run_run`
- Fix `create_audit audit= supplier=`: leave the databases untouched; `create_audit` skips the entries already present
- Fix `database_sync_add`/`database_email_add`/`database_postaudit_add`: refuse a duplicate and exit 1 on error
- Fix `email_send`: `dst=none` sends nothing, errors exit 1; `email_send_audit` follows `db_email.txt`
- Fix `check`: exit 1 when the checkdiff verdict is NOK
- Fix `view_repo`/`view_run`: apply `supplier=`
- Fix `RUN_DIRS`/`RUN_DIRS_FIND`/`list_audit`: audit names containing `run_` are kept whole
- Fix `*_run_audit` loops: a failing audit makes the target fail
- Fix `clean_logs_run_audit`: check FORCE=yes once
- Fix `sync_run`/`sync_psirt`/`postaudit_run`/`database_*.script`: a failing script exits 1, `sync_psirt` needs `audit=`
- Fix `sync_*_run`/`backup_run`/`restore_run(_audit)`/`postaudit_run`: errors exit 1
- Fix `backup_run_audit`: bounded `find` instead of `run_*` globs
- Fix `exceptions_run_audit`/`exceptions_build`: audits found in `exceptions/`; `exceptions_run_audit_copy` uses `reports/run_*`; `exceptions_run_copy` skips an unexpanded glob
- Fix `database_target_sh`: single definition in `Makefile.support.database.mk`
- Fix `censor_check`: unreadable file reported as such, not as a secret
- Fix `sync_cawk_conf.gawk` usage: 6 arguments

- Add `archive_run_audit` to `support/Makefile.support.archive.mk` (archives the reports of every `AUDIT_NAME`)
- Fix the end messages naming the wrong target (`sync_run`, `backup_run`, `tests_run_copy`) and the double space in the `audit=... do not exist ----` error (6 support files)
- Fix informational messages printed as `cawk error:` (deadbeef/badformat/crlf filter detection, `db_sync.txt` entry with sync path `none`), now `cawk warning:`
- Fix `check_deprecated_*` message missing the `----` suffix, `migrate` missing its `done` message, double space in `cawk version:`
- Fix `view_repo` printing a raw `cat: No such file` when the repo reports are missing, now a `cawk warning:` message
- Add `check_repo DEADBEEF=yes` and `check_repo BADFORMAT=yes` cases to `check`/`check_parallel`
- Add `email_send` attachments `assessment.all.summary.html` + zip when `HTML=yes`, `assessment.all.summary.txt` + zip otherwise
- Fix `email_send` export zip: only the `*.timeline.csv` when `TIMELINE=yes`, the plain csv (`security`, `audit`, `psirt`, ...) when `TIMELINE=no` (it held no csv)
- Fix `archive_repo`/`archive_run` archive size: only the `*.timeline.csv` when `TIMELINE=yes`, `assessment.all.summary.html` instead of the txt files when `HTML=yes` (txt fallback), as `email_send`
- Fix `gmake[1]: Entering directory` lines written into `assessment.all.csv` by `MAKE_PARALLEL=yes` under `gmake -C` (`--no-print-directory` on the `gen_cawk_makefile` sub-makes)
- Fix `create_audit`/`delete_audit` rebuilding the whole catalog (O(number of audits)) with the new `catalog_build_audit audit=AUDIT_NAME` (only the lines of that audit)
- Fix `SECRETSCAN=yes` censoring the per-supplier `assessment.<supplier>.*.csv` removed right after (only `assessment.all*.csv` when `TMP_ASSESSMENT_FILES=yes`)
- Fix `censor_line` generated as `if (line ~ /regex/) line = word` instead of a `.*`-wrapped `gensub` (about 87x faster), `.*` warning added to `censor_regex.m4`
- Add the `%.gawk: %.gawk.include.m4` rule (`m4` then `sed` into the untracked `*.gawk.include.gen` read by the engine), `SUPPLIER_INCLUDEM4_(REPO,RUN)_PSIRT_FILES` in `tests_target_(repo,run)`, `*.include.m4` excluded from `TESTS_*_PSIRT_M4`
- Add the removal of `*.gawk.include.gen` to `gmake clean` and to `.gitignore`
- Fix `check_supplier` accepting any `audit=` name: only letters, digits, `_` and `-` are allowed, enforced before `create_audit`, `delete_audit` and every `database_(sync,postaudit,email,collect)_(add,update,del)`
- Fix psirt tests not rebuilt when `test_generic_psirt.gawk.template` or `support/tests.sed` change (added as prerequisites of the `%.gawk: %.gawk.include` rule in `Makefile.support.mk`)
- Fix `sync_run` and the `check` sync fixture failing in the docker container (`confs` is a symlink to the volume, `../..` resolved physically): absolute `$(CURDIR)` paths in `Makefile.support.sync.mk` and `Makefile.support.check.mk`
- Add `TIMELINE=yes|no` option (default `yes`): `yes` writes the `assessment.all.*.timeline.csv` reports and keeps the csv they are built from; `no` skips the timeline reports
- Add `HTML=yes|no` option (default `no`) writing `assessment.all.summary.html` with the other reports of `check_repo`/`check_run`, through the `cawk_html_gen` macro
- Add `common/report_html.gawk.template` and `common/report_html.skeleton.html`: standalone high-level html report (counters only, summaries by risk, supplier and NIST control, filters, results by test, CSV export, print)
- Change the Status block chip order of the html report to Pass, Error, Warning, PSIRT, PSIRT not affected in `common/report_html.skeleton.html`
- Change the columns of the Summary by supplier, Summary by NIST SP 800-53 control and Results by test tables of the html report to Pass, Errors, Warnings, PSIRT vulnerable in `common/report_html.skeleton.html`
- Change the `vulnerable` and `not affected` words of the PSIRT labels of the html report (table headers, kpi boxes, status chips, risk summary, legend) to a smaller font in `common/report_html.skeleton.html`
- Add the Exceptions kpi box (`assessment.all.exception.csv`, as `number_of_*_exception` of the summary) as first box of the last kpi row of the html report, split by risk and following the risk, status, supplier, NIST, preset and search filters, in `common/report_html.gawk.template` and `common/report_html.skeleton.html`
- Add the Exceptions column after Errors to the Summary by risk, Summary by supplier, Summary by NIST SP 800-53 control and Results by test tables and to the CSV export of the html report in `common/report_html.skeleton.html`
- Change the tables of the html report from Summary by risk to Results by test to a smaller font, tighter padding, wrapping headers and a narrower compliance bar to fit the page width in `common/report_html.skeleton.html`
- Change the Description and Family cells of the Summary by NIST SP 800-53 control table of the html report to a smaller font and keep its column headers on one line in `common/report_html.skeleton.html`
- Change the Description and Family columns of the Summary by NIST SP 800-53 control table of the html report to a capped width (16em) so the Pass, Errors and other columns widen in `common/report_html.skeleton.html`
- Change the Test column of the Results by test table of the html report to a capped width (24em) and keep its column headers on one line, so the other columns widen in `common/report_html.skeleton.html`
- Change the numeric cells of the Summary by supplier, Summary by NIST SP 800-53 control and Results by test tables of the html report to a slightly smaller font in `common/report_html.skeleton.html`
- Add `rh_test()` and `rh_load_exceptions()` to `common/report_html.gawk.template`: the exceptions are embedded as `excs` (test, risk, status, lines) next to `recs`
- Add active demo exceptions `EXC-REPO-001` to `EXC-REPO-004` (high, medium, info, low) in `exceptions/repo/exceptions.cisco-ios.m4` and `exceptions/repo/exceptions.cisco-xr.m4`
- Change the kpi boxes of the html report to 3 rows of 3 (Devices / Checks / Compliance, Pass / Errors / Errors per device, Warnings / PSIRT vulnerable / PSIRT not affected), PSIRT not affected becoming its own box, in `common/report_html.skeleton.html`
- Add the `deadbeef`, `badformat` and `crlf` configuration counters of the scan reports to the html report data in `common/report_html.gawk.template`
- Add the Deadbeef config, CRLF config and Badformat config kpi boxes and the info count of the Errors kpi box to the html report in `common/report_html.skeleton.html`
- Add the `high` and `medium / low / info` risk levels under the values of the `PSIRT vulnerable` and `PSIRT not affected / skipped` kpi boxes and color the Errors, Errors per device and PSIRT vulnerable kpi values in red in `common/report_html.skeleton.html`
- Annotate the kpi boxes of the html report with the lines excluded by the filters (`N excluded by filters`, `N <risk> excluded`), so a 0 is never mistaken for a fact, in `common/report_html.skeleton.html`
- Uncheck the `info` risk and the `PSIRT not affected / skipped` status by default (initial state and Reset) in the html report in `common/report_html.skeleton.html`
- Always render the five status chips of the html report, even with no matching line, so `PSIRT vulnerable` (checked) and `PSIRT not affected / skipped` (unchecked) are always both present in `common/report_html.skeleton.html`
- Color the filter legends and labels (audit type, risk, status, supplier, NIST control, search) of the html report in orange in `common/report_html.skeleton.html`
- Color the kpi box titles and the section titles (Summary by risk to Reading notes) of the html report in orange in `common/report_html.skeleton.html`
- Add `LOGO_HTML` (default `docs/logo/logo-cawk.svg`) embedding the cawk logo in the header of the html report as a base64 data uri through `cawk_html_gen`
- Add the brand header of the html report (logo, `Network configuration compliance report` title, audit subtitle) in `common/report_html.skeleton.html`
- Color the kpi values of the html report in green (Devices, Checks, Pass, PSIRT not affected) and in red (Warnings), with the Deadbeef, CRLF and Badformat boxes green at 0 and red otherwise and the Compliance box on a red-to-green hue ramp (0-100%) and the Errors per device box on a green-to-red hue ramp (0 to the 15 critical threshold) in `common/report_html.skeleton.html`
- Detail every field of the `database_view`/`database_view_(sync,collect,email,postaudit)` header with its possible values and an example (scp and rsync collectors from a central unix/linux system)
- Add `support/Makefile.support.collect.mk` with `collect_run`, `collect_run_audit`, `database_collect_(add,update,del,sync)` and `check_collect`
- Add `COLLECT=yes|no` option (default `no`) making `sync_run` run `collect_run` first, and clean `confs/collect_<audit>`, `db_collect.txt` and the collect scope in `delete_audit`
- Add the default `db_collect.txt` entry (`collector=none args=none`) to `create_audit` (kept if present), replaced by `database_collect_add`/`update` and ignored by `collect_run`
- Add `confs/collect_*/` to `.gitignore`
- Add `database_view_collect`, show `db_collect.txt` (before `db_sync.txt`) in `database_view` and print the succinct field format of each database before its separator in `database_view`/`database_view_*`
- Fix `gen_cawk_makefile(.psirt).gawk` so concurrent generated makefiles no longer remove each other's temporary files (one `mktemp -d` directory per makefile instead of `rm -f tmp/tmp*`) and split the work per (configuration chunk, test) for real parallelism
- Speed up `check_repo`/`check_run` in parallel mode (`MAKE_PARALLEL=yes`) by running the suppliers concurrently: `check_repo` 13-15 s to 5.9 s, identical reports
- Speed up `check_repo`/`check_run` in sequential mode (`MAKE_PARALLEL=no`) by running the test execution of the suppliers concurrently (`cawk_chk_exec_run` + `wait` in `cawk_check_body`): `check_repo` 15 s to 5.4 s, identical reports
- Replace the 12 duplicated bodies of `check_repo`/`check_run` (repo|run|audit x suppliers x sequential|parallel) by one `cawk_check_body` canned recipe in `support/Makefile.support.check.scope.mk` and removing the duplicated recipes, the `Makefile` shrinking from 867 to 266 lines
- Add `CENSOR_LEVEL=internal|external` option (default `internal`) to the `censor_*` targets, checked by `check_supplier` and passed to `censor.gawk`
- Add `STANDARD_ONLY=yes` option (mirror of `PSIRT_ONLY`) running only the standard tests, rejected with `PSIRT_ONLY=yes` by `check_supplier`
- Add `support/Makefile.support.censor.mk` with `censor_repo`, `censor_run` (`audit=` optional) and `censor_run_audit`, with no Makefile variable, writing `confs/<context>/confs.<supplier>.censored`
- Add the final `cawk <target> done ----` message to every target of `support/Makefile.support.git.mk`
- Fix the `FORCE=yes` guard: `cawk error:` message and non-zero exit for `clean_orig`/`clean_force` and the `git*` targets (`gitnewbranch`, `gitinstallcicd`, `gitcommit`, `gitpush`, `gitpushbranch`, `gitpr`, `gitprmerge`, `gitmasterupdate`, `gitpushtag`)
- Add `clean_censor_repo`, `clean_censor_run` (`audit=` optional) and `clean_censor_run_audit` to `support/Makefile.support.clean.mk` (`supplier=` optional)
- Add `clean_censor_repo`, `clean_censor_run` and `clean_censor_run_audit` to `clean_force`
- Make `censor_*` depend on `database/censor/censor_regex`, built from `censor_regex.m4` by the `%: %.m4` rule
- Make `censor_*` fail on `supplier=` with no `confs.<supplier>` directory (without `supplier=` the missing ones are skipped)
- Exclude the `confs.<supplier>.censored` directories from the `catalog_*`/`catalog_exceptions_*` supplier lists and from `gitcheck`
- Add `censor_file in= out=` (one file censored into one file), `censor_stdout in=` (censored to the standard output) and `censor_check in=` (exit 1 while a text the regexes would censor is still there) to `support/Makefile.support.censor.mk`
- Add `censor_logs_repo`/`censor_logs_run` (`audit=` optional)/`censor_logs_run_audit` and `censor_report_repo`/`censor_report_run` (`audit=` optional)/`censor_report_run_audit` to `support/Makefile.support.censor.mk`, writing `logs/<context>.censored` and `reports/<context>.censored`
- Add `clean_censor_logs_*` and `clean_censor_report_*` to `support/Makefile.support.clean.mk` and to `clean_force`
- Make `delete_audit` remove the `logs/run_<audit>.censored` and `reports/run_<audit>.censored` directories
- Add `SECRETSCAN=yes`: censors the final `assessment.*.csv` into `assessment.*.censored.csv` (error_line column only), removes the originals and builds the timeline/json/html reports from them; `view_*` and the email export follow
- Add the `SECRETSCAN` value check to `check_supplier` and its status line to the `check_repo`/`check_run` output
- Add a `check_repo SECRETSCAN=yes` pass to `check` (and `check_parallel`) that verifies no uncensored csv report is left

### Database

- Add the `local` collector (`database/collectors/local.collector.sh`, `source_path=LOCAL_DIR`): copies with `cp -p` the files of a directory of the cawk machine into `confs/collect_<audit>`
- Extend `censor_regex.m4`: MONITORING (`rocommunity`/`rwcommunity`, `createUser`, trap `community`), SECRET (`authpwd`/`privpwd`/`auth-pass`/`priv-pass`, `psk`, `wpa-psk`, `wpa-passphrase`, `set-key`, `bind-password`/`bind-pw`, HSRP/GLBP `authentication`) and URL credentials `scheme://user:pass@`

- Fix `psirt_os_inventory_scope.txt`: `conf_psirt_cisco-ios_vuln`/`_fixed` declare `15.1`/`17.1` (were `1.0`/`2.0`): `vuln` matches the cisco-ios `OS[1]` pattern, `fixed` matches none
- Fix `catalog_build_db.gawk.template` lowercasing the test name in `db_info.txt`: the 17 psirt tests (`CVE…`) keep their case, identical in the csv, json, txt and html reports and found by the html/report catalog lookups
- Add to `censor_regex.m4` the `password-hash`/`expert-password-hash`/`grub2-password-hash`/`phash` keywords and two generic hash-format rules (`$1$ $5$ $6$ $8$ $9$ $y$ $2a$`, `grub.pbkdf2.sha512`), and restrict the `community` rule to indented lines (BGP communities kept)
- Add 8 cases (5 censor, 3 keep) to `validate/censor/cases.tsv`
- Add `database/db_collect.txt` (audit collector args) and `database/collectors/` (`scp` and `rsync` collectors fetching the confs from one central unix/linux system with `host=`/`user=`/`remote_path=`/`key=`/`options=`, `collector_common.sh`; the copy is automatic), external optional scripts filling `confs/collect_<audit>`
- Add `COLLECTORS_PATH` to `support/Makefile.support.mk` and `database/include/scripts_config.sh`
- Add a fourth optional argument (the replacement word, `CENSORED` by default) to the `cawk_censor.m4` macros, `censor_regex` lines become `<level><tab><word><tab><regex>`
- Generate `censor_regex` as gawk code (regex constants, `censor_apply()`) included by `censor.gawk` instead of loading dynamic regexes, `censor_repo` 12 s to 1.9 s on the demo confs
- Remove `CENSOR_REGEX_FILE` from `censor.gawk`, add `%SED_CENSOR_REGEX_PATH%` to `tests.sed`
- Add `database/censor/censor_regex.m4` (censor macros calls) built into `censor_regex` (one regex per line)
- Merge the syntaxes of every supplier into one regex per section of `censor_regex.m4` (ADMIN, AUTHENTICATION, CRYPTO, SECRET, MONITORING), starting from the existing regexes, `service password-encryption` still censored
- Add the sections CERTIFICATE (`internal`), IDENTITY and TOPOLOGY (`external`) to `censor_regex.m4`

### Build

- Fix `common/report_html.skeleton.html` to check the info risk and the PSIRT not affected / skipped status by default
- Fix `common/report_html.skeleton.html` summary by risk: pass first, PSIRT split in PSIRT vulnerable and PSIRT not affected, drop the skipped wording
- Fix `number_of_psirt` in `common/report.gawk.template` to count only high risk (vulnerable) PSIRT results, as the html report does
- Add `number_of_psirt_clear` in `common/report.gawk.template` for the PSIRT results not affected or skipped
- Fix `number_of_nist_warning` in `common/report.gawk.template` to stop counting PSIRT results
- Add `banner` block exclusion to `badformat_cawk_conf.gawk.template`
- Fix `badformat_cawk_conf.gawk.template`: ignore indented `!` comment lines
- Fix `gen_cawk_makefile.gawk` and `sync_cawk_conf.gawk` usage errors: `cawk error` message then `exit 1` (was `exit 0`)
- Fix `psirt_block_line()` of `m4/cawk_psirt.m4`: undeclared block stops `m4` (`m4exit(1)`)
- Fix `sync_cawk_conf.gawk`: quote the `cat`, `find`, `mkdir` and `ln -s` arguments with `shell_quote()`, close the `cat` pipe with `close(cmd)`
- Fix `deadbeef_cawk_conf.script.sh`: remove the duplicated `days` in the old configuration message
- Fix `rm_semicolon()` comment in `common.gawk.template`: semicolons are removed, not replaced
- Fix `report_html.gawk.template` and `report_html.skeleton.html`: only `psirt` at `high` risk is a vulnerability, `info`/`low`/`medium` are "not affected / skipped"
- Fix `common/report_sumjson.gawk.template`: the `exceptions purposes` section is now an array of `{audit, supplier, id, purpose, rules}` objects (was the template comment lines parsed as key/value pairs)
- Fix `find` on `confs`, `tests`, `reports`, `database` in `Makefile.support.backup.mk`, `Makefile.support.check.mk`, `Makefile.support.clean.mk`, `Makefile.support.tests.mk`: `-H`, the persistent volume of the container links these directories (`backup_run_audit` archived no file)
- Fix `docker/Dockerfile`: add the packages `sed`, `rsync`, `openssh-client`, `zip`, `mutt`, add `COPY roles` and `COPY Makefile.cawk.version`
- Fix `docker/Dockerfile`: add `COPY validate`, drop the 17 redundant per-file `COPY support/Makefile.support.*.mk` lines
- Add `common/censor.gawk.template`: applies the regexes of `censor_regex` (group 1 kept, the rest of the match censored), with no password/monitoring block
- Add `CENSOR_OUT_FILE` (the mode censor writes one file into one file) and `CENSOR_MODE=check` (nothing written, exit 1 when a line would still be censored) to `common/censor.gawk.template`
- Add `m4/cawk_censor.m4` with the `censor_after`, `censor_match`, `censor_line` and `censor_ignore` macros, and the optional 2nd argument `lowercaseuppercase` (case-insensitive regex)

### Docs

- Add a `Code Quality` section (robust code, performant code, tests following the format and the logic of the existing tests) to `docs/CAWK_CODE_RULES.md`
- Add `Package Safety` (destructive targets gated on `FORCE=yes`, no network in the self-tests, secrets, PSIRT fixtures), the determinism and `check` counter invariants, the generated-file, message and shell-script conventions to `docs/CAWK_CODE_RULES.md`
- Rename `memory/CAWK_CODE_RULES.md` to `docs/CAWK_CODE_RULES.md`, references updated in `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`, `README.md`, `docs/CAWK_OPTIONS.md`, `support/Makefile.support.mk`
- Rename `logo/` to `docs/logo/`, references updated in the `LICENSE`, `README.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `AUTHORS.md`, `ChangeLog.md` headers, `docs/CAWK_OPTIONS.md`, `support/Makefile.support.mk` (`LOGO_HTML`)
- Add `COPY docs` to `docker/Dockerfile` (the logo of the html report and the docs imported by `CLAUDE.md` were missing from the image)
- Add `docs/CAWK_SED_PLACEHOLDERS.md`, `docs/CAWK_OPTIONS.md`, `docs/CAWK_DATABASE_FORMAT.md`, split from `CLAUDE.md` which now imports `memory/CAWK_CODE_RULES.md`
- Add `docs/audits/` for the Makefile and package audit reports
- Add `AGENTS.md` at the repository root pointing to `CLAUDE.md` (technical reference) and `memory/CAWK_CODE_RULES.md` (development rules)
- Fix help: add FORCE=yes, the git*, roles_*, nist_coverage_*, catalog_build_*, exceptions_build_*, exceptions_run_audit, check_*, clean_tmp, tests_target_*, database_target_sh targets; remove the duplicated exceptions_build and the wrong `view_` prefix, `view_run_error` directory and `cakw` typo
- Fix README: backup file names, database script and scope paths, `.all.deadbeef.csv`, timeline reports list, postaudit `update`, catalog_build and exceptions_build_repo descriptions, DEADBEEF typo, email database quotes, run_audit step numbering
- Add README: MAKE_FILES_PER_TARGET_PSIRT, MAKE_FILES_PER_TARGET_MAX, CATALOG_BUILD, TMP_ASSESSMENT_FILES, ARCHIVE_OLDER_DAYS, HTML default, mutt and zip prerequisites
- Add CLAUDE.md: FORCE=yes requirement
- Document the psirt risk levels in `README.md` (cawk psirt tests, assessment format) and `CLAUDE.md` (PSIRT & Include Tests)
- Add the `cawk workflow` chapter to `README.md` (collect, sync, align, audit, read, share, keep) with a drawing per step
- Add the final HTML report (`HTML=yes`, `assessment.all.summary.html`) to the README workflow: big picture, new step 8 and daily run
- Document the optional collectors (`database/collectors`, `db_collect.txt`, `COLLECT`, `COLLECTORS_PATH`, `confs/collect_<audit>`) in `README.md` and `CLAUDE.md`
- Document the `censor_*`/`clean_censor_*` targets and the `censor_regex.m4` macros in `CLAUDE.md`, `README.md` and the `gmake` help
- Add an optional third argument `internal` (default) or `external` to every censor macro of `m4/cawk_censor.m4`, generated as `<level><tab><regex>` and filtered by `common/censor.gawk.template` (`external` applies internal and external regexes, `internal` only the internal ones)
- Describe cawk as a network configuration compliance checker and censor in the `gmake` help logo, `README.md`, `CLAUDE.md` and `SECURITY.md`
- State in `CLAUDE.md`, `README.md`, the `gmake` help and `Makefile.support.censor.mk` that `database/censor/censor_regex.m4` is the only file to edit for the censor module, and document `censor_line` and the `lowercaseuppercase` argument in `CLAUDE.md`
- Document the new censor usages (`censor_file`, `censor_stdout`, `censor_check`, `censor_logs_*`, `censor_report_*`) in `CLAUDE.md`, `README.md` and the `gmake` help

### CI/CD

- Bump `softprops/action-gh-release` to `v3` (Node 24) and pin the `release.yml` runner to `ubuntu-24.04` in `.github/workflows/` and `cicd/`

---

## [v4.0.0] - october 2026

### Makefile

- Add `gitcheck_orthogonality` (called by `gitcheck`, replaces the weak metadata check): per-tag metadata, `@risk_level` values, `%SED_*%` placeholders, Make/shell path variables, `SUPPLIER_SCOPE` vs repo directories, psirt twins
- Add `gitcheck` section failing on `run_*` directories in `logs`/`reports`/`tests`/`exceptions`/`confs` absent from `list_audit`
- Trace previously silent `sync_run`'s `sync_cawk_conf.gawk` call and final-report generation (`report.gawk` family) to `.err` logs
- `check_repo`/`check_run` call `clean_logs_repo`/`clean_logs_run FORCE=yes` at the start of each run
- Harden `exceptions_run`/`exceptions_repo` m4 compilation against silent EMFILE/ENFILE failures (atomic temp-file + exit-status checks)
- Fix `check` self-test leaking non-numeric text (dates, hashes) into `checkdiff.new`, causing spurious daily `NOK`
- Add end-of-run error summary (`cawk_check_errors_scan`) to `check_repo`/`check_run`
- Add `exceptions_run_audit` target (all named audits in one call)
- **Breaking change:** rename `PSIRT` option to `PSIRT_ONLY`; old name now rejected with `exit 1`
- Show `(MAKE_PARALLEL=... PSIRT_ONLY=...)` in the `cawk compute ...` messages
- Show the controlling option in temp-file/JSON report messages
- Report deadbeef/badformat/crlf filter status and counts via new `cawk_filter_idx` macro
- Add crlf detection (`crlf_cawk_conf.gawk.template`, `CRLF` option, forced `yes` by default)
- Add badformat detection (`badformat_cawk_conf.gawk.template`, `BADFORMAT` option)
- Add `database_view_sync`/`database_view_email`/`database_view_postaudit` targets
- Add ASCII banner to `gmake help`
- Fix broken symlinks in `sync_cawk_conf.gawk.template` for relative `dir=` paths (missing one `../`)
- Make `check_deprecated_repo`/`check_deprecated_run` non-blocking; add success message
- Add `FORCE=yes` guard to `clean_logs`/`clean_logs_repo`/`clean_logs_run`
- Add obsolete-`.gawk` detection to `gmake clean`
- Add deprecated-function source-quality gate (`check_deprecated_repo`/`run`, wired before `tests_repo`/`tests_run`)
- Fix `sync_run` running `database_sync.script` unconditionally, even without `audit=`
- Fix literal `\n` in `sync_teststoconfs_run`/`sync_exceptionstoconfs_run` echoes
- Add `gmake check` coverage for `sync_run`, `database_email_*`, `database_postaudit_*`
- Fix `exceptions_repo`/`exceptions_run` silently swallowing `m4` failures (ARG_MAX-unsafe `$(foreach)` replaced by a shell loop + `.err` check)
- Add `RUN_DIRS_FIND` and switch 11 `for x in $(RUN_DIRS)` call sites to a shell-level loop (ARG_MAX safety at audit-count scale)
- Batch `check_deprecated_*`/deadbeef scan/`clean`'s `touch` with `find -exec ... {} +`; drop 4 processes per compiled test in the `%.gawk` pattern rules; disable implicit rules (`MAKEFLAGS += -r`)
- Fix `view_run audit=X`/`migrate` error branches masking failure via a standalone `exit 0`
- Fix `restore_run` (no `audit=`) creating a stray `confs/run_` directory
- Fix named-audit deadbeef skip condition missing PSIRT-only suppliers (`cawk_deadbeef_scan_guarded`)
- Fix `check_run audit=X supplier=Y` running the deadbeef scan/exception filtering on a missing supplier directory
- Fix `sync_run`'s `cd ... && script && cd ../..` leaving the shell in the wrong directory on failure (now a subshell)
- Fix `nist_coverage_repo`/`run` counting controls across every context instead of the current one (unanchored field 1/2 matches)
- Fix `.PHONY` typo `clean_roig_info` → `clean_orig_info`
- Fix `gitcheck` unquoted `find` pattern and wrong `*.script` listing
- Fix `view_repo_error`/`view_run_error` `supplier=` filter (empty-alternation regex matched everything)
- Fix `check_repo`'s audit-misuse guard masking failure via `exit 0` → `exit 1`
- Fix literal `\n` in `database_view`/`check_repo` echoes
- Add `TODAY` computed once per invocation, replacing repeated `$(shell date ...)` calls
- Simplify `postaudit_run_audit`/`sync_run_audit`/`view_*_error`/`database_view`: drop unnecessary `cat` subprocesses
- Fix `check_run`'s audit-existence guard evaluated at parse time instead of runtime (chained `create_audit check_run` saw stale state)
- Fix `create_audit`/`delete_audit` error branches masking failure via `exit 0` → `exit 1`
- Fix `database_email_add`/`update` missing audit-existence guard (ghost `db_email.txt` entries)
- Reorder `check_repo`/`check_run` prerequisites: `check_supplier` now runs first
- Add `MAKE_FILES_PER_TARGET_MAX` (2000) safety ceiling against `ARG_MAX` in parallel mode
- Capture stderr to `logs/*.err` (was `2>/dev/null || true`, or unconditional success for `restore_run`) across test execution, deadbeef/badformat/crlf scans, backup/restore/archive, email, sync/postaudit, catalog precompute, and PSIRT parallel generation; harmonize failure messages on `cawk error:`
- Fix `ARG_MAX` risk in sequential test execution: replace Make-level `$(foreach)` expansion with a shell-level loop
- Scope all `*.err` logs under `logs/repo`, `logs/run`, or `logs/run_<audit>` to mirror `reports/`; add `clean_logs_repo`/`clean_logs_run`/`clean_logs_run_audit` targets

### Tests

- Add interface name to the `error` line of `int_ipv6redirects_notset` (`cisco-ios`, `cisco-xe`, `cisco-xr`)
- Add interface name to the `error` line of `int_allowall_notset` and `int_allowforbidproto_notset` (`cisco-viptela`)
- Speed up `cawk_hypercube_rules_assessment` in `common_hypercube-lib.gawk.template` (flat cube arrays, hoisted rule fields, memoized ip/net conversion), ~6x faster on large `acl_configconsistency_set` filters with identical reports
- Align all 420 `@nist800-53_ref` tags with `database/db_nist800-53.txt` (id, category and description now identical; 3 Junos 4-field refs and 8 divergent descriptions fixed)
- Harmonize the NIST control per check across suppliers (`global_duplicaterule_notset`, `global_rulelog_set`, `global_http_notset`, `ntp_ip_set`, `snmp_v3user_set`, `*lldp*_notset`, `int_icmpunreachable_notset`, `global_defaultpolicy_set`); `tcl_script_notset` now maps to CM-7
- Remove `;` from 23 `@description`/`@actions` tags (it is the `db_info.txt` field separator)
- Fix message typos in `syslogd_enable_set.fortinet-fortios`, `line_aclin_set.cisco-xr` and `global_ipioclist_set` (checkpoint/iptables/packetfilter)
- Fix `global_defaultpolicy_set.packetfilter-fwcli` reporting "policy option limit" for every option
- Fix `protocols_lldpcdp_notset.juniper-junos` message prefixed by an unset variable and pass reported with line 1
- Fix `%SED_OLD_CRYPTO%` missing an older algorithm at end of line (`md5`, `sha1`, `3des-cbc`) and `tlsv1.0`/`tlsv1.1` (11 `*oldercryptoalg_notset` tests)
- Fix `%SED_AUTHUSER_CISCO%`/`_CEDGE`/`_HUAWEI`/`_JUNI`/`_VIPTELA%` accepting any name starting with `admin` (`administrator2`, `adminhack`); anchor the Viptela `aaa_user_notset` user match
- Fix `global_passwordpolicy_set.checkpoint-fwcli` passing when only some of min-length/complexity/history are configured; report each missing option separately
- Extend `check_test.gawk` to reject tests without `ENDFILE` or without any `print_err()` call, and read every `print_err()` (spaces, multi-line, several per line, non-literal test name)
- Extend `check_test.gawk` to compare `@test_name`, `@supplier` and the filename supplier suffix with the file and its `tests.<supplier>` directory
- Fix `check_test.gawk` flagging `debug` inside `print_err()` messages; remove its dead code (`count_func_args`, unused variable tracking) and `FIX n` history comments
- Fix `snmp_v1v2rw_notset.juniper-junos` never matching Junos `authorization read-write`
- Fix `snmp_v3host_set.cisco-viptela` counting a `host` outside the `trap` block (m4 `trap` block had no end hook)
- Fix block state leaking between config files (reset in `BEGINFILE`) in 19 tests: fortinet-fortios `fw_*`, paloalto-panos `aaa_authprofile`/`login_banner`/`snmp_*`, juniper-junos `aaa_user`/`ntp_ip`/`snmp_v1v2rw`/`snmp_*viewdefref`/`acl_configconsistency`, cisco-viptela `aaa_authorder`/`aaa_user`/`snmp_v1v2rw`
- Fix silent results: `fw_lastrule_set.fortinet-fortios` (error without policy), `protocols_bgpgroupauth_set`/`protocols_bgpneighborauth_set` (juniper-junos), `global_sshratelimit_set` (iptables-fwcli, packetfilter-fwcli) and `global_icmpratelimit_set.iptables-fwcli` (pass when nothing to check)
- Fix `fw_allall_notset.fortinet-fortios` missing all/all/ALL accept policies (verdict now taken at `next`, since FortiOS writes `set action` before `set service`)
- Fix `linevty_aclin_set`/`linevty_aclout_set` (cisco-ios, `linevty_aclin_set.cisco-sdnios`) accepting an access-class of the opposite direction
- Fix `crypto_isakmpkeyenc_set` (cisco-ios/xe/xr/cedge) accepting cleartext `key 0` and digit-only keys (only `key 6` is encrypted)
- Fix `ntp_ip_set` (cisco-ios/xe/cedge) missing `ntp server vrf <name> <ip>`
- Fix `snmp_v1v2rw_notset` (cisco-ios/xe/xr/cedge/sdnios) matching `RW` inside community names
- Fix `aaa_classdefref_set.juniper-junos` reporting Junos predefined classes (`super-user`, `operator`, `read-only`) as undefined
- Fix `int_proxyarp_notset.juniper-junos` (`proxy-arp` at unit level) and `int_directedbroadcast_notset.juniper-junos` (`targeted-broadcast`) never matching Junos syntax
- Fix `services_ssh_set.juniper-junos` broken `%SED_BK_JUNI%` placeholder
- Fix `int_arpproxy`/`int_directbroadcast`/`int_ipredirects`/`int_lldp` (huawei-vrp) never closing interface blocks (`#` terminator)
- Fix `lldp_system_notset.nokia-sros` reporting active LLDP as `pass`
- Fix `aaa_server_set`/`login_logenable_set` (ekinops-oneos) reporting a missing configuration as `pass`
- Fix `global_ntp_set` (ntp `enabled off` seen as active), `global_passwordpolicy_set` (spurious "complexity unknown") and `global_ruleinfo_set` (`warning` instead of `pass`) in checkpoint-fwcli
- Fix `global_statefulrules_set.iptables-fwcli` rejecting `RELATED,ESTABLISHED` order and `global_sshratelimit_set.iptables-fwcli` silent on rate-limited ssh accept
- Fix `global_ipioclist_set` (iptables-fwcli, packetfilter-fwcli) analysing only the last line of multi-line rules
- Fix `global_basicrulecheck_set` (valid `on`/`inet6`/`proto`/`from`/`to`/`return-*` flagged), `global_ruleinfo_set` (`pass in all` missed) and `global_tabledefref_set` (pass emitted after error) in packetfilter-fwcli
- Fix `system_networkstackipcompliant_set.6wind-linux` unbalanced block-exit regex
- Fix `aaa_config_set.cisco-xe`/`cisco-xr` never reporting a missing `(tacacs|radius) server` (`pass_serv` typo for `pass_ser`)
- Fix `linevty_sshinput_set.cisco-ios`/`linevty_sshoutput_set.cisco-ios` being metadata-only (no logic), ported from cisco-xe
- Fix infinite loops in `routing_communitydefref_set.juniper-junos` (`default` in policy list), `global_defaultpolicy_set.packetfilter-fwcli` and `global_rulevarinfo_set.packetfilter-fwcli` (unterminated `{ ... }` macro)
- Rename `aaa_config_set`/`aaa_user_notset`/`ntp_enablestatus_set` from `.fortinet` to `.fortinet-fortios` (supplier naming convention)
- Fix `global_chaindefref_set.iptables-fwcli` missing `iptables -t <table> -N` chain definitions and `-g` (goto) references
- Fix `fw_lastrule_set`/`fw_anyany_notset`/`fw_forbidproto_notset` (paloalto-panos) leaking block state from one config file to the next
- Fix `global_snmpcustforbidcommunity_notset.6wind-linux` rejecting a destination that ends at `port 162`
- Fix `ntp_ip_set.nokia-sros` NUL character in server regex and `routing_communitydefref_set.juniper-junos` unescaped `+` in community regex
- Remove unused variables in `global_logging_set.cisco-viptela`, `global_trusthost_set`/`global_tlsminversion_set` (fortinet-fortios), `global_adminlockout_set.checkpoint-fwcli`, `global_snmpcustforbidcommunity_notset.6wind-linux`, `global_rulevarinfo_set.packetfilter-fwcli`, `acl_configconsistency_set.cisco-xr`
- Fix `global_snmpcustforbidcommunity_notset.6wind-linux` message typo and add missing `@authors` to `routing_communitydefref_set`/`routing_ribgroupdefref_set` (juniper-junos)
- Fix `acl_configconsistency_set` destination-port parsing (cisco-ios/xe/cedge/xr): decode `range`/`gt`/`lt`/`neq`, not just `eq`
- Fix `acl_configconsistency_set` ICMP type/code false positives across 6 suppliers via new `cawk_icmp_overlap()`
- Fix `acl_configconsistency_set.packetfilter-fwcli` ignoring pf.conf line continuations
- Fix `acl_configconsistency_set.huawei-vrp` rule parsing (`ocal_current` typo, literal `eq` port, protocol regex swallowing `source`)
- Fix `acl_configconsistency_set` (6 suppliers) silently skipping the last ACL of a file; fix cisco-xr ACL name field
- Add `acl_configconsistency_set.juniper-junos` (10th supplier) with a 26-scenario fixture
- Add `acl_configconsistency_set` to checkpoint-fwcli and iptables-fwcli (9th/8th suppliers) with fixtures (22/14 scenarios)
- Add `conf_acl_consistency` non-regression fixtures for the 7 remaining `acl_configconsistency_set` suppliers
- Fix `report_timeline.gawk.template` unclosed `date` pipe
- Fix `test_generic_psirt.gawk.template` leaking a `grep` pipe on the not-found path
- Add `lineaux_loginauth_set`/`linevty_loginauth_set` (cisco-ios/xe/cedge), `aaa_configlogin_set.cisco-xr`
- Fix `linevty_loginauth_set`/`lineaux_loginauth_set`: skip `transport input none`
- Add `int_ipv6redirects_notset` (cisco-ios/xe/xr)
- Add `int_cdpenable_notset`/`int_directedbroadcast_notset`/`int_ipredirects_notset`/`int_ipunreachables_notset`/`int_proxyarp_notset` (cisco-xr)
- Add `crypto_isakmpkeyenc_set` (cisco-ios/xe/xr/cedge): require type-6 encrypted ISAKMP pre-shared keys
- Fix `snmp_v1v2_notset`/`snmp_v1v2rw_notset`/`snmp_v1v2forbidcommunity_notset`: report every matching community line, not just the first
- Fix `int_ipv6redirects_notset`: skip Loopback/shutdown interfaces, report the offending address
- Fix `int_*_notset` interface tests (cisco-ios/xe/cedge, huawei-vrp): skip `shutdown` interfaces
- Fix juniper-junos `int_directedbroadcast_notset`/`int_proxyarp_notset`/`int_redirects_notset`/`int_unreachables_notset`: exclude `inactive:` interfaces at the begin hook
- Add `conf_acl_consistency_big` (~2000 lines, known error count) to the 9 `acl_configconsistency_set` suppliers to measure test run time at scale

### Database

- Add `database/include/scripts_config.sh`, a POSIX-shell mirror of the Make path variables
- Add `db_sync.txt` field 7 `regexinventoryexclude` (scope-file exclusion regex)
- Rename `db_sync.txt` field 3 `device_regex` → `inventory_regex`; now filters scope-file lines, only when `scope_file` is set
- Rename `database_sync_add`/`update` param `regex=` → `regexinventory=`

### Supplier

- Add supplier `cisco-sdnios`: register in `SUPPLIER_SCOPE`, sample confs, `linevty_aclin_set` test, exceptions file
- Add 5 ported cisco-sdnios tests (`acl_defref_set`, SNMP v1v2 forbid/RW community, `aaa_user_notset`, `aaa_config_set`)
- Add cisco-sdnios detection to `sync_cawk_conf.gawk` (`system-user`/`! Version` + `line vty` markers)
- Fix missing `dst_prefix_cisco_sdnios` mapping: sync could detect cisco-sdnios but never routed configs to it

### Docs

- Add CLAUDE.md golden rule for `acl_configconsistency_set.<supplier>`: call `cawk_add_hypercube_rules()` directly, never through a per-supplier wrapper
- Add CLAUDE.md section on Make ↔ shell path-variable consistency

### CI/CD

- Upgrade `actions/upload-artifact` v5→v7 for Node.js 24 compatibility

---

## [v3.9.0] - august 2026

### Build

- Move all `Makefile.support.*.mk` files into `support/` directory for centralized organization; update `Makefile` (18 includes), `Makefile.docker` (1 include), and `docker/Dockerfile` (18 COPY directives) to reference new paths; update CLAUDE.md and README.md documentation tables
- Add FORCE=yes requirement to `clean_orig` target to prevent accidental deletion of .orig backup files; matches pattern of `clean_force` target
- Move `Dockerfile` and `dockerfile_cawk_run.sh` into a new `docker/` directory; update `Makefile.docker` to build with `-f docker/Dockerfile` (build context unchanged at repo root)
- Fix CI workflows: bump `actions/upload-artifact` v4→v5 (test.yml) and `actions/checkout` v4→v5 (release.yml) to run on Node.js 24 and clear the Node.js 20 deprecation warnings

### Tests

- Add `m4_cawk_exception_prefixsuffix` macro to generate exceptions with configurable field prefixes and suffixes
- Update all `repo` exception contexts to use the new macro in inactive `dnl` examples

### Docs

- Reorder Makefile.support.help.mk sections to follow the real audit workflow: SYNC → TESTS → EXCEPTIONS → CHECK → VIEW → EMAIL → POST AUDIT → BACKUP AND RESTORE → DATABASE → CATALOG; add the missing `CAWK POST AUDIT` section documenting `postaudit_run` and `postaudit_run_audit`
- Reorder README top-level `# cawk ...` action sections (sync → psirt → email → postaudit → backup/restore → catalog → Makefile) to match the reordered help output; add a dedicated `# cawk postaudit audit=AUDIT_NAME assessment` section (previously undocumented as a standalone workflow step)
- Fix README: correct NIST 800-53 family count from 17 to 16 to match report.gawk.template
- Document previously undocumented assessment report fields (number_of_confs, number_of_checks, exceptions and NIST-scoped counters) in README
- Document the `error stats` report section and the literal section headers of the assessment summary report in README
- Fix README and report.gawk.template: recalibrate error_avg_perdevice thresholds from [0,0.1)/[0.1,0.6)/[0.6,1]/>1 to [0,1)/[1,5)/[5,15]/>15 for realistic reporting
- Rename the NIST coverage indicator to `nist_ref_coverage` and use lowercase family names
- Move `security_info_compliance` into a dedicated information key indicators section before NIST indicators
- Rename NIST report variables from `official` to `reference` without changing coverage results
- Align README indicator formulas, fallback behavior, and NIST family output examples with the report template

---

## [v3.8.0] - july 2026

### Build

- Fix CI workflows: bump `actions/upload-artifact` v4→v5 (test.yml) and `actions/checkout` v4→v5 (release.yml) to run on Node.js 24 and clear the Node.js 20 deprecation warnings

### Fixed

- Fix sync targets: keep 3 backup archives per supplier instead of 3 globally; `sync_teststoconfs_run` and `sync_exceptionstoconfs_run` now iterate cleanup by supplier to prevent unrelated suppliers' backups from evicting each other
- Fix iptables-fwcli tests: refine NIST 800-53 mappings for chain reference validation (CM-6), default policy enforcement (SC-7), and duplicate rule detection (CM-6); improve chain name pattern matching to accept hyphens in custom chain names
- Fix security_compliance calculation: normalize divisor with weighted severity (3×high + 2×medium + 1×low) for consistent metric
- Fix error_high_ratio: exclude info findings from denominator to avoid artificially lowering the ratio
- Fix report BEGINFILE file-type detection: reset all flags in every branch to prevent misclassified counts when file order varies or a file is missing
- Fix report severity counting: read risk_level from its field instead of substring-matching the whole record, so error_line content containing severity words no longer double-counts; consolidate 16 pattern rules into the status rules
- Fix number_of_error percentage: include psirt in the denominator so pass/error/warning/psirt percentages share the same base and sum to 100%
- Remove dead code in report: unused tests[] array and is_covered variable
- Fix global_snmpforbidcommunity_notset.6wind-linux: quote risk_level "high" in pass print_err (unquoted variable produced an empty risk field)

### Changed

- Fix lineaux_aclin_set.cisco-ios: treat `transport input none` and `no exec` as a validated exception (aux port disabled for management, so an inbound ACL is not required) to avoid false-positive errors
- Fix lineaux_aclout_set.cisco-ios: treat `transport output none` and `no exec` as a validated exception (aux port disabled, so an outbound ACL is not required) to avoid false-positive errors
- Fix linevty_aclin_set.cisco-ios: treat `transport input none` and `no exec` as a validated exception (vty line disabled, so an inbound ACL is not required) to avoid false-positive errors
- Fix linevty_aclout_set.cisco-ios: treat `transport output none` and `no exec` as a validated exception (vty line disabled, so an outbound ACL is not required) to avoid false-positive errors
- Fix lineaux/linevty aclin/aclout tests for cisco-xe: apply the same disabled-port/line validated exception (`transport input/output none`, `no exec`) as cisco-ios to avoid false-positive errors
- Fix line_aclin/line_aclout tests for cisco-xr: treat `transport input none` / `transport output none` as a validated exception; `no exec` is intentionally omitted as it does not exist in IOS XR
- Centralize severity weights (high=3, medium=2, low=1) as named variables in report indicators
- Recalibrate error_avg_perdevice rating scale to realistic bands (0-1/excellent;1-5/good;5-15/average;15+/critical); previous scale flagged nearly all real assessments as critical

### Added

- Add security_info_compliance metric: separate indicator for informational findings (no artificial score inflation), labeled informational only without compliance rating scale

### Docs

- Add exact security indicators formulas to README: security_compliance, security_info_compliance, error_avg_perdevice, and error_high_ratio with precise mathematical expressions and interpretation scales
- Add "Understanding Assessment Reports" guide: interpret four security indicators together and benchmark compliance posture
- Add detailed "Report Breakdown Details" section: explain per-risk-level statistics and what each metric reveals about infrastructure security
- Add NIST 800-53 coverage explanation with all 17 family names, codes, and example controls; clarify family-level vs overall coverage metrics
- Add "Deadbeef Concept Clarification" section: explain stale configuration detection, two operating modes (include/exclude), and practical use cases
- Add "Supported Suppliers" section: list all 15 network platforms and directory organization pattern
- Add "Test Metadata Tags Reference": complete guide to required @tags, format rules, multi-aspect tests, and example test header

### Tests

- Add `global_stealthrule_set` test for checkpoint-fwcli: verify a stealth rule dropping traffic destined to the gateway itself is present in the rulebase (NIST SC-7)
- Add `global_telnet_notset` test for checkpoint-fwcli: verify telnet management access is disabled per CIS Gaia benchmark, cleartext credentials must not be used (NIST SC-8)
- Add `global_inactivitytimeout_set` test for checkpoint-fwcli: verify clish inactivity-timeout and WebUI session-timeout are set, warn above CIS recommended 10 minutes (NIST AC-11)
- Add `global_remotesyslog_set` test for checkpoint-fwcli: verify a remote syslog server is configured for centralized log retention (NIST AU-4)
- Add `global_adminlockout_set` test for checkpoint-fwcli: verify Gaia password-controls deny-on-fail lockout is enabled, disabled by default it allows unlimited brute-force attempts (NIST AC-7)
- Add `global_adminlockout_set` test for fortinet-fortios: verify admin account lockout threshold is configured to safe value (1-10 attempts) to prevent brute-force attacks (NIST AC-7)
- Add `global_admintimeout_set` test for fortinet-fortios: verify idle admin session timeout is configured to safe value (1-30 minutes) to prevent unattended session exploitation (NIST AC-11)
- Add `global_httpsonly_set` test for fortinet-fortios: verify HTTPS-redirect is enabled and HTTP management is disabled to protect credentials in transit (NIST SC-8)
- Add `global_tlsminversion_set` test for fortinet-fortios: verify SSL/TLS minimum version is set to TLSv1.2+ to prevent downgrade attacks and known vulnerabilities (NIST SC-13)
- Add `global_trusthost_set` test for fortinet-fortios: verify every admin account restricts management access with trusthost per CIS FortiGate benchmark (NIST AC-17)
- Add `global_passwordpolicy_set` test for fortinet-fortios: verify system password-policy is enabled with minimum-length 8 or more (NIST IA-5(1))
- Add `global_chaindefref_set` test for iptables-fwcli: verify custom chains are defined and referenced correctly to detect dead code and invalid references
- Add `global_defaultpolicy_set` test for iptables-fwcli: verify default drop policies are set on INPUT, FORWARD, and OUTPUT chains to enforce implicit deny
- Add `global_duplicaterule_notset` test for iptables-fwcli: detect duplicate rules that indicate configuration drift or errors
- Add `global_icmpratelimit_set` test for iptables-fwcli: verify ICMP echo-request is rate-limited when accepted to prevent DoS attacks
- Add `global_synfloodprotect_set` test for iptables-fwcli: verify syn flood protection via limit/hashlimit on syn packets or SYNPROXY target (NIST SC-5)
- Add `global_scrub_set` test for packetfilter-fwcli: verify traffic scrub normalization with fragment reassembly is configured
- Add `global_antispoof_set` test for packetfilter-fwcli: verify antispoof rules are configured to prevent IP spoofing
- Add `global_statelimits_set` test for packetfilter-fwcli: verify state and fragment table limits are configured to prevent exhaustion attacks
- Add `global_urpffailed_set` test for packetfilter-fwcli: verify unicast reverse path forwarding check blocks spoofed packets
- Add `global_sshratelimit_set` test for packetfilter-fwcli: verify ssh pass rules use max-src-conn-rate with an overload table to block brute-force sources (NIST AC-7)

---

## [v3.7.0] - july 2026

### Performance

- Precompute catalogs once in `check_repo`/`check_run`, reducing from 32 sub-makes to 2 (~2.8x speedup)

### Added

- Add `CO_AUTHOR` parameter to `gitcommit` target in `Makefile.support.git.mk` to support flexible co-author attribution in commits (usage: `gmake gitcommit FORCE=yes CO_AUTHOR="Name <email@github.com>"`)

### Fixed

- Fix run-audit auto-discovery in containers: add `find -L` so `catalog_build`, `create_audit`, `delete_audit`, `list_audit`, audit backup, and `exceptions_build` find `run_*` audits when `tests`/`exceptions` are symlinks to the persistent volume
- Fix `check_run` shell syntax error in supplier+audit cases caused by inline Makefile comments breaking `if/fi` blocks
- Fix `database_email_add`/`update` shell syntax error by restructuring `ifeq`/`endif` to shell `if`/`fi` blocks
- Fix `Makefile.docker info` target: display actual cawk version instead of Docker version
- Fix `Makefile.docker check-system` target: wrap shell variable assignments in bash subshell to prevent variable scope issues
- Fix `Dockerfile`: add missing `COPY Makefile.docker` directive for complete image build
- Fix `dockerfile_cawk_run.sh`: prevent symlink creation failure by checking if link already exists before ln -s
- Fix `Makefile.docker remove-image-alpine` target: correct message from "remove cawk image" to "remove alpine image"
- Fix `Makefile.docker cawk-check` target: check if container exists/running instead of recreating it, create logs directory before writing
- Fix `Makefile.docker info` target: improve version display with "Version: " prefix and add docker images/containers info
- Fix `view_repo_error` and `view_run_error` targets: use aggregated assessment.all.csv instead of non-existent per-supplier CSV files

### Enhancement

- Simplify `catalog_exceptions_repo` to display exceptions from source files grouped by metadata
- Improve `cawk_check_system` output: add tool categorization (essentials/support/optional), summary count, and visual indicators (✅/❌)

### Code Quality

- Standardize `${var}` to `$(var)` syntax across all Makefile.support.*.mk files
- Refactor `ifeq`/`endif` patterns to runtime shell conditions in database, audit, archive, and other targets

### Tests

- Add `aaa_userclass_notset` test for juniper-junos: verify users have an assigned class
- Add `aaa_classpermissions_notset` test for juniper-junos: verify login classes have explicit permissions
- Add `aaa_classdefref_set` test for juniper-junos: verify login classes are defined and referenced
- Add `tcl_script_notset` test for cisco-ios/xe: verify TCL scripts are forbidden
- Add `global_scrub_set` test for packetfilter-fwcli: verify traffic scrub normalization with fragment reassembly is configured
- Add `global_antispoof_set` test for packetfilter-fwcli: verify antispoof rules are configured to prevent IP spoofing

### Build

- Rename Docker script `cawk_docker_run.sh` to `dockerfile_cawk_run.sh`
- Add missing Makefile.support.*.mk files and documentation files to Dockerfile COPY directives for complete image build
- Add git package to Alpine Dockerfile to prevent git-related warnings at container startup

### Build System Refactor

- Split monolithic Makefile into 17 modular `Makefile.support.*.mk` files (phases 1-3)
- Add standardized headers to all assessment macros in Makefile.support.mk
- Integrate assessment macros into check_repo/check_run cases, eliminating inline duplication
- Add `cawk_deadbeef_scan` foreach-safe macro for per-device deadbeef scanning
- Add `cawk_test_gen_parallel` foreach-safe macro for parallel-mode test execution
- Normalize parallel-mode execution blocks to fix drift across the 6 variants
- Decentralize `.PHONY` declarations into each support file
- Consolidate `cawk_deadbeef_idx` into unified `cawk_deadbeef_scan` macro
- Update CLAUDE.md with complete build system architecture

### Database Management

- Add `sort_database_file` macro to enforce lexicographic ordering on all database targets

### CI/CD & Git Automation

- Add GitHub Actions workflow for automated `gmake check` on every push
- Install all cawk runtime dependencies in CI (gawk, make, m4, coreutils, diffutils, grep, sed)
- Enhance `gitinstallcicd` to copy all `.yml` workflows from `cicd/` to `.github/workflows/`

### Documentation

- Add Makefile section in README describing the modular split into 17 support files

---

## [v3.6.0] - June 2026

### Makefile
-- structure --
- Improve readability and fix minor bugs
- Start splitting the Makefile into several parts for enhancement purposes
-- build --
- exceptions_build, exceptions_build_run, exceptions_build_repo now call exceptions_build_run (without audit) to handle exceptions/run/ in addition to named audits
- catalog_build, catalog_build_run, catalog_build_repo now call catalog_build_run (without audit) to handle tests/run/ in addition to named audits
-- sync --
- sync_teststoconfs_run, sync_exceptionstoconfs_run: auto-cleanup old zz.sync.save.* (keep only 3 newest) to prevent disk space accumulation
- sync_teststoconfs_run: rename test directories to zz.sync.save.*.YYYY-MM-DD instead of removing them (preserve for audit trail)
- sync_exceptionstoconfs_run: rename exception files to zz.sync.save.*.YYYY-MM-DD instead of removing them (preserve for audit trail)
-- catalog --
- catalog_exceptions_repo and catalog_exceptions_run: search suppliers in confs/ directories instead of exceptions/

### Makefile.support.mk
- Add documentation headers to Makefile.support.mk: clarify pattern rules (no .PHONY required), organize into logical sections (version, directories, suppliers, compilation, options, reporting) for improved maintainability
- Add compilation validation to Makefile.support.mk: detect silent empty/malformed .gawk files by verifying file is non-empty and has shebang
- **Phase 2.5 (Refactoring):** Add three reusable macros for check_repo/check_run duplication reduction: `cawk_summary_scope` (exception filtering + report generation + catalog), `cawk_deadbeef_idx` (deadbeef CSV + indexing), `cawk_test_execution` (test discovery + execution); eliminates ~400 LOC duplication across 12 cases

### Makefile
- **Phase 2A (Build System Optimization - Complete):** Refactor all 4 check_repo cases (no supplier/supplier × no parallel/parallel) to use new `cawk_summary_scope` macro; eliminates 64 LOC of duplicated exception filtering + report generation + catalog code; also fixes ECHO newline issue in parallel mode (was using `\n` without `-e` flag)
- **Phase 2B (Build System Optimization - Extensive):** Refactor 7 of 8 check_run cases (all non-audit paths + Cas 7 parallel supplier) to use `cawk_summary_scope` macro; eliminates ~150 LOC; remaining 4 audit cases (Cas 2, 4, 6, 8) preserve conditional `if [ -d ... ]` guards for future refactoring
- **Bug Fix (Macro Integration):** Fix shell syntax error in refactored foreach loops: change trailing `\` (Makefile line continuation) to `;\` (shell statement terminator) in macro calls within `$(foreach)` blocks to generate valid shell commands

### Makefile.cawk.version
- Improve documentation in Makefile.cawk.version: add detailed help for install/reinstall/update operations with usage examples, clarify error messages, add success confirmation output ([Makefile.cawk.version](Makefile.cawk.version) lines 1-49)
- Fix line endings: Makefile.cawk.version had CRLF line terminators (likely from Windows editing); normalized to LF. Added [.gitattributes](.gitattributes) with `* text=auto eol=lf` to enforce LF normalization across all text files and prevent future CRLF drift

### Community & Contribution Files
- Add community contribution guidelines and templates: created [CONTRIBUTING.md](CONTRIBUTING.md) (migrated from PR.howto.md, enhanced with code style guidelines and testing instructions), [SECURITY.md](SECURITY.md) (responsible disclosure policy for security vulnerabilities), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) (Contributor Covenant), [.github/PULL_REQUEST_TEMPLATE.md](.github/PULL_REQUEST_TEMPLATE.md) (PR checklist), [.github/ISSUE_TEMPLATE/bug_report.md](.github/ISSUE_TEMPLATE/bug_report.md) and [.github/ISSUE_TEMPLATE/feature_request.md](.github/ISSUE_TEMPLATE/feature_request.md) (issue templates for bug reports and feature requests). Modernized [README.md](README.md) community section to link to CONTRIBUTING.md and other governance files. Deleted PR.howto.md (content migrated to CONTRIBUTING.md)

### Makefile.docker
- Improve structure of Makefile.docker: reformatted .PHONY into grouped logical functions (help, build, volumes, images, cleanup), enhanced header documentation, add section comments for container/volume/system targets

### Scripts
- Fix catalog_build_exceptions_db.gawk: remove dependency on m4_cawk_exception macro — exceptions are now compiled based on metadata (@exception_id) alone
- Add print_err() field validation to check_test.gawk: validate both risk_level (4th arg: high, medium, low, info) and status_code (5th arg: pass, error, warning, psirt) at `gmake tests_check` time; captures errors even with concatenated message expressions

### Tests
- Add PSIRT test directories and templates for all suppliers
— Correct NIST 800-53 reference in PSIRT tests: replace AU-12 (audit) with SI-2 (flaw remediation)
- Add global_banner_set test (AC-8, high) to 4 suppliers missing it: juniper-junos, huawei-vrp, nokia-sros, ekinops-oneos
- Add new paloalto-panos tests: aaa_authprofile_set (IA-2, high), login_banner_set (AC-8, medium)

---

## [v3.5.0] - May 2026

### Package
- cawk is now managed under Claude Code

### Tests
- Update tests regexes for suppliers: cisco-ios, cisco-xe, cisco-xr
- Update all tests to include comprehensive @metadata for test catalog generation (db_info.txt)
  - @test_name, @supplier, @purpose, @description, @actions, @nist800-53_ref, @authors
- Add new juniper-junos tests:
  - routing_communitydefref_set
  - routing_ribgroupdefref_set
  - firewall_familyinet_set
  - syslog_host_set
  - snmp_v3viewdefref_set
  - services_sshv1_notset
  - ntp_restrict_set

### Makefile
- Update tests_run_copy and tests_run_audit_copy targets
- Update catalog targets and add new catalog targets
  - `catalog_build`, `catalog_repo`, `catalog_run`, etc.
  - See README for further information
- Add new exceptions targets and information banner
  - `exceptions_build_repo`: build exceptions from repo .m4 files
  - `exceptions_build_run`: build exceptions from run .m4 files (or run_AUDIT_NAME)
  - `exceptions_run_copy audit=AUDIT_NAME`: copy exceptions from repo to audit (no overwrite)
  - `exceptions_run_audit_copy`: copy exceptions from repo to all named audits
- Add exception database build and display targets
  - `exceptions_build`: rebuild database/db_exception.txt from all .m4 files
  - `exceptions_build_repo`: build exception database for repo/ and run/
  - `exceptions_build_run audit=AUDIT_NAME`: build for specific audit
  - `catalog_exceptions_repo`: display exceptions by supplier for repo
  - `catalog_exceptions_run [audit=AUDIT_NAME]`: display for run or specific audit
- Add NIST 800-53 compliance coverage targets
  - `nist_coverage_official`: display official NIST 800-53 controls with coverage metrics
  - `nist_coverage_repo`: calculate coverage percentage for repo assessment
  - `nist_coverage_run [audit=AUDIT_NAME]`: calculate coverage for run or named audit
- Integrate exceptions_build into create_audit and delete_audit workflows
- Extend create_audit and delete_audit with supplier parameter for incremental audit management
  - `create_audit audit=AUDIT_NAME`: create full audit (all suppliers)
  - `create_audit audit=AUDIT_NAME supplier=SUPPLIER`: add supplier to existing audit
  - `delete_audit audit=AUDIT_NAME`: delete full audit
  - `delete_audit audit=AUDIT_NAME supplier=SUPPLIER`: remove supplier from existing audit
- Add sync targets to maintain test/exception scope consistency with configurations
  - `sync_exceptionstoconfs_run audit=AUDIT_NAME`: remove exceptions for suppliers without confs in run_AUDIT_NAME
  - `sync_exceptionstoconfs_run_audit`: sync exceptions for all named audits

### Common
- Update report.gawk.template, report_sumjson.gawk.template to manage compliance framework indicators
- See README for further information

### NIST 800-53 Compliance
- Add database/db_nist800-53.txt: official NIST 800-53 controls reference
  - Format: nist_id;category;description;applicable_suppliers
  - NIST controls applied during assessment reporting phase
  - Used to calculate nist_ref_coverage percentage and compliance metrics
- Control coverage mapping:
  - database/db_nist800-53.txt — source of official NIST 800-53 controls (one entry per control ID)
  - Controls mapped to applicable suppliers (e.g., cm-7 applies to all network device types)
  - Coverage percentage calculated as: (tests mapped to NIST controls / total NIST controls) × 100%
- Integration with assessments:
  - NIST coverage automatically included in summary reports (.all.*.txt)
  - Coverage percentage displayed as compliance framework indicator
  - Allows tracking NIST 800-53 compliance progress across assessments

### Exceptions Database
- Add database/db_exception.txt: centralized exception rules repository
  - Format: audit;supplier;exception_id;approver;date;reason
  - Stores exception metadata for audit tracking and approval history
  - Exception matching logic defined in source .m4 files (device/test/pattern regexes)
- Exception sources:
  - exceptions/repo/*.m4 files — source definitions with metadata (@exception_id, @approver, @date, @reason)
    - Contains m4_cawk_exception() macros with device, test_name, error_pattern matching rules
  - exceptions/run/*.m4 files — editable copy for default assessment
  - exceptions/run_`audit`/*.m4 files — per-audit custom exceptions
- Automatic integration:
  - exceptions_build triggered automatically by `create_audit` and `delete_audit` workflows
  - Ensures database/db_exception.txt stays synchronized with audit lifecycle
  - Exceptions applied to summary and final reports (.all.*.csv, .all.*.json)

---

## [v3.4.0] - March 2026

### Makefile
- (beta) Environment variable CAWK_SYSNAME for special common functions
  - Use database/common/special_common.gawk.template instead of common/common.gawk.template
- New TMP_ASSESSMENT_FILES variable to clean intermediate supplier files (default: yes)
- Performance enhancements

### Package Integrity
- Additional sha521sum check to verify package integrity before assessment

### Makefile.docker
- Updated to inherit variables from Makefile.support.mk

### Tests
- Review all existing tests for ACL consistency
- Add new suppliers: packetfilter-fwcli, ekinops-oneos
- Thoroughly review ACL consistency library (common/common_hypercube-lib.gawk.template)

---

## [v3.3.0] - January 2026

### Makefile
- Add new supplier: ekinops-oneos
- New target `sync_teststoconfs_run`: sync tests to confs for audit=AUDIT_NAME
- New target `sync_teststoconfs_run_audit`: sync tests to confs for all audits
- Optimize Makefile to avoid Unix shell maximum line length

### Tests
- Add new tests for iptables-fwcli and ekinops-oneos (new authors)

### Makefile.cawk.version
- Specific Makefile for version package management
- Must be located in parent directory of cawk installations

---

## [v3.2.0] - December 2025

### Makefile
- New PSIRT variable for conditional test compilation
  - `gmake check_run audit=<AUDIT_NAME> PSIRT=yes`: only PSIRT tests
  - `gmake check_run audit=<AUDIT_NAME> PSIRT=no`: all tests (default)
- Fix bug in database.repo copy

### Docker
- Add 3 new files for cawk container:
  - Makefile.docker
  - Dockerfile
  - cawk_docker_run.sh
  - See README for details

---

## [v3.1.0] - October 2025

### Makefile
- New script: database_sync_psirt.sh in database/scripts
- New target `sync_psirt`: build PSIRT inventory
- New target `database_repo_copy`: update database with missing files
- Fix bug with $(ECHO) -e command (portability)
- Fix backup_audit_run find command (-type f -o -type d portability)
- Update database_sync with regex_path_exclude option

### Tests
- Add advanced PSIRT test code:
  - Match line, block, OS version, etc.
  - Built over common/test_generic_psirt.gawk.template v1.0
  - Suffix: .gawk.include
  - One advanced PSIRT code for cisco-ios, cisco-xe, cisco-viptela, cisco-xr
- username test now available for cisco-xe
- All cisco-ios tests now available for cisco-xe

---

## [v3.0.0] - October 2025

### Makefile
- Support advanced PSIRT vulnerability checks (future release)
- Support Docker container deployment (future release)
- Enforce Makefile controls during processing
- EGREP variable points to `grep -E` instead of `egrep`
- New target `clean_archive_older`: remove archives older than ARCHIVE_OLDER_DAYS
- Update `sync_run` with OS supplier regex matching

### Tests
- banner tests available for all Cisco suppliers
- enable password tests available for all Cisco suppliers
- logging tests available for all Cisco suppliers

---

## [v2.9.0] - September 2025

### Makefile
- Improve test execution: multiple config files per test run
- Option TEST_EXE in Makefile.support.mk controls this behavior
- Performance improvements (.INTERMEDIATE and *.swap)
- New target `gmake version`: display current version
- New targets: `gmake tests_check`, `gmake tests_check_nok`

### Tests
- Add banner test for cisco-ios (replicate to other scopes in future)
- Update crypto algorithm tests across all suppliers
- Fix inconsistent test output names

### Common
- check_test.gawk.template validates test consistency and format compliance

---

## [v2.8.0] - July 2025

### Makefile Reports
- Include number of exceptions in summary report
- Include number of deadbeef configurations
- Attach summary as file in email_send target
- Simplify view_error and view_run output
- Check to avoid copying existing files in run_audit

### Tests
- Update for cisco-ios, cisco-xe, cisco-cedge: default commands (hidden)
- Update for cisco-ios, cisco-xe: line aux tests (modem support)

### Common
- Review timeline reporting code for performance

---

## [v2.7.0] - June 2025

### Makefile Reports
- Rename ".all.full." to ".all." in final reports
- Build *.idx (index of configurations)
- Build new final PSIRT report (.all.psirt.)
- Build timeline reports (for PowerBI, Grafana, etc.)
  - Includes timestamp header (year, month, day, week)
- Deadbeef concept activation in Makefile.support.mk or via `gmake ... DEADBEEF=yes`
- Device considered deadbeef if config older than DEADBEEF_THRESHOLD_DAYS (default: 30 days)

### Makefile Backup
- Enforce logs/run_audit/AUDIT_NAME backup in gzipped file (migration support)
- Use multiple finds for test copying (system portability)

### Common
- Update summary format for better readability

### Tests
- Update 6wind-linux tests (enhanced output)

---

## [v2.6.0] - May 2025

### Tests
- Update cisco-ios, cisco-xe, cisco-cedge: acls*defref* tests
- Update cisco-ios, cisco-xe, cisco-cedge, cisco-xr: routing*defref* tests
- Update juniper-junos: filter*defref* tests

### Common
- Add "error stats" section: sorted list of frequent test errors by risk level

### Makefile
- Update create_audit and delete_audit targets
- Add new status code: psirt
- New targets:
  - `tests_run_copy audit=AUDIT_NAME supplier=SUPPLIER_NAME`
  - `tests_run_audit_copy` (all suppliers, all audits)
  - `database_postaudit_(add,del,update)` (post-assessment tasks)
  - `migrate file=BACKUP_PATH_FILE` (version migration)

---

## [v2.5.0] - April 2025

### Tests
- Add new scope: 6wind-linux
- Review risk level and status codes for all defref tests

### Makefile
- Full reporting for all suppliers (in addition to per-supplier)
- Generate cawk msg for missing confs/tests (allows cleanup)
- New targets for email notifications: `database_email_(add,del,update)`
- New targets: `email_send(_audit)?`
- Update `gmake database_sync_(add,update)` with scope option
- Fix bugs in view targets

### Makefile.support.mk
- JSON var set to "no" by default (set to "yes" for JSON reports)

### Directories
- Add log directory for cawk logs

---

## [v2.4.0] - March 2025

### Tests
- Update and add for: packetfilter-fwcli, iptables-fwcli, checkpoint-fwcli
- Add new supplier: cisco-xr

### Makefile
- New sync targets: `sync_run`, `sync_run_audit`
- New backup targets: `backup_run`, `backup_run_audit`
- New restore targets: `restore_run`, `restore_run_audit`
- New database management targets: `database_view`, `database_sync_(add,del,update)`

### Directories
- New directory: `database/` for cawk options in flat files
- New directory: `backup/` for backup/restore data

---

## [v2.3.0] - March 2025

### Tests
- Add new supplier: cisco-xe
- Add SNMP v3 tests for all suppliers:
  - cisco-ios, cisco-cedge, cisco-xe, cisco-viptela, nokia-sros, paloalto-panos, huawei-vrp, fortinet-fortios, juniper-junos

### Reports
- Compute security Compliance percentage (0-100%, 100% best)
- Compute average errors per device (0 is best)
- Auto-generate JSON from CSV and TXT reports

### Makefile
- Auto-build tar.gz in archives directory
- New targets: `clean_report_*`, `clean_archive_*`

---

## [v2.2.0] - February 2025

### Makefile
- New target: `run_audit` (run all assessments with AUDIT_NAMEs)

### Tests
- Review all purpose/author sections
- Add LLDP/CDP tests for all suppliers:
  - cisco-ios, cisco-cedge, cisco-viptela, nokia-sros, paloalto-panos, huawei-vrp, fortinet-fortios, juniper-junos
- Add new suppliers: packetfilter-fw, iptables-fw, checkpoint-fw
- New authors: Maxime Souris, Adrien Lebout, Pierre Bertrand, Lucas Vanhaaren, Gautier Goncalves, Wael Elsingaby

---

## [v2.1.0] - January 2025

Stabilized release from v2.0.0 train

- Update date 2024-2025
- Change checkdiff output for system portability
- Add .gitkeep in all empty directories
- Enforce run repository as full copy of repo
- New target: gitcheckdist (counter-measures checks before github push)
- Add PR submission procedure

---

## [v2.0.1] - December 2024

- Add .gitkeep to reports/repo and reports/run

---

## [v2.0.0] - November 2024

Major update: new AUDIT-NAME assessment workflow

### Common
- Add number_of_pass_error in summary report
- Review gmake command output and help

### Makefile
- Complete review of Makefile structure
- Use variables for all core directories
- Create/delete/list assessments: `create_audit`, `delete_audit`, `list_audit`
- New targets support audit=AUDIT_NAME

### Directory Structure
- Reorganize confs, tests, exceptions, reports

### Tests
- Add new tests across all suppliers

---

## [v1.9.0] - October 2024

### Common
- Fix small bugs
- New target: `gmake common` (list available functions)

### Tests
- Add new tests for all suppliers
- Review paloalto-panos conf and update tests

---

## [v1.8.0] - August 2024

### Common
- Fix bugs and output issues
- Include M4 preprocessing for exceptions
- Support .template and .m4 suffixes
  - .m4 uses M4 preprocessing for block hierarchy

### Tests
- Add new supplier: cisco-cedge
- Add new tests for cisco-ios, cisco-cedge, cisco-viptela (.m4 extension)

---

## [v1.7.0] - June 2024

### Common
- Build exceptions directory (empty per supplier)
- Update Makefile for exception reporting

### Tests
- Run and fix bugs on all suppliers

---

## [v1.6.0] - June 2024

### Common
- Migrate firewall rules library to common
- Add 'research' supplier for development
- Add risk level: info
- Update reporting for info level and sorting

### Tests
- Add cisco-ios simple ACL tests (info level)
- Add huawei-vrp ACL tests (partial)
- Add NTP tests for: cisco-ios, juniper-junos, huawei-vrp, cisco-viptela, nokia-sros

---

## [v1.5.0] - May 2024

### Common
- New target: `view_error` (only view assessment errors)

### Tests
- Review and fix bugs

### Future
- Firewall rules analysis (redundant/inconsistent rules)
- Cisco-ios scope progress

---

## [v1.4.0] - April 2024

### Common
- Remove init from generated parallel Makefile
- Enhance reporting: high/medium/low % with float
- Remove colors, add OK/NOK for portability

### Tests
- Add tests for: cisco-ios, juniper-junos, huawei-vrp, cisco-viptela, nokia-sros

---

## [v1.3.0] - March 2024

### Makefile
- Add Makefile.support.mk for make options
- Enable parallel mode
- New target: `system` (check system readiness)

### Tests
- Add tests for all suppliers
- Add supplier: cisco-viptela

---

## [v1.2.0] - March 2024

### Makefile
- Review catalog and test output

### Tests
- Update all test purposes
- Add tests for all suppliers
- Add supplier: paloalto-panos

### Future
- Generate parallel Makefile (stability, race condition management)

---

## [v1.1.0] - February 2024

### Makefile
- Add new suppliers with OS suffix
- Add per-scope view with `supplier=` variable

### Tests
- Add tests for existing suppliers
- Add supplier: nokia-sros

---

## [v1.0.0] - February 2024

Initial release

- Basic tests for: cisco-ios, huawei, fortinet, juniper-junos
- Basic reporting
- Fully automated with gmake
