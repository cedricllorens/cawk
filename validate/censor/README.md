# validate/censor

Non-regression of `censor_regex.m4`: every line of `cases.tsv` (rule level, expectation, secret, line) is censored (the secret disappears) or left intact (benign line) at both `CENSOR_LEVEL`.

It also checks the output modes of `common/censor.gawk` (`CENSOR_OUT_DIR`, `CENSOR_OUT_FILE`, the standard output, `CENSOR_HEADER`, `CENSOR_MODE=check`) and `gmake censor_stdout in=<file|dir>`: a file, a directory (its first-level files and symbolic links in `LC_ALL=C` order, a subdirectory skipped, one `cawk censor_stdout <file> ----` header per file on the standard error), an empty directory and a missing path rejected with a `cawk error:`.

- **Run alone** (from the cawk root): `sh validate/censor/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: temporary files only (`mktemp -d`, removed on exit)
- **Needs**: the compiled `common/censor.gawk` (`gmake tests_target_common`), `m4`, `gawk`, `gmake`, GNU `find`/`sort`/`xargs`

Index of the suites: [../README.md](../README.md).
