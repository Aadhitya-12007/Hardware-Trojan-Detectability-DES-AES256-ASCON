# Architecture-Dependent Hardware Trojan Detectability
**A Comparative Dual-Metric Analysis Across DES, AES-256, and ASCON**

![Research](https://img.shields.io/badge/Research-Hardware_Security-8A2BE2.svg)
![Cores](https://img.shields.io/badge/Cores-DES_%C2%B7_AES--256_%C2%B7_ASCON-blue.svg)
![Tools](https://img.shields.io/badge/Tools-Vivado_%C2%B7_Python-orange.svg)
[![Publication](https://img.shields.io/badge/Publication-In_progress-yellow.svg)](Manuscript/)

> Undergraduate thesis at **Easwari Engineering College**, Chennai, India. This study extends our [earlier AES-256 research](https://github.com/Aadhitya-12007/Dual-Metric-Trojan-Detection-AES256) to DES and ASCON.

## Abstract

Can a hardware Trojan change circuit activity while leaving estimated power nearly unchanged? We compare each modified design with its own Trojan-free **Golden** reference using two measurements from simulation and synthesis runs. Vivado estimates power consumption, and Switching Activity Interchange Format (SAIF) files record signal transitions.

The paper compares **T500** and **T2300** across three cores. The thesis archive also includes **T2600** and **denial-of-service (DoS)** experiments, for a total of 15 designs.

## Key Findings

- **DES** exceeded the study’s 5% dynamic-power threshold in both paper cases. Its Golden baseline was just 2 mW, so a 1 mW increase represents a 50% change.
- **AES-256** showed a small decrease in dynamic power in both cases. For T2300, estimated total power more than doubled, but the reported junction temperature also changed from 50 °C to 100 °C.
- **ASCON** recorded 6,675 fewer transitions for T2300 over the same 650 ns interval, even though estimated total power stayed at 0.163 W.

## Benchmark Results

Each row shows the change from the same core’s Golden reference. The values come from the [archived reports and traces](results.csv).

| Core | Variant | Dynamic power | Total power | Transition count | Capture length vs. Golden |
| --- | --- | ---: | ---: | ---: | --- |
| DES | T500 | +450.00% | +6.77% | +46,312 | 2,035.1 vs. 1,000 ns |
| DES | T2300 | +50.00% | +0.75% | +85 | Both 1,000 ns |
| AES-256 | T500 | −1.14% | −0.67% | +472 | 180 vs. 60 ns |
| AES-256 | T2300 | −1.24% | +110.79% | −2 | Both 60 ns |
| ASCON | T500 | +6.25% | +0.61% | +3,390 | Both 650 ns |
| ASCON | T2300 | +3.13% | 0.00% | −6,675 | Both 650 ns |

**Why capture length matters.** The AES-256 T500 run lasted three times as long as its reference. Its raw transition count rose, while its average rate fell from 4,833 to 4,233 transitions per microsecond.

## Experimental Methodology

1. Use the Golden run for each core as the baseline. The AES-256 reports use Vivado 2023.2 and a Versal device. The DES and ASCON reports use Vivado 2025.1 and an Artix-7 device.
2. Calculate percentage changes in dynamic and total power separately. The absolute dynamic-power change exceeded 5% in **three of six** paper comparisons.
3. Sum the transitions in each SAIF trace and compare capture lengths, transition rates and signal coverage.

Device targets and signal coverage differ across cores. Vivado rates the AES-256 power estimates as low confidence. See the [reproduction notes](REPRODUCIBILITY.md) for limitations and differences between the manuscript and archived data.

## Repository Structure

| Folder | Contents | AES-256 | DES | ASCON |
| --- | --- | --- | --- | --- |
| [`RTL_Source/`](RTL_Source/) | Golden and modified designs | [RTL](RTL_Source/AES-256/) | [RTL](RTL_Source/DES/) | [RTL](RTL_Source/ASCON/) |
| [`Testbenches/`](Testbenches/) | Simulation testbenches | [Tests](Testbenches/AES-256/) | [Tests](Testbenches/DES/) | [Tests](Testbenches/ASCON/) |
| [`Synthesis_Netlists/`](Synthesis_Netlists/) | Historical exports and availability | [Netlists](Synthesis_Netlists/AES-256/) | [Status](Synthesis_Netlists/DES/) | [Status](Synthesis_Netlists/ASCON/) |
| [`Simulation_SAIF/`](Simulation_SAIF/) | Switching activity | [Traces](Simulation_SAIF/AES-256/) | [Traces](Simulation_SAIF/DES/) | [Traces](Simulation_SAIF/ASCON/) |
| [`Power_Reports/`](Power_Reports/) | Vivado power estimates | [Reports](Power_Reports/AES-256/) | [Reports](Power_Reports/DES/) | [Reports](Power_Reports/ASCON/) |

- [`Manuscript/`](Manuscript/) lists the authors and publication status.
- [`Scripts/`](Scripts/) contains the SAIF parser, power comparisons, optional KL divergence calculation and tests.

## Reproduce the Results

Run these commands from the repository root with Python 3.9 or later. No additional packages are required.

```sh
python Scripts/analyze.py --check
python -m unittest discover -s Scripts -v
```

The check verifies **30 inputs, 15 designs and 42,503 switching records** against the [input manifest](Scripts/manifest.csv) and [results table](results.csv). For an optional switching-distribution comparison, run `python Scripts/analyze.py --core ASCON --kl`. You can also select `DES` or `AES-256`.

## Citation

**Rahimunnisa K., Aadhitya G., Abhyjeet J. and Dharnesh S.**  
Department of Electronics and Communication Engineering, Easwari Engineering College, Chennai, India.

IEEE Xplore publication is in progress. Until the paper has a DOI, please cite the [dataset](CITATION.cff) using GitHub’s **Cite this repository** button.
