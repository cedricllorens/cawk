<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo/cawk-lockup-dark.png">
  <img src="docs/logo/cawk-lockup-light.png" width="300" alt="cawk">
</picture>
</p>

<h3 align="center">Find the security errors in your network configurations</h3>

<p align="center">
cawk reads the files of your routers, switches and firewalls.<br>
It shows what is wrong, how urgent it is, and hides your secrets before you share a file.
</p>

<p align="center">
  <a href="#write-a-test-with-ai"><b>AI tests</b></a> ·
  <a href="#suppliers"><b>Suppliers</b></a> ·
  <a href="#quick-start"><b>Quick start</b></a> ·
  <a href="#your-first-audit"><b>First audit</b></a> ·
  <a href="#read-the-results"><b>Results</b></a> ·
  <a href="#documentation"><b>Documentation</b></a> ·
  <a href="#contribute"><b>Contribute</b></a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/how-it-works-dark.svg">
  <img src="docs/images/readme/how-it-works-light.svg" width="100%" alt="Your files go in cawk, a report comes out">
</picture>

- **Safe:** cawk only reads files. It never connects to your devices.
- **Simple:** three GNU tools and text files. No server, no database to install.
- **Open:** a test is a short text file. You can read it, change it and add yours.
- **AI-ready:** cawk has been designed to be fully driven by AI.

<a name="write-a-test-with-ai"></a>
## AI writes your tests and their demo configurations. cawk runs them without AI.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/ai-test-dark.svg">
  <img src="docs/images/readme/ai-test-light.svg" width="100%" alt="You ask, AI writes the test and its demo configurations, cawk checks it, you approve, then it runs every day without AI">
</picture>

Open your AI tool in a copy of cawk **without your real configurations**, and ask:

```text
Read AGENTS.md first. Write a new cawk test for cisco-ios: "service pad" must not be configured.
Start from a similar test. Also create two configurations with fake data in confs/repo/confs.cisco-ios/:
conf_servicepad_ko fails the test, conf_servicepad_ok passes it.
Then run gmake tests_repo, gmake tests_check_nok and gmake check_test_repo.
```

You get the test **and its test bench**: a configuration that must fail and one that must pass.

cawk checks the form. **You check the rule and the two files.** More in [DOCUMENTATION.html](DOCUMENTATION.html).

## What you get

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/report-dark.webp">
  <img src="docs/images/readme/report-light.webp" width="100%" alt="The report: score, errors and errors by risk">
</picture>

A score, the number of errors, and the errors to fix first. This is the demo shipped with cawk.

## What cawk checks

- **Security rules:** accounts and AAA, SSH, SNMP, NTP, logging, access lists, interfaces, IPsec, firewall rules and more. The families differ by supplier.
- **Vulnerabilities (PSIRT):** is a version exposed to a known flaw? The tests shipped are models: you fill them with real advisories.
- **NIST 800-53:** each test names a control, and the report groups the results by control.

cawk reads files, not running devices: a good score means that the tests passed.

## Suppliers

| Domain | Suppliers |
|---|---|
| Data centers | `arista-eos` `cisco-nxos` |
| Operators and enterprises | `cisco-ios` `cisco-xe` `cisco-xr` `cisco-cedge` `cisco-viptela` `cisco-sdnios` `juniper-junos` `huawei-vrp` `nokia-sros` `6wind-linux` `ekinops-oneos` |
| Firewalls | `fortinet-fortios` `paloalto-panos` `checkpoint-fwcli` `packetfilter-fwcli` `iptables-fwcli` |

<a name="cawk-acl_configconsistency_set--the-rules-cube"></a>
On firewalls and access lists, cawk also finds the rules that contradict each other: this is the **rules cube**.

<a name="installation"></a>
## Quick start

cawk runs on Linux. On Windows, use WSL.

**1. Install the tools**, here on Debian or Ubuntu:

```sh
sudo apt-get install -y gawk make m4 git
```

**2. Get cawk and check your machine.** The last line must say `OK, cawk is ready to use`:

```sh
git clone https://github.com/cedricllorens/cawk.git
cd cawk
gmake system
```

**3. Try the demo**, then open `reports/repo/assessment.all.summary.html` in your browser:

```sh
gmake check_repo view_repo MAKE_PARALLEL=yes
```

<details>
<summary><b>gmake: command not found</b></summary>

`gmake` is GNU Make. If `make --version` starts with `GNU Make`, add the name `gmake`:

```sh
sudo ln -s "$(command -v make)" /usr/local/bin/gmake
```

If not, install the GNU Make package of your system.

</details>

**4. Try your own files**, without creating an audit:

```sh
gmake check_confs confs=/data/confs
```

The folder holds one file per device. The results are printed on the screen. The lines shown there can hold passwords: do not share them.

## Your first audit

Put your files in one folder, one file per device. Here: `/data/confs/` (`/tmp/routers/` in the recording).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/first-audit-dark.gif">
  <img src="docs/images/readme/first-audit-light.gif" width="100%" alt="A real audit of three devices">
</picture>

**Once:** create the audit and say where the files are.

```sh
gmake create_audit audit=client1
gmake database_sync_update audit=client1 dir=/data/confs/ regexinventory=.* scope=none \
      regexos=.* regexpathexclude=none regexinventoryexclude=none
```

**Each time:** sort the files by supplier, run the tests, read the errors.

```sh
gmake sync_run audit=client1
gmake check_run audit=client1                    # run the tests
gmake view_run_error audit=client1
```

