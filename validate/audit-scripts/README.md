# validate/audit-scripts

Non-regression of the pre-audit and post-audit user scripts (`preaudit_run`, `postaudit_run`, `*_run_audit`, `database_preaudit_*`, `database_postaudit_*`, one set of macros for both in `support/Makefile.support.mk`): `audit=` mandatory and known (`check_audit`), database missing (`cawk error:`), audit not in the database (`cawk warning:`, script not run, no log, no failure, with or without script; trailing space accepted), missing script, script OK (audit name passed, stdout shown, stderr in `logs/run_<audit>/<pre|post>audit.<audit>.err`), script failing, `*_run_audit` over every audit of `db_preaudit.txt` / `db_postaudit.txt` (missing database, stop at the first failure), entries added by `create_audit` and removed by `delete_audit`, add twice refused, update/del of an unknown audit failing, no `clean` prerequisite (the compiled tests of the audits are kept).

- **Run alone** (from the cawk root): `sh validate/audit-scripts/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit `zz_auditscripts` (entries in `db_preaudit.txt` and `db_postaudit.txt`), deleted on exit, and a `mktemp -d` directory used as `DATABASE_PATH` for the test scripts: the user scripts `database/scripts/database_*audit.script.sh` are never run nor changed
- **Needs**: POSIX tools

Index of the suites: [../README.md](../README.md).
