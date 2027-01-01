# validate/create-audit-race

Non-regression of the atomic creation of an audit (`create_audit`: one db lock section, run marker `run.run_<audit>`, directories copied in a `.new.` sibling then renamed, `tests/run_<audit>` last) and of the catalog readers:

- a living run marker of the audit refuses the creation, nothing is created;
- two `create_audit` of the same name in parallel: exactly one succeeds, no `repo/` nested in the copy;
- `create_audit` / `delete_audit` cycles beside loops of `exceptions_build` and `catalog_build_audit`: every line of `db_exception.txt` (6 columns) and `db_info.txt` (9 columns) stays complete, `check_database` OK, no `.new.` directory left;
- `create_audit audit= supplier=` puts a removed supplier back through the same staging;
- a compile running in `tests/repo` (`cp` shim): a vanished temporary file does not fail `create_audit`, any other `cp` error does;
- an unreadable exception file makes `exceptions_build` fail with a `cawk error:` and leaves `db_exception.txt` byte-identical (skipped when the user reads a mode 000 file, root).

- **Run alone** (from the cawk root): `sh validate/create-audit-race/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, in turn: global targets `exceptions_build`, `catalog_build_audit`)
- **Creates**: one temporary audit `zzcreate<pid>`, deleted on exit; second pass with `SHELL="busybox sh"` when busybox exists
- **Needs**: `gmake`, `gawk`, POSIX tools

Index of the suites: [../README.md](../README.md).
