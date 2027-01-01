# validate/exceptions-guard

Non-regression of the exceptions filter of `check_run` (`cawk_chk_exceptions_split` of `support/Makefile.support.check.scope.mk`): an exceptions file that is missing, or that holds an invalid regular expression, stops the assessment with a `cawk error:` and exit 1 (it used to drop every result of the supplier silently, with exit 0), an empty file filters nothing (the usual case), a valid one moves the matching errors to the exceptions csv. Every case is run with the `grep` of the machine and with the busybox `grep` (`EGREP="busybox grep -E"`, the Alpine one).

- **Run alone** (from the cawk root): `sh validate/exceptions-guard/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit `zz_excguard`, deleted on exit, and a `mktemp -d` directory
- **Needs**: POSIX tools, `gmake`, `gawk`, `m4`; `busybox` is optional (explicit `skipped` message when missing)
- **Duration**: about one minute (one `check_run audit= supplier=cisco-ios` per case)

Index of the suites: [../README.md](../README.md).
