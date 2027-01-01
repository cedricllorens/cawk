# validate/nist-reference

Non-regression of the working copy of the shipped NIST reference (`common/database/db_nist800-53.txt` -> `database/`, rule `$(NIST_REFERENCE)`): every target reading it has it as prerequisite, a missing, modified or older copy is replaced, an up to date copy is left alone.

- **Run alone** (from the cawk root): `sh validate/nist-reference/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing: the database file and its `.orig` are saved and put back (the `.orig` of an older copy is created by the suite and removed)
- **Needs**: `gmake`

Index of the suites: [../README.md](../README.md).