For the full report, open `reports/run_client1/assessment.all.summary.html` in your browser.

Lost? `gmake status audit=client1` shows where you are and the next command. `gmake view_err_run audit=client1` shows the errors and warnings of the last run again.

> [!WARNING]
> Do not confuse `gmake check_run` with `gmake check`. The second one tests the cawk package itself and **deletes the reports, logs and archives of every audit**.

## Run it every day

A script started by cron can run the whole audit, with your own steps before and after it. Remove the lines you do not need:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/every-day-dark.svg">
  <img src="docs/images/readme/every-day-light.svg" width="100%" alt="Collect, sync, align, pre-audit, check, post-audit and email, with the settings file that each step reads">
</picture>

```sh
gmake collect_run audit=client1                  # copy the files
gmake sync_run audit=client1                     # find the suppliers
gmake sync_teststoconfs_run audit=client1        # keep the useful tests
gmake sync_exceptionstoconfs_run audit=client1   # and exceptions
gmake preaudit_run audit=client1 || exit 1       # your script, before
gmake check_run audit=client1                    # run the tests
gmake postaudit_run audit=client1                # your script, after
gmake email_send audit=client1                   # send the report
```

Write your steps in `database/scripts/database_preaudit.script.sh` and `database_postaudit.script.sh`. `database/db_preaudit.txt` and `db_postaudit.txt` list the audits that run them: `create_audit` adds yours to both. `check_run` never runs these scripts. More in [DOCUMENTATION.html](DOCUMENTATION.html).

<a name="cawk-workflow"></a>
## Read the results

Each result is one line:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/result-line-dark.svg">
  <img src="docs/images/readme/result-line-light.svg" width="100%" alt="The six fields of a result: device, test, line found, line number, risk, status">
</picture>

| Status | Meaning | | Risk | What to do |
|---|---|---|---|---|
| `pass` | The rule is respected | | `high` | Fix it first |
| `error` | The rule is broken | | `medium` | Fix it next |
| `warning` | Acceptable, but look at it | | `low` | Small impact |
| `psirt` | Result of a vulnerability test | | `info` | Not counted in the score |

<a name="exceptions-database"></a>
An error is normal on your network? Accept it with an **exception**: it leaves the score, and cawk keeps who approved it and why.

<a name="crlf-concept"></a><a name="badformat-concept"></a>
<details>
<summary><b>Files that would give wrong results</b></summary>

| Name | Problem | By default | To change it |
|---|---|---|---|
| CRLF | File in Windows format | Removed from the results | `CRLF=no` keeps it |
| Badformat | Broken indentation | Kept, and reported | `BADFORMAT=yes` removes it |
| Deadbeef | File not updated for 30 days | Kept, and reported | `DEADBEEF=yes` removes it |

</details>

## Hide the secrets

Passwords, keys, users and SNMP communities disappear from the copy. Your file does not change.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/censor-dark.gif">
  <img src="docs/images/readme/censor-light.gif" width="100%" alt="Hide the secrets, then check the copy">
</picture>

```sh
gmake censor_file in=r1.cfg out=r1.censored.cfg
gmake censor_check in=r1.censored.cfg
```

For someone outside your company, add `CENSOR_LEVEL=external` to both commands: it also hides names and addresses. The check only finds the secrets that cawk knows, so read the file before you send it.

## Back up and update

```sh
gmake backup_run_audit                       # save all your audits and settings
gmake migrate file=/path/to/old/archive      # in a new version, bring them back
```

Run them when no audit is running. Restore and the details are in [DOCUMENTATION.html](DOCUMENTATION.html#backup).

<a name="full-documentation"></a>
## Documentation

**[DOCUMENTATION.html](DOCUMENTATION.html)** explains every step, with pictures. It is in the folder you cloned: open it in your browser, because GitHub only shows its source.

## Contribute

Ideas, fixes and new tests are welcome. Everyone treats the others with respect.

1. Create a branch and make your change. Follow the [code rules](docs/CAWK_CODE_RULES.md).
2. Run `gmake check_repo`: it must end without error.
3. Open a pull request to `master`. Say what changed, why, and how you tested it.

**A bug or a question?** Open an [issue](https://github.com/cedricllorens/cawk/issues). Hide the secrets of your files first.

**A vulnerability?** Never in a public issue. Write to [cedric.llorens.vdb@gmail.com](mailto:cedric.llorens.vdb@gmail.com) with the subject `[SECURITY] cawk vulnerability report`.

## Development platforms

The machines used to develop and test cawk, by period.

| Period | Machine | CPU | Memory | Storage |
|---|---|---|---|---|
| 2023-2026 | TRIGKEY Mini PC | Intel Celeron N, 3.4 GHz | 16 GB DDR4 | 500 GB SSD |
| 2026-? | GMKtec Mini PC | AMD Ryzen 7, 4.5 GHz | 16 GB DDR4 | 512 GB SSD |

## Authors

cawk was founded by **Cedric Llorens**. Thank you to everyone who helped.

| Year | Contribution | People |
|---|---|---|
| 2026 | Architecture, design, documentation | Cedric Llorens, Yanis Llorens |
| 2026 | iptables, ekinops-oneos | Quentin Gavilan, Julien Lair |
| 2025 | Docker | Floriant Heitz |
| 2025 | Check Point, iptables, PacketFilter | Maxime Souris, Adrien Lebout, Pierre Bertrand, Lucas Vanhaaren, Gautier Goncalves, Wael Elsingaby |

## License

[MIT](LICENSE). Copyright (C) 2024-2027 Cedric Llorens.
