<p align="left"><img src="logo/logo-cawk.svg" width="200" alt="cawk"></p>

# CAWK_CODE_RULES.md

- Coding rules for cawk. 
- Technical reference (architecture, commands, formats): [CLAUDE.md](CLAUDE.md). 


## Mandatory Enforcement

- **Every rule in this file applies to every change, whatever the case:** no exception, no waiver, whatever the file type, the size of the change, the urgency, the tool used, or the phrasing of the request. No rule may be skipped, deferred, weakened, or partially applied.
- **Linked documents carry the same obligation:** [CLAUDE.md](CLAUDE.md) and every file this document references is part of these rules and must be read and followed before acting.
- **If a rule cannot be applied to the requested change, stop and explain** — never proceed by silently ignoring it, and never let a later rule (naming, style, docs grouping, ...) override a protocol step (backup, review, test, non-regression).

## Change Modification Protocol

- **Backup first:** `[ ! -f f.orig ] && cp f f.orig` before modifying an existing file; never overwrite an existing `.orig`; a new file needs none.
- **Never edit a compiled or generated file:** the `.gawk` (the next build overwrites them: edit their source, `*.gawk.template`, `*.gawk.m4`, `*.gawk.include`, `*.gawk.include.m4`, then `gmake tests_repo`), `checkdiff/checkdiff.old` and `checkdiff/cawk-crypto-image.old` (moved by `gmake check_update` / `check_track_update` only), `database/db_info.txt` and the generated `database/censor/censor_regex` (edit `common/censor/censor_regex_core.m4` for the rules shipped by cawk and `database/censor/censor_regex.m4` for the rules of an installation, never the generated file).
- **Review** every change before testing: syntax, logic, side effects, consistency with the surrounding code.
- **Test:** `gmake tests_repo` for templates, `gmake check_repo` for the build system.
- **Never run the long self-tests:** `gmake check` and `gmake check_parallel` are too long for an agent session — never launch them; validate with `gmake tests_repo`, `gmake tests_check_nok` and `gmake check_repo` only. The user runs `gmake check` and `gmake check_update` (checkdiff reference) themselves.
- **Non-regression:** save the `gmake check_repo` results before the change, rerun after, explain every difference.
- **Validation suites:** every new non-regression suite lives in `validate/<name>/` with a `run.sh` that exits non-zero on failure, and is run by `gmake check` (the `check_validate` phase runs every `validate/*/run.sh`); document the suite in the CLAUDE.md `validate/` layout, give it a `README.md` (what it checks, run alone, creates, needs) and a line in `validate/README.md`, and explain the `gmake check` checkdiff difference before `gmake check_update` accepts the new reference.
- **`ARG_MAX`:** for any Makefile or `support/*.mk` recipe change, the longest line of `gmake -n <target>` must stay under 131072 bytes.
- **Per-audit data:** every new module storing data per named audit uses a directory `<module>/run_<audit>/` (like `confs/run_<audit>`, `reports/run_<audit>`), never a flat file `<module>_<audit>.txt`; the history is one file per date, the date in the name (`<module>_<audit>_YYYY-MM-DD.txt`); `create_audit` creates the directory, `delete_audit` removes it (`rm -r`), `backup_run audit=` includes it, `check_database` checks it, and `status`, `validate/` and the docs follow.
- **Deprecated:** every release that moves, renames or removes a file adds its `old:new` pair to `DEPRECATED_FILES` (and every removed test function its name to `DEPRECATED_FUNCTIONS`) in `support/Makefile.support.vars.mk`, so `check_deprecated_*` reports the leftover (an old backup restore can put it back); `check_integrity` (first prerequisite of `check_repo` and `check_run`) shows a `cawk error:` on an obsolete file without exit 1 (`INTEGRITY_FATAL`); the action on a detection is always to remove the pointed element (the old file, the calls to the obsolete function), never to keep both.
- **Docs index:** every new document of `docs/` gets a line in `docs/README.md` ("I want to..." table), a new word of cawk a line in `docs/CAWK_GLOSSARY.md`, a new frequent `cawk error:` a line in `docs/CAWK_TROUBLESHOOTING.md`.
- **Docs:** always `ChangeLog.md`; `CLAUDE.md` when the technical reference changes (architecture, command, format); `README.md` when a command, option or supplier changes.

