# Directed test 09 branch not taken

- **Purpose:** branches that are not taken (fall through), including branches on values that were just computed or just loaded.
- **Program:** [`test_09_branch_not_taken.s`](test_09_branch_not_taken.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x00000005
- **Expected final state (golden ISS, `asm_and_sim.py`):** 12 instructions; R1 = 0x00000004, R2 = 0x00000007, R3 = 0x00000005, R4 = 0xfffffffb
  - memory: M[0] = 0x00000005, M[1] = 0x00000007
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 18 | PASS |
| Policy A | 13 | PASS |
| Policy B | 13 | PASS |
| A, unit latency | 11 | PASS |
| B, unit latency | 11 | PASS |
| Policy C | 13 | PASS |
| C, unit latency | 12 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_09_branch_not_taken.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
