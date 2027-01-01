# validate/exclusive

Non-regression of the **exclusive operations** (`backup_run`, `backup_run_audit`, `restore_run`, `restore_run_audit`, `migrate`) of `support/Makefile.support.lock.mk`, through a mini makefile built in `mktemp -d` with `CAWK_LOCK_DIR` pointed at a temporary directory:

- `cawk_excl_begin` writes `.cawk-lock/exclusive` (owner = top gmake), `cawk_excl_end` removes it;
- refused (marker removed again) while a run marker of any context or a db lock of another **living** process exists; markers and locks of a dead pid are ignored; the markers of the same gmake pass;
- a second exclusive operation is refused and leaves the first marker untouched;
- a sub-make of the same gmake (`migrate` -> `restore_run_audit`) passes and only the gmake that wrote the marker removes it;
- while the marker lives: `cawk_lock_acquire`, `cawk_run_begin` (its run marker is removed again), `cawk_run_guard` and `check_not_exclusive` refuse; the owner and a dead owner are not refused.

- **Run alone** (from the cawk root): `sh validate/exclusive/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, in `VALIDATE_PARALLEL`)
- **Creates**: nothing in the repo; runs twice, the second time with `SHELL="busybox sh"` when busybox exists (explicit `skipped` message otherwise)
- **Needs**: `gmake`, POSIX tools

Index of the suites: [../README.md](../README.md).
