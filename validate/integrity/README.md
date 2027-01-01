# validate/integrity

Non-regression of `check_integrity` (first prerequisite of `check_repo` and `check_run`): an obsolete file of `DEPRECATED_FILES`, an old censor rule or a `special_common.gawk.template` without a function called by `common/common.gawk.template` shows `cawk error:` and the assessment goes on (no exit 1).

- **Run alone** (from the cawk root): `sh validate/integrity/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing: `DEPRECATED_FILES` is overridden with an existing file, nothing is removed, the special_common cases work on a temporary `DATABASE_PATH`
- **Needs**: `gmake`

Index of the suites: [../README.md](../README.md).