## Code Quality

- **Robust:** every code path must fail loudly with an explicit `cawk error:` message instead of producing a wrong result; check the exit status and the output of the commands used (`gmake`, `gawk`, `m4`, `sh`), never rely on an implicit default, an unchecked failure or a partial result.
- **Performant:** keep the execution cost of the change minimal (no useless pass on the configurations, no repeated load of a file or a database in a loop, prefer one `gawk` process over one per line); the `check` duration must not grow for no benefit.
- **Follow the existing tests:** any new or changed test must follow the format and the logic of the existing tests (`.gawk.template` pipeline, `@field` declarations, message wording, verdicts, supplier conventions); never introduce a parallel style or a new output format.
- **Cumulated syntaxes per OS version:** when an OS version changes a syntax, the test accepts the old **and** the new one (alternation or several patterns), never one instead of the other; every supported syntax family has a conf in `confs/repo/confs.<supplier>/` listed in `validate/sync-detect/expected.txt`, the `@description` states the versions covered, and a change comes with one `pass` case and one `error` case and a `gmake check_repo supplier=<supplier>` compared before and after; when the vendor documentation is ambiguous on a syntax, keep the test as is and say so in the `@description`.
- **Searching configurations:** every `find` on configurations (`confs/*`, `CONFIGURATION_*_PATH`) selects regular files **and** symbolic links, `\( -type f -o -type l \)`, never `-type f` alone and never `! -type d` (the sync links the configurations, and special files must not reach `gawk`); Makefile recipes use `$(FIND_CONF_SELECT)` (defined in `support/Makefile.support.vars.mk`), `.sh` scripts write the expression in full. When the target of the link is wanted (`touch`, `-newer`), use `find -L ... -type f` and say why in a comment; `validate/vars` checks the variable and scans the Makefiles.
- **Deterministic:** `checkdiff/checkdiff.new` holds counters only (line, byte or entry counts on stable content); a date, a hash, a host path or a locale-dependent value in it makes `check` NOK on the next day, host or locale — sort or hash compared content with `LC_ALL=C`.
- **`check` recipe invariants:** every phase added to the `check` recipe appends exactly one counter line to `checkdiff/checkdiff.new` (the `check_track` trace self-test fails otherwise), and every change must keep both the sequential run and `MAKE_PARALLEL=yes` OK.

## Validation, `.gitignore` and CI Coherence

`gmake check` and `gmake check_parallel` run on a GitHub runner (`cicd/test.yml`: fresh `actions/checkout`, ubuntu, only `gawk make m4 coreutils diffutils grep sed` installed, no `~/.ssh`, no tty, UTC). Whatever exists only on the developer machine passes locally and fails there: the rules below close the known causes.

- **Golden rule: what GitHub receives must be enough to run `gmake check`, `gmake check_parallel` and every `validate/*/run.sh`, with nothing else.** Every file they read (including `validate/*` scripts and fixtures, the scripts run directly such as `checkdiff/track/scripts/trace_shell.sh`) is tracked and not ignored by `.gitignore`; every file they need and that is generated is built by the recipe or the suite itself (`gmake tests_common`, `gmake common/<file>.gawk`, `mkdir -p`, `mktemp -d`); every program they call is on the runner or tested with `command -v`. Both `check` and `check_parallel` are steps of the workflow, always run as plain `gmake check` and `gmake check_parallel` (never with `FORCE=yes`: they do not need it, in the workflows, the docs, the help and the examples), and `.github/workflows/test.yml` and `cicd/test.yml` stay identical. Any change to `validate/`, `.gitignore`, `.gitattributes`, `Makefile`, `support/`, `common/` or `cicd/` is not delivered before this rule is checked with the rules below.

