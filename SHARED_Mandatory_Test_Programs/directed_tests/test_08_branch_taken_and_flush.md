# Directed test 08 branch taken and flush

- **Purpose:** taken branches of every kind; the wrong-path instructions after each one must never change registers or memory.
- **Program:** [`test_08_branch_taken_and_flush.s`](test_08_branch_taken_and_flush.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory all 0
- **Expected final state (golden ISS, `asm_and_sim.py`):** 17 instructions; R1 = 0x00000003, R2 = 0x00000001, R3 = 0x00000003
  - memory: M[1] = 0x00000001, M[2] = 0x00000003
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 36 | PASS |
| Policy A | 25 | PASS |
| Policy B | 25 | PASS |
| A, unit latency | 24 | PASS |
| B, unit latency | 24 | PASS |
| Policy C | 34 | PASS |
| C, unit latency | 34 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_08_branch_taken_and_flush.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
