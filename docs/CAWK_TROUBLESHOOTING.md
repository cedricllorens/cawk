<p align="left"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/cawk-lockup-dark.png">
  <img src="logo/cawk-lockup-light.png" width="300" alt="cawk">
</picture></p>

# cawk troubleshooting

Every failure of cawk starts with `cawk error: <message> ----` and exits 1 (a few integrity controls only print it and go on). The message says the action. This page lists the frequent ones. Full documentation: [DOCUMENTATION.html](../DOCUMENTATION.html).

## 1. First reflexes

```sh
gmake system                    # toolchain of the machine: OK expected, a NOK prints a cawk error:
gmake status audit=client1      # where the audit stands and the next command
gmake help topic=WORD           # find a target or an option
ls logs/run_client1/            # the *.err files of the failing step
```

Every failing step names its log: `see logs/<context>/<step>.<audit>.err`. Logs are not touched by `gmake clean`.

## 2. Messages

| Message (shortened) | Cause | Action |
|---|---|---|
| `cawk err summary : N error line(s), M warning line(s) in K file(s)` | at the end of `check_*`, `sync_run`, `preaudit_run`, `postaudit_run`, `collect_run`, `sync_psirt`, `sync_teststoconfs_run`, `sync_exceptionstoconfs_run` and `email_send`: the `.err` listed just below (`cawk err file`) hold the messages, errors and warnings together (`logs/<context>/check.<tag>.err`, `logs/run_<audit>/<flow>.<audit>.err`); a warning never stops the run | read the listed file again later with `gmake view_err_repo`, `gmake view_err_run` or `gmake view_err_run audit=<name>`; a warning such as a stale catalog or a sync path `none` is informative, an error line is what to fix |
| `backup for <audit> failed (see logs/run_<audit>/backup_tool.<audit>.err)` or `restore_run <audit> failed (see ...restore_tool...)` | `tar`, `gzip` or the move of the archive failed (rights on `backup/`, disk full, corrupt archive) | read the `*_tool` file named in the message (the stderr of `tar`), fix the cause, run the target again; `gmake view_err_run audit=<audit>` shows the `.err` of the flow |
| `audit= must be set` | a target with an audit needs `audit=<name>`, or `audit=` was given empty | add `audit=client1`; `gmake list_audit` lists the audits |
| `X is missing or not readable, the results of <supplier> cannot be filtered by the exceptions` | `exceptions/<context>/exceptions.<supplier>` does not exist: without it the whole supplier would vanish from the report | restore `exceptions.<supplier>.m4` in the same directory (copy it from `exceptions/repo/`), `check_repo` and `check_run` compile it |
| `X holds an invalid regular expression (grep exit 2)` | a line of `exceptions.<supplier>` (compiled from the `.m4`) is not a valid extended regex | fix the line in `exceptions.<supplier>.m4`, then rerun `check_repo` / `check_run` |
| `failed to compile <source> (m4 or sed error)`, `(empty file)`, `(missing shebang)` or `compile check failed for <source>, <test> not installed: ...` | a test source does not compile or does not parse (`gawk --lint`: syntax error, function called but never defined): the test is **not installed** (a previous `.gawk` is removed), the line is written in `logs/<context>/compile.<name>.err` (`logs/phase_err_<context>/compile.err` when the target runs alone), the procedure goes on with exit status 0 and its end gives `cawk err summary` and `cawk err file` | fix the source (`gmake tests_repo` shows the message), then rebuild; the error is shown again at every run while the source stays broken |
| `cannot build <x>.script from <x>.script.sh` | the copy of a script failed (permissions, disk) | see `script.err` (same place as `compile.err`), fix the cause, rerun the target (`gmake database_target_sh`, `gmake tests_common`) |
| `cannot build checkdiff/scripts/<x> from checkdiff/scripts/<x>.sh` | the copy of a checkdiff script failed | see `checkdiff.err`, fix the cause |
| `m4 failed for <...>censor_regex.m4` | the censor rules do not compile: **the procedure stops** (exit status not 0) so that no report is written without censoring | fix `database/censor/censor_regex.m4` (`censor.err` in `logs/phase_err_<context>/`), then rerun |
| `X is already being assessed by pid N (held by <target>)` | another treatment of the same context is running: an assessment, `sync_run`, `collect_run`, tests, exceptions, `email_send`, pre/post-audit, archive, censor | wait for its end; a marker whose pid is dead is ignored (`.cawk-lock/run.<context>`) |
| `X is held by pid N, <target> removes files of every context` | `clean`, `clean_tmp`, `clean_force`, `clean_archive_force` or `clean_logs` while any context is in use | wait, then run it again |
| `X is being assessed by pid N (held by <target>), <target> is refused until its end` | `delete_audit` or a clean of a context in use | wait for the end of that treatment |
| `audit name <repo\|run> is reserved` | `repo` and `run` are the tags of the contexts | choose another audit name |
| `lock db still held by pid N after Ns` | another gmake keeps the db lock (a write of a central database) | wait, or raise `CAWK_LOCK_TIMEOUT`; a dead pid is stolen at once |
| `audit X does not exist` | typo (exact name, not a prefix nor a regex), not created, or not listed by `gmake list_audit` | `gmake create_audit audit=X` |
| `audit X: missing directory D created` (warning) | a directory of the audit was missing (backup of an older version, removed by hand) | nothing, `check_audit` recreated it empty; restore its content from a backup if needed |
| `audit X: D is a broken symbolic link` | a directory of the audit is a link to a missing target | fix the target of the link or remove the link |
| `database_<pre/post>audit.script does not exist` | the user script `database/scripts/database_<pre/post>audit.script.sh` was removed | put it back (from a backup or the cawk package), then `gmake database_target_sh` |
| `database_<pre/post>audit.script failed for X` | your pre- or post-audit script exited non-zero | read `logs/run_X/<pre/post>audit.X.err`, fix the script |
| `database/db_<pre/post>audit.txt is missing` | a `database/` restored from a version without the pre- or post-audit database | `touch database/db_<pre/post>audit.txt` |
| `<pre/post>audit_run X skipped, X is not in database/db_<pre/post>audit.txt` (warning) | the audit is not registered for the pre- or post-audit script (audit created before preaudit, or removed with `database_<pre/post>audit_del`) | nothing if wanted, else `gmake database_<pre/post>audit_add audit=X` |
| `unknown target <X>, similar targets: ...` | typo | use one of the proposed targets, `gmake help` |
| `unknown option <X>, did you mean: ...` | a `NAME=value` that is not a cawk variable | `gmake help vars`, [CAWK_OPTIONS.md](CAWK_OPTIONS.md) |
| `FORCE=yes must be set to run <target>` (or `FORCE=yes is required`) | the target removes or rewrites user data (`clean_logs*`, `delete_audit`, `clean_orig`, `git*`...) | check what it removes, then add `FORCE=yes` |
| `... is not yes or no` / `must be >= 1` | a bad option value | fix the value (`check_supplier`) |
| `collector=X is unknown` | no `database/collectors/X.collector.sh` | use `scp`, `rsync` or `local` |
| `args must not contain a space` | `database_collect_add args=` with a space | separate the pairs with `,` only |
| `sync_cawk_conf.gawk failed` | the sync could not read the database or the confs | read `logs/run_<audit>/sync_cawk_conf.<audit>.err` |
| `soft link not built (skipped unknown configuration)` or a conf in the wrong `confs.<supplier>/` | first run `gmake detect_conf in=<conf>`: it prints the supplier detected and the line or regexes that decided. `arista-eos`, `cisco-nxos`, `huawei-vrp` and `juniper-junos` need two regexes (A and B) found in the conf, `packetfilter-fwcli` two `pass`/`block` rules; one alone is not enough, and a conf found for several suppliers stays unknown. The `\r` of a windows CRLF conf is ignored | EOS: a `! device: ... (DCS-..., EOS-...)` or `service routing protocols model` line **and** a `management api\|ssh\|telnet\|console\|security`, `interface Management<n>` or `daemon` line; NX-OS: a `version N.N(x)` or `!Command: show running-config` line **and** a `feature`, `vrf context management` or `vdc` line; export the full `show running-config` |
| `test execution failed for ...` | a test raised a gawk error | read `logs/<context>/test_exec.<test>.err`, fix the source of the test, `gmake tests_repo` |
| `report.gawk failed for ...` | the report build failed | read `logs/<context>/report_local.<...>.err` |
| `tests of audit X are not cawk compliant` | a test of the audit breaks the rules (shebang, include, placeholder, `@tag` format) | `gmake tests_check_nok audit=X`, see [CAWK_WRITING_TESTS.md](CAWK_WRITING_TESTS.md) |
| `audit= must be set` | `check_test` only runs in a named audit, there is no default `run` context | `gmake check_test audit=<audit> supplier=<supplier> test=<name>.gawk`, or `gmake check_test_repo` / `gmake check_test_run` (only `supplier=` and `test=`) for the contexts `repo` and `run`, see [CAWK_WRITING_TESTS.md](CAWK_WRITING_TESTS.md) |
| `X is missing or not readable, the results of <supplier> cannot be filtered by the exceptions` | `exceptions/<context>/exceptions.<supplier>` does not exist: without it the whole supplier would vanish from the report | restore `exceptions.<supplier>.m4` in the same directory (copy it from `exceptions/repo/`), `check_repo` and `check_run` compile it |
| `X holds an invalid regular expression (grep exit 2)` | a line of `exceptions.<supplier>` (compiled from the `.m4`) is not a valid extended regex | fix the line in `exceptions.<supplier>.m4`, then rerun `check_repo` / `check_run` |
| `failed to compile <source> (m4 or sed error)`, `(empty file)`, `(missing shebang)` or `compile check failed for <source>, <test> not installed: ...` | a test source does not compile or does not parse (`gawk --lint`: syntax error, function called but never defined): the test is **not installed** (a previous `.gawk` is removed), the line is written in `logs/<context>/compile.<name>.err` (`logs/phase_err_<context>/compile.err` when the target runs alone), the procedure goes on with exit status 0 and its end gives `cawk err summary` and `cawk err file` | fix the source (`gmake tests_repo` shows the message), then rebuild; the error is shown again at every run while the source stays broken |
| `cannot build <x>.script from <x>.script.sh` | the copy of a script failed (permissions, disk) | see `script.err` (same place as `compile.err`), fix the cause, rerun the target (`gmake database_target_sh`, `gmake tests_common`) |
| `cannot build checkdiff/scripts/<x> from checkdiff/scripts/<x>.sh` | the copy of a checkdiff script failed | see `checkdiff.err`, fix the cause |
| `m4 failed for <...>censor_regex.m4` | the censor rules do not compile: **the procedure stops** (exit status not 0) so that no report is written without censoring | fix `database/censor/censor_regex.m4` (`censor.err` in `logs/phase_err_<context>/`), then rerun |
| `test=<z> must be the compiled test file name, ending with .gawk` or `test=<z> does not end with .<supplier>.gawk` or `no compiled test and no compilable source for <z>` | `check_test` wants the compiled file name of the supplier (the name carries it: `<category>_<check>_<status>.<supplier>.gawk`), and a source to compile when the `.gawk` is missing | `gmake check_test audit=<audit> supplier=<supplier> test=<name>.<supplier>.gawk`, see [CAWK_WRITING_TESTS.md](CAWK_WRITING_TESTS.md) |
| `confs= must be set` | `check_confs` has no default set of confs | `gmake check_confs confs=<file\|dir\|regex>`, e.g. `confs=/srv/backup/routers` or `confs='/srv/backup/routers/.*core.*'` |
| `confs=<x> is no file nor directory, and as a regex it must start with an existing directory` | the value is neither an existing path nor a regex whose first directories exist (the search base) | start the regex with a directory: `confs='/srv/backup/(paris\|lyon)/core-.*'` searches `/srv/backup` |
| `no conf matches confs=<x> under <base>` / `no conf left to test` | the regex selects no file, or every file found was set aside (no supplier detected, crlf, `;` in the name: see the `cawk warning:` lines) | check the regex against `find <base>`; force the supplier with `supplier=`; `CRLF=no` tests a crlf conf |
| `.orig backup files present, run gmake clean_orig FORCE=yes then gitcommit` | `.orig` left by the change protocol | `gmake clean_orig FORCE=yes` before a commit |
| `censor_check found a secret in ...` | a secret is still in the file | fix the censor rules (`database/censor/censor_regex.m4`), censor again |
| `update_custom.script failed` | your script `database/scripts/update_custom.script.sh` failed | read `logs/update_custom.err` |
| `check removes every archive and X exists` | `gmake check` refused: archives would be lost | save the archives, `clean_archive_force ALL_ARCHIVE=yes FORCE=yes`; never run `check` / `check_validate` / `check_git` in production (they only validate a new cawk package version in an isolated environment) |
| a `cawk error:` `special_common.gawk.template does not define the special function(s)` (or `function rm_semicolon_special called but never defined` while compiling every test) | `check_integrity`: `database/common/special_common.gawk.template` (yours) lacks a function called by `common/common.gawk.template`, a newer file than the shipped one is never replaced | add the missing function(s) from `common/database/common/special_common.gawk.template` |
| a `cawk warning:` `special_common.gawk.template was older than ... replaced by it` or `... .orig already exists, ... is not replaced` | a `restore_run*` of an old backup or a new release brought a file older than `common/database/common/special_common.gawk.template` | copy your own special functions (from the `.orig`, or add the shipped ones to your file), then destroy the `.orig` and rebuild: `rm database/common/special_common.gawk.template.orig && gmake clean` |
| `cannot copy <file> to <dir>/: cp: ...` or `tests/repo/tests.<supplier> does not exist` after `tests_run_copy` / `exceptions_run_copy` | the copy of the tests or exceptions of repo to a run context failed (rights, disk full) or a source directory is missing | read `logs/run_<audit>/tests_copy.<audit>.err` or `exceptions_copy.<audit>.err` (`gmake view_err_run audit=<audit>`), fix the cause, run the target again (the file is reset at each run) |
| a `cawk warning:` `<file>.orig exists` at every `check_repo` / `check_run` (`database/db_nist800-53.txt`, `database/common/special_common.gawk.template`, `database/censor/censor_regex.m4`) | a `.orig` saved by an update is still there: cawk repeats the warning until you decide | merge what is yours into the file (the special functions, the censor rules), then destroy the `.orig` and rebuild: `rm <file>.orig && gmake clean` |
| a `cawk warning:` `db_nist800-53.txt was older than ... replaced by it` or `... .orig already exists, ... is not replaced` | a `restore_run*` of an old backup or a new release brought a `database/db_nist800-53.txt` older than `common/database/db_nist800-53.txt` (the file is the cawk reference, not to be edited) | compare with the `.orig` if needed, then destroy it and rebuild: `rm database/db_nist800-53.txt.orig && gmake clean` |
| a `cawk error:` about an obsolete file | `check_integrity`: a file moved or renamed by a release is still there (an old backup restored) | remove the pointed file (never keep both) |
| `database/db_info.txt is older than N test source(s) of <context>` / `database/db_exception.txt is older than N exception source(s)` | a test (or exception) source was edited, copied or restored after the last catalog build: the catalogs are rebuilt by hand only (db lock) | `gmake catalog_build` (or `gmake exceptions_build`); the assessment results themselves are not affected |
| `<audit> is in database/db_<pre\|post>audit.txt but database/scripts/database_<pre\|post>audit.script.sh is missing` (recap of `check_run audit=`) | the audit is registered but its script source is gone | put back `database/scripts/database_<pre\|post>audit.script.sh`, or `gmake database_<pre\|post>audit_del audit=<audit>` |
| `system check NOK, ... required tool(s) missing or not GNU` | a required tool (gawk, gmake, m4) is missing or not the GNU version; printed by `gmake system` and, alone, by the silent `check_system` prerequisite of `check_repo`/`check_run` (always exit 0) | install the GNU tool, then `gmake system` must end with `cawk system result : OK` |