- **The runner only sees what git versions:** every file a `check` phase or a `validate/*/run.sh` reads (script, fixture, expected result, rule file, reference) must be tracked, or created by the suite itself in a temporary directory. A new file is not finished until `git check-ignore -v <file>` prints nothing and `git status` lists it (the user adds it, Claude Code never runs `git add`).
- **`.gitignore` never hides a needed file:** a pattern broader than one file (`*.gawk`, `*.orig`, `zzz.*`, `roles/`, `database/data_set/`, `confs/collect_*/`, `checkdiff/track/trace/`) is checked against `validate/` and every fixture directory when it is added or widened; a fixture matching one gets an explicit `!` exception (like `!validate/hypercube-ipv6/*/rules.gawk`) in the same change. Ignored paths are never read by `check`, `check_*` or a suite.
- **Mirror the runner before a release:** a change to `validate/`, `.gitignore`, `Makefile`, `support/` or `cicd/` is run once on exactly the files git would commit, outside the working tree: `d=$(mktemp -d) && git ls-files -z --cached --others --exclude-standard | xargs -0 tar cf - | tar xf - -C "$d" && (cd "$d" && gmake check && gmake check_parallel)`, run by the user (the agent never launches the long self-tests); a failure there that does not occur in the working tree is a missing, ignored or untracked file.
- **Dates are not versioned:** `git checkout` gives every file the checkout time in arbitrary order, so no result may depend on the modification time of a versioned file. Every versioned file whose date order matters (confs, `validate/test-sync/source`, shipped reference, anything compared with `-newer` or rebuilt by a `make` rule) is touched by the `check` recipe before use, and a suite needing a date order sets it itself (`touch -d`/`-t`, never `sleep`). A new fixture of this kind adds its `touch` to `check` (`support/Makefile.support.check.mk`) in the same change.
- **Programs available on the runner only:** `check`, the `support/*.sh` and the suites use POSIX tools plus `gawk`, `gmake`, `m4`, GNU coreutils, `diffutils`, `grep`, `sed`, `find`, `tar`. Any other program (`bash`, `rsync`, `scp`, `python`, `jq`, `gh`, `curl`...) is either replaced by a shim written in the suite, or tested with `command -v` and the suite skips with an explicit `cawk ... skipped ----` message (like `validate/completion` without bash), or is added to the `apt-get install` line of `cicd/test.yml` (and `cicd/release.yml` if it runs there) and to the requirements of `README.md` in the same change. List the programs a new script calls before delivering it.
- **Git does not keep what is empty or implicit:** an empty directory needs a `.gitkeep` (or a `mkdir -p` in the recipe or suite), a script run directly (`common/*.script`, `database/*.sh`) needs the executable bit committed (`git ls-files -s` shows `100755`) or is run with `sh <file>`, and text fixtures keep their line endings through `.gitattributes` (CRLF fixtures like `validate/crlf` are declared there).
- **`tmp/` stays in the distribution:** the directory `tmp/` is part of the package (versioned through `tmp/.gitkeep`, `.gitignore` keeps `tmp/*` ignored with the exception `!tmp/.gitkeep`) because the assessments, `check`, the completion and the suites write their temporary files there; never delete the directory or `tmp/.gitkeep`, never add it to `.gitignore` as a whole directory (`tmp/`), never version its content (generated, removed by the recipes), and never make a recipe or a suite depend on a file already present in it (create with `mkdir -p tmp`).
- **No dependence on the machine:** a suite does not read `$HOME`, `~/.ssh`, the user name, the host name, the time zone, the locale, the current date or the network; it works in `mktemp -d` and in a temporary audit that it deletes on exit, and compares sorted content with `LC_ALL=C`.

## Package Safety

- **User data versus cawk system code:** `database/` is the user side and `common/` (with `support/` and `m4/`) is the cawk system side, to be stated in every doc that describes either directory. `database/` (and `confs/`, `logs/`, `reports/`, `exceptions/`, `tests/run*`) is user data, saved by `backup_run*` and written back, possibly from an older version, by `restore_run*`; cawk system code (every script cawk runs by itself: `data_set.script.sh`, `check_database.script.sh`, collectors excepted) lives in `common/` or `support/`, never in `database/`, so a restore can never replace it with an older copy. Only the scripts a user edits or provides (`database/scripts/database_sync*.script.sh`, `database/scripts/database_postaudit.script.sh`, `database/collectors/*.collector.sh`) stay in `database/`. A new script goes in `common/` unless the user is meant to edit it.

