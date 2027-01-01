# validate/report-filename

Non-regression of `common/report.gawk`: the kind of file (assessment, exceptions, deadbeef, badformat, crlf, db_info) is read from the name of the file, never from its directory. An audit named like a kind (`reports/run_crlf_site`, `run_exception_x`, `run_deadbeef_x`, `run_badformat_x`, `run_db_info_x`) gets the same counters as any other audit; before the fix its `assessment.all.csv` was counted as a scan file and the summary came out empty.

- **Run alone** (from the cawk root): `sh validate/report-filename/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a `mktemp -d` directory only (fixtures, no audit, nothing read in `database/`), and builds `common/report.gawk` with `gmake`
- **Needs**: POSIX tools, `gmake`, `gawk`

Index of the suites: [../README.md](../README.md).
