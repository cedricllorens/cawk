# validate/recap

Non-regression of the final recap of `check_run` (`VERBOSE=no|yes`, totals against `assessment.all.csv`, tests x confs, `STANDARD_ONLY`, a symbolic link counted as a configuration) and of the `preaudit` / `postaudit` lines of the recap and of `gmake status` (audit registered or not).

- **Run alone** (from the cawk root): `sh validate/recap/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit
- **Needs**: `gmake`, `gawk`, `m4`

Index of the suites: [../README.md](../README.md).
