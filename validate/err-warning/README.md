# validate/err-warning

Non-regression of the golden rule "errors and warnings in the `.err`" ([CAWK_CODE_RULES.md](../../docs/CAWK_CODE_RULES.md)): in a `.err`, a line starting with `cawk warning:` is a warning and any other non empty line an error, counted apart by `common/err_summary.sh`.

- `common/err_summary.sh`: summary (errors only, warnings only, mixed, nothing) and `--count`, with `sh` and with `busybox sh` when installed
- `check_run audit=` purges only the `.err` of the assessment: the `.err` of the flows (`sync_run`, `preaudit`, `collect`) are kept untouched, the recap counters and the end summary ignore them, `clean_logs_check_run` refuses without `FORCE=yes`, `clean_logs_run FORCE=yes audit=` still removes everything
- `tests_run_copy` / `exceptions_run_copy`: their `.err` (`tests_copy.<audit>.err`, `exceptions_copy.<audit>.err`) empty when all is copied, a missing source and a failed `cp` (read-only target) as one `cawk error:` line with the summary, exit 0, the file reset at the next run, `cp -v` lines shown as before, `busybox sh`, kept by `check_run audit=`
- `check_run audit=` with a data_set directory that cannot be written: the `cawk error:` in `check.<audit>.err` (plain), the summary, exit not 0; `exceptions_run audit=` with an invalid exception file: the `failed for <audit>` line in `exceptions.<audit>.err`, the summary (m4 lines included), the file reset at the next run; the `report.gawk` and psirt renvoi lines written to `check.<audit>.err` (`gmake -n`)
- `view_err_repo` / `view_err_run` (`common/view_err.sh`): the summary then the lines of the `.err` of a context, `VERBOSE=no` the summary only, read only (the `.err` unchanged), no line = one explicit line, unknown audit refused, with `sh` and `busybox sh`
- the `gawk` function `sync_log` (`CAWK_SYNC_LOG`): the message on the screen and, plain, in the file
- `sync_run audit=`: the warning `has no sync path (none)` in `logs/run_<audit>/sync_run.<audit>.err`, the summary before `done`, the file reset at each run, no color in the file, also with `SHELL="busybox sh"`
- `check_run audit=`: stale catalog and directory recreated by `check_audit` in `logs/run_<audit>/check.<audit>.err`, `cawk execution err` without the warnings, `cawk execution warn`, the summary with a warning part, a warning shown as a warning by the scan, nothing left in the staging directory, a healthy run without summary
- a fatal error of the flow (invalid regex in the exceptions): the error in `check.<audit>.err`, the summary printed, exit 1
- the flows of the audit pipeline: `preaudit_run` / `postaudit_run` (skipped warning, failing script: stderr and error together, summary before exit), `collect_run` (failing collector: error in `collect.<audit>.err`, stderr apart in `collect_tool.<audit>.err`), `sync_psirt`, `email_send` (warning `dst is none`, file reset at each run), `sync_teststoconfs_run` (failed rename logged, no more hidden)

- **Run alone** (from the cawk root): `sh validate/err-warning/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit (`zzerrwarn`), deleted on exit, `db_sync.txt` and `db_collect.txt` put back, a temporary `DATABASE_PATH` for the failing scripts
- **Needs**: `gmake`, `gawk`, `m4`; `busybox` is optional (explicit `skipped` message without it)

Index of the suites: [../README.md](../README.md).
