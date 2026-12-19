# Architecture-Dependent Hardware Trojan Detectability
### A Comparative Dual-Metric Analysis Across DES, AES-256, and ASCON

**Rahimunnisa K., Aadhitya G., Abhyjeet J., and Dharnesh S.**  
Department of Electronics and Communication Engineering, Easwari Engineering College, Chennai, India

Undergraduate thesis · IEEE Xplore publication in progress

How much does the host design change what a hardware Trojan looks like in a power report? For the T500 benchmark, estimated dynamic power rose from **2 to 11 mW in DES**, rose from **32 to 34 mW in ASCON**, and fell from **5,181 to 5,122 mW in AES-256**. The baseline matters as much as the percentage.

This study extends our [earlier AES-256 project](https://github.com/Aadhitya-12007/Dual-Metric-Trojan-Detection-AES256) to three FPGA implementations. We compare each modified design with its own unmodified **golden** reference using two sources of evidence, Vivado power estimates and simulated switching activity.

![Dynamic power deviations for T500 and T2300. DES uses a wider scale than AES-256 and ASCON.](dynamic-power.svg)

## Six comparisons from the paper

The table uses the values recalculated from [the experiment files](data/). **ΔTC** is the difference in total transitions across all recorded signals. The last column gives the reference and variant capture lengths in nanoseconds.

| Core | Variant | Dynamic power change | Total power change | ΔTC | Capture time (ns) |
| --- | --- | ---: | ---: | ---: | ---: |
| DES | T500 | +450.00% | +6.77% | +46,312 | 1,000 → 2,035.1 |
| DES | T2300 | +50.00% | +0.75% | +85 | 1,000 → 1,000 |
| AES-256 | T500 | −1.14% | −0.67% | +472 | 60 → 180 |
| AES-256 | T2300 | −1.24% | +110.79% | −2 | 60 → 60 |
| ASCON | T500 | +6.25% | +0.61% | +3,390 | 650 → 650 |
| ASCON | T2300 | +3.13% | 0.00% | −6,675 | 650 → 650 |

**Three of six** cases exceed the paper’s 5% screening threshold in absolute dynamic power change. ASCON T2300 illustrates why switching data adds context. Its dynamic estimate changes by just 1 mW, yet the trace records 6,675 fewer transitions over the same 650 ns. A difference in either metric warrants investigation. These six cases alone cannot establish a detection rate for new designs.

> [!IMPORTANT]
> The archived DES T2300 trace and thesis Table 5.8 give **+85** transitions. Manuscript Table III gives **+2,140**. The [reproduction notes](REPRODUCIBILITY.md) document this discrepancy, the unequal T500 capture windows and the thermal settings behind the AES-256 total power comparison.

## Reproduce the results

From the repository root, run these commands with Python 3.9 or later. They use only the standard library and work offline.

```sh
python analyze.py --check
python -m unittest -v
```

The first command verifies the input checksums, recalculates the metrics and compares all 15 rows against [results.csv](results.csv). The tests also check the thesis values and reject malformed input. To regenerate the CSV, run `python analyze.py --write`.

| Resource | What it contains |
| --- | --- |
| [Experiment archive](data/) | 15 pairs of Vivado reports and SAIF switching traces, with [checksums](data/manifest.csv) |
| [Results](results.csv) | Three references, six paper cases and six supplemental T2600 and DoS cases |
| [Analysis](analyze.py) and [tests](test_analysis.py) | Report parsing, arithmetic, input validation and independent checks against the thesis |
| [Reproduction notes](REPRODUCIBILITY.md) | Definitions, source mapping, reporting differences and limits on interpretation |

The archive supports reanalysis of existing simulations. Rebuilding the hardware in Vivado would also require the original projects, design sources and run settings. The results describe these implementations and their measurement conditions. They do not measure the strength of the cryptographic algorithms.

## Citation

Use [CITATION.cff](CITATION.cff) to cite this research dataset. The manuscript is still in the publication process. A final publication link and DOI are pending.
