# validate/badformat

Fixtures of the **badformat** scan (`common/badformat_cawk_conf.gawk`): first-level indentation violations that make block-based tests unreliable. No `run.sh`: the files are read by hand or by a test of the scan.

- `conf_ok`: a configuration the scan accepts (deeper indentation below a column-0 line is allowed).
- `conf_ko`: a configuration the scan reports (an indented orphan line before any column-0 line).

Concept and options (`BADFORMAT=yes\|no`): [../../README.md](../../README.md#badformat-concept). Index of the suites: [../README.md](../README.md).
