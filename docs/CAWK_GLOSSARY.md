<p align="left"><img src="logo/logo-cawk.svg" width="200" alt="cawk"></p>

# cawk glossary

Every word of cawk in one page, alphabetical. Index of the docs: [README.md](README.md).

| Word | Meaning |
|---|---|
| **audit** | A named, isolated workspace (`audit=client1`) with its own tests, confs, exceptions, logs and reports (`tests/run_client1`, `confs/run_client1`...). One audit per customer or per network. Created by `create_audit`, removed by `delete_audit FORCE=yes`. |
| **assessment** | One run of the tests on the confs: `repo` (demo, self-test), `run` (default work copy) or `run_<audit>` (named audit). |
| **run marker** | `.cawk-lock/run.<context>` (context = repo, run, run_<audit>): held by the top gmake for a whole assessment (owner = `CAWK_RUN_OWNER`), refuses a second assessment, `delete_audit` and the cleaning of that context; a marker whose owner is dead is ignored. Distinct from the **db lock**, a millisecond critical section around the write of a central database. |
| **badformat** | A conf with first-level indentation violations: the block tests are unreliable on it. Listed in `assessment.all.badformat.csv`, excluded from the final reports with `BADFORMAT=yes`. |
| **censor** | Replacement of the secrets of a conf, log or report by a mask, with the regexes of `censor_regex.m4` (`censor_*` targets, `CENSOR_LEVEL=internal\|external`). The censored files are generated aside (`*.censored`) and never read by an assessment. |
| **check** | `gmake check`: the integrity control of the cawk package itself (compares counters with `checkdiff/checkdiff.old` and runs every suite of `validate/`). Not an audit of your network: that is `check_run`. |
| **checkdiff** | The directory holding the reference counters (`checkdiff.old`, moved only by `check_update`) against which `check` compares its new run (`checkdiff.new`). |
| **collector** | Optional script (`database/collectors/*.collector.sh`: `scp`, `rsync`, `local`) copying the confs of a central system into `confs/collect_<audit>/`. The only place where cawk may touch the network, never called by an assessment. |
| **common/** | The cawk SYSTEM side: libraries, scripts and reference files shipped with each version, replaced by an update, not to be edited. |
| **conf** | The configuration text file of ONE device, named after the device (`r1.cfg`). |
| **CRLF** | A conf saved in windows format (`\r\n`): the end-of-line regexes of the tests no longer match, so these confs are excluded from the reports by default (`CRLF=yes`). |
| **database/** | The USER side: flat files (`db_sync.txt`, `db_collect.txt`, `db_email.txt`, `db_postaudit.txt`...), scripts and rules edited by the user, saved by `backup_run*`, never rewritten by a new version. `db_info.txt` and `censor_regex` are generated, never edited by hand. |
| **data_set** | The evolution of a named audit: one file per date in `database/data_set/run_<audit>/`, written by `check_run audit=` and shown in the html report. |
| **deadbeef** | A stale conf (modification date older than `DEADBEEF_THRESHOLD_DAYS`, default 30). Separated in `assessment.all.deadbeef.csv`, excluded from the scores with `DEADBEEF=yes`. |
| **error_line** | The 3rd column of a finding: the configuration line concerned. It can hold a secret, hence `SECRETSCAN`. |
| **exception** | A documented decision to accept a finding (id, approver, date, reason), written in `exceptions/<context>/exceptions.<supplier>.m4` with `m4_cawk_exception()` and applied when the report is built. |
| **hypercube / rules cube** | The engine (`common/common_hypercube-lib.gawk`) of the `acl_configconsistency_set` tests: finds redundant or inconsistent ACL rules by comparing boxes of addresses, ports, protocols. |
| **inventory** | The list of the devices (and their OS version) used by the sync scope and by the PSIRT tests. |
| **m4** | The GNU macro processor expanding `*.gawk.m4` (block macros), `*.gawk.include.m4` (PSIRT macros), the exceptions and the censor rules. |
| **NIST 800-53** | The control catalog every test is mapped to (`@nist800-53_ref`), used by the coverage reports (`db_nist800-53.txt`, copied from `common/database/`). |
| **PSIRT** | Vendor security advisories. A PSIRT test detects a vulnerable OS version plus the configuration that exposes it. Status `psirt`. Shipped ones are `FAKE` (fake `CVEyyy` ids). `PSIRT_ONLY=yes` runs only these, `STANDARD_ONLY=yes` skips them. |
| **repo / run** | `tests/repo` and `confs/repo` are the shipped reference and demo (source of truth, self-test with `check_repo`); `run` is your editable default copy. |
| **risk level** | `high`, `medium`, `low` for a security item; `info` for an audit item. |
| **scope** | The device allow-list of a sync (`database/sync_scopes/<audit>_inventory_sync_scope.txt`): an empty file or `none` = every file found. |
| **SECRETSCAN** | `yes` (default): the final csv reports are censored (only `error_line` changes, the 6 columns are kept). |
| **status code** | `pass` (ok), `error` (failed), `warning` (ok with a warning), `psirt` (vulnerability). |
| **supplier** | The vendor/OS of a conf (`cisco-ios`, `juniper-junos`, `fortinet-fortios`, `arista-eos`, `cisco-nxos`...), detected by the sync from the conf content. Tests, confs and exceptions are organized per supplier. |
| **domain** | A group of suppliers by use, used by the documentation only (the sync and the tests work per supplier): **data centers** (`arista-eos`, `cisco-nxos`), **operator / ISP** (`cisco-ios`, `cisco-xr`, `cisco-xe`, `cisco-cedge`, `cisco-viptela`, `cisco-sdnios`, `juniper-junos`, `huawei-vrp`, `nokia-sros`, `6wind-linux`, `ekinops-oneos`), **security** (`fortinet-fortios`, `paloalto-panos`, `checkpoint-fwcli`, `packetfilter-fwcli`, `iptables-fwcli`). |
| **sync** | The step (`sync_run audit=`) detecting the supplier of every conf and placing it in `confs/run_<audit>/confs.<supplier>/`, driven by `db_sync.txt`. `arista-eos`, `cisco-nxos`, `huawei-vrp` and `juniper-junos` are detected by two regexes (A and B) that must both be found in the conf, `packetfilter-fwcli` by two rules; `gmake detect_conf in=<conf>` shows the supplier detected and the evidence. |
| **template / `.gawk`** | A test is authored as `*.gawk.template` (or `.m4`, `.include`, `.include.m4`) and compiled to a `.gawk` (generated, ignored by git, never edited). See [CAWK_WRITING_TESTS.md](CAWK_WRITING_TESTS.md). |
| **tmp/** | Temporary files of the assessments, `check` and the completion. The directory stays in the package (`tmp/.gitkeep` versioned), its content is never versioned. |
| **`%SED_*%`** | A placeholder of a test replaced at build time from `support/tests.sed` ([CAWK_SED_PLACEHOLDERS.md](CAWK_SED_PLACEHOLDERS.md)). |
