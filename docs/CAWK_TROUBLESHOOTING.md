<p align="left"><img src="logo/logo-cawk.svg" width="200" alt="cawk"></p>

# cawk troubleshooting

Every failure of cawk starts with `cawk error: <message> ----` and exits 1 (a few integrity controls only print it and go on). The message says the action. This page lists the frequent ones. Index of the docs: [README.md](README.md).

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
| `audit= must be set` | a target with an audit needs `audit=<name>` | add `audit=client1`; `gmake list_audit` lists the audits |
| `X is already being assessed by pid N` | a second `check_run` of the same audit (or `check_repo`) while the first lives | wait for its end; a marker whose pid is dead is ignored (`.cawk-lock/run.<context>`) |
| `X is being assessed by pid N, <target> is refused until its end` | `delete_audit` or `clean_*_run` of a context being assessed | wait for the end of the assessment |
| `audit name <repo\|run> is reserved` | `repo` and `run` are the tags of the contexts | choose another audit name |
| `lock db still held by pid N after Ns` | another gmake keeps the db lock (a write of a central database) | wait, or raise `CAWK_LOCK_TIMEOUT`; a dead pid is stolen at once |
| `audit X does not exist` | typo or not created | `gmake create_audit audit=X` |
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
| `test=<z> must be the compiled test file name, ending with .gawk` or `test=<z> does not end with .<supplier>.gawk` or `no compiled test and no compilable source for <z>` | `check_test` wants the compiled file name of the supplier (the name carries it: `<category>_<check>_<status>.<supplier>.gawk`), and a source to compile when the `.gawk` is missing | `gmake check_test audit=<audit> supplier=<supplier> test=<name>.<supplier>.gawk`, see [CAWK_WRITING_TESTS.md](CAWK_WRITING_TESTS.md) |
| `confs= must be set` | `check_confs` has no default set of confs | `gmake check_confs confs=<file\|dir\|regex>`, e.g. `confs=/srv/backup/routers` or `confs='/srv/backup/routers/.*core.*'` |
| `confs=<x> is no file nor directory, and as a regex it must start with an existing directory` | the value is neither an existing path nor a regex whose first directories exist (the search base) | start the regex with a directory: `confs='/srv/backup/(paris\|lyon)/core-.*'` searches `/srv/backup` |
| `no conf matches confs=<x> under <base>` / `no conf left to test` | the regex selects no file, or every file found was set aside (no supplier detected, crlf, `;` in the name: see the `cawk warning:` lines) | check the regex against `find <base>`; force the supplier with `supplier=`; `CRLF=no` tests a crlf conf |
| `.orig backup files present, run gmake clean_orig FORCE=yes then gitcommit` | `.orig` left by the change protocol | `gmake clean_orig FORCE=yes` before a commit |
| `censor_check found a secret in ...` | a secret is still in the file | fix the censor rules (`database/censor/censor_regex.m4`), censor again |
| `update_custom.script failed` | your script `database/scripts/update_custom.script.sh` failed | read `logs/update_custom.err` |
| `check removes every archive and X exists` | `gmake check` refused: archives would be lost | save the archives, `clean_archive_older ALL_ARCHIVE=yes FORCE=yes`; never run `check` in production |
| a `cawk error:` about an obsolete file | `check_integrity`: a file moved or renamed by a release is still there (an old backup restored) | remove the pointed file (never keep both) |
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
| `gmake check` NOK after a change | a counter changed | `gmake check_track_explain` names the phase, the command and the changed lines; after explaining the difference, `gmake check_track_update` or `gmake check_update` |
| help does not list a target | wrong section | `gmake help all` or `gmake help topic=WORD` |

## 4. Start again cleanly

```sh
gmake clean_report_run audit=client1     # reports of the audit
gmake clean                              # generated files (not the logs)
gmake clean_logs_run audit=client1 FORCE=yes
```

Then repeat from the failing step ([README.md](../README.md#cawk-workflow)).

## 5. Before sharing a log, a report or a conf

They can hold secrets: censor them first (`gmake censor_logs_run`, `censor_report_run`, `censor_run`, `censor_check in=PATH`). Raw collected confs (`confs/collect_*`) are never versioned nor backed up.
