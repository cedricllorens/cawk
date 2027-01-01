# validate/loginauth

Non-regression of the `loginauth` tests: `lineaux_loginauth_set` and `linevty_loginauth_set` of `cisco-ios` and `cisco-xe`, `linevty_loginauth_set` of `cisco-cedge`, `line_loginauth_set` of `cisco-xr`.

A line aux or vty without `login authentication` is accepted only when `aaa new-model` is set, a local `username` has a `secret` or a `password`, and `aaa authentication login default` uses `local` or `local-case` without `none` (the default list applies to every line without a named list). `login local` or an explicit `login authentication` on the line is accepted too.

What it checks:

- one fixture per case in `fixtures/<supplier>/`, the verdict is the file name prefix: `pass_*` (group + local, local only, local-case, `login local` on the line, explicit `login authentication`) or `error_*` (no `aaa new-model`, `username` without secret, no `username`, `none` in the list, `group tacacs+` only, group names holding `local` or `line`, method `line`, no default list);
- every result row of every test is the expected verdict, and every fixture has a result for every test of its supplier (`cisco-cedge` has no line aux test; `cisco-xr` has one `line` test, no `aaa new-model`, a `username` block holding its ` secret` on an indented line, and its fixtures put the `line` blocks before `aaa` and `username`, the order of an IOS XR configuration).

- **Run alone** (from the cawk root): `sh validate/loginauth/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a `mktemp -d` directory for the csv (removed on exit), the compiled tests of the three suppliers when missing (generated, gitignored); the fixtures hold fake secrets only
- **Needs**: `gawk`, `gmake`, `find`, `grep`, `sort`

Index of the suites: [../README.md](../README.md).
