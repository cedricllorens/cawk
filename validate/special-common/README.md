# validate/special-common

Non-regression of the working copy of the special functions of the user (`database/common/special_common.gawk.template`, rule `$(SPECIAL_COMMON)`, shipped reference `common/database/common/special_common.gawk.template`): a missing file is created, an older one is saved once as `.orig` then replaced with a `cawk warning:`, nothing is overwritten while the `.orig` exists, a previous shipped version is saved as `.orig` like any other different file, a copy with the same content and an older date is refreshed silently, a newer one is never touched; exit 0 in every case; and `restore_refresh` (run at the end of `restore_run` and `restore_run_audit`): the NIST reference, the special functions, the include of the censor core and `censor_regex` are updated at once from an old tree rebuilt in a temporary `DATABASE_PATH`, the real `censor_regex` untouched.

- **Run alone** (from the cawk root): `sh validate/special-common/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing in the tree: `DATABASE_PATH` is a temporary directory (`mktemp -d`), the staged warnings of `logs/phase_err_run/integrity.err` are removed on exit
- **Needs**: `gmake`, `gawk`; the cases with `SHELL="busybox sh"` are skipped when busybox is missing
- **Fixture**: `special_common.previous.gawk.template`, a previous shipped version (saved as `.orig` and replaced, with a warning, like any other different file)

Index of the suites: [../README.md](../README.md).
