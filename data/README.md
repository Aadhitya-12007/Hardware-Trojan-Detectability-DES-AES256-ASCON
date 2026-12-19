# Experiment files

Each design has a Vivado power report (`.power.txt`) and a Switching Activity Interchange Format trace (`.saif`). The filename gives the core and the design variant. **Golden** is the reference for that core.

| Core | Reference | Paper comparisons | Supplemental experiments |
| --- | --- | --- | --- |
| DES | Golden | T500, T2300 | T2600, DoS |
| AES-256 | Golden | T500, T2300 | T2600, DoS |
| ASCON | Golden | T500, T2300 | T2600, DoS |

## Provenance

DES and ASCON files come from the phase 2 experiment folders. The AES-256 files come from the project’s SAIF archive and the newer set of power reports. The older AES report set uses different device targets. Only the newer set has the 5.181 W dynamic reference in Table II.

[The manifest](manifest.csv) records the original filename and SHA-256 digest alongside the digest of each distributed file. Line endings are normalized to LF. Reports omit host and command fields and show only the basename of the activity file. All printed power values and trace records are preserved.

Pairing follows the experiment labels. In particular, some AES-256 reports refer to generic activity filenames, so a matching label alone cannot establish that Vivado used the exact archived trace. The [reproduction notes](../REPRODUCIBILITY.md) describe the checks, observation windows and limits of each comparison.
