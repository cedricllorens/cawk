# validate/hypercube-ipv6

Non-regression of `common/common_hypercube-lib.gawk` (the rules cube of every `acl_configconsistency_set` test): one case directory per rule pair (identical, disjoint, nested, wildcard; ipv4 and ipv6) holding `rules.gawk` (calls to `cawk_add_hypercube_rules()`) and `expected.txt`.

- **Run alone** (from the cawk root): `sh validate/hypercube-ipv6/run.sh` (`record` rewrites every `expected.txt` from the current cube: review the diff before keeping it)
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: temporary files only
- **Needs**: `gawk`, and `gmake tests_target_common` when `common/common_hypercube-lib.gawk` is not compiled (done by the suite). `rules.gawk` of a case is versioned through the `.gitignore` exception `!validate/hypercube-ipv6/*/rules.gawk`

Index of the suites: [../README.md](../README.md).
