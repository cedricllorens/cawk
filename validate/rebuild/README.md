# validate/rebuild

Non-regression of the rebuild of what cawk runs: a compiled test (`.gawk`) older than `support/tests.sed` or `m4/cawk.m4` is rebuilt by the pattern rules (a `.gawk` built from `.gawk.template` and from `.gawk.m4`), `check_test` and `check_confs` compile a changed source before the run (never a stale `.gawk`), a `*.script` is copied again from its `*.script.sh` when the content differs whatever the dates (an identical copy is left untouched, a copy that lost its executable bit is rebuilt), `tests_run` compiles the sources in parallel (`MAKE_J`: the same files with `MAKE_J=1` and `MAKE_J=8`, a broken source removed with one `compile.err` line, `MAKE_J=abc` refused with a `cawk error:`, no `forced in submake` warning under `gmake -j4`, also with `SHELL=busybox sh` when busybox is installed), and `check_run` prints one `cawk warning:` when `database/db_info.txt` or `database/db_exception.txt` is older than a test or exception source of the context (none when both are up to date).

- **Run alone** (from the cawk root): `sh validate/rebuild/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: fixtures in `mktemp -d` (dates set with `touch -d`), a temporary audit `zz_rebuild`, both removed on exit
- **Needs**: `gmake`, `gawk`, `m4`, coreutils (`touch -d`, `date -r`)

Index of the suites: [../README.md](../README.md).
