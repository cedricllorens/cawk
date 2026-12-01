# validate/collect

Non-regression of the collectors (`database/collectors/*.collector.sh`) and of their link with the sync (`confs/collect_<audit>` -> `confs/run_<audit>`).

- **Run alone** (from the cawk root): `gmake check_collect` or `sh validate/collect/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit
- **Needs**: no network: `scp` and `rsync` are replaced by shims serving a fake central system (a directory)

Index of the suites: [../README.md](../README.md).
