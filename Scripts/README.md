# Power and switching analysis

Run these commands from the repository root with Python 3.9 or later.

| Command | Purpose |
| --- | --- |
| `python Scripts/analyze.py --check` | Verify all 30 inputs and compare all 15 results with [results.csv](../results.csv). |
| `python Scripts/analyze.py --core AES-256` | Show only AES-256. The other choices are `DES` and `ASCON`. |
| `python Scripts/analyze.py --core DES --kl` | Add KL divergence for the selected core. |
| `python Scripts/analyze.py --write` | Rebuild the complete CSV from the verified inputs. |
| `python -m unittest discover -s Scripts -v` | Run the regression and input validation tests. |

The core filter changes the display only. All commands validate the full input set except the help command. The first two cases per core, T500 and T2300, belong to the paper. T2600 and DoS are supplemental.

## Optional KL divergence

This option follows the histogram method in the [earlier AES project](https://github.com/Aadhitya-12007/Dual-Metric-Trojan-Detection-AES256/tree/32b0715fb6a5484a28625190c968ef3fae52843d/Scripts). It computes D_KL(Golden ‖ variant) in bits from raw per-record transition counts. Each pair uses a common range, Sturges’ bin count based on the golden sample size and a smoothing count of 10⁻¹⁰ in each bin.

The extra column is exploratory and stays out of the paper results CSV. Differences in capture length or signal coverage can change the histogram. Check the duration column before interpreting a value.

## Input provenance

[manifest.csv](manifest.csv) lists distributed file paths and original filenames with SHA-256 digests. The distributed traces use LF line endings. The reports also omit host and command fields and keep only the activity filename. DES and ASCON use the phase 2 reports. AES-256 uses the newer power report set with the 5.181 W dynamic reference.

[Reproduction notes](../REPRODUCIBILITY.md) explain the formulae, source differences and limitations.
