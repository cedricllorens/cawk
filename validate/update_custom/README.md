# validate/update_custom

Non-regression of `update_custom_run` (runs the user script `database/scripts/update_custom.script.sh` after a cawk update): `FORCE=yes` required, no `audit=`, missing script, script OK, script failing, help.

- **Run alone** (from the cawk root): `sh validate/update_custom/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing: an existing user script is saved and put back
- **Needs**: `gmake`; no network, no assessment

Index of the suites: [../README.md](../README.md).
