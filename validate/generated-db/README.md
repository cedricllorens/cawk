# validate/generated-db

Non-regression of the generated databases (`database/db_info.txt`, `database/db_exception.txt`): every target reading one has its rule as prerequisite, so a missing file is rebuilt (`catalog_build`, `exceptions_build`), also with `CATALOG_BUILD=no`, and `clean` (macro `cawk_clean_touch_sources`) keeps a catalog up to date fresh after it touches the sources (no false stale warning), a stale one stale, a missing one missing, with `/bin/sh` and busybox sh when installed.

- **Run alone** (from the cawk root): `sh validate/generated-db/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing: the files and `db_nist_mappings.json` are saved and put back
- **Needs**: `gmake`, `m4`, `gawk`

Index of the suites: [../README.md](../README.md).
