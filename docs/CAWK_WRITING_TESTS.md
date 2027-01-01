<p align="left"><picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/cawk-lockup-dark.png">
  <img src="logo/cawk-lockup-light.png" width="300" alt="cawk">
</picture></p>

# Writing a cawk test

A tutorial from zero to a first test. The reference lists (naming, tags, placeholders) stay in [CLAUDE.md](../CLAUDE.md) and [CAWK_SED_PLACEHOLDERS.md](CAWK_SED_PLACEHOLDERS.md); the rules of work are in [CAWK_CODE_RULES.md](CAWK_CODE_RULES.md).

## 1. What a test is

A test is a small gawk program that reads the configuration files of **one supplier** and prints one line per finding. It checks ONE rule (i.e. "no local user", "no default SNMP community").

You never write the `.gawk` file: it is generated (and ignored by git). You write a **source** and cawk compiles it.

## 2. The compilation pipeline

```
 tests/repo/tests.<supplier>/<name>.gawk.template ──────────────┐
                                                                ├─ sed (support/tests.sed) ──> <name>.gawk
 tests/repo/tests.<supplier>/<name>.gawk.m4 ──── m4 ────────────┘     replaces %SED_*%           │
                                                                                                  │ gawk <test> <confs>
 tests/repo/tests.<supplier>.psirt/<name>.gawk.include[.m4] ── (m4) ─ sed (PSIRT mode)            ▼
                                                                                    conf;test;error_line;line;risk;status
                                                                                                  │
                                                                      reports/<context>/assessment.*.csv, summary, html
```

| Source | Use it when | Compiled by |
|---|---|---|
| `*.gawk.template` | one line (or a few lines) is enough to detect the finding | `sed` |
| `*.gawk.m4` | the finding depends on a **block** (an `interface`, a `policy`...): the m4 macro `m4_cawk_parse_block()` tracks the block level for you | `m4` then `sed` |
| `*.gawk.include` | a PSIRT (vulnerability) test written as plain gawk | `sed` (PSIRT mode) |
| `*.gawk.include.m4` | a PSIRT test written with the `psirt_*` macros of `m4/cawk_psirt.m4` | `m4` then `sed` |

Build: `gmake tests_repo` (or `gmake tests_run audit=client1`). Validate: `gmake tests_check_nok` shows only the `cawk error:` lines of the compliance control (`common/check_test.gawk`).

## 3. Naming

```
<category>_<check>_<status>.<supplier>.gawk.<format>
```

`aaa_user_notset.cisco-ios.gawk.template` = category `aaa`, check `user`, the user must be **not set** (`set` = must be present, `notset` = must be absent), supplier `cisco-ios`. The supplier is the full name (`fortinet-fortios`, never `fortinet`): `check_deprecated_names` reports a truncated one.

The status is only `set` or `notset`, and the check is one concatenated word: `mgmt_sshciphers_set`, never `mgmt_ssh_ciphers_set` nor `snmp_community_notdefault`. A `notset` test prints `error` only when the insecure statement is explicitly present in the configuration and `pass` when it is absent (a device not using the feature passes); a `set` test is only for global obligations (hostname, banner, logging) where the absence is itself the finding (golden rule in [CAWK_CODE_RULES.md](CAWK_CODE_RULES.md)). The data center suppliers (`arista-eos`, `cisco-nxos`) use the categories `aaa`, `global`, `mgmt` (EOS management plane), `feature` (NX-OS `feature` lines), `nxapi`, `snmp`, `ssh`, `linevty`, `ntp` and `int`; their block tests (`int_unusedshutdown_set`, `int_stormcontrol_set`, `mgmt_ssh*`, `linevty_*`) track the block with a state variable reset on the next top-level line. Every new supplier needs one conf that passes and one that fails each test in `confs/repo/confs.<supplier>/`, and its confs listed in `validate/sync-detect/expected.txt`.

## 4. Anatomy of a simple test

File `tests/repo/tests.cisco-ios/aaa_user_notset.cisco-ios.gawk.template`:

