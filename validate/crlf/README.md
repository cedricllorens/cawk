# validate/crlf

Fixture of the **crlf** scan (`common/crlf_cawk_conf.gawk`): `conf_crlf` is a configuration saved with windows line endings (`\r\n`).

- It must keep its `\r`: `.gitattributes` declares `validate/crlf/* -text`, otherwise the `eol=lf` rule would strip them in the GitHub archive and the fixture would no longer be a CRLF file.
- No `run.sh`: the file is read by hand or by a test of the scan.
- Fix a real CRLF configuration at its source: `sed -i 's/\r$//' FILE`.

Concept and options (`CRLF=yes\|no`): [../../README.md](../../README.md#crlf-concept). Index of the suites: [../README.md](../README.md).