- **Parallel audits:** an assessment (`check_repo`, `check_run`) only reads the central databases and writes only inside its own context (`tests/`, `confs/`, `reports/`, `logs/`, `exceptions/` of `run_<audit>`, files of `tmp/` named by its tag); a shared file is never rebuilt in place (temporary file of the same directory, then `mv -f`, under one `db` lock section on one recipe line: `cawk_db_refresh`), a stale lock is taken with `cawk_lock_steal`, a context being assessed carries a run marker, and a clean of `tmp/` is scoped to its context (`clean_tmp_repo`, `clean_tmp_run`, `clean_tmp_audit`), never global; every change to this area is validated by `AUDITS_10=yes sh validate/audits-10/run.sh` and `sh validate/lock/run.sh`.
- **Destructive targets require `FORCE=yes`:** any new target that removes, overwrites or rewrites user data (`clean_*`, `restore_*`, `git*` except `gitcheck*`, `clean_track`) must be gated on `FORCE=yes` and say so in its error message.
- **Shipped reference copied into `database/`:** a reference file shipped by cawk and read from `database/` (`db_nist800-53.txt`) lives in `common/database/` and is copied to `database/` by a `make` rule when the copy is missing or older (`cp -p`, `.orig` kept once); it is the only automatic overwrite of a `database/` file allowed without `FORCE=yes`, `clean` never touches the shipped file, and the rule is a prerequisite of `check_integrity`. Every target that reads or validates the copy (`catalog_build*`, `check_database`, `nist_coverage_*`, and any new one) must also list it as its own prerequisite, never rely on `check_integrity` having run first (a target run alone, or sibling prerequisites under `-j`, would read a missing or older copy); `validate/nist-reference` checks it.
- **Censor rules:** `database/censor/censor_regex.m4` must include `censor_regex_core.m4`; `check_censor_core` (in `check_integrity` and first control of every `censor_*` target) replaces a file without include by the template `common/censor/censor_regex.m4` after saving it once as `.orig`, and reports a `cawk error:` (in `check_integrity` and the `censor_*` targets, no exit 1 unless `INTEGRITY_FATAL=yes`) while a `.orig` without include exists, until the user re-adds their rules and destroys it.
- **No network in the self-tests:** nothing in `check`, `check_*`, `check_repo` or `check_parallel` may reach the network; the optional collectors (`database/collectors/*.collector.sh`) are the only external scripts and are never called from an assessment.
- **Secrets never enter the repository:** raw configurations (`confs/collect_*`, gitignored), execution logs and reports may hold secrets — censor them (`censor_*`) before sharing, never version them; demo and test configurations hold only fake secrets.
- **PSIRT fixtures never match a real configuration:** the psirt tests and their OS inventory entries carry the `FAKE` marker and `CVEyyy` fake CVE ids so they can never hit a production device configuration.

## Code Style & Consistency

- **English only** (code, comments, docs, commits); domain terms are allowed in identifiers (`vendor_regex`, `conf_name`).
- **Comments:** only for non-obvious logic (constraint, workaround, invariant); explain why, not what.
- **Messages:** user-facing output follows `cawk <message> ----`, failures are `cawk error: <message> ----` (always with the colon, no internal placeholder such as `AUDIT_NAME`, the action to run when there is one) and exit 1; an `audit=` target whose chain is heavy has `check_audit` as first prerequisite; a help line goes in its `help_<section>` target of `support/Makefile.support.help.mk`.
- **Variables:** every global variable (path, option, list, helper, `?=` default) is defined in `support/Makefile.support.vars.mk` and nowhere else (no assignment in `Makefile` or another `support/Makefile.support.*.mk`, only `define` macros and rules there), in its section, with a comment saying what it is for; a new variable is also explained in `help_vars` (`gmake help vars`) and, when it is an option, in `docs/CAWK_OPTIONS.md` (`validate/vars` fails otherwise).
- **Shell scripts:** `#!/bin/sh` only (POSIX, no bashism), run from the cawk root directory, fail explicitly (`cawk error: ... ----`, exit 1) on a missing file or a failed command instead of continuing. Concretely: no `BASH_SOURCE` (use `$0`), no `local`, no process substitution `>(...)` (pipe a `main` function to `tee` instead), no `[[ ... ]]`, no arrays, no `$'...'`; `validate/messages/run.sh` fails on any `.sh` whose first line is not `#!/bin/sh`. The only bash file allowed is `support/cawk-completion.bash`, sourced by bash on purpose. Makefile recipes run with the gmake default shell (`/bin/sh`): same POSIX rule applies to them.

