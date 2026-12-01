# validate/psirt

Non-regression of the psirt engine (`common/test_generic_psirt.gawk.template`). One directory per case: `rule.include` (the USER section of a psirt test), `inventory.txt` (optional), the `c_*` and `x_*` configurations given to the engine and `expected.txt`.

- **Run alone** (from the cawk root): `sh validate/psirt/run.sh` (`record` rewrites every `expected.txt` from the current engine: review the diff before keeping it)
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: temporary files only
- **Needs**: `gawk`. The cases carry the `FAKE` marker and `CVEyyy` ids so they never match a real configuration

Index of the suites: [../README.md](../README.md).
