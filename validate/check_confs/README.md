# validate/check_confs

Non-regression of the `check_confs` target (`Makefile.support.tests.mk`): the standard tests of `tests/repo` (default), `tests/run` (`tests=run`) or `tests/run_<audit>` (`audit=`) on confs taken anywhere, given by `confs=` (mandatory, no default: absent, empty or blank is a `cawk error:` and exit 1).

What it checks:

- `confs=` as a file, a directory (recursive, symbolic links included) or a regex starting with an existing directory (the search base, a `.` of a directory name taken literally), outside cawk (a `mktemp -d` tree) and inside cawk (`confs/repo`, relative to the cawk root);
- the errors: regex without base, invalid regex, regex matching nothing, nothing left to test, `tests=` other than `run`, `tests=run` with `audit=`, `PSIRT_ONLY=yes`, `out=` in a missing directory, unknown supplier, unknown audit;
- the files set aside with a `cawk warning:`: no supplier detected (README), crlf conf (tested with `CRLF=no`), a `;` in the file name;
- the supplier of each file detected by `sync_cawk_conf.gawk detect_list`, equal to `detect_conf` on every file of `confs/repo`; `supplier=` forcing it;
- `out=`: raw with `SECRETSCAN=no`, censored by default and equal to the SECRETSCAN censoring (`censor.gawk`, `CENSOR_CSV=yes`) of the raw csv;
- the results equal `check_test_repo` test by test (three tests of `cisco-ios`);
- a failing test is a `cawk error:` and exit 1, never a `done` line;
- nothing is left in `tmp/check_confs.*`.

- **Run alone** (from the cawk root): `sh validate/check_confs/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a `mktemp -d` tree of copies of `confs/repo` confs (removed on exit), a temporary audit `zz_check_confs` (removed by `delete_audit`), the compiled tests of `tests/repo/tests.cisco-ios` and `tests/repo/tests.juniper-junos` when missing (generated, gitignored)
- **Needs**: `gawk`, `gmake`, `find`, `xargs`, `sed`, `cmp`

Index of the suites: [../README.md](../README.md).
