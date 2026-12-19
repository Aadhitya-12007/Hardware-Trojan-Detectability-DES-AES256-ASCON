# Testbenches

[AES-256](AES-256/) · [DES](DES/) · [ASCON](ASCON/)

Each folder contains the top-level testbench for Golden, T500, T2300, T2600 and DoS. They use the variant name and the original HDL extension. AES-256 also includes module tests. Identical module tests are stored once.

The AES-256 project and the separate testbench archive contain different DoS testbenches. `DoS.v` comes from the design folder and `DoS_archive.v` comes from the separate archive. The other four standalone AES files match the corresponding design folders.

These are the supplied project files. Their presence does not establish which run generated a particular trace.
