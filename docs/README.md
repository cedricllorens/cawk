<p align="left"><img src="logo/logo-cawk.svg" width="200" alt="cawk"></p>

# cawk documentation index

One page to find the right document. cawk checks network configurations against a collection of tests (gawk programs compiled from templates) and can censor the secrets of a configuration. It relies only on `gawk`, `gmake` and `m4`.

## I want to...

| I want to... | Read |
|---|---|
| try cawk in 6 commands | [QUICK.md](../QUICK.md) |
| make sure the machine has every tool cawk needs | `gmake system` (last line `cawk system result : OK`; a NOK prints a `cawk error:`), [CAWK_TROUBLESHOOTING.md](CAWK_TROUBLESHOOTING.md) |
| understand the whole flow (collect, sync, run, read, share) step by step | [README.md](../README.md#cawk-workflow) |
| understand a word (conf, supplier, audit, scope, PSIRT, deadbeef...) | [CAWK_GLOSSARY.md](CAWK_GLOSSARY.md) |
| fix a `cawk error:` or an empty report | [CAWK_TROUBLESHOOTING.md](CAWK_TROUBLESHOOTING.md) |
| know why a conf lands in a supplier (or stays unknown) | `gmake detect_conf in=<conf>`, [CAWK_TROUBLESHOOTING.md](CAWK_TROUBLESHOOTING.md) |
| write a new test for a supplier | [CAWK_WRITING_TESTS.md](CAWK_WRITING_TESTS.md) |
| audit a data center (`arista-eos`, `cisco-nxos`) apart from the operator / ISP and security suppliers | [README.md](../README.md#supported-suppliers) (three domains), `regexos=` in [QUICK.md](../QUICK.md) |
| accept a finding with an exception | [README.md](../README.md#exceptions-database), format in [CAWK_DATABASE_FORMAT.md](CAWK_DATABASE_FORMAT.md) |
| change a global option (`HTML`, `PSIRT_ONLY`, `CENSOR_LEVEL`...) | [CAWK_OPTIONS.md](CAWK_OPTIONS.md), or `gmake help vars` |
| know the format of a database (`db_sync`, `db_collect`, `db_email`, `censor_regex`...) | [CAWK_DATABASE_FORMAT.md](CAWK_DATABASE_FORMAT.md) |
| know what a `%SED_*%` placeholder of a test becomes | [CAWK_SED_PLACEHOLDERS.md](CAWK_SED_PLACEHOLDERS.md) |
| contribute (rules, git workflow, tests, docs) | [CONTRIBUTING.md](../CONTRIBUTING.md), [CAWK_CODE_RULES.md](CAWK_CODE_RULES.md) |
| find the architecture, the commands and the Makefile files | [CLAUDE.md](../CLAUDE.md) (technical reference) |
| know what a non-regression suite checks | `validate/<name>/README.md` |
| see what changed in a release | [ChangeLog.md](../ChangeLog.md) |
| know the machines cawk is developed and tested on | [CAWK_DEV_PLATFORM.md](CAWK_DEV_PLATFORM.md) |

## Always available in the terminal

```sh
gmake help                  # the help sections
gmake help sync             # one section (info main cleanup assessment sync collect tests exceptions checks view email postaudit backup database catalog roles git censor vars locks)
gmake help topic=HTML       # every help line holding a word
gmake status audit=client1  # where an audit stands and the next command
```

## Two directories to never confuse

- `database/` is the **user side**: his data, rules and scripts, saved by `backup_run*` and restored by `restore_run*`, never rewritten by a new cawk version.
- `common/` (with `support/` and `m4/`) is the **cawk system side**: code and reference files shipped with each version, replaced by an update, not to be edited.

## Audit reports of the package

[audits/](audits/) holds the one-off reviews of the Makefile and of the package coherence (dated, kept as a record, not maintained):

- [makefile-audit-corrected.md](audits/makefile-audit-corrected.md): consistency audit of the Makefile (revised, 2026-04-19)
- [makefile-cross-file-audit.md](audits/makefile-cross-file-audit.md): consistency between `Makefile` and `Makefile.support.mk`
- [package-coherence-audit.md](audits/package-coherence-audit.md): coherence of the whole package (2026-04-19)
