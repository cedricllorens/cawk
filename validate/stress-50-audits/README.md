# validate/stress-50-audits

**Stress test P7** of the parallel audits: 50 audits (`zzs01..zzs50`, supplier `cisco-ios`) created sequentially, then **50 `gmake check_run audit=...` launched in parallel**.

With `STRESS_REBUILD=yes` (default) every compiled file is made out of date first, so the `m4` / `censor_regex` pattern rules and the db lock critical sections all re-run inside the 50 parallel audits (the maximal race window).

Expected: 50/50 exit 0, no `cawk error` in any log, every final csv with the same line count, the `cawk check_run done ----` recap in every log, and `database/db_*.txt` unchanged (sha256 before/after).

- **Run alone** (from the cawk root): `STRESS=yes sh validate/stress-50-audits/run.sh` (`STRESS_REBUILD=no` skips the forced rebuild window) — long (50 assessments); without `STRESS=yes` the suite skips itself, so `gmake check_validate` does not run it by default
- **Creates**: 50 temporary audits, deleted on exit (trap)
- **Needs**: `gmake`, `gawk`, `m4`, `sha256sum`

Index of the suites: [../README.md](../README.md).
