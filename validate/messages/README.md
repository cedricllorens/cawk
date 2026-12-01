# validate/messages

Non-regression of the messages: the `cawk error: <message> ----` format in every source, no internal placeholder, early `audit=` validation (`check_audit`), help sections, unknown target message, POSIX only (`#!/bin/sh` in every `.sh`).

- **Run alone** (from the cawk root): `sh validate/messages/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: nothing (an unknown audit name is used, never created)
- **Needs**: `gmake`, `grep`, `find`

Index of the suites: [../README.md](../README.md).
