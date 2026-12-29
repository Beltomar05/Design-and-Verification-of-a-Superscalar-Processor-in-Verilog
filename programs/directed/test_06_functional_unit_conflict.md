# Directed test 06 functional unit conflict

- **Purpose:** resource conflicts -- two FP ops, two memory ops and an FP/LSU mix back to back; only one FPU and one LSU exist.
- **Program:** [`test_06_functional_unit_conflict.s`](test_06_functional_unit_conflict.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x3fa00000, M[1] = 0x40400000
- **Expected final state (golden ISS, `asm_and_sim.py`):** 18 instructions; R2 = 0x00000001, R3 = 0x00000002, R4 = 0x00000003, R5 = 0x00000004, R6 = 0x00000001, R7 = 0x00000002, F1 = 0x3fa00000, F2 = 0x40400000, F3 = 0x40880000, F4 = 0x40700000, F5 = 0x3fe00000, F6 = 0x40200000
  - memory: M[0] = 0x3fa00000, M[1] = 0x40400000, M[2] = 0x00000001, M[3] = 0x00000002, M[4] = 0x40880000, M[5] = 0x40700000, M[6] = 0x3fe00000, M[7] = 0x40200000
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 24 | PASS |
| Policy A | 21 | PASS |
| Policy B | 19 | PASS |
| A, unit latency | 17 | PASS |
| B, unit latency | 17 | PASS |
| Policy C | 21 | PASS |
| C, unit latency | 19 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_06_functional_unit_conflict.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
