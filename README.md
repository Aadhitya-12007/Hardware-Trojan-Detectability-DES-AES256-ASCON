# Architecture-Dependent Hardware Trojan Detectability
**A Comparative Dual-Metric Analysis Across DES, AES-256, and ASCON**

This undergraduate thesis extends our [AES-256 study](https://github.com/Aadhitya-12007/Dual-Metric-Trojan-Detection-AES256) to DES and ASCON. We compare each modified circuit with its unmodified **Golden** reference using Vivado power estimates and simulated switching activity.

The paper covers **T500** and **T2300**. The repository also includes **T2600** and **DoS** experiments from the thesis.

## Repository structure

| Folder | Contents | AES-256 | DES | ASCON |
| --- | --- | --- | --- | --- |
| [RTL_Source](RTL_Source/) | Verilog and SystemVerilog designs | [RTL](RTL_Source/AES-256/) | [RTL](RTL_Source/DES/) | [RTL](RTL_Source/ASCON/) |
| [Testbenches](Testbenches/) | Simulation testbenches | [Tests](Testbenches/AES-256/) | [Tests](Testbenches/DES/) | [Tests](Testbenches/ASCON/) |
| [Synthesis_Netlists](Synthesis_Netlists/) | Post-synthesis files | [Netlists](Synthesis_Netlists/AES-256/) | [Status](Synthesis_Netlists/DES/) | [Status](Synthesis_Netlists/ASCON/) |
| [Simulation_SAIF](Simulation_SAIF/) | Switching activity | [Traces](Simulation_SAIF/AES-256/) | [Traces](Simulation_SAIF/DES/) | [Traces](Simulation_SAIF/ASCON/) |
| [Power_Reports](Power_Reports/) | Vivado power estimates | [Reports](Power_Reports/AES-256/) | [Reports](Power_Reports/DES/) | [Reports](Power_Reports/ASCON/) |

- [Manuscript](Manuscript/) lists the authors and publication status. IEEE Xplore publication is in progress.
- [Scripts](Scripts/) contains the Python tools for SAIF parsing, power comparisons and optional KL divergence.

## Run the analysis

From the repository root, use Python 3.9 or later. No extra packages are needed.

```sh
python Scripts/analyze.py --check
python Scripts/analyze.py --core ASCON --kl
```

Choose `AES-256`, `DES` or `ASCON` with `--core`. The first command checks all three.

[Results for all 15 designs](results.csv) · [Methods and data checks](REPRODUCIBILITY.md) · [Citation](CITATION.cff)
