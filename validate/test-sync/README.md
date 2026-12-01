# validate/test-sync

Fixtures of the sync pipeline used by `gmake check` (`support/Makefile.support.check.mk`). No `run.sh`.

- `source/`: one configuration per supplier (`sw1-cisco-ios.cfg`, `rtr1-juniper-junos.cfg`, `fw1-fortinet-fortios.cfg`, `core1-cisco-sdnios.cfg`), a `plain.txt` that no supplier matches, and `source/_backup/` (an excluded path). **Put nothing else in `source/`**: every file there is synchronised by the check.
- `scope.txt`: the device allow-list given to the sync (`scope=`).

Git gives every file the checkout time, so `check` touches `source/` before use (`find -H validate/test-sync/source -type f -exec touch {} \;`): the sync depends on a date order.

Index of the suites: [../README.md](../README.md).
