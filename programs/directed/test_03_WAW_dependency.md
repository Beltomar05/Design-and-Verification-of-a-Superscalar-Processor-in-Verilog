# Directed test 03 WAW dependency

- **Purpose:** WAW (output) dependences across units of different latency. The younger write must be the one that survives.
- **Program:** [`test_03_WAW_dependency.s`](test_03_WAW_dependency.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x3fc00000, M[1] = 0xc0000000, M[2] = 0x40800000, M[3] = 0x00000063
- **Expected final state (golden ISS, `asm_and_sim.py`):** 16 instructions; R2 = 0x00000007, R3 = 0x0000000e, R6 = 0x00000002, F1 = 0x3fc00000, F2 = 0xc0000000, F3 = 0x40800000, F4 = 0x40b00000, F5 = 0x3fc00000
  - memory: M[0] = 0x3fc00000, M[1] = 0xc0000000, M[2] = 0x40800000, M[3] = 0x00000063, M[4] = 0x3fc00000, M[5] = 0x40b00000, M[6] = 0x00000002
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 23 | PASS |
| Policy A | 26 | PASS |
| Policy B | 25 | PASS |
| A, unit latency | 14 | PASS |
| B, unit latency | 14 | PASS |
| Policy C | 18 | PASS |
| C, unit latency | 15 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_03_WAW_dependency.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
