<p align="left"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/cawk-lockup-dark.png">
  <img src="logo/cawk-lockup-light.png" width="300" alt="cawk">
</picture></p>

# cawk global options

Reference split from [CLAUDE.md](../CLAUDE.md).

### Key Configuration: support/Makefile.support.vars.mk

Global options that affect all assessments (defined in `support/Makefile.support.vars.mk`):

| Option | Values | Default | Purpose |
|--------|--------|---------|---------|
| `CAWK_RELEASE` | version string | (varies) | Current cawk release version |
| `MAKE_PARALLEL` | `yes` / `no` | `no` | Spawn multiple make jobs for parallel test execution |
| `MAKE_J` / `MAKE_LOAD_AVG` | number | `nproc / 2` rounded down, at least 1 / `nproc` (fallback 2 / 3) | Parallel job count and load-average ceiling: `MAKE_PARALLEL=yes`, the suites of `VALIDATE_PARALLEL` run by `check_validate` (`MAKE_J=1`: every suite in turn, like `check` and `check_git` this only validates a new cawk package version in an isolated environment, never in production) and the compilation of the tests (`tests_compile_repo`, `tests_compile_run`; `MAKE_J=1` compiles sequentially) |
| `MAKE_FILES_PER_TARGET` / `MAKE_FILES_PER_TARGET_PSIRT` | number | 100 / 1 | Config files per target job (standard / PSIRT) |
| `MAKE_FILES_PER_TARGET_MAX` | number | 2000 | Safety ceiling for `MAKE_FILES_PER_TARGET`/`MAKE_FILES_PER_TARGET_PSIRT` (see [CAWK_CODE_RULES.md](docs/CAWK_CODE_RULES.md), `ARG_MAX`) |
| `PSIRT_ONLY` | `yes` / `no` | `no` | Assessment mode: `no` = standard **plus** PSIRT tests; `yes` = PSIRT tests **only** (standard skipped). PSIRT tests are always compiled; this flag only selects which run. |
| `CENSOR_LEVEL` | `internal` / `external` | `internal` | Censor distribution level (`censor_*` targets): `internal` applies the macros of level `internal`, `external` applies those of level `internal` **and** `external`. Any other value is rejected by `check_supplier`. |
| `STANDARD_ONLY` | `yes` / `no` | `no` | Mirror of `PSIRT_ONLY`: `yes` = standard tests **only** (PSIRT skipped). Rejected with `PSIRT_ONLY=yes` (`check_supplier`). |
| `SECRETSCAN` | `yes` / `no` | `yes` | `yes`: the final csv reports `assessment.*.csv` are censored (`CENSOR_LEVEL`, the error_line column only, the other columns kept) into `assessment.*.censored.csv` and the originals are removed; the timeline (`*.timeline.censored.csv`) and json (`*.censored.json`) reports are built from the censored csv, `view_*`/`email` read them. `summary.txt`/`summary.json`/`summary.html` hold counters only and are unchanged. Any other value is rejected by `check_supplier` |
| `CHECK_TRACK` | `yes` / `no` | `no` | Internal, set to `yes` by `check_track` only: `check` keeps `checkdiff/track/trace` instead of running `clean_track FORCE=yes` at its start. Do not set it by hand |
| `DATA_SET` | `yes` / `no` | `yes` | `check_run audit=...` writes the file of the day `database/data_set/run_<audit>/data_set_<audit>_YYYY-MM-DD.txt` before the html report, which then tracks the evolution of the audit over time ("Evolution of the audit" section, only in the html report: neither `assessment.all.summary.txt` nor `.json` hold it, not affected by the filters; named audits only, not with `supplier=`: partial counters; `repo` and `run` have no data_set) |
| `DATA_SET_KEEP` | number >= 1 | 180 | Number of dates (files) kept per audit in `database/data_set/run_<audit>/`; older files are dropped (rotation) by `check_run audit=`. Rejected by `check_supplier` when not a number >= 1 |
| `COLLECT` | `yes` / `no` | `no` | `sync_run audit=...` runs `collect_run` first (a collection failure does not stop the sync, which uses the previously collected confs) |
| `DEADBEEF` | `yes` / `no` | `no` | Flag configs older than threshold |
| `DEADBEEF_THRESHOLD_DAYS` | number | 30 | Days to consider a config "old" |
| `BADFORMAT` | `yes` / `no` | `no` | Exclude badformat configs (first-level indentation violations, detected by `common/badformat_cawk_conf.gawk`) from the final reports; the badformat scan itself always runs, with `no` the detected configs are reported but kept in the audit |
| `CRLF` | `yes` / `no` | `yes` | Exclude crlf configs (windows format, detected by `common/crlf_cawk_conf.gawk`) from the final reports — forced to `yes` by default since CRLF results are wrong; the crlf scan itself always runs, with `no` the detected configs are reported but kept in the audit |
| `JSON` | `yes` / `no` | `no` | Generate JSON reports alongside text |
| `HYPERCUBE_INCONSISTENCY` | `yes` / `no` | `yes` | `yes`: the `acl_configconsistency` tests report the inconsistent rules (`common_hypercube-lib.gawk`, read through `ENVIRON`). Any other value is rejected by `check_supplier` |
| `HYPERCUBE_REDUNDANCY` | `yes` / `no` | `no` | `yes`: the `acl_configconsistency` tests report the redundant rules, `no` keeps them silent. Any other value is rejected by `check_supplier` |
| `VERBOSE` | `yes` / `no` | `yes` | `yes`: `check_repo` / `check_run` (and `check`) print the informative line of every phase, then the final recap. `no`: only the final recap (duration, suppliers, tests x confs, results by status and risk, execution errors, directory of the `.err` files, report path), the warnings and the errors. A stand-alone target (`gmake clean_tmp`) keeps its message. |
| `TIMELINE` | `yes` / `no` | `yes` | `yes`: write the `assessment.all.*.timeline.csv` reports, the csv they are built from are always kept. `no`: no timeline |
| `EMAIL_ZIPFILE_LARGE` | `yes` / `no` | `no` | `no`: the `email_send` export zip holds `summary.txt`, `all.idx` and the `security`, `deadbeef`, `crlf`, `badformat` csv only. `yes`: also the `audit`, `psirt` and `exception` csv |
| `HTML` | `yes` / `no` | `yes` | Generate `assessment.all.summary.html` alongside the text reports: standalone high-level page (counters by risk, supplier, NIST control and test, no error line or conf name), built by `common/report_html.gawk` from `common/report_html.skeleton.html` — edit the skeleton for the look, the template for the data. `LOGO_HTML` (default `docs/logo/cawk-icon.svg`) is embedded in the header as a base64 data uri, a missing file means no logo |
| `CATALOG_BUILD` | `yes` / `no` | `no` | **Deprecated, ignored** (a warning is printed by `check_supplier`): `check_repo`/`check_run` no longer rebuild the catalog before an assessment. Rebuild it manually with `catalog_build` / `catalog_build_repo` / `catalog_build_run` / `catalog_build_audit`, which write `database/db_info.txt` under the db lock |
| `ARCHIVE_OLDER_DAYS` | number | 120 | The `clean_archive_*` targets remove only the archives older than N days; N must be >= 30, below it `FORCE=yes` is required (`clean_archive_force` always requires `FORCE=yes`); a non numeric value is an error |
| `ALL_ARCHIVE` | `yes` / `no` | `no` | `yes` with `FORCE=yes`: `clean_archive_*` remove every archive of the scope; without `FORCE=yes` it is an error. Any other value is rejected by `check_supplier` |
| `TMP_ASSESSMENT_FILES` | `yes` / `no` | `yes` | Remove intermediate assessment files after reporting |
| `CAWK_LOCK_WAIT` | `yes` / `no` | `yes` | Concurrency: only the writes of the central databases (`database/db_*`, incl. the generated `db_info.txt`, `db_exception.txt`, `db_nist_mappings.json`) run under the `db` lock (one file `.cawk-lock/db.lock`). `yes` (default): a target that finds the lock held by a living process **waits** (one poll every `CAWK_LOCK_POLL` seconds, a lock whose pid is dead is stolen at once) instead of failing; `no`: fails at once with a cawk error. The only `exit 1` is when `CAWK_LOCK_TIMEOUT` is reached; with the default `yes` a normal audit never exits 1 on a lock |
| `CAWK_LOCK_TIMEOUT` | seconds | 3600 | Seconds waited for the `db` lock before the cawk error `exit 1`; `0` waits forever (never `exit 1`); a non numeric value is rejected by `check_supplier` |
| `CAWK_LOCK_POLL` | seconds | 1 | Seconds between two polls of the `db` lock while waiting (`CAWK_LOCK_WAIT=yes`); must be a number >= 1, rejected by `check_supplier` otherwise |

All options can be overridden per-invocation:

```bash
gmake check_run audit=client1 PSIRT_ONLY=yes JSON=yes DEADBEEF_THRESHOLD_DAYS=180
```
