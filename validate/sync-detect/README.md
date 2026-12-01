# validate/sync-detect

Non-regression of the supplier detection of the sync (`check_config_type` in `common/sync_cawk_conf.gawk.template`): every configuration listed in `expected.txt` (`supplier/conf` of `confs/repo/confs.<supplier>/`) must be placed in `confs.<supplier>/` and in no other supplier directory. It guards the order of the signatures, e.g. an Arista EOS `platform` line must not be read as a cisco-xe marker, an NX-OS conf (which holds `line vty`) must not fall into cisco-ios.

- **Run alone** (from the cawk root): `sh validate/sync-detect/run.sh`
- **Run by**: `gmake check` (phase `check_validate`, every `validate/*/run.sh`)
- **Creates**: a temporary directory, deleted on exit (the compiled `common/sync_cawk_conf.gawk` is a build product)
- **Needs**: `gmake`, `gawk`
- **Fixtures**: `fixtures.txt` (`expected_supplier fixture`, `unknown` = not synced) and `fixtures/`: a conf alone, for the collisions (an IOS conf with a `feature` line or `version 15.2(4)` stays `cisco-ios`, an IOS-XE conf with `interface Management1` stays `cisco-xe`) for the two-regex rule of `arista-eos`, `cisco-nxos`, `huawei-vrp`, `juniper-junos` and the two-rule `packetfilter-fwcli` (A alone, B alone, one rule, or true for both suppliers = `unknown`), for the weak markers (a classic IOS with `platform qos` / `diagnostic bootup level` stays `cisco-ios`, `platform qfp` is `cisco-xe`, an H3C conf with `sysname` and `#` is `unknown`, a commented `iptables -A INPUT` is `unknown`), for `nokia-sros` without banner (`configure` + a block indented by 4 spaces, `configure` alone is `unknown`), for `cisco-xr` (`IOS XR Config Version`), for the `set` formats of `juniper-junos` and `paloalto-panos`, and for the windows CRLF confs (`*_crlf`, kept as is by `.gitattributes`)
- **Add a case**: put the conf in `confs/repo/confs.<supplier>/` and one line `supplier/conf` in `expected.txt`; only confs carrying a signature of their supplier are listed (fragments such as `conf_acl_consistency*` of some suppliers are not)

Index of the suites: [../README.md](../README.md).