## 3. Symptoms without a message

| Symptom | Cause | Action |
|---|---|---|
| empty report, a device is missing | filtered by the sync database (`regexinventory`, `scope`, `regexpathexclude`) or its supplier was not detected | `ls confs/run_client1/confs.*/`, `gmake database_view_sync` |
| a supplier has no result | its tests were renamed `zz.sync.save.*` by `sync_teststoconfs_run` because no conf was found | add confs, `sync_run`, run again |
| results look wrong on some confs | windows line endings: excluded by `CRLF=yes` | `sed -i 's/\r$//' FILE` at the source |
| block tests miss findings | first-level indentation violations (badformat) | see `assessment.all.badformat.csv`, fix the conf |
| a device is not in the scores | stale conf with `DEADBEEF=yes` | check `DEADBEEF_THRESHOLD_DAYS` and the file date |
| the demo `gmake check_repo` report differs from yours | `repo` is the shipped demo, your confs are in `run` | use `check_run` |
| a compiled `.gawk` does not follow your edit | you edited the `.gawk`, regenerated by the next build | edit the source, `gmake tests_repo` |
| the recap of `check_run audit=` shows `preaudit` / `postaudit` lines but nothing ran | `check_run` never runs the pre- and post-audit scripts, the lines only say whether the audit is registered | `gmake preaudit_run audit=<audit>` before, `gmake postaudit_run audit=<audit>` after |
| `gmake check` NOK after a change | a counter changed | `gmake check_track_explain` names the phase, the command and the changed lines; after explaining the difference, `gmake check_track_update` or `gmake check_update` |
| help does not list a target | wrong section | `gmake help all` or `gmake help topic=WORD` |
| no color on a `cawk error:` / `cawk warning:`, or `^[[31m` codes around them | the color is automatic: red / orange only when the output is a terminal, never in a file or a pipe (`gmake ... | less` and `> file` are plain on purpose); `NO_COLOR=1` or `TERM=dumb` switches it off | to see the colors in a pager use `less -R` on a terminal run; codes in a file mean a message written by a script of yours: print it with `cawk_echo` (`. common/cawk_color.sh`) |

