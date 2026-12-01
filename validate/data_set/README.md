# validate/data_set

Non-regression of the data_set of a named audit: `create_audit`, one file per date, same-date replacement, `DATA_SET_KEEP` rotation, errors, `check_database`, html dashboard, backup, `delete_audit`.

- **Run alone** (from the cawk root): `sh validate/data_set/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit (a fake summary is written, no real assessment)
- **Needs**: POSIX tools, `gawk`

Index of the suites: [../README.md](../README.md).
