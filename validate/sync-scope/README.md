# validate/sync-scope

Non-regression of the default sync scope (`database/sync_scopes/<audit>_inventory_sync_scope.txt`, created empty by `create_audit`): empty, missing, filled and `none` scope; the same conf name in two source paths (the last one wins, no exit 1).

- **Run alone** (from the cawk root): `sh validate/sync-scope/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit (its line is removed from `db_sync.txt`); runs in turn, not in `VALIDATE_PARALLEL`: its missing scope file case leaves `db_sync.txt` invalid for a moment, which fails a `check_database` of another suite
- **Needs**: `gmake`

Index of the suites: [../README.md](../README.md).
