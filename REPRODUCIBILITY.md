# Reproducing the power and switching comparisons

[Analysis code](Scripts/analyze.py) · [Results](results.csv) · [Input manifest](Scripts/manifest.csv)

The checks reproduce calculations from archived simulation files. Each comparison uses the golden run of the same core. The paper covers **T500 and T2300**. The wider thesis also covers **T2600 and DoS**, which appear as `supplement` in the CSV.

## What the archive measures

| Core | Device in report | Vivado report version | Design nets matched in the three paper runs¹ | Confidence |
| --- | --- | --- | --- | --- |
| DES | `xc7a200tffv1156-1` | 2025.1 | 92%, 94%, 88% | High |
| AES-256 | `xcvc1902-vsvd1760-1MP-i-S` | 2023.2 | 0%, 2%, 2% | Low |
| ASCON | `xc7a200tffv1156-1` | 2025.1 | 76%, 76%, 80% | High |

¹ The order is golden, T500, T2300. Percentages and confidence labels come from the power reports. The CSV includes the underlying counts. For example, the AES-256 golden report lists 0 of 35,791 design nets matched. Its trace contains 646 records at the testbench level. The DES and ASCON traces include internal hierarchies. These differences limit cross-core comparisons.

Vivado reports describe **synthesized designs**. They estimate power, in watts, under the listed operating conditions. No board-level power measurements are included. The device, tool and capture scope vary across implementations, so the data cannot isolate a causal effect of architecture alone.

## Calculation rules

1. **Power.** Read dynamic, device static and total on-chip watts directly from the report summary. Use the printed total because component values are rounded independently. Calculate normalized power deviation (NPD) separately for dynamic and total power.
2. **Switching.** Read each recorded signal across all included instances once. Sum its transition count (`TC`) over the trace. Count records with positive `TC`, positive high-impedance time (`TZ`), and `TZ` equal to the full duration separately. Counts describe the records present in each trace. They do not imply one-to-one net matching between designs.
3. **Comparisons.** Subtract the matching golden count from the variant count for ΔTC and ΔTZ. The CSV also gives transitions per microsecond to expose duration effects. This rate still depends on stimulus and signal coverage.
4. **Screen.** For the paper comparison, apply a strict absolute dynamic NPD greater than 5% before rounding. Report percentages to two decimal places using round-half-up. The threshold is a study convention. The archive has no independently calibrated switching cutoff or held-out validation set.

```text
NPD (%)  = 100 × (variant power − golden power) / golden power
ΔTC      = sum(TC in variant) − sum(TC in golden)
TC per µs = sum(TC) × 1,000,000 / duration in ps
```

The parser accepts the archived single-line XSim record format with a 1 ps timescale and zero `TB`. It verifies that `T0 + T1 + TX + TZ` equals the capture duration for every record. Positive `TZ` records time in a high-impedance state. It cannot establish why a signal was undriven or whether a particular circuit was active.

## Checks against the paper and thesis

| Item | Manuscript | Evidence in the archive |
| --- | --- | --- |
| DES T2300 ΔTC | Table III gives +2,140 | [Golden](Simulation_SAIF/DES/Golden.saif) has 962 transitions and [T2300](Simulation_SAIF/DES/T2300.saif) has 1,047. The difference is **+85**, as in thesis Table 5.8. |
| ASCON high-impedance records | Table III lists 0 for T500 and 308 for T2300 | The reference, T500 and T2300 have **151, 151 and 308** records with positive TZ. The corresponding changes are **0 and +157**. Absolute counts and changes need separate labels. |
| AES-256 T2300 power | Table II gives +110.80% total and −1.24% dynamic | The [reference](Power_Reports/AES-256/Golden.txt) and [variant](Power_Reports/AES-256/T2300.txt) report 8.764 and 18.474 W total. These printed values give **+110.79%**. The dynamic values, 5.181 and 5.117 W, give **−1.24%**. |
| Vivado version | Section IV-C lists 2023.2 throughout | The DES and ASCON report headers list **2025.1**. AES-256 headers list **2023.2**. The script uses the report headers for this field. |

All twelve raw ΔTC comparisons agree with Table 5.8 in the final thesis report. Table 5.7 also gives the absolute ASCON counts above. The archive keeps the original measurements and makes discrepancies explicit.

## Comparisons needing extra care

**Unequal capture windows.** AES-256 T500 has 762 transitions over 180 ns, versus 290 over 60 ns for its reference. The raw difference is +472, while the aggregate rate falls from 4,833.333 to 4,233.333 transitions per microsecond. DES T500 also runs longer than its reference (2,035.1 vs 1,000 ns). Supplemental DES T2600 runs for 540 ns. The CSV marks these rows with `same_duration=False`.

**AES-256 thermal conditions.** For T2300 the reported static component rises from 3.583 to 13.357 W. Junction temperature also changes from 50 to 100 °C and thermal resistance from 2.9 to 4.1 °C/W. With low annotation coverage and different thermal conditions, the total-power change alone cannot identify its cause.

**DES resolution and settings.** The 2 mW dynamic reference is small relative to 1 mW report precision. For example, a 1 mW increase gives +50%. The supplemental DoS report also lists a 50 ns clock constraint and 0 °C ambient, compared with 10 ns and 25 °C in the golden report.

## Relationship to the earlier AES-256 repository

The comparison used [the earlier main-branch snapshot at 32b0715](https://github.com/Aadhitya-12007/Dual-Metric-Trojan-Detection-AES256/tree/32b0715fb6a5484a28625190c968ef3fae52843d). Matching the original power reports by file content gives this correspondence.

| Earlier report label | Benchmark in this archive | Trace comparison before line-ending normalization |
| --- | --- | --- |
| Golden | Golden | Identical |
| T1 | T500 | The duration field changes from 60,000 to 180,000 ps. The record times sum to 180,000 ps. |
| T2 | T2600 | Identical |
| T3 | T2300 | Identical |
| T4 | DoS | Identical |

The earlier README associates the large positive total-power value with T2, while the **T3 report file** matches the local T2300 report with that value. This archive uses benchmark names and records the original file digests. The files listed as identical refer to the unmodified local copies and the earlier Git objects.

## Recheck a download

Run `python Scripts/analyze.py --check` and `python -m unittest discover -s Scripts -v` from the directory containing this file. Both commands use Python’s standard library. The expected summary is **30 inputs, 15 designs and 42,503 records**. The verifier normalizes CRLF to LF when checking distributed input digests. Use `original_sha256` in the manifest only for original, unredacted project files.