```awk
#%SED_GAWK_PATH%                      # shebang: becomes the gawk path of this machine

# @test_name : aaa_user_notset.cisco-ios.gawk       # = the compiled file name, without the source extension
# @supplier : cisco-ios
# @purpose : check if <aaa users> are not set locally
# @description : local users can endanger the security of the system by allowing unauthorized access
# @actions : remove local users or setup exceptions
# @nist800-53_ref : IA-2 | Identification and Authentication | Ensure unique identification ...   # 3 fields, separator |
# @risk_level : high                                # high | medium | low | info, or "high | info" for a multi-aspect test
# @authors : cedric llorens

@include %SED_INCLUDE_PATH%           # common/common.gawk: print_err() and the helper functions

BEGINFILE {                           # runs at the start of EACH configuration file
	pass = 1;                         # nothing found yet
}

/^username / && !/^username %SED_AUTHUSER_CISCO%/ {      # one line = one finding (authorized admin users are skipped)
	print_err("aaa_user_notset.cisco-ios.gawk", $1" "$2" *DELETE*", FNR, "high", "error");
	pass = 0;
	next;                             # next line: do not run the other rules on it
}

ENDFILE {                             # runs at the end of EACH configuration file
	if ( pass ) print_err("aaa_user_notset.cisco-ios.gawk", "aaa forbidden users are not set", 0, "high", "pass");
}
```

The output line is `conf_name;test_name;error_line;line_nb;risk_level;status` (built by `print_err()`). Valid status: `pass`, `error`, `warning`, `psirt`. **A test must print one `pass` line when it finds nothing**: the report counts the devices that pass.

## 5. A block test (`.gawk.m4`)

`tests/repo/tests.cisco-ios/int_cdpenable_notset.cisco-ios.gawk.m4` flags an interface with `cdp enable`. `m4_cawk_parse_block()` takes pairs of (pattern, action):

```
m4_cawk_parse_block(
`/^interface .*$/', ` interface = $0; interfaceno = FNR; cdpenable = 0; ',      level 0: the block begins, reset the flags
`/^!$/',            ` if (cdpenable == 1) { print_err(...); pass = 0; } ',      the block ends, decide and print
`/^ (cdp enable|shutdown)/', ` if ($0 ~ /^ cdp enable/) cdpenable = 1; ',     level 1: ONE combined regex, one inline if per pattern
`', `'
)
```

The two rules that avoid silent wrong results (details in [CAWK_CODE_RULES.md](CAWK_CODE_RULES.md)): one combined regex for the indented lines, and the exclusion of a block (`!/[Ll]oopback/`) written once in the hook that opens it.

## 6. Placeholders `%SED_*%`

Anything that differs per machine or per vendor is a placeholder, replaced by `sed` at build time from `support/tests.sed` (gawk path, include path, block indentation of Juniper or Nokia, authorized admin users...). Never write a path or a vendor pattern in a test. The list: [CAWK_SED_PLACEHOLDERS.md](CAWK_SED_PLACEHOLDERS.md). A placeholder left in the compiled test is reported by `tests_check_nok`.

## 7. Develop, build, validate

```sh
gmake tests_repo                  # compile every source of tests/repo
gmake tests_check_nok             # the compliance control of the tests: only cawk error: lines
gmake check_repo view_repo        # run on the demo confs (confs/repo) and read the result
gmake check_test audit=client1 supplier=<supplier> test=<name>.gawk   # one test only, on every conf of the supplier of the audit
gmake check_test_repo supplier=<supplier> test=<name>.gawk            # one test only, on the demo confs (tests/repo on confs/repo)
gmake check_test_run supplier=<supplier> test=<name>.gawk             # one test only, in the context run (tests/run on confs/run)
```

`check_test` requires all three of `audit=`, `supplier=` and `test=` (no default `run` context); `check_test_repo` and `check_test_run` run the same steps in the contexts `repo` and `run`, take only `supplier=` and `test=` (the target sets the context, an `audit=` is ignored). Each removes the compiled `test=<name>.gawk` and rebuilds it from its source at every run (a source `.gawk.template`, `.gawk.m4` or `.gawk.include` must exist; `test=` is the compiled file name, `.gawk` included), the compiled file is kept when no source exists; it also removes and rebuilds `exceptions/<context>/exceptions.<supplier>` from its `.m4` when that source exists, refuses to run while the context is being assessed, then runs the test on every conf of `confs/<context>/confs.<supplier>/` (`run_<audit>`, `repo` or `run`) found by `find -type f -o -type l -exec ... {} +`. The errors covered by an exception are counted (`N error(s) covered by an exception`), the others are printed; an exception that does not compile or holds an invalid regular expression is a `cawk error:` and exit 1. A test exiting non-zero is a `cawk error:` and exit 1; an empty conf directory is a `cawk warning:`, nothing is run.

Add two demo configurations with fake data in `confs/repo/confs.<supplier>/`, one that triggers the finding and one that passes: an AI agent can write them with the test. Check that the supplier of each is recognized (`gmake detect_conf in=<file>`), list them in `validate/sync-detect/expected.txt`, and look for your test in the report (`gmake help view`). Then:

1. the first change of an existing file saves it once as `file.orig` (never overwrite an existing `.orig`);
2. add a line in `ChangeLog.md` (group `Tests`: `Add <what> <where>`);
3. run `gmake check` in an isolated copy of the package, never in production — it only validates a new cawk package version (it compares counters with `checkdiff/checkdiff.old`: a new test changes them, so `gmake check_update` accepts the new reference after you explained the difference).

## 8. Common mistakes

| Symptom | Cause |
|---|---|
| `tests_check_nok` reports a `cawk error:` | `@test_name` differs from the file, shebang or include missing, `%SED_*%` left, `@nist800-53_ref` not 3 fields separated by `|`, `print_err` risk different from `@risk_level` |
| the test never reports `pass` | the `ENDFILE` block is missing |
| no finding on a block | block hooks not reset at the block begin, or separate level-1 patterns instead of one combined regex |
| the compiled `.gawk` is not what you wrote | you edited the `.gawk`: it is overwritten, edit the source |
| a supplier shows no result | no configuration of this supplier was found by the sync (see [CAWK_TROUBLESHOOTING.md](CAWK_TROUBLESHOOTING.md)) |

## 9. PSIRT tests

A PSIRT test detects a vulnerability from the OS version (read in the inventory) and from lines or blocks of the configuration. Copy the supplier template `CVEyyy_xxxm4_psirt.<supplier>.gawk.include.m4` and fill its USER section with the `psirt_*` macros (`psirt_os_lt`, `psirt_line`, `psirt_block`, `psirt_logic`...). Shipped psirt tests carry the `FAKE` marker and fake `CVEyyy` ids so they never match a real configuration. The non-regression cases are in `validate/psirt/`.

## 10. The rules cube

`acl_configconsistency_set` tests share one engine (`common/common_hypercube-lib.gawk`): see [README.md](../README.md#cawk-acl_configconsistency_set--the-rules-cube). In these tests only, call `cawk_add_hypercube_rules()` directly where a rule is emitted, never inside a wrapper.

## 11. Metadata tags reference

When creating or modifying tests, the following metadata tags are **required** at the top of every test file. These tags are extracted during `gmake catalog_build` to populate the test database and NIST coverage reports.

### Required Metadata Tags

All tests must include these tags as comments (format: `# @tag_name : value`):

