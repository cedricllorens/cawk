# validate/completion

Non-regression of `support/cawk-completion.bash`: targets, `audit=`, `supplier=`, `test=` (compiled tests of the audit/supplier on the command line), the yes/no options, fallback outside a cawk root.

- **Run alone** (from the cawk root): `sh validate/completion/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit and `tmp/cawk_targets.cache` (both removed at the end), one compiled test in `tests/repo` (left in place, as after `gmake tests_repo`)
- **Needs**: `bash`; the suite prints `skipped` and passes when bash is missing

Index of the suites: [../README.md](../README.md).
