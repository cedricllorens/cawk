# validate/audit-dirs

Non-regression of the directories of a named audit, the list `cawk_audit_dirs` of `support/Makefile.support.vars.mk` (`confs`, `exceptions`, `reports`, `reports/.../archives`, `logs`, `database/data_set`): `create_audit` creates them, `check_audit` recreates a missing one empty with a `cawk warning:` (also through `status audit=`), nothing is created for an audit not listed by `list_audit` (`tests/run_<audit>` missing, `audit=../x`), a broken symbolic link is refused and kept, `delete_audit` removes them, `delete_audit_force` removes a broken audit even when partial (`FORCE=yes`, name guards and run marker kept, no existence check, `cawk warning:` when incomplete or absent). `check_database` takes the `db` lock in read: it is created and deleted in the background while `check_database` runs in a loop, and must never fail on a half-deleted audit. The list is read from the makefiles, so the suite follows any change of `cawk_audit_dirs`.

- **Run alone** (from the cawk root): `sh validate/audit-dirs/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit `zz_auditdirs`, deleted on exit, and a `mktemp -d` directory
- **Needs**: POSIX tools, `gmake` (`--eval`)

Index of the suites: [../README.md](../README.md).
