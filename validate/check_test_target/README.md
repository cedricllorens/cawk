# validate/check_test_target

Non-regression of the `check_test` target (`Makefile.support.tests.mk`): `audit=`, `supplier=` and `test=` are all mandatory (no default `run` context, each missing one is a `cawk error:` and exit 1), the compiled `.gawk` is removed and rebuilt from its source (kept without source), the compiled exceptions are rebuilt from their `.m4` and applied (covered errors counted, invalid regex = `cawk error:`), then the test is run on every conf of `confs/run_<audit>/confs.<supplier>/` found by `find -type f -o -type l -exec ... {} +` (fixtures: one regular file and one symbolic link); a test exiting non-zero is a `cawk error:` and exit 1, never a `done` line; an empty conf directory is a `cawk warning:`, exit 0, nothing run. `check_test_repo` and `check_test_run` (same recipe in the contexts `repo` and `run`) take only `supplier=` and `test=` (the target sets the context, an `audit=` is ignored) and read `tests/<context>/`; their happy path only reads `confs/repo` and `confs/run`.

- **Run alone** (from the cawk root): `sh validate/check_test_target/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit `zz_check_test_target` with 2 confs and 1 test (removed at the end by `delete_audit`); the compiled `tests/run/tests.cisco-ios/aaa_user_notset.cisco-ios.gawk` when missing (generated, gitignored)
- **Needs**: `gawk`, `gmake`

Index of the suites: [../README.md](../README.md).
