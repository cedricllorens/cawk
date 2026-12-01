# validate/summary-html

Non-regression of the consistency between `assessment.all.summary.txt` and `.html`: the `number_of_*` counters embedded as `stats`, recs and exceptions summed by status and risk, `checks` = results + exceptions, `psirt_clear`.

- **Run alone** (from the cawk root): `sh validate/summary-html/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit
- **Needs**: `gmake`, `gawk`, `m4`

Index of the suites: [../README.md](../README.md).
