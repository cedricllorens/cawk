# validate/flow-locks

Non-regression of the **context markers** (`.cawk-lock/run.<context>`, `support/Makefile.support.lock.mk`):

- every flow that writes, reads or removes the files of a context is refused while another target holds it (sync, collect, tests, exceptions, email, pre/post-audit, archive, censor, `delete_audit`, `check_test*`);
- the cleans are refused while the context (or, for `clean`, `clean_tmp`, `clean_force`, `clean_archive_force`, `clean_logs`, any context) is held, and remove nothing;
- `clean_tmp` empties `tmp/`, `.gitkeep` and `work/` kept;
- `clean_backup` and `restore_refresh` are refused during an exclusive operation, `update_custom_run` while an audit is held;
- the refusal of a flow is written in its `.err`, never in the `.err` of the same flow running;
- a free context: the flows succeed and leave no marker; a prerequisite or a sub-make never removes the marker of its parent;
- `check_run`, `restore_run` and `backup_run` are refused during a `sync_run`, `check_run` during a `delete_audit`;
- `sync_psirt` and `catalog_nist_mappings` work after `gmake clean`.

- **Run alone** (from the cawk root): `sh validate/flow-locks/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a copy of the cawk tree in `mktemp -d` with stub user scripts, removed on exit; nothing of the working tree is touched
- **Needs**: `gmake`, `gawk`, `m4`; the `busybox` case is skipped without `busybox`
