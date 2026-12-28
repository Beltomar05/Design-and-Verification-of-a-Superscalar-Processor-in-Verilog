# Directed test 02 WAR dependency

- **Purpose:** WAR (anti) dependences. The later write must never be seen by the earlier read, inside a pair, behind a slow reader, and in a loop.
- **Program:** [`test_02_WAR_dependency.s`](test_02_WAR_dependency.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x40000000, M[1] = 0x3f000000
- **Expected final state (golden ISS, `asm_and_sim.py`):** 15 instructions; R1 = 0x00000005, R2 = 0x00000001, R3 = 0x0000001e, R4 = 0x00000019, F1 = 0x3f000000, F2 = 0x40800000, F3 = 0x40900000
  - memory: M[0] = 0x40000000, M[1] = 0x3f000000, M[2] = 0x40900000, M[3] = 0x0000001e, M[4] = 0x00000019, M[5] = 0x00000001
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 22 | PASS |
| Policy A | 18 | PASS |
| Policy B | 17 | PASS |
| A, unit latency | 13 | PASS |
| B, unit latency | 13 | PASS |
| Policy C | 20 | PASS |
| C, unit latency | 15 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_02_WAR_dependency.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