| Tag | Required | Format | Example |
|-----|----------|--------|---------|
| `@test_name` | Yes | Must match compiled `.gawk` filename (without suffix) | `aaa_user_notset.juniper-junos` |
| `@supplier` | Yes | Vendor/platform name | `juniper-junos`, `cisco-ios` |
| `@purpose` | Yes | One-line summary of test objective | `Verify forbidden AAA users are not configured` |
| `@description` | Yes | Detailed explanation of what is checked and why | `Checks that no user accounts matching [...] appear in the configuration. This prevents unauthorized...` |
| `@risk_level` | Yes | Single level or pipe-separated list for multi-aspect tests | `high` or `high \| medium \| info` |
| `@actions` | Yes | Recommended remediation steps | `Remove forbidden user accounts; configure only approved users` |
| `@nist800-53_ref` | Yes | NIST control ID(s) with pipe-separated category and description | `IA-2 \| Identification and Authentication \| Multi-factor...` |
| `@authors` | Yes | Comma-separated author names | `Alice Smith, Bob Johnson` |

### Metadata Format Rules

- **Pipe separator (`|`)** — Use for multi-value fields (multiple NIST refs, multiple risk levels)
- **No commas in multi-value fields** — Use pipes, not commas, for field separation
- **Match test filename exactly** — The `@test_name` must match the compiled `.gawk` filename
- **NIST reference format** — Use uppercase control IDs (e.g., `IA-2(1)`, not `ia-2(1)`; `db_info.txt` is generated in lowercase); separate ID, category, and description with pipes

### Example Test Header

```
# @test_name : aaa_userclass_notset.juniper-junos
# @supplier : juniper-junos
# @purpose : Verify user class assignments are configured
# @description : Ensures all configured AAA users have an assigned user class (required for privilege enforcement). User class defines permissions and capabilities on Junos devices.
# @risk_level : high
# @actions : Assign user-class to each configured user; verify class permissions align with job requirements
# @nist800-53_ref : IA-2 | Identification and Authentication | Multi-factor authentication and strong access controls
# @authors : Security Team, Network Operations
```

### Multi-Aspect Tests

For tests that check multiple security aspects with different risk levels, use pipe-separated risk_level and nist800-53_ref:

```
# @risk_level : high | medium | low
# @nist800-53_ref : AC-3 | Access Control | [...] | SC-7 | System Communications Protection | [...]
```
