# validate/compile-fail

Non-regression of the compile rules of `support/Makefile.support.mk` (`%.gawk` from `.gawk.template`, `.gawk.m4` and `.gawk.include.m4`): a source that no longer compiles (empty file, m4 error, gawk syntax error, function called but never defined, partial `sed` output) shows `cawk error: ...`, writes **one** line in the `compile.err` of the staging directory of its context (also at the second run), **removes** the target (never a stale test) and exits 0 so the procedure goes on; a fixed source builds again. The same suite checks the other compile rules: `%.script` (`script.err`, nothing in `compile.err`), `checkdiff/scripts/%` (`checkdiff.err`) and the censor rule `%: %.m4`, the only one that stops (exit status not 0, `censor.err`, summary printed). Every case runs for the contexts `repo`, `run` and `run_<audit>`.

- **Run alone** (from the cawk root): `sh validate/compile-fail/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a `mktemp -d` directory only (sources and `.gawk` of the cases), and removes the `compile.err`, `script.err` and `censor.err` it provokes in `logs/phase_err_<context>/`; the permission cases (`script`, `checkdiff`) are skipped for root and the partial `sed` case does not apply to busybox sh (applet, no PATH shim)
- **Needs**: POSIX tools, `gmake`, `m4`, `gawk` (`strftime` is not used, the old date is set with `touch -t`); also run with `SHELL=busybox sh` as make shell when `busybox` is installed (explicit `skipped` message otherwise)

Index of the suites: [../README.md](../README.md).