## 4. Start again cleanly

```sh
gmake clean_report_run audit=client1     # reports of the audit
gmake clean                              # generated files (not the logs)
gmake clean_logs_run audit=client1 FORCE=yes
```

`check_repo` / `check_run` keep the `.err` of the flows (`sync_run.<audit>.err`, `preaudit`, `postaudit`, `collect`, `email`, `backup`, `restore`) and purge only their own; read them back with `gmake view_err_run audit=client1`, remove everything with `clean_logs_run`.

Then repeat from the failing step ([README.md](../README.md#cawk-workflow)).

## 5. Before sharing a log, a report or a conf

They can hold secrets: censor them first (`gmake censor_logs_run`, `censor_report_run`, `censor_run`, `censor_check in=PATH`). Raw collected confs (`confs/collect_*`) are never versioned nor backed up.

## 6. `an exclusive operation (backup, restore, migrate) is running` / `needs the cawk tree alone`

`backup_run*`, `restore_run*` and `migrate` run alone. The first message: one of them runs (pid shown), wait for its end. The second: an audit is being assessed or a database write runs (`run.<context>` or `db.lock` in `.cawk-lock/`), wait for it, then relaunch. A marker whose pid is dead is ignored; remove a leftover by hand only when no cawk process lives (`rm .cawk-lock/exclusive`).
