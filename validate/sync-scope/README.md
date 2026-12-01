# validate/sync-scope

Non-regression of the default sync scope (`database/sync_scopes/<audit>_inventory_sync_scope.txt`, created empty by `create_audit`): empty, missing, filled and `none` scope; the same conf name in two source paths (the last one wins, no exit 1).

- **Run alone** (from the cawk root): `sh validate/sync-scope/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit (`db_sync.txt` is verified unchanged)
- **Needs**: `gmake`

Index of the suites: [../README.md](../README.md).
