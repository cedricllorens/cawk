# validate/audits-10

Deep non-regression of the **parallel audits** with **10 audits** (`zzt01..zzt10`) at once.

- **Width**: 10 `create_audit`, 10 `check_run` and 10 `delete_audit` in parallel.
- **Depth**: the whole life of an audit (create, `check_run`, `censor_report_run`, `clean_censor_report_run`, `archive_run`, delete), the central databases compared at every step.
- **Thickness**: 4 option sets (default, `supplier=cisco-ios`, `STANDARD_ONLY=yes HTML=yes JSON=yes`, `PSIRT_ONLY=yes`) assessed together with a `check_repo`, a `check_run` of the context `run`, 8 concurrent writers of the central databases (`catalog_build` x2, `exceptions_build` x2, `catalog_build_audit` x4) and a reader loop.

What must hold:

1. every parallel csv is identical to the sequential baseline of its option set, every run exits 0 without `cawk error`;
2. the reader loop never sees `db_info.txt` or `db_exception.txt` empty or without its header (atomic rebuild);
3. `db_info.txt`, `db_exception.txt`, `db_nist_mappings.json` and the `db_sync/collect/email/preaudit/postaudit` files are back to their initial content (sorted) after the 10 deletions, with no temporary file left and no lock or marker created since the start of the suite (those left earlier by a failed command are ignored);
4. an audit being assessed is protected: a second `check_run` of it, its `delete_audit` and its `clean_report_run audit=` are refused (cases skipped when the audit ended before its marker was seen);
5. the names `repo` and `run` are refused as audit names.

- **Run alone** (from the cawk root): `AUDITS_10=yes sh validate/audits-10/run.sh` — about 6 minutes; without `AUDITS_10=yes` the suite skips itself, so `gmake check_validate` does not run it by default
- **Creates**: 10 temporary audits, deleted on exit (trap)
- **Needs**: `gmake`, `gawk`, `m4`, `sha256sum`, `sort`, `grep`, `sed`, `cmp`, `mktemp`

Index of the suites: [../README.md](../README.md).
