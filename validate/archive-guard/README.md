# validate/archive-guard

Non-regression of the archive protection: the age rule of `clean_archive_*` (>= 30 days without `FORCE=yes`), `ALL_ARCHIVE=yes FORCE=yes`, `clean_archive_force` requiring `FORCE=yes`, and `check_archive_guard` refusing `gmake check` over existing archives of `reports/run*`, and the warning of `gmake check` when named audits exist.

- **Run alone** (from the cawk root): `sh validate/archive-guard/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary audit, deleted on exit; no real assessment
- **Needs**: POSIX tools, `gmake`

Index of the suites: [../README.md](../README.md).
