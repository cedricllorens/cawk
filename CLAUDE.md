# CLAUDE.md

cawk is a network configuration compliance checker and network configuration censor.

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository. It holds the **technical reference** (architecture, commands, formats). The **development rules** (how to work safely and consistently on cawk, git workflow, code style, testing and documentation practices) are in [CAWK_CODE_RULES.md](docs/CAWK_CODE_RULES.md).

@docs/CAWK_CODE_RULES.md

**Reference split into [docs/](docs/), read on demand:** [placeholders `%SED_*`](docs/CAWK_SED_PLACEHOLDERS.md), [global options](docs/CAWK_OPTIONS.md), [database formats and censor_regex](docs/CAWK_DATABASE_FORMAT.md). New to cawk: [documentation](DOCUMENTATION.html), [glossary](docs/CAWK_GLOSSARY.md), [writing a test](docs/CAWK_WRITING_TESTS.md), [troubleshooting](docs/CAWK_TROUBLESHOOTING.md).

## Core Tools

cawk relies exclusively on three tools — no other languages or dependencies:

- `gawk` (GNU AWK) — test execution engine
- `gmake` (GNU Make) — build system and task runner
- `m4` (GNU M4) — macro expansion for test templates

All commands use `gmake`, not `make`.

The optional config collectors (`database/collectors/*.collector.sh`, see [db_collect.txt](#db_collecttxt)) are the only exception: they are external scripts that may use `scp`, `rsync` or `cp` (local), they only fill `confs/collect_<audit>`, and nothing in cawk requires them (never call them from `check_*`, `check` or `check_parallel`).

## Common Commands

```bash
# List the help sections, print one section (info main cleanup assessment sync collect tests exceptions checks view email preaudit postaudit backup database catalog roles git censor vars locks), print all of them
gmake
gmake help
gmake help sync
gmake help all

# Search a word in every help line (a target, an option), where an audit stands, tab completion in bash
gmake help topic=censor_file
gmake status audit=client1
gmake status
source support/cawk-completion.bash
# everywhere, in ~/.bashrc: export CAWK_HOME=/home/cedric/Documents/cawk ; source "$CAWK_HOME/support/cawk-completion.bash"

# Show cawk version
gmake version

# Run integrity check (before first use after install): check, check_parallel and check_track clean the reports, the logs and the archives of every context (refused while reports/*/archives hold archives, `cawk warning:` when named audits exist: check only validates a new package version in an isolated environment, never in production), no FORCE=yes needed
gmake check
gmake check_parallel

# Check the machine toolchain (required GNU gawk, gmake, m4; support and optional tools), full report, always exit 0, a NOK prints a cawk error:; check_repo/check_run run the same check silently (the check_system target) as a prerequisite, only the cawk error: line shows on NOK
gmake system

# Check the format of every cawk database (also run by check), one explicit error per bad line, under the db lock
# (read: serialized with create_audit/delete_audit/database_*, so a parallel run never reads a half-deleted audit)
gmake check_database

# Which supplier the sync detects for one configuration, and the evidence (nothing is synced, no audit needed)
gmake detect_conf in=confs/repo/confs.cisco-ios/conf_0

# Same as check, recording each phase (counter, counted content, command, exit status) in checkdiff/track/trace and explaining a NOK (phase, command, exit status, changed lines, stopped run, stale reference)
gmake check_track
gmake check_track_explain
gmake check_track_update
gmake clean_track FORCE=yes

# Run repo assessment (demo configs + tests)
gmake clean check_repo view_repo

# Run assessment for a named audit
gmake clean check_run view_run audit=client1

# Run assessment for a specific supplier only
gmake check_run view_run audit=client1 supplier=cisco-ios

# Build compiled .gawk files from templates (no assessment)
gmake tests_repo
gmake tests_run audit=client1

# Run one test on every conf of one supplier: named audit (audit= mandatory), context repo, context run (supplier= and test= only, the target sets the context)
gmake check_test audit=client1 supplier=cisco-ios test=aaa_user_notset.cisco-ios.gawk
gmake check_test_repo supplier=cisco-ios test=aaa_user_notset.cisco-ios.gawk
gmake check_test_run supplier=cisco-ios test=aaa_user_notset.cisco-ios.gawk

# Run every standard test of tests/repo (tests=run, audit=client1: their tests) on confs taken anywhere, read in place: confs= mandatory (file, directory, or regex starting with an existing directory), supplier detected like the sync (supplier= forces it), report on the screen, out= writes the csv (censored unless SECRETSCAN=no)
gmake check_confs confs=/srv/backup/routers
gmake check_confs confs='/srv/backup/(paris|lyon)/core-.*' out=/tmp/core.csv

# Build the compiled exceptions from the .m4 (one start and one done line, audit= in both), also done by check_repo / check_run and, alone, by check_test*
gmake exceptions_repo
gmake exceptions_run audit=client1
gmake exceptions_run_audit

# Create / delete a named audit
gmake create_audit audit=client1
gmake delete_audit audit=client1 FORCE=yes
# Remove a broken audit (partial leftover of an interrupted run: clean never removes the run_<audit> directories), same guards, removes what exists
gmake delete_audit_force audit=client1 FORCE=yes

# List all named audits
gmake list_audit

# Your own scripts before and after the audit (database/scripts/database_preaudit.script.sh, database_postaudit.script.sh), one audit or every audit of db_preaudit.txt / db_postaudit.txt; never run by check, check_repo, check_run
gmake preaudit_run audit=client1
gmake preaudit_run_audit
gmake postaudit_run audit=client1
gmake postaudit_run_audit

# Optional config collectors (confs/collect_<audit>, linked by the sync into confs/run_<audit>)
gmake database_collect_add audit=client1 collector=rsync args=host=192.0.2.10,user=cawk,remote_path=/srv/confs/,key=/home/cawk/.ssh/id_ed25519 sync=yes
gmake collect_run audit=client1
gmake collect_run_audit
gmake sync_run audit=client1 COLLECT=yes
gmake check_collect

# Evolution of a named audit: check_run audit= writes one file per date database/data_set/run_<audit>/data_set_<audit>_YYYY-MM-DD.txt (directory created by create_audit, removed by delete_audit, DATA_SET_KEEP dates kept, default 180) and the html report (HTML=yes) alone tracks the evolution of the audit over time, `assessment.all.summary.txt` and `.json` do not hold it (section "Evolution of the audit": compliance score, Pass / Errors, High/Medium/Low errors, Errors/Devices per date; not affected by the filters)
gmake check_run audit=client1
gmake check_run audit=client1 DATA_SET=no

# After a cawk update: run your own script database/scripts/update_custom.script.sh (empty by default, edited by the user, global, FORCE=yes required, errors in logs/update_custom.err)
gmake update_custom_run FORCE=yes

# Clean generated files
gmake clean

# FORCE=yes is required by clean_logs*, clean_orig, clean_force, clean_archive_force, delete_audit, delete_audit_force and every git* target (check_git and gitcheck_orthogonality excepted)
# check, check_validate and check_git only validate a new cawk package version in an isolated environment (no configured audits, no production data), never in production
gmake clean_orig FORCE=yes

# Clean persisted execution logs (not touched by gmake clean; check_repo / check_run purge at their start only the .err of the assessment, the .err of the flows sync_run, preaudit, collect, email... are kept until their next run)
gmake clean_logs_repo
gmake clean_logs_run
gmake clean_logs_run audit=client1
gmake clean_logs_run_audit

# The cawk error: and cawk warning: lines of the .err of a context, read back after the fact (logs/<ctx>/*.err and logs/phase_err_<ctx>/*.err): summary, then the lines (VERBOSE=no: the summary only); read only, exit 0
gmake view_err_repo
gmake view_err_run
gmake view_err_run audit=client1

# Censor the configurations (confs.<supplier> -> confs.<supplier>.censored)
gmake censor_repo
gmake censor_run
gmake censor_run audit=client1
gmake censor_run_audit
gmake censor_repo supplier=cisco-ios

# Censor one file (in= out=), one file or the files of a directory to the standard output (in=, one header per file on stderr for a directory), or check that no secret is left (in=)
gmake censor_file in=confs/run/confs.cisco-ios/r1.cfg out=/tmp/r1.cfg.censored
gmake censor_stdout in=confs/run/confs.cisco-ios/r1.cfg
gmake censor_stdout in=confs/run/confs.cisco-ios
gmake censor_check in=confs/run/confs.cisco-ios.censored

# Censor the logs and the reports of an assessment (logs/<context> -> logs/<context>.censored, same for reports)
gmake censor_logs_repo
gmake censor_logs_run
gmake censor_logs_run audit=client1
gmake censor_logs_run_audit
gmake censor_report_repo
gmake censor_report_run
gmake censor_report_run audit=client1
gmake censor_report_run_audit

# Remove the censored configurations (supplier=SUPPLIER restricts to one supplier)
gmake clean_censor_repo
gmake clean_censor_run
gmake clean_censor_run audit=client1
gmake clean_censor_run_audit

# Remove the censored logs/reports (same audit= convention)
gmake clean_censor_logs_repo
gmake clean_censor_logs_run
gmake clean_censor_logs_run audit=client1
gmake clean_censor_logs_run_audit
gmake clean_censor_report_repo
gmake clean_censor_report_run
gmake clean_censor_report_run audit=client1
gmake clean_censor_report_run_audit
```

## Test Template Pipeline

Tests are **never written as `.gawk` directly**. They are authored as one of four source formats and compiled at build time:

| Source format | Compiled via | Use case |
|---|---|---|
| `*.gawk.template` | `sed` (support/tests.sed) | Standard tests |
| `*.gawk.m4` | `m4` then `sed` | Tests needing M4 block-parse macros |
| `*.gawk.include` | `sed` (PSIRT mode) | PSIRT vulnerability tests |
| `*.gawk.include.m4` | `m4` (`m4/cawk_psirt.m4`) then `sed` (PSIRT mode) | PSIRT tests written with the psirt macros |

The build rule (defined in the Makefile support files, see below) converts these to `*.gawk` files. The sed rules in `support/tests.sed` substitute vendor-specific placeholders (e.g., `%SED_GAWK_PATH%`, `%SED_AUTHUSER_CISCO%`) with system/vendor-specific values.

Rebuild: the pattern rules of `support/Makefile.support.mk` have `support/tests.sed` (and `m4/cawk.m4` for `*.gawk.m4`) as prerequisites, so a changed placeholder or macro rebuilds every test; `check_confs` lets `make` decide (never a stale `.gawk`); `check_test*` removes the compiled test and rebuilds it from its source at every run (kept when it has none), rebuilds `exceptions/<context>/exceptions.<supplier>` from its `.m4` and applies it (errors covered counted, `cawk_check_test_filter`), and is refused while the context is assessed (`cawk_run_guard`); a `*.script` is copied again from its `*.script.sh` when the content differs, whatever the dates; `check_repo` and `check_run` print a `cawk warning:` when `database/db_info.txt` or `db_exception.txt` is older than a test or exception source of the context (rebuilt by hand: `gmake catalog_build`, `gmake exceptions_build`).

Placeholders `%SED_*` (defined in `support/tests.sed`): see [docs/CAWK_SED_PLACEHOLDERS.md](docs/CAWK_SED_PLACEHOLDERS.md).

## Directory Layout

`database/` is the **user side** (his data and the rules or scripts he edits: saved by `backup_run*`, restored by `restore_run*`, never rewritten by a new cawk version); `common/` is the **cawk system side** (code and reference files shipped with each version: never saved nor restored, replaced by an update, not to be edited). See the rule "User data versus cawk system code" in [CAWK_CODE_RULES.md](docs/CAWK_CODE_RULES.md).

```
tests/
  repo/             # Full test collection (source of truth)
    tests.<supplier>/         # e.g. tests.cisco-ios/
    tests.<supplier>.psirt/   # PSIRT-specific tests
  run/              # Default copy of repo (editable)
  run_<audit>/      # Per-named-audit copy

confs/
  repo/             # Demo/reference configurations
  run/              # Default run configurations
  run_<audit>/      # Per-named-audit configurations
  collect_<audit>/  # Raw configs filled by a collector (secrets: not backed up, not cleaned, removed by delete_audit)
  <context>/confs.<supplier>.censored/   # Generated by censor_* (never read by assessments)

exceptions/
  repo/             # Exception rules (applied during reporting)
  run/, run_<audit>/

validate/               # every run.sh below is run by `gmake check` (the `check_validate` phase, the suites of `VALIDATE_PARALLEL` (`support/Makefile.support.vars.mk`) at the same time with `MAKE_J` > 1, the others in turn); every directory has a README.md (what it checks, run alone, creates, needs) and validate/README.md is the index; check and check_validate only validate a new package version in an isolated environment, never in production
  badformat/          # fixtures of the badformat scan (first-level indentation violations): conf_ok, conf_ko (see README); no run.sh
  crlf/               # fixture of the crlf scan (windows CRLF endings, kept by `.gitattributes`): conf_crlf (see README); no run.sh
  err-warning/run.sh  # non-regression of the golden rule "errors and warnings in the .err" (`common/err_summary.sh` summary and --count with sh and busybox sh, `check_run audit=` purging only the `.err` of the assessment (`common/eval_err_files.sh`, `FLOW_ERR_NAMES`), the gawk `sync_log`, `sync_run` -> `sync_run.<audit>.err` and its summary, `preaudit_run`, `postaudit_run`, `collect_run`, `sync_psirt`, `email_send`, `sync_teststoconfs_run` -> `<flow>.<audit>.err` and their summary, `check_run audit=` -> `check.<audit>.err`, recap counters `cawk execution err` / `warn`, scan, fatal error with summary), in a temporary audit
  backup-restore/run.sh # non-regression of the flows backup and restore: backup_run, backup_run_audit, restore_run, restore_run_audit write their messages in `backup.<audit>.err` / `restore.<audit>.err` (`logs/backup.all.err`, `logs/restore.all.err`), the stderr of tar in `*_tool`, the `.orig` warning of restore_refresh in the restore `.err` and its summary, `view_err_run` reads the `.all.err` and ignores the `*_tool` files; runs in turn (global clean), temporary audit, restore_run_audit only with a minimal archive, busybox sh only when its tar is the GNU tar
  recap/run.sh        # non-regression of the final recap of check_run (VERBOSE=no|yes, totals against assessment.all.csv, tests x confs, STANDARD_ONLY, a symbolic link counted as a configuration, preaudit / postaudit lines of the recap and of status), in a temporary audit
  rebuild/run.sh      # non-regression of the rebuild of what cawk runs: a .gawk older than support/tests.sed or m4/cawk.m4 rebuilt, check_test and check_confs compile a changed source before the run, a *.script copied again on a content change whatever the dates (identical copy untouched), check_run warning when db_info.txt / db_exception.txt are older than a source of the context, `tests_run` compiling the sources in parallel (`MAKE_J`: same files as `MAKE_J=1`, a broken source removed with one `compile.err` line, `MAKE_J=abc` refused, no `forced in submake` under `gmake -j`, also with `SHELL=busybox sh`); fixtures in mktemp -d, in a temporary audit
  sync-detect/run.sh  # non-regression of the supplier detection of the sync (common/sync_cawk_conf.gawk.template): every conf of validate/sync-detect/expected.txt (supplier/conf of confs/repo) lands in its own confs.<supplier>/ (arista-eos and cisco-nxos need two regexes A and B, decided before the cisco-xe `platform` marker and cisco-ios), plus validate/sync-detect/fixtures.txt (collisions and one-regex-only cases), in a temporary directory
  sync-scope/run.sh   # non-regression of the default sync scope (database/sync_scopes/<audit>_inventory_sync_scope.txt created empty by create_audit, empty/missing/filled/none scope, same conf name in two source paths: the last one wins, no exit 1), in a temporary audit
  completion/run.sh   # non-regression of support/cawk-completion.bash (targets, audit=, supplier=, options, fallback outside a cawk root), in a temporary audit; skipped when bash is missing
  messages/run.sh     # non-regression of the error messages: `cawk error: <message> ----` format, early audit= validation (`check_audit`), help sections (one title per section, no line wider than `HELP_WIDTH`), unknown target message
  check_confs/run.sh  # non-regression of check_confs: confs= mandatory, file / directory / regex with an existing base (inside and outside cawk), files set aside (no supplier, crlf, ; in the name), detect_list = detect_conf, supplier=, tests=run, audit=, out= censored like SECRETSCAN, same results as check_test_repo, failing test = cawk error, nothing left in tmp/
  loginauth/run.sh    # non-regression of the loginauth tests (line aux and vty of cisco-ios, cisco-xe, cisco-cedge, line of cisco-xr): exemption of a line without login authentication only with aaa new-model, a local username with a secret and an aaa authentication login default list using local without none, login local accepted, one fixture per case in validate/loginauth/fixtures/<supplier>/ (pass_ or error_ prefix), through check_confs
  check_test/run.sh   # non-regression of common/check_test.gawk (tests_check_nok): one valid test, one mutation per rule (shebang, common include, unsubstituted placeholder, @nist800-53_ref format, print_err risk_level against @risk_level), fixtures in a temporary directory
  integrity/run.sh    # non-regression of check_integrity (obsolete files of DEPRECATED_FILES, censor rules and special_common functions: `cawk error:` shown, check_repo and check_run go on, no exit 1), no file created or removed
  special-common/run.sh # non-regression of the working copy of the special functions of the user (database/common/special_common.gawk.template from the shipped common/database/common/special_common.gawk.template, rule `$(SPECIAL_COMMON)`): missing = created, older = saved once as .orig then replaced with a `cawk warning:`, nothing overwritten while the .orig exists, identical content with an older date = refreshed silently, newer = never touched, exit 0, and `restore_refresh` (shipped references updated right after a restore); temporary DATABASE_PATH, also with `SHELL=busybox sh`
  psirt/run.sh        # non-regression of the psirt engine (common/test_generic_psirt.gawk.template): one directory per case (rule.include, inventory.txt, c_*/x_* confs, expected.txt)
  secretscan/run.sh   # non-regression of SECRETSCAN=yes: csv format kept (6 columns, same number of lines, only error_line changed) at both CENSOR_LEVEL, unit cases of CENSOR_CSV=yes (`;`, CRLF, last line without newline, fewer than 6 columns rejected), summary counters unchanged, in a temporary audit
  censor/run.sh       # non-regression of censor_regex.m4: validate/censor/cases.tsv, secrets censored and benign lines intact at both levels
  collect/run.sh      # non-regression of the collectors (database/collectors/) and of their link with the sync (`gmake check_collect`, no network: scp/rsync shimmed, temporary audit)
  update_custom/run.sh # non-regression of update_custom_run (FORCE=yes, no audit=, missing script, script OK, script failing, help), the user script is saved and put back
  generated-db/run.sh # non-regression of the generated databases (database/db_info.txt, database/db_exception.txt): every target reading one has its rule as prerequisite, a missing file is rebuilt (`catalog_build`, `exceptions_build`), also by `check_repo`/`check_run` with CATALOG_BUILD=no, and `clean` keeps a fresh catalog fresh after touching the sources (`cawk_clean_touch_sources`); files saved and put back
  nist-reference/run.sh # non-regression of the working copy of the shipped NIST reference (common/database/db_nist800-53.txt -> database/, rule `$(NIST_REFERENCE)`): every target reading it has it as prerequisite (`catalog_build*`, `check_database`, `check_integrity`, `nist_coverage_official`, `check_repo`, `check_run`), missing/modified/older copy replaced, up to date copy untouched; database file and .orig saved and put back
  vars/run.sh         # non-regression of the variables (`FIND_CONF_SELECT` = files and symbolic links, no `find` on configurations with `-type f` alone): every variable only in support/Makefile.support.vars.mk (first include of Makefile), explained by `gmake help vars`, every option described in docs/CAWK_OPTIONS.md
  exclusive/run.sh    # non-regression of the exclusive operations (backup_run*, restore_run*, migrate: marker `.cawk-lock/exclusive`, refused while a run marker or a db lock of another living process exists, a dead owner ignored, a second one refused, sub-makes of the same gmake pass, `cawk_lock_acquire` / `cawk_run_begin` / `cawk_run_guard` / `check_not_exclusive` refuse meanwhile), mini makefile in mktemp -d, also with busybox sh
  flow-locks/run.sh   # non-regression of the context markers: every flow and clean of a context refused while it is held, markers released, a sub-make never removes its parent's, refusals in the .err, backup/restore refused during a flow; works in a copy of the tree in mktemp -d with stub user scripts
  create-audit-race/run.sh # non-regression of the atomic create_audit (db lock, run marker, `.new.` staging renamed, two parallel creations = one success, no partial line in db_exception.txt / db_info.txt beside exceptions_build and catalog_build_audit loops, supplier= restore, unreadable exception file = `cawk error:` and database unchanged); runs in turn, temporary audit, also with busybox sh
  lock/run.sh         # non-regression of the db lock (support/Makefile.support.lock.mk) through a mini makefile in mktemp -d: wait by default (CAWK_LOCK_WAIT=yes), the only exit 1 at CAWK_LOCK_TIMEOUT (0 = never), CAWK_LOCK_WAIT=no fails at once, dead-pid lock stolen, CAWK_LOCK_HELD skips the acquire, guard refuses the all-audits targets while a lock is held, check_database takes the lock in read (refused with CAWK_LOCK_WAIT=no while held, runs when free)
  parallel-audits/run.sh # non-regression of the parallel audits (Niveau 2): 4 audits in parallel give the same csv as the sequential baseline with a forced rebuild window, database/db_*.txt unchanged; self-skipped unless PARALLEL_AUDITS=yes (several minutes of check_run, not run by check_validate by default)
  audits-10/run.sh    # deep non-regression with 10 audits in parallel (width: 10 create/check_run/delete; depth: create, check_run, censor, archive, delete with the central databases compared at each step; thickness: 4 option sets beside check_repo, check_run of the context run, 8 concurrent database writers and a reader loop that must never see db_info.txt empty): same csv as the sequential baselines, atomic databases, run markers refusing a second check_run / delete_audit / clean of an audit being assessed, reserved names repo and run; self-skipped unless AUDITS_10=yes (about 6 minutes)
  stress-50-audits/run.sh # stress P7: 50 check_run in parallel, 50/50 exit 0, no cawk error, csv line counts identical, db unchanged; self-skipped unless STRESS=yes
  archive-guard/run.sh # non-regression of the archive protection and the named-audit warning of check (clean_archive_* age rule >= 30 days, ALL_ARCHIVE=yes FORCE=yes, check_archive_guard refusing check over the archives of reports/run*), in a temporary audit
  summary-html/run.sh # non-regression of the consistency between assessment.all.summary.txt and .html (number_of_* embedded as `stats`, recs and exceptions summed by status and risk, `checks` = results + exceptions, psirt_clear), in a temporary audit
  data_set/run.sh     # non-regression of the data_set of an audit (create_audit, one file per date, same-date replacement, DATA_SET_KEEP rotation, errors, check_database, html dashboard, backup, delete_audit), in a temporary audit
  audit-scripts/run.sh # non-regression of preaudit_run and postaudit_run (one macro for both): audit= mandatory and known, db_<pre|post>audit.txt missing (error) or audit not listed (warning, script not run, no failure), missing script, script OK (argument, stderr in logs/run_<audit>/<pre|post>audit.<audit>.err), script failing, *_run_audit over db_<pre|post>audit.txt, database_<pre|post>audit_(add,update,del), entries of create_audit/delete_audit, no clean prerequisite; test scripts in a temporary DATABASE_PATH, in a temporary audit
  audit-dirs/run.sh   # non-regression of the directories of an audit (`cawk_audit_dirs`): created by create_audit, recreated empty by check_audit with a `cawk warning:` (status audit= too), nothing for an audit not listed by list_audit (tests/run_<audit> missing, audit=../x), broken symbolic link refused, removed by delete_audit / delete_audit_force, in a temporary audit
  color/run.sh        # non-regression of the color of the cawk messages (no variable, the destination decides): `cawk error:` red, `cawk warning:` orange and `cawk ... start|done` lines green on a terminal only, none in a file, a pipe or `$(...)`, `NO_COLOR` and `TERM=dumb` honored; the emitters `$(ECHO)` (common/cawk_echo.sh), `cawk_echo` / `cawk_cat` (common/cawk_color.sh), `cawk_paint` (common/cawk_color.gawk.template), a scan that no message of the recipes and scripts bypasses them and a scan of the format of the start / done messages; terminal cases through `script`, skipped without it
  compile-fail/run.sh # non-regression of the `%.gawk` compile rules of support/Makefile.support.mk: a source that no longer compiles (.gawk.template, .gawk.m4, .gawk.include, .gawk.include.m4: empty file, m4 error, gawk syntax error, function never defined, partial sed) shows `cawk error:`, writes one line in compile.err (once, also at the second run), removes the target and exits 0; `%.script` goes to script.err, `checkdiff/scripts/%` to checkdiff.err, the censor rule `%: %.m4` still stops (exit status not 0, censor.err, summary printed); contexts repo, run and audit, also run with SHELL=busybox sh when busybox is installed, fixtures in mktemp -d
  exceptions-guard/run.sh # non-regression of the exceptions filter of check_run (`cawk_chk_exceptions_split`): exceptions file missing or invalid regex = `cawk error:` and exit 1, empty file filters nothing, valid exception moves the errors to the exceptions csv; every case with the grep of the machine and with `EGREP="busybox grep -E"` (skipped without busybox), in a temporary audit
  report-filename/run.sh # non-regression of common/report.gawk: the kind of file (assessment, exceptions, deadbeef, badformat, crlf, db_info) is read from its name, so an audit named `crlf`, `exception`, `deadbeef`, `badformat` or `db_info` is counted like any other, fixtures in mktemp -d
  hypercube-ipv6/     # non-regression of common_hypercube-lib.gawk (rules cube): one case directory per rule pair, `run.sh [record]`
  test-sync/
    source/         # Fixture config files for sync pipeline testing
    scope.txt       # Device allow-list for sync scope validation

tmp/                # temporary files of the assessments, `check` and the completion: the directory stays in the distribution (only tmp/.gitkeep is versioned, never its content)
  work/             # TMPDIR of gmake and of the validate/ suites (mktemp, sort), never /tmp; left alone by clean_tmp

logs/
  repo/, run/, run_<audit>/   # Assessment execution logs (purged by clean_logs_*)
  <context>.censored/          # Generated by censor_logs_* (never read by assessments)

reports/
  repo/, run/, run_<audit>/   # Assessment output + archives/
  <context>.censored/          # Generated by censor_report_* (the reports hold conf lines)

common/             # cawk SYSTEM side (shipped with each version, never saved nor restored, do not edit): shared gawk function libraries, scripts, shipped rules and reference files
  common.gawk.template              # Core functions: print_err(), rm_last_char()
  common_hypercube-lib.gawk.template # Network/IP/CIDR utility functions
  report.gawk.template              # Report generation logic
  report_html.gawk.template         # Standalone html report generator (HTML=yes), embeds counters (and the data_set of a named audit) in report_html.skeleton.html
  test_generic_psirt.gawk.template  # PSIRT test base template
  censor/censor_regex_core.m4       # Censor rules shipped by cawk (included by database/censor/censor_regex.m4); censor/censor_regex.m4 is the template of the installation file
  censor.gawk.template              # Configuration censoring (regexes: shipped rules in common/censor/censor_regex_core.m4, rules of an installation in database/censor/censor_regex.m4 which includes the core)
  database/common/special_common.gawk.template # special functions (`<name>_special` hooks) shipped by cawk, copied to database/common/ (rule `$(SPECIAL_COMMON)`: missing = created, older = saved as .orig then replaced with a `cawk warning:`, never overwritten while the .orig exists)
  database/db_nist800-53.txt        # NIST 800-53 reference shipped by cawk, copied to database/ (check_integrity) when the copy is missing or older
  data_set.script.sh                # Writes the data_set of a named audit (init, append): cawk system code, run by create_audit and check_run audit=
  check_database.script.sh          # Format check of every database (gmake check_database): cawk system code
  err_summary.sh                    # Counts the lines of the .err files, errors and warnings apart (a line starting with `cawk warning:` is a warning, any other non empty line an error): summary and --count, used by `cawk_err_summary` and `cawk_err_count`: cawk system code
  eval_err_files.sh                 # The .err an assessment writes in logs/<context>, without the .err of the flows (`FLOW_ERR_NAMES`): list, or `--delete` (purge of check_repo / check_run): cawk system code
  view_err.sh                       # gmake view_err_repo / view_err_run: summary of common/err_summary.sh then the lines of the .err of a context, read back (cawk system code)
  cawk_echo.sh                      # `$(ECHO)` of the recipes when gmake runs on a terminal: a cawk error in red, a cawk warning in orange, a start / done line in green (cawk system code)
  cawk_color.sh                     # Shell functions `cawk_echo`, `cawk_echo_level` and `cawk_cat` (color only when stdout is a terminal), sourced by the .sh scripts: cawk system code
  cawk_tmpdir.sh                    # Sourced by validate/*/run.sh before mktemp: TMPDIR = tmp/work of the project: cawk system code
  cawk_color.gawk.template          # gawk function `cawk_paint(msg, fd)`, included by the gawk programs that print a cawk error or warning: cawk system code
  check_confs_report.gawk.template  # Report of gmake check_confs (counters per supplier, errors and warnings, totals by risk): cawk system code

m4/                 # M4 macro library for block-parse templates
support/
  tests.sed         # Sed substitution rules for template compilation
database/           # USER side: flat-file databases for sync, collect, email, pre-audit and post-audit config, the rules and scripts the user edits
  data_set/         # run_<audit>/data_set_<audit>_YYYY-MM-DD.txt: one file (one line of key values) per date and per named audit (script common/data_set.script.sh, not versioned)
  collectors/       # Optional external config collectors (scp, rsync: automatic copy from a central unix/linux system; local: cp from a directory of the cawk machine), run directly (not compiled)
```

## Supported Suppliers

Tests and confs are organized per supplier. Current scope: 18 suppliers (`SUPPLIER_SCOPE` in `support/Makefile.support.vars.mk`, a flat list), grouped here in three domains:

| Domain | Suppliers | Typical use |
|---|---|---|
| **Data centers** | `arista-eos`, `cisco-nxos` | Ethernet switching of the data center (leaf, spine, border leaf): management plane, `feature`, eAPI / NX-API, storm-control, VXLAN |
| **Operator / ISP** | `cisco-ios`, `cisco-xr`, `cisco-xe`, `cisco-cedge`, `cisco-viptela`, `cisco-sdnios`, `juniper-junos`, `huawei-vrp`, `nokia-sros`, `6wind-linux`, `ekinops-oneos` | routing, WAN, access, SD-WAN and CPE of an operator or an enterprise network |
| **Security** | `fortinet-fortios`, `paloalto-panos`, `checkpoint-fwcli`, `packetfilter-fwcli`, `iptables-fwcli` | firewalls and packet filters |

The domain organizes the documentation only: the sync, the tests and `supplier=` work per supplier whatever the domain (`regexos=(arista-eos|cisco-nxos)` audits a data center alone).

## Test Naming Convention

Test filenames follow a strict pattern:

```
<category>_<check>_<status>.<supplier>.gawk.<format>
```

| Segment | Description | Examples |
|---------|-------------|---------|
| `<category>` | Security domain | `aaa`, `acl`, `snmp`, `ntp`, `crypto` |
| `<check>` | What is being checked (compound words concatenated) | `user`, `userclass`, `community`, `defref` |
| `<status>` | Expected state: `set` (must be present) or `notset` (must be absent) | `set`, `notset` |
| `<supplier>` | Vendor/platform (see [Supported Suppliers](#supported-suppliers)) | `cisco-ios`, `juniper-junos` |
| `<format>` | Source format | `template`, `m4`, `include` |

**Examples:**

- `aaa_user_notset.juniper-junos.gawk.template` — forbidden AAA users must not exist
- `aaa_userclass_notset.juniper-junos.gawk.template` — user class must be assigned
- `acl_defref_set.cisco-ios.gawk.template` — ACL definitions must be referenced
- `snmp_community_notset.cisco-xe.gawk.m4` — default SNMP communities must not exist

**Important:** The `@test_name` metadata tag must match the compiled filename (without the source format extension), e.g., `aaa_userclass_notset.juniper-junos.gawk`.

## Writing a New Test

1. Create `tests/repo/tests.<supplier>/<test_name>.<supplier>.gawk.<format>` (see [Test Naming Convention](#test-naming-convention) above)
2. Use `%SED_GAWK_PATH%` as shebang and `%SED_INCLUDE_PATH%` for the include
3. Include metadata comments with format `# @tag : value`:
   - `@test_name` — Unique test identifier (must match compiled filename)
   - `@supplier` — Vendor/platform (e.g., `cisco-ios`, `juniper-junos`)
   - `@purpose` — One-line purpose of the test
   - `@description` — Detailed description of what the test checks
   - `@risk_level` — Single level (`high`/`medium`/`low`/`info`) or pipe-separated list for multi-aspect tests (e.g., `high | info`)
   - `@actions` — Recommended remediation steps
   - `@nist800-53_ref` — NIST 800-53 control reference (use `|` as separator, e.g., `CM-7(1) | Configuration Management | Ensure ...`)
   - `@authors` — Test authors (comma-separated if multiple)

   **Note:** Use `|` (pipe) as separator for multi-value metadata fields, not commas.

4. Output lines using `print_err()` from common.gawk with format: `conf_name|test_name|error_line|line_nb|risk_level|status_code`
5. Valid status codes: `pass`, `error`, `warning`, `psirt`
6. Run `gmake tests_repo` to compile, then `gmake check_repo` to validate

## Build System Architecture

The cawk build system has been modularized into focused Makefile support files for maintainability:

| File | Purpose |
|------|---------|
| `Makefile` | Main entry point; includes all support files |
| `support/Makefile.support.vars.mk` | Every global variable (paths, options, supplier lists, generated per-supplier variables, helpers), the only file defining variables, included first by `Makefile`; explained by `gmake help vars` (`help_vars`), checked by `validate/vars` |
| `support/Makefile.support.cmdline.mk` | Unknown `NAME=value` on the command line (not a variable of `vars.mk` nor in `CMDLINE_PARAMS`): `cawk error: unknown option <X>, did you mean: ...` and stop at parse time, before any target (included right after `vars.mk`, tested by `validate/messages`) |
| `support/Makefile.support.lock.mk` | The `db` lock serializing the writes of the central databases (`database/db_*.txt`, `db_info.txt`, `db_exception.txt`, `db_nist_mappings.json`) and `check_database` in read (it also checks `tests/run_<audit>` and the scope files, so it must never read a half-deleted audit): `cawk_lock_acquire` / `cawk_lock_release` / `cawk_lock_guard` macros (POSIX `set -C`, wait by default, `exit 1` only at `CAWK_LOCK_TIMEOUT`, dead-pid lock stolen, `CAWK_LOCK_HELD` for sub-makes) the race-free steal of a dead-pid lock (`cawk_lock_steal`), the atomic rebuild of a shared database (`cawk_db_refresh`: temporary file renamed under one lock section, used by `catalog_build*` and `exceptions_build*`, an assessment only reads them), the context markers `.cawk-lock/run.<context>` (owner = `CAWK_RUN_OWNER`, the pid of the top gmake, then the target that took it) held for a whole treatment of a context by `check_begin_repo` / `check_begin_run`, `create_audit`, `delete_audit*`, `check_test*` and every flow (`check_hold.<target>`, `check_hold_audit.<target>`, `check_hold_repo.<target>` first, `cawk_flow_release` / `cawk_repo_release` last: sync, collect, tests, exceptions, email, pre/post-audit, archive, censor), a prerequisite or sub-make passing without removing it, a refused flow logged in its `.err` (`cawk_run_refuse`), `cawk_run_guard` (cleans of one context) and `cawk_tree_guard` (`clean`, `clean_tmp`, `clean_force`, `clean_archive_force`, `clean_logs`), the exclusive operations of `backup_run*`, `restore_run*` and `migrate` (marker `.cawk-lock/exclusive`, `check_begin_exclusive`, `check_not_exclusive`, `cawk_excl_begin` / `cawk_excl_end` / `cawk_excl_check`: they run with no audit running and refuse every other write meanwhile), and the `help_locks` page; variables in `vars.mk` (`CAWK_LOCK_DIR` `.cawk-lock/` gitignored, `CAWK_LOCK_WAIT`, `CAWK_LOCK_TIMEOUT`, `CAWK_LOCK_POLL`), tested by `validate/lock` |
| `support/Makefile.support.mk` | Compilation pattern rules and assessment macros (no variable), the messages of the flows in the `.err` (`cawk_log_msg`, `cawk_log_fail`, `cawk_phase_warn`, `cawk_phase_warn_staged` (warning staged without display, shown once by the `cawk_check_errors_scan` frame of the end of `check_repo` / `check_run`), `cawk_flow_log` / `cawk_flow_fail` / `cawk_flow_end` / `cawk_flow_total` (the flows of an audit: sync_run, preaudit, postaudit, collect, sync_psirt, sync_teststoconfs, sync_exceptionstoconfs, email), `cawk_copy_errfile` / `cawk_copy_files` (tests_run_copy, exceptions_run_copy), `cawk_data_set` (the data_set step of `check_run audit=`, its error in `check.<audit>.err`), `cawk_sync_*` (sync_run), `cawk_err_count`, `cawk_err_summary` counting errors and warnings apart through `common/err_summary.sh`), `cawk_db_auditlist` (add/update/del of `db_preaudit.txt` and `db_postaudit.txt` under one db lock section), `cawk_audit_script_run` and `cawk_audit_script_run_all` (run of the pre- and post-audit user scripts), `cawk_audit_script_state` (preaudit / postaudit line of the check_run recap), `cawk_catalog_stale` (warning on a catalog older than a source), `cawk_clean_touch_sources` (the touch of `clean`, a catalog up to date stays up to date), `cawk_tests_compile_par` (sub-make `-j $(MAKE_J)` on `tests_compile_repo` / `tests_compile_run`, shares the jobserver of a parent `gmake -j`), the compile rules (a failure is an error line in `compile.err` / `script.err` / `checkdiff.err` of `logs/phase_err_<context>/`, the target removed, exit 0; the censor rule alone stops, `censor.err`) with `cawk_phase_err`, `cawk_phase_err_once`, `cawk_compile_install` (`gawk --lint` check) and `cawk_err_summary` (error lines and their files at the end of `check_repo`, `check_run`, `tests_*`, `check_test*`, `check_confs`) |
| `support/Makefile.support.help.mk` | Help (one `help_<section>` target per section: `gmake help`, `gmake help <section>`, `gmake help all`, `gmake help topic=WORD`; layout macros `cawk_help_title`, `cawk_help_sub`, `cawk_help_end`, lines at most `HELP_WIDTH` wide, checked by `validate/messages`) and the unknown target message with similar targets (`.DEFAULT`, `support/similar_target.awk`) |
| `support/cawk-completion.bash` | Optional bash completion (targets cached in `tmp/cawk_targets.cache`, `audit=`, `supplier=`, the yes/no options read from `vars.mk`, `CENSOR_LEVEL=`, `collector=`, `topic=`), tested by `validate/completion` |
| `support/Makefile.support.audit.mk` | Audit creation/deletion/management targets, `status` (report built by `support/audit_status.sh`), `check_audit` (early audit= validation: `audit=` given empty refused, a named audit must be listed by `list_audit`, exact name, then every missing directory of `cawk_audit_dirs` recreated empty with a `cawk warning:`; first prerequisite of the audit= targets with a heavy chain), `create_audit`, `delete_audit` and `delete_audit_force` (broken audit left by an interrupted run, no existence check, removes what exists) work on the same `cawk_audit_dirs` list |
| `support/Makefile.support.supplier.mk` | Supplier and option validation targets: `check_supplier` (options yes/no and >= 1, audit name charset), `supplier`, `system`, `check_system` (silent system check, prerequisite of `check_repo`/`check_run`), `common` |
| `support/Makefile.support.database.mk` | Database entry management targets |
| `support/Makefile.support.preaudit.mk` | Pre-audit execution targets (`preaudit_run audit=`, `preaudit_run_audit`: user script `database/scripts/database_preaudit.script` before the audit, only for an audit listed in `db_preaudit.txt` (else `cawk warning:`, skipped, no failure), `check_audit` first, no `clean` prerequisite) |
| `support/Makefile.support.postaudit.mk` | Post-audit execution targets (`postaudit_run audit=`, `postaudit_run_audit`: same macros as preaudit, after the audit) |
| `support/Makefile.support.email.mk` | Email notification targets |
| `support/Makefile.support.backup.mk` | Backup, restore, and migrate targets, the flows `backup` and `restore` (messages in `logs/run_<audit>/backup.<audit>.err` / `restore.<audit>.err`, `logs/backup.all.err` / `restore.all.err` for the `*_audit` targets, the stderr of `tar` in `backup_tool` / `restore_tool`, macros `cawk_restore_msg` / `cawk_restore_collect` of `support/Makefile.support.mk`); `restore_refresh`, run as the last step of `restore_run` and `restore_run_audit` (so of `migrate`): updates what cawk ships and a restore can bring back old (`$(NIST_REFERENCE)`, `$(SPECIAL_COMMON)`, `check_censor_core`, `database/censor/censor_regex` rebuilt, `check_special_common`, `check_deprecated_files`) |
| `support/Makefile.support.custom.mk` | `update_custom_run` (FORCE=yes): runs the user script `database/scripts/update_custom.script.sh` after a cawk update, global, no `audit=`, never run by `check*` |
| `support/Makefile.support.sync.mk` | Config synchronization targets, `detect_conf` (supplier detected for one conf and its evidence) |
| `support/Makefile.support.collect.mk` | Optional config collectors: `collect_run`, `collect_run_audit`, `database_collect_(add,update,del,sync)`, `check_collect` |
| `support/Makefile.support.tests.mk` | `tests_run_copy` (copy of the tests of repo to a run context: its `cawk error:` in `logs/run_<audit>/tests_copy.<audit>.err`, `logs/run/tests_copy.run.err` without `audit=`, a failed `cp` never silent, summary at the end) and `exceptions_run_copy` (same, `exceptions_copy`), macros `cawk_copy_errfile` / `cawk_copy_files`; test compilation (`tests_target_repo` / `tests_target_run` call `cawk_tests_compile_par` on `tests_compile_repo` / `tests_compile_run`: every test compiled by a sub-make `-j MAKE_J`, default `nproc / 2`, `MAKE_J=1` sequential), validation and single-test run targets (`check_test audit=AUDIT_NAME supplier=SUPPLIER test=TEST.gawk`, `check_test_repo` and `check_test_run` with `supplier=` and `test=` only: one canned recipe `cawk_check_test_body`, removes and rebuilds the compiled test and the compiled exceptions of its context from their sources (one message each, `cawk_check_test_rebuilt`), applies the exceptions (`cawk_check_test_filter`), runs it on every conf of the supplier of the context, `cawk error:` when the test fails, `cawk warning:` when the conf directory is empty, `cawk warning:` and nothing tested when the compile check failed), `check_confs confs=PATH_FILE_OR_DIR_OR_REGEX` (every standard test on confs taken anywhere, temporary files in `tmp/check_confs.<pid>/`, supplier detected by `sync_cawk_conf.gawk detect_list`, report by `common/check_confs_report.gawk`, no write in `reports/` nor `database/`) |
| `support/Makefile.support.deprecated.mk` | Deprecated detection: test functions (`DEPRECATED_FUNCTIONS` regex) and files moved by a release (`DEPRECATED_FILES` old:new pairs, `check_deprecated_files`), test files with a truncated supplier name (`*.fortinet.gawk*`, `SUPPLIER_PREFIXES`, `check_deprecated_names`, `check_tests_audit`), `check_censor_core`, `$(SPECIAL_COMMON)` (working copy of the special functions of the user from `common/database/common/special_common.gawk.template`, `.orig` and `cawk warning:`) and `check_special_common` (`database/common/special_common.gawk.template` must define every `<name>_special` called by `common/common.gawk.template`), `check_orig` (a `cawk warning:` at every run while the `.orig` of the NIST copy or of the special functions exists; the censor rules warn the same in `check_censor_core`), `check_integrity` (first prerequisite of `check_repo`/`check_run`, shows `cawk error:` without exit 1, `INTEGRITY_FATAL`), `check_deprecated_repo`/`check_deprecated_run`; the action is to remove the pointed element |
| `support/Makefile.support.view.mk` | Report viewing targets (view_repo, view_run, errors) and `view_err_repo` / `view_err_run` (the `cawk error:` and `cawk warning:` lines of the `.err` of a context, run `common/view_err.sh`, read only) |
| `support/Makefile.support.archive.mk` | Archive management targets |
| `support/Makefile.support.clean.mk` | Cleanup targets (reports, backups, temporary files, `clean_censor_*`, `clean_logs_*` with `FORCE=yes` removing every `.err`, `clean_logs_check_repo` / `clean_logs_check_run` run by `check_repo` / `check_run`: only the `.err` of the assessment, never those of the flows) |
| `support/Makefile.support.catalog.mk` | Test catalog and NIST mapping targets |
| `support/Makefile.support.censor.mk` | Configuration censoring targets (`censor_repo`, `censor_run`, `censor_run_audit`, `censor_file`, `censor_stdout`, `censor_check`, `censor_logs_*`, `censor_report_*`) |
| `support/Makefile.support.exceptions.mk` | Exception rule management targets |
| `support/Makefile.support.check.mk` | Assessment and validation targets (repo, run, audit) |
| `support/Makefile.support.check.scope.mk` | `check_repo` and `check_run`: one `cawk_check_body` canned recipe for the 12 cases (repo\|run\|audit x suppliers x sequential\|parallel) |
| `support/Makefile.support.check.track.mk` | `check_track` (check run through the `checkdiff/track/scripts/trace_shell.sh` SHELL wrapper: per-phase trace, counted-content snapshots and last recipe line in `checkdiff/track/trace`, not versioned, with a self-test of the trace against `checkdiff.new`), `check_track_explain`, `check_track_update` (reference in `checkdiff/track/ref`, versioned), `clean_track` |
| `support/Makefile.support.git.mk` | Git-related targets (commit, push, CI/CD integration) |
| `support/Makefile.support.role.mk` | Roles targets (`roles_list`, `roles_perm` running `roles/cawk_perm`) |

### Key Configuration: support/Makefile.support.vars.mk

Global options (`MAKE_PARALLEL`, `PSIRT_ONLY`, `CENSOR_LEVEL`, `SECRETSCAN`, `HTML`, ...): see [docs/CAWK_OPTIONS.md](docs/CAWK_OPTIONS.md). Any option can be overridden per invocation, e.g. `gmake check_run audit=client1 PSIRT_ONLY=yes JSON=yes`.

## Assessment Types

- **repo** — runs against `tests/repo/` + `confs/repo/` — used for self-testing and demo
- **run** — runs against `tests/run/` + `confs/run/` — default working assessment
- **run_`<audit>`** — named audit with isolated tests/confs/exceptions/reports; created with `create_audit`

Named audits (`audit=AUDIT_NAME`) are the primary workflow for real network assessments.

## Database Format

Flat files in `database/` (`data_set/run_<audit>/data_set_<audit>_YYYY-MM-DD.txt` per date of a named audit, `db_sync`, `db_collect`, `db_email`, `db_preaudit`, `db_postaudit`, `db_info` generated, `censor_regex` generated from `common/censor/censor_regex_core.m4` (shipped) and `database/censor/censor_regex.m4` (the rules of the installation, includes the core, the only file to edit); `db_nist800-53.txt` is the working copy of `common/database/db_nist800-53.txt`): fields and examples in [docs/CAWK_DATABASE_FORMAT.md](docs/CAWK_DATABASE_FORMAT.md). `db_info.txt` and `censor_regex` must never be edited manually. The format of every `.txt` database is checked one by one by `gmake check_database` (also a phase of `gmake check`, implemented in `common/check_database.script.sh`): one explicit error per bad line, exit 1 when a database holds at least one.
