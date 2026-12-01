# validate/parallel-audits

Non-regression of the **parallel audits** (Niveau 2): 4 audits (`zzpa1..zzpa4`, supplier `cisco-ios`) are assessed in parallel (`gmake check_run audit=A & ... &`).

1. the 4 audits are created sequentially (the db writes of `create_audit` run under the db lock);
2. a **sequential baseline** run saves the final csv of each audit and the sha256 of `database/db_*.txt`;
3. every compiled file is made out of date (sources touched) — the forced rebuild window, the `m4` / `censor_regex` pattern rules re-run inside the parallel audits;
4. the 4 audits are rerun **in parallel**: each must exit 0, print no `cawk error`, produce a csv **identical to the baseline**, print the `cawk locks :` recap line, and the central databases must be unchanged.

- **Run alone** (from the cawk root): `PARALLEL_AUDITS=yes sh validate/parallel-audits/run.sh` — several minutes of `check_run`; without `PARALLEL_AUDITS=yes` the suite skips itself, so `gmake check_validate` does not run it by default
- **Creates**: 4 temporary audits, deleted on exit (trap)
- **Needs**: `gmake`, `gawk`, `m4`, `sha256sum`

Index of the suites: [../README.md](../README.md).
