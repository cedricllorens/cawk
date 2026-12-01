# validate/vars

Non-regression of the variables: every variable is only in `support/Makefile.support.vars.mk` (first include of `Makefile`), explained by `gmake help vars`, every option described in `docs/CAWK_OPTIONS.md`, `FIND_CONF_SELECT` selects files and symbolic links (no `find` on configurations with `-type f` alone).

- **Run alone** (from the cawk root): `sh validate/vars/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing
- **Needs**: `gmake`, `grep`

Index of the suites: [../README.md](../README.md).
