# Directed test 12 mispredict both ways

- **Purpose:** mispredictions in both directions for static prediction: forward taken (predicted not taken) and backward not taken (predicted taken by BTFN), with dependent work queued behind each branch.
- **Program:** [`test_12_mispredict_both_ways.s`](test_12_mispredict_both_ways.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory all 0
- **Expected final state (golden ISS, `asm_and_sim.py`):** 17 instructions; R1 = 0x00000003, R2 = 0x00000007, R3 = 0x00000003, R4 = 0x00000015
  - memory: M[0] = 0x00000015
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 30 | PASS |
| Policy A | 19 | PASS |
| Policy B | 19 | PASS |
| A, unit latency | 18 | PASS |
| B, unit latency | 18 | PASS |
| Policy C | 27 | PASS |
| C, unit latency | 27 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_12_mispredict_both_ways.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
