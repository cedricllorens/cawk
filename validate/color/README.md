# validate/color

Non-regression of the color of the cawk messages: a `cawk error:` in red and a `cawk warning:` in orange on a terminal, never a color code in a file, a pipe or a `$(...)` (no variable: the destination decides), `NO_COLOR` set or `TERM=dumb`: no color. It checks the three emitters (`$(ECHO)` of the recipes through `common/cawk_echo.sh`, the shell functions `cawk_echo` and `cawk_cat` of `common/cawk_color.sh`, the gawk function `cawk_paint` of `common/cawk_color.gawk.template`), the level of the `cawk err summary` / `cawk err file` lines of `common/err_summary.sh` (`cawk_echo_level`: red with an error, orange with warnings only) and scans the recipes and scripts so that no message bypasses them.

- **Run alone** (from the cawk root): `sh validate/color/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a `mktemp -d` directory only, no audit, nothing in the cawk tree
- **Needs**: POSIX tools, `gmake`, `gawk`; `script` (util-linux) for the terminal cases, skipped with a `cawk color skipped ----` message when it is missing (Alpine); the busybox case is skipped without `busybox`

Index of the suites: [../README.md](../README.md).
