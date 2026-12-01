# validate: non-regression suites of cawk

`gmake check` runs every `validate/*/run.sh` (phase `check_validate`) after the integrity phases; a suite exits non-zero on failure. Each directory has its own README (what it checks, how to run it alone, what it creates, what it needs).

```sh
gmake check_validate            # every suite
sh validate/vars/run.sh         # one suite, from the cawk root
```

| Suite | Checks |
|---|---|
| [archive-guard](archive-guard/README.md) | protection of the report archives (age rule, `ALL_ARCHIVE`) |
| [censor](censor/README.md) | `censor_regex.m4` on `cases.tsv` at both levels, output modes of `censor.gawk`, `censor_stdout in=<file\|dir>` |
| [check_confs](check_confs/README.md) | the `check_confs` target: `confs=` mandatory (file, directory or regex with an existing base, anywhere), supplier detection (`detect_list` = `detect_conf`), files set aside, `out=` censored, same results as `check_test_repo` |
| [check_test](check_test/README.md) | the compliance control of the tests (`tests_check_nok`) |
| [check_test_target](check_test_target/README.md) | the `check_test`, `check_test_repo` and `check_test_run` targets: `audit=`/`supplier=`/`test=` mandatory (only `supplier=`/`test=` for repo/run, the target sets the context), compile when missing, files and symbolic links, failing test, empty conf directory |
| [collect](collect/README.md) | collectors and their link with the sync (no network) |
| [completion](completion/README.md) | bash completion |
| [data_set](data_set/README.md) | evolution of a named audit, one file per date |
| [generated-db](generated-db/README.md) | rebuild of `db_info.txt` and `db_exception.txt` |
| [hypercube-ipv6](hypercube-ipv6/README.md) | the rules cube (ACL consistency), one case per rule pair |
| [integrity](integrity/README.md) | `check_integrity` (obsolete files, no exit 1) |
| [lock](lock/README.md) | the db lock macros (`cawk_lock_acquire`/`release`/`guard`): wait by default, exit 1 only at `CAWK_LOCK_TIMEOUT`, stale lock stolen, `CAWK_LOCK_HELD` |
| [parallel-audits](parallel-audits/README.md) | 4 audits in parallel = same csv as sequential, db unchanged (self-skipped unless `PARALLEL_AUDITS=yes`) |
| [audits-10](audits-10/README.md) | 10 audits in parallel (create, check_run with 4 option sets beside check_repo and database writers, censor, archive, delete): same csv as sequential, atomic databases, run markers (self-skipped unless `AUDITS_10=yes`) |
| [stress-50-audits](stress-50-audits/README.md) | 50 audits in parallel, 50/50 exit 0 (self-skipped unless `STRESS=yes`) |
| [messages](messages/README.md) | the `cawk error: ... ----` format, help, unknown target, POSIX scripts |
| [nist-reference](nist-reference/README.md) | working copy of the shipped NIST reference |
| [psirt](psirt/README.md) | the psirt engine, one case per directory |
| [recap](recap/README.md) | final recap of `check_run` |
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
