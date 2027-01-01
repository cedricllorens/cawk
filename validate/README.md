# validate: non-regression suites of cawk

`gmake check` runs every `validate/*/run.sh` (phase `check_validate`) after the integrity phases; a suite exits non-zero on failure and `check_validate` stops at the first failing suite (`cawk error: validate <name> failed`, last lines of its output shown). Each directory has its own README (what it checks, how to run it alone, what it creates, what it needs).

> `gmake check` and `gmake check_validate` only validate a new cawk package version in an isolated environment (they clean the reports, the logs and the archives of every context): never run them in a production environment.

```sh
gmake check_validate            # every suite: the suites of VALIDATE_PARALLEL at the same time (MAKE_J jobs, default nproc / 2), then the others in turn
gmake check_validate MAKE_J=1   # every suite in turn, alphabetical order
sh validate/vars/run.sh         # one suite, from the cawk root
```

| Suite | Checks |
|---|---|
| [flow-locks](flow-locks/README.md) | the context markers: every flow and clean of a context refused while another target holds it, a sub-make never removes the marker of its parent, backup and restore refused during a flow |
| [archive-guard](archive-guard/README.md) | protection of the report archives (age rule, `ALL_ARCHIVE`) |
| [censor](censor/README.md) | `censor_regex.m4` on `cases.tsv` at both levels, output modes of `censor.gawk`, `censor_stdout in=<file\|dir>` |
| [check_confs](check_confs/README.md) | the `check_confs` target: `confs=` mandatory (file, directory or regex with an existing base, anywhere), supplier detection (`detect_list` = `detect_conf`), files set aside, `out=` censored, same results as `check_test_repo` |
| [check_test](check_test/README.md) | the compliance control of the tests (`tests_check_nok`) |
| [check_test_target](check_test_target/README.md) | the `check_test`, `check_test_repo` and `check_test_run` targets: `audit=`/`supplier=`/`test=` mandatory (only `supplier=`/`test=` for repo/run, the target sets the context), rebuild of the test and of its exceptions at every run, exceptions applied, files and symbolic links, failing test, empty conf directory |
| [collect](collect/README.md) | collectors and their link with the sync (no network) |
| [compile-fail](compile-fail/README.md) | the compile rules: a failed compilation is an error line in the `.err` of its phase, the target is removed, exit status 0 (censor rule excepted), contexts repo, run and audit (shell and busybox sh) |
| [completion](completion/README.md) | bash completion |
| [data_set](data_set/README.md) | evolution of a named audit, one file per date |
| [exceptions-guard](exceptions-guard/README.md) | the exceptions filter of `check_run`: missing file or invalid regex = `cawk error:` and exit 1, empty file filters nothing (grep and busybox grep) |
| [report-filename](report-filename/README.md) | `report.gawk` reads the kind of file from its name: an audit named `crlf`, `exception`, ... is counted like any other |
| [audit-dirs](audit-dirs/README.md) | directories of a named audit (`cawk_audit_dirs`): created by `create_audit`, recreated empty by `check_audit`, removed by `delete_audit` |
| [color](color/README.md) | the color of the cawk messages: red `cawk error:` and orange `cawk warning:` on a terminal only, none in a file or a pipe, `NO_COLOR`, the three emitters and a scan that no message bypasses them |
| [loginauth](loginauth/README.md) | the `lineaux_loginauth_set` and `linevty_loginauth_set` tests of `cisco-ios`, `cisco-xe`, `cisco-cedge` and the `line_loginauth_set` test of `cisco-xr`: a line without `login authentication` accepted only with `aaa new-model`, a local `username` with a secret and a default list using `local` without `none`; one fixture per case |
| [audit-scripts](audit-scripts/README.md) | `preaudit_run` and `postaudit_run`: `audit=` checks, missing or failing script, log, `*_run_audit`, database entries, no `clean` prerequisite |
| [generated-db](generated-db/README.md) | rebuild of `db_info.txt` and `db_exception.txt` |
| [hypercube-ipv6](hypercube-ipv6/README.md) | the rules cube (ACL consistency), one case per rule pair |
| [integrity](integrity/README.md) | `check_integrity` (obsolete files, no exit 1) |
| [special-common](special-common/README.md) | working copy of the special functions of the user (`.orig`, warning, previous shipped version, newer file) |
| [exclusive](exclusive/README.md) | exclusive backup / restore / migrate: refused while an audit or a db lock lives, refuses the others meanwhile |
| [create-audit-race](create-audit-race/README.md) | atomic `create_audit` (lock, marker, staging), no partial line in the catalogs, unreadable file = error |
| [lock](lock/README.md) | the db lock macros (`cawk_lock_acquire`/`release`/`guard`): wait by default, exit 1 only at `CAWK_LOCK_TIMEOUT`, stale lock stolen, `CAWK_LOCK_HELD` |
| [parallel-audits](parallel-audits/README.md) | 4 audits in parallel = same csv as sequential, db unchanged (self-skipped unless `PARALLEL_AUDITS=yes`) |
| [audits-10](audits-10/README.md) | 10 audits in parallel (create, check_run with 4 option sets beside check_repo and database writers, censor, archive, delete): same csv as sequential, atomic databases, run markers (self-skipped unless `AUDITS_10=yes`) |
| [stress-50-audits](stress-50-audits/README.md) | 50 audits in parallel, 50/50 exit 0 (self-skipped unless `STRESS=yes`) |
| [messages](messages/README.md) | the `cawk error: ... ----` format, help, unknown target, POSIX scripts |
| [nist-reference](nist-reference/README.md) | working copy of the shipped NIST reference |
| [psirt](psirt/README.md) | the psirt engine, one case per directory |
| [backup-restore](backup-restore/README.md) | the flows backup and restore: `backup.<audit>.err` / `restore.<audit>.err` (`logs/*.all.err`), the stderr of tar in `*_tool`, the `.orig` warning of `restore_refresh` in the restore `.err`, `view_err_run` and the `*_tool` files |
| [err-warning](err-warning/README.md) | the `.err` of the flows: errors and warnings together (`check.<tag>.err`, `sync_run.<audit>.err`), `common/err_summary.sh`, summary, `view_err_*`, recap counters, fatal error with summary, the flows of the audit pipeline (preaudit, postaudit, collect, sync_psirt, email, sync_teststoconfs) |
| [recap](recap/README.md) | final recap of `check_run`, `preaudit` / `postaudit` lines of the recap and of `status` |
| [rebuild](rebuild/README.md) | rebuild of what cawk runs: tests older than `support/tests.sed` or `m4/cawk.m4`, `check_test` and `check_confs` never run a stale test, `*.script` copied on a content change, catalog older than a source warned by `check_run`, parallel compilation of `tests_run` (`MAKE_J`) |
| [secretscan](secretscan/README.md) | `SECRETSCAN=yes` keeps the csv format |
| [summary-html](summary-html/README.md) | summary `.txt` and `.html` consistency |
| [sync-detect](sync-detect/README.md) | supplier detection of the sync (every listed conf lands in its own `confs.<supplier>/`) |
| [sync-scope](sync-scope/README.md) | default sync scope of an audit, same conf name in two source paths |
| [update_custom](update_custom/README.md) | `update_custom_run` |
| [vars](vars/README.md) | every variable in `vars.mk`, documented |
| [badformat](badformat/README.md), [crlf](crlf/README.md), [test-sync](test-sync/README.md) | fixtures only, no `run.sh` |

## Rules for a suite (from [CAWK_CODE_RULES.md](../docs/CAWK_CODE_RULES.md))

- `#!/bin/sh` (POSIX), run from the cawk root, fail with `cawk error: ... ----` and exit 1.
- Work in `mktemp -d` and in a temporary audit deleted on exit; no `$HOME`, no network, no date, no locale (`LC_ALL=C` to sort).
- Every file the suite reads is versioned (`git check-ignore -v <file>` prints nothing) or created by the suite.
- A program other than POSIX tools, `gawk`, `gmake`, `m4`, coreutils is shimmed or tested with `command -v` (and the suite skips explicitly).
- A new suite adds its directory with a README, a line in the table above and in the `validate/` layout of [CLAUDE.md](../CLAUDE.md).
