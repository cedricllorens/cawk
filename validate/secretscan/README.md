# validate/secretscan

Non-regression of `SECRETSCAN=yes`: the csv format is kept (6 columns, same number of lines, only `error_line` changed) at both `CENSOR_LEVEL`, unit cases of `CENSOR_CSV=yes` (`;`, CRLF, last line without newline, fewer than 6 columns rejected), summary counters unchanged.

- **Run alone** (from the cawk root): `sh validate/secretscan/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit
- **Needs**: `gmake`, `gawk`, `m4`

Index of the suites: [../README.md](../README.md).