### M4 block macros (`m4_cawk_parse_block()`)

- **Nested lines:** one combined regex for the indented (level 1) lines, with one inline `if` per pattern; separate level-1 patterns break `bl_level` and block-end detection.
- **Excluded blocks:** put the exclusion once, in the begin hook that opens the block (`/^interface .*$/ && !/[Ll]oopback/`, `/%SED_BK_JUNI%[^ ]+ {/ && !/inactive/`), not in every nested hook.

Example (`v1`, `v2`: block flags; `p1`, `p2`: nested patterns):

```awk
`/^interface .*$/',` interface = $0; v1 = 0; v2 = 0; ',
`/^!$/',            ` if (v1 == 1 && v2 == 0) { print_err(...); pass = 0; } ',
`/^ (p1|p2)/',      ` if ($0 ~ /^ p1/) v1 = 1;  if ($0 ~ /^ p2/) v2 = 1; ',
```

### `acl_configconsistency_set.<supplier>` golden rule

- **In these tests only,** call `cawk_add_hypercube_rules()` directly where a rule is emitted; never inside a wrapper (`pf_add_rule()`, `cisco_add_rule()`...): the wrapper repeats its 14+ arguments, and a mismatch between the two lists gives wrong `inconsistent`/`redundant` verdicts without any AWK error.

### `*_notset` vs `*_set` golden rule

- **`notset` fires only on an explicit insecure statement:** the test prints `error` when the dangerous line is present in the configuration (`feature telnet`, `ipv6 redirects`, `snmp-server user ... v3` without `auth`) and `pass` when it is absent — never an error for a missing safe line of an optional feature, a device that does not use the feature must pass.
- **`set` is reserved for global obligations** (`hostname`, `banner`, `logging server`...): there the absence of the safe statement is itself the finding. Never use `set` for an optional feature (`copp`, `ssh ciphers`, management ACLs...): cover it with `notset` tests that catch the explicit insecure instances.

## Documentation Requirements

- **ChangeLog.md:** group by technical area (`Makefile`, `Tests`, `Database`, `Supplier`, `Docs`, `CI/CD`, `Build`), never by change type (`Fixed`, `Added`, `Changed`); one line per bullet `<Fix|Add|Rename> <what> <where>`, no rationale, snippet or sub-bullet.
- **External hardening references (Internet research):** when searching for missing tests for a supplier, start from the curated list [decalage2/awesome-security-hardening](https://github.com/decalage2/awesome-security-hardening) (section *Network Devices → Switches / Routers*: NSA guides, DISA Layer 2 Switch SRG, CIS Benchmarks) and cross-check with the vendor hardening guides (Cisco NX-OS Software Hardening Guide, Arista EOS Hardening Guide) and the current CIS benchmark of the supplier (e.g. CIS Arista EOS Benchmark v1.0.0, CIS Cisco NX-OS Benchmark).

## Git Workflow Details

- **Claude Code never changes the git state** (no commit, push, branch creation/switch, `git add`, `git reset`); the user runs those. It may run `git status` and `git diff`.
- **No `.orig` in a release:** `gitcommit` runs `clean_orig` before `git add .`, `gitpush` and `gitpushbranch` refuse while a `.orig` file exists or is tracked, and `*.orig` is in `.gitignore`.
