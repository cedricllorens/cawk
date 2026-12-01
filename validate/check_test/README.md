# validate/check_test

Non-regression of `common/check_test.gawk` (the compliance control behind `gmake tests_check_nok`): one valid test, then one mutation per rule (shebang, common include, unsubstituted placeholder, `@nist800-53_ref` format, `print_err` risk against `@risk_level`).

- **Run alone** (from the cawk root): `sh validate/check_test/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: fixtures in a temporary directory, nothing in the tree
- **Needs**: `gawk`

Index of the suites: [../README.md](../README.md).
