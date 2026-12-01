# validate/integrity

Non-regression of `check_integrity` (first prerequisite of `check_repo` and `check_run`): an obsolete file of `DEPRECATED_FILES` or an old censor rule shows `cawk error:` and the assessment goes on (no exit 1).

- **Run alone** (from the cawk root): `sh validate/integrity/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing: `DEPRECATED_FILES` is overridden with an existing file, nothing is removed
- **Needs**: `gmake`

Index of the suites: [../README.md](../README.md).
