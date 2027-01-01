# validate/lock

Non-regression of the **db lock** (`support/Makefile.support.lock.mk`, `cawk_lock_acquire` / `cawk_lock_release` / `cawk_lock_guard`), tested through a mini makefile built in `mktemp -d` with `CAWK_LOCK_DIR` pointed at a temporary directory:

- acquire + release cycle: exit 0, the lock file is removed at the end;
- `CAWK_LOCK_WAIT=no` fails at once (`exit 1`) while the lock is held by a living pid;
- `CAWK_LOCK_WAIT=yes` (default) **waits** (one poll every `CAWK_LOCK_POLL` seconds, `cawk wait:` message) and succeeds when the lock frees — never `exit 1`;
- the only `exit 1` while waiting is at `CAWK_LOCK_TIMEOUT` (and `CAWK_LOCK_TIMEOUT=0` never exits 1);
- a lock whose pid is dead is stolen at once;
- `CAWK_LOCK_HELD=db` skips the acquire (no self-deadlock for sub-makes) and the release never removes a foreign lock;
- `cawk_lock_guard` refuses the targets of the context `run` while another gmake holds its marker, passes when this run holds it;
- `check_database` takes the `db` lock **in read**: refused at once (`exit 1`, lock message) while a living pid holds it with `CAWK_LOCK_WAIT=no`, runs under the lock when it is free (its verdict on the shared databases is not tested, suites run in parallel change them).

- **Run alone** (from the cawk root): `sh validate/lock/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing in the repo (a `mktemp -d` and its mini makefile), needs only `gmake` and POSIX tools

Index of the suites: [../README.md](../README.md).
