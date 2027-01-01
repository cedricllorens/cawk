# validate/backup-restore

Non-regression of the flows `backup` and `restore` (golden rule "errors and warnings in the `.err`", [CAWK_CODE_RULES.md](../../docs/CAWK_CODE_RULES.md)).

- `backup_run audit=`: archive written, `logs/run_<audit>/backup.<audit>.err` empty, `backup_tool.<audit>.err` present, no summary, no tool file left in `tmp/`; an archive directory that cannot be written: one `cawk error:` line, the stderr of `tar` in `backup_tool.<audit>.err`, the summary naming both files, exit 1, plain text
- `backup_run_audit`: the same failure in `logs/backup.all.err` and `logs/backup_tool.all.err`
- `restore_run audit= file=`: `restore.<audit>.err` empty, `done` last, missing file and corrupt archive as one error line, exit 1, the summary, the stderr of `tar` in `restore_tool.<audit>.err`
- an archive bringing back an older `database/db_nist800-53.txt`: the `.orig` warning of `restore_refresh` is in `restore.<audit>.err`, counted in the summary (0 error, 1 warning) and still shown on the screen
- `restore_run_audit`: early errors, missing file and corrupt archive in `logs/restore.all.err`, a minimal archive (one file of `tmp/`) restored with an empty `.err`
- `view_err_run` reads `logs/backup.all.err` and `logs/restore.all.err` and does not count the `*_tool` files
- the cases run with `busybox sh` only when the `tar` found by `busybox sh` is the GNU tar (as on Alpine with the `tar` package); the busybox applet has no `--null`, explicit `skipped` message otherwise

- **Run alone** (from the cawk root): `sh validate/backup-restore/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`), in turn: `backup_run` and `restore_run` run the global `clean`
- **Creates**: a temporary audit (`zzbkrs`), deleted on exit, its archives removed, `database/db_nist800-53.txt` (and its `.orig`) and the `logs/*.all.err` files put back
- **Needs**: `gmake`, `gawk`, `m4`, `tar`, `gzip`; `busybox` is optional; the cases that need an unwritable directory are skipped as root

Index of the suites: [../README.md](../README.md).
